"""Offscreen, real Qt hit tests. No windows, shortcuts, USB devices or user profiles used."""

import os
import sys
import traceback
from pathlib import Path

os.environ["QT_QPA_PLATFORM"] = "offscreen"
os.environ["QT_QUICK_BACKEND"] = "software"
os.environ["QT_FORCE_STDERR_LOGGING"] = "1"
if os.name == "nt":
    os.environ.setdefault("QT_QPA_FONTDIR", os.path.join(os.environ["WINDIR"], "Fonts"))
sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from PySide6.QtCore import QPointF, Qt, QTimer
from PySide6.QtTest import QTest

from main import main


def suite(app, win, bridge, session, service, engine):
    def walk(obj):
        yield obj
        for c in obj.childItems():
            yield from walk(c)

    def item(name):
        candidates = [
            o for o in walk(win.contentItem()) if o.objectName() == name and o.isVisible()
        ]
        assert candidates, "No visible " + name
        return candidates[0]

    def at(name, x=0.5):
        o = item(name)
        pos = o.mapToScene(QPointF(o.width() * x, o.height() / 2)).toPoint()
        assert 0 <= pos.x() < win.width() and 0 <= pos.y() < win.height(), (name, pos)
        return pos

    def click(name, x=0.5):
        QTest.mouseClick(win, Qt.LeftButton, Qt.NoModifier, at(name, x))

    def select(name, i):
        click(name)
        yield 130
        click(name + "_choice" + str(i))
        yield 170

    def steps():
        win.resize(1240, 850)
        yield 550
        assert bridge.latest["online"] and not bridge.latest["live"]
        print("Drive, steering preview, game selection and instruments", flush=True)
        assert session.profile["backend"] == "vjoy"
        assert session.profile["steering"]["offset"] == 0
        click("quickGame")
        yield 310
        click("quickExe")
        for k in [Qt.Key_B, Qt.Key_U, Qt.Key_S, Qt.Key_Period, Qt.Key_E, Qt.Key_X, Qt.Key_E]:
            QTest.keyClick(win, k)
        click("applyExe")
        yield 190
        assert session.profile["match_exe"] == "bus.exe", session.profile["match_exe"]
        yield from select("driveMode", 0)
        assert session.profile["steering"]["mode"] == "mouse"
        assert bridge.perform("edit", '["backend","xbox"]')
        yield 180
        yield from select("driveMode", 1)
        assert session.profile["steering"]["mode"] == "stick"
        assert session.profile["backend"] == "vjoy"
        click("instruments")
        yield 260
        assert win.property("detailed")
        click("page0")
        yield 280
        assert not win.property("detailed")
        click("demo")
        yield 340
        assert abs(bridge.latest["angle"]) > 15
        click("demo")
        yield 160
        QTest.mousePress(win, Qt.LeftButton, Qt.NoModifier, at("padD7"))
        yield 130
        assert "h" in bridge.latest["down"]
        QTest.mouseRelease(win, Qt.LeftButton, Qt.NoModifier, at("padD7"))
        yield 120
        assert not bridge.latest["down"]
        click("keyboardPractice")
        yield 210
        QTest.keyPress(win, Qt.Key_D)
        QTest.keyPress(win, Qt.Key_W)
        yield 340
        assert bridge.latest["angle"] > 20 and bridge.latest["levels"][1] > 0.3
        QTest.keyRelease(win, Qt.Key_D)
        QTest.keyRelease(win, Qt.Key_W)
        QTest.keyClick(win, Qt.Key_Escape)
        yield 250
        assert not bridge.latest["angle"] and not bridge.latest["levels"][1]
        click("pause")
        yield 180
        assert bridge.latest["paused"]
        click("pause")
        yield 120
        print("Pin choice, macro and step editor", flush=True)
        click("page1")
        yield 200
        click("bank1")
        yield 130
        click("pinB10")
        yield 120
        click("quickBind2")
        yield 130
        assert session.profile["buttons"]["B10"]["key"] == "h"
        click("bank0")
        yield 120
        click("pinD5")
        yield 120
        yield from select("actionPick", 7)
        assert session.profile["buttons"]["D5"]["type"] == "macro"
        click("addStep")
        yield 120
        assert len(session.profile["buttons"]["D5"]["macro"]) == 3
        print("Steering mode, live test and calibration", flush=True)
        click("page2")
        yield 200
        click("offsetUp")
        yield 180
        assert session.profile["steering"]["offset"] == 250
        from studio.config import MODES

        for i, mode in enumerate(MODES):
            yield from select("steeringMode", i)
            assert session.profile["steering"]["mode"] == mode
        yield from select("steeringMode", 2)
        assert session.profile["steering"]["mode"] == "keys_hold"
        click("turnTest", 0.87)
        yield 200
        assert "d" in bridge.latest["down"], bridge.latest["down"]
        click("calibrateSteering")
        yield 200
        for x in (0.02, 0.98, 0.5):
            click("wizardSlider", x)
            yield 180
            click("record")
            yield 170
        assert session.profile["steering"]["counts_per_turn"] > 100, session.profile["steering"]
        click("steerTab1")
        yield 130
        click("curvePreset1")
        yield 155
        assert session.profile["steering"]["curve"] == 1.55
        yield from select("shape", 2)
        assert session.profile["steering"]["shape"] == "custom"
        click("steerTab0")
        yield 150
        yield from select("steeringSource", 4)
        assert session.profile["steering"]["source"] == "A3"
        click("calibrateSteering")
        yield 200
        for x in (0.08, 0.92, 0.5):
            click("wizardSlider", x)
            yield 150
            click("record")
            yield 170
        assert 20 < session.profile["steering"]["pot_min"] < 150
        yield from select("steeringSource", 0)
        print("Pedal assignment and calibration", flush=True)
        click("page3")
        yield 160
        click("pedal1")
        yield 120
        click("pedalPreset1")
        yield 150
        assert session.profile["pedals"][0]["key"] == "w"
        assert session.profile["pedals"][0]["mode"] == "hold"
        for i, mode in enumerate(("off", "click", "hold", "analog", "pwm", "pad", "combined")):
            yield from select("leverMode", i)
            assert session.profile["pedals"][0]["mode"] == mode
        yield from select("leverMode", 2)
        assert session.profile["pedals"][0]["mode"] == "hold"
        click("calibratePedal")
        yield 170
        for x in (0.1, 0.9):
            click("wizardSlider", x)
            yield 180
            click("record")
            yield 160
        assert session.profile["pedals"][0]["minimum"] > 0
        print("Profile duplicate, persistence and restore", flush=True)
        click("page4")
        yield 200
        click("cloneName")
        QTest.keyClick(win, Qt.Key_G)
        QTest.keyClick(win, Qt.Key_T)
        click("duplicate")
        yield 200
        assert session.profile["profile"] == "gt", session.profile["profile"]
        click("save")
        yield 200
        assert not session.dirty and session.path.exists()
        yield from select("profileSelect", 0)
        assert session.profile["profile"] == "Road"
        click("newPreset")
        yield 200
        assert session.profile["profile"] == "GT sprint"
        assert session.profile["steering"]["counts_per_turn"] > 100
        assert session.profile["pedals"][0]["minimum"] > 0
        click("undo")
        yield 180
        assert session.profile["profile"] == "Road"
        click("redo")
        yield 180
        assert session.profile["profile"] == "GT sprint"
        assert session.profile["steering"]["counts_per_turn"] > 100
        assert session.profile["pedals"][0]["minimum"] > 0
        click("undo")
        yield 180
        print("Recording and replay", flush=True)
        click("page0")
        yield 290
        click("captureRun")
        yield 120
        click("demo")
        yield 580
        assert bridge.latest["recording"] and bridge.latest["frames"] > 5
        click("captureRun")
        yield 160
        click("demo")
        yield 150
        click("page6")
        yield 290
        click("playRun")
        yield 350
        assert bridge.latest["replay"] and abs(bridge.latest["angle"]) > 1
        yield 900
        assert not bridge.latest["replay"] and not bridge.latest["down"]
        print("Appearance, simulated dropout and settings", flush=True)
        click("page5")
        yield 150
        from studio.config import THEMES

        for i, theme in enumerate(THEMES):
            click("theme" + str(i))
            yield 215
            assert session.profile["theme"]["preset"] == theme
        click("theme0")
        yield 205
        yield from select("wallpaper", 2)
        assert session.profile["theme"]["background"] == "particles"
        yield from select("wallpaper", 1)
        assert session.profile["theme"]["background"] == "gradient"
        yield from select("wallpaper", 0)
        assert session.profile["theme"]["background"] == "solid"
        click("page6")
        yield 180
        click("drop")
        yield 1250
        assert not bridge.latest["online"]
        click("drop")
        yield 350
        assert bridge.latest["online"]
        click("page7")
        yield 130
        click("tab1")
        yield 160
        click("run_pause")
        yield 150
        assert bridge.latest["paused"]
        click("run_pause")
        yield 150
        assert not bridge.latest["paused"]
        click("tab2")
        yield 100
        click("page8")
        yield 200
        for i in range(4):
            click("guideNext")
            yield 160
            assert win.property("guideStep") == i + 1
        assert not bridge.latest["live"]
        print("All GUI checks passed", flush=True)

    gen = steps()

    def advance():
        try:
            QTimer.singleShot(next(gen), advance)
        except StopIteration:
            app.exit(0)
        except Exception:
            traceback.print_exc()
            if os.getenv("WHEEL_TEST_SHOT"):
                win.grabWindow().save(os.environ["WHEEL_TEST_SHOT"])
            app.exit(1)

    QTimer.singleShot(20, advance)
    QTimer.singleShot(65000, lambda: app.exit(9))


if __name__ == "__main__":
    import multiprocessing

    multiprocessing.freeze_support()
    sys.exit(main(suite))
