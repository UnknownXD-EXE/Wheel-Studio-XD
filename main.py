"""Wheel Studio launcher. Qt is deliberately absent from the engine process."""

import json
import multiprocessing as mp
import os
import signal
import sys
from pathlib import Path


def main(test_hook=None):
    from PySide6.QtCore import QEvent, QObject, Qt, QTimer, QUrl, Signal, Slot
    from PySide6.QtGui import QColor, QIcon
    from PySide6.QtMultimedia import QMediaPlayer  # noqa: F401 - register the QML media backend
    from PySide6.QtQml import QQmlApplicationEngine
    from PySide6.QtQuick import QQuickWindow  # noqa: F401 - register Qt Quick wrapper types
    from PySide6.QtWidgets import (
        QApplication,
        QColorDialog,
        QFileDialog,
        QMenu,
        QSystemTrayIcon,
    )

    from studio import __version__, config, presets
    from studio.recording import Recording
    from studio.runtime import Service
    from studio.session import Session, options

    smoke = "--smoke" in sys.argv
    testing = smoke or test_hook is not None
    os.environ["QT_QUICK_CONTROLS_STYLE"] = "Fusion"
    app = QApplication(sys.argv)
    app.setApplicationName("Wheel Studio")
    app.setApplicationVersion(__version__)
    base = Path(__file__).resolve().parent
    if testing:
        import tempfile

        scratch = tempfile.TemporaryDirectory()
        session = Session(Path(scratch.name) / "profiles.json")
    else:
        session = Session()
    svc = Service(session.items, session.index, testing)
    engine = QQmlApplicationEngine()
    icon = QIcon(str(base / "WheelStudio.ico"))
    app.setWindowIcon(icon)

    class Bridge(QObject):
        captured = Signal(str)

        def eventFilter(self, obj, event):
            if event.type() == QEvent.Type.KeyPress and win.property("captureOpen"):
                value = event.nativeScanCode() & 511
                name = next((k for k, n in config.KEYS.items() if n == value), "")
                if name:
                    self.captured.emit(name)
                else:
                    self.message.emit("Unsupported scan code")
                return True
            return False

        frame = Signal("QVariantMap")
        changed = Signal("QVariantMap")
        message = Signal(str)
        failure = Signal(str)

        def __init__(self):
            super().__init__()
            self.last_mask = 0
            self.warned_hotkeys = False
            self.latest = {}
            self.pending = 0
            self.run = Recording()

        @Slot(result="QVariantMap")
        def initial(self):
            return dict(info=session.info(), options=options(), notice=session.notice, smoke=smoke)

        @Slot(str, str, result=bool)
        def perform(self, op, payload):
            try:
                return self.dispatch(op, json.loads(payload)) is not False
            except Exception as exc:
                self.message.emit(str(exc))
                self.changed.emit(session.info())
                return False

        @Slot(result="QVariantList")
        def ports(self):
            from serial.tools import list_ports

            return ["Auto"] + sorted(p.device for p in list_ports.comports())

        @Slot(result="QVariantList")
        def games(self):
            from studio.windows import running_targets

            return [] if testing else running_targets()

        def dispatch(self, op, v):
            if op == "run":
                self.run.stop(svc.send)
                if v == "record":
                    if not self.latest.get("online"):
                        raise ValueError("Connect a source first")
                    self.run.start()
                elif v == "export":
                    name = QFileDialog.getSaveFileName(
                        None, "Export run", "wheel-run.csv", "CSV (*.csv)"
                    )[0]
                    if name:
                        self.run.export(name)
                        self.message.emit("Run exported")
                elif v in (0.25, 0.5, 1, 2):
                    if not self.latest.get("sim"):
                        raise ValueError("Switch to Simulator before replaying")
                    self.run.play(svc.send, v)
                return
            if (
                op == "source"
                or (op == "action" and v == "panic")
                or (self.run.playing and op in ("calibrate", "silent"))
            ):
                self.run.stop(svc.send)
            if op == "browseGame":
                name = QFileDialog.getOpenFileName(
                    None, "Select the game's executable", "", "Windows game (*.exe)"
                )[0]
                if not name:
                    return False
                v = ["match_exe", Path(name).name]
                op = "edit"
            if op == "revert":
                session.checkpoint()
                session.items, session.index, session.notice = config.load(session.path)
                session.dirty = False
                self.pending += 1
                svc.send("profiles", (session.items, session.index, self.pending))
                self.changed.emit(session.info())
                self.message.emit(session.notice or "Restored the last save")
                return True
            try:
                if op == "source":
                    import re

                    port = v[1].upper()
                    if port != "AUTO" and not re.fullmatch(r"COM[1-9]\d{0,3}|XINPUT[1-4]", port):
                        raise ValueError("Enter Auto or a port such as COM3")
                    v = [v[0], "Auto" if port == "AUTO" else port]
                if op == "edit":
                    session.update(*v)
                elif op == "wheelAxis":
                    session.wheel_axis()
                elif op == "mapPedal":
                    session.map_pedal(*v)
                elif op in ("undo", "redo"):
                    session.history(op == "redo")
                elif op == "preset":
                    name, keep = v if isinstance(v, list) else (v, False)
                    session.add(
                        presets.create(name, session.items, session.profile if keep else None)
                    )
                elif op == "clone":
                    p = session.profile.copy()
                    p.update(profile=v, match_exe="")
                    session.add(p)
                elif op == "remove":
                    session.remove()
                elif op == "select":
                    session.index = int(v)
                    session.dirty = True
                elif op == "save":
                    session.save()
                    self.changed.emit(session.info())
                    self.message.emit("Profiles saved")
                    return
                elif op in ("import", "export", "importTheme", "exportTheme"):
                    theme = op.endswith("Theme")
                    export = op.startswith("export")
                    fn = QFileDialog.getSaveFileName if export else QFileDialog.getOpenFileName
                    name = fn(None, op, "", "JSON (*.json)")[0]
                    if not name:
                        return
                    if export:
                        config.save(name, session.profile["theme"] if theme else session.profile)
                        self.message.emit("Exported")
                        return
                    data = config.read(name)
                    if theme:
                        session.update("theme", config.theme(data))
                    else:
                        session.add(data)
                elif op == "media":
                    media_filter = {
                        "image": "Images (*.png *.jpg *.jpeg *.webp)",
                        "video": "Videos (*.mp4 *.mov *.webm *.mkv)",
                    }.get(v, "Media (*.png *.jpg *.jpeg *.webp *.mp4 *.mov *.webm *.mkv)")
                    path = QFileDialog.getOpenFileName(None, "Choose background", "", media_filter)[
                        0
                    ]
                    if not path:
                        return
                    kind = (
                        "image"
                        if Path(path).suffix.lower() in (".png", ".jpg", ".jpeg", ".webp")
                        else "video"
                    )
                    session.update(
                        "theme",
                        dict(
                            session.profile["theme"],
                            media=QUrl.fromLocalFile(path).toString(),
                            background=kind,
                        ),
                    )
                elif op in ("color", "skinColor"):
                    t = session.profile["theme"]
                    skin = t["skins"].get(v, {})
                    col = QColorDialog.getColor(QColor(skin.get("color", t["accent"])))
                    if not col.isValid():
                        return
                    if op == "color":
                        session.update("theme.accent", col.name())
                    else:
                        session.update("theme.skins." + v, dict(skin, color=col.name()))
                elif op == "admin":
                    import ctypes
                    import subprocess

                    if ctypes.windll.shell32.IsUserAnAdmin():
                        self.message.emit("Already running as administrator")
                        return
                    if session.dirty:
                        session.save()
                    svc.send("arm", False)
                    exe = str(Path(sys.executable).resolve())
                    args = (
                        ""
                        if getattr(sys, "frozen", False)
                        else subprocess.list2cmdline([str(base / "main.py")])
                    )
                    launch = ctypes.windll.shell32.ShellExecuteW
                    launch.restype = ctypes.c_void_p
                    os.environ["PYINSTALLER_RESET_ENVIRONMENT"] = "1"
                    if (launch(None, "runas", exe, args, str(Path(exe).parent), 1) or 0) > 32:
                        app.quit()
                    else:
                        self.message.emit("Elevation cancelled or refused")
                    return
                elif op == "exit":
                    leave()
                    return
                elif op == "smoke":
                    if smoke:
                        app.exit(int(v))
                    return
                elif op in (
                    "action",
                    "source",
                    "arm",
                    "checkDriver",
                    "sim",
                    "resetSim",
                    "knob",
                    "silent",
                    "led",
                    "calibrate",
                    "capture",
                ):
                    svc.send(op, v)
                    return
                else:
                    return
                self.pending += 1
                svc.send("profiles", (session.items, session.index, self.pending))
                self.changed.emit(session.info())
            except Exception as exc:
                self.message.emit(str(exc))
                self.changed.emit(session.info())
                return False

        def poll(self):
            try:
                f = svc.latest()
            except RuntimeError as ex:
                timer.stop()
                self.failure.emit(str(ex))
                return
            if not f:
                return
            self.run.update(f, svc.send)
            self.latest = f
            if f["hot"] and not self.warned_hotkeys:
                self.warned_hotkeys = True
                self.message.emit(
                    "Some shortcuts are busy. Close older copies in the tray and see Settings → Shortcuts."
                )
            if f["ack"] == self.pending and session.revision != f["revision"]:
                session.revision = f["revision"]
                i = f["index"]
                if session.index != i or session.items[i] != f["profile"]:
                    session.items = session.items.copy()
                    session.items[i] = f["profile"]
                    session.index = i
                    session.dirty = True
                    self.changed.emit(session.info())
            if session.profile["theme"]["sound"] and f["mask"] & ~self.last_mask:
                import winsound

                try:
                    winsound.PlaySound(
                        "SystemAsterisk",
                        winsound.SND_ALIAS | winsound.SND_ASYNC | winsound.SND_NODEFAULT,
                    )
                except RuntimeError:
                    self.message.emit("Windows could not play the notification sound.")
            self.last_mask = f["mask"]
            f.pop("profile")
            self.frame.emit(f)

    bridge = Bridge()
    engine.rootContext().setContextProperty("backend", bridge)
    engine.load(QUrl.fromLocalFile(str(base / "qml" / "Main.qml")))
    if not engine.rootObjects():
        svc.close()
        return 2
    win = engine.rootObjects()[0]
    tray = QSystemTrayIcon(icon, app)
    menu = QMenu()

    def restore():
        win.showNormal()
        win.raise_()
        win.requestActivate()

    def leave():
        if session.dirty and not smoke:
            from PySide6.QtWidgets import QMessageBox as Box

            ans = Box.question(
                None,
                "Wheel Studio",
                "Save profile changes before exiting?",
                Box.StandardButton.Save | Box.StandardButton.Discard | Box.StandardButton.Cancel,
            )
            if ans == Box.StandardButton.Cancel:
                return
            if ans == Box.StandardButton.Save:
                try:
                    session.save()
                except Exception as ex:
                    Box.warning(None, "Save failed", str(ex))
                    return
        app.quit()

    if not testing and QSystemTrayIcon.isSystemTrayAvailable():
        app.setQuitOnLastWindowClosed(False)
        win.setProperty("trayReady", True)
        for title, fn in [
            ("Open Wheel Studio", restore),
            ("Pause / Resume", lambda: svc.send("action", "pause")),
            ("Recenter", lambda: svc.send("action", "recenter")),
            ("Toggle HUD", lambda: svc.send("action", "overlay")),
            ("Panic", lambda: svc.send("action", "panic")),
            ("Exit", leave),
        ]:
            a = menu.addAction(title)
            a.triggered.connect(fn)
        tray.setContextMenu(menu)
        tray.setToolTip("Wheel Studio")
        tray.activated.connect(
            lambda reason: (
                restore()
                if reason in (tray.ActivationReason.Trigger, tray.ActivationReason.DoubleClick)
                else None
            )
        )
        tray.show()
        app.aboutToQuit.connect(tray.hide)
    app.installEventFilter(bridge)
    timer = QTimer()
    timer.setTimerType(Qt.TimerType.PreciseTimer)
    timer.timeout.connect(bridge.poll)
    timer.start(16)
    app.aboutToQuit.connect(svc.close)
    signal.signal(signal.SIGINT, lambda *_: app.quit())
    signal.signal(signal.SIGTERM, lambda *_: app.quit())
    if test_hook is not None:
        test_hook(app, win, bridge, session, svc, engine)
    if smoke:
        QTimer.singleShot(12000, lambda: app.exit(3))
    try:
        return app.exec()
    finally:
        svc.close()


if __name__ == "__main__":
    mp.freeze_support()
    sys.exit(main())
