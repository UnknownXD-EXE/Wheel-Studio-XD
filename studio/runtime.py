"""One engine process, bounded telemetry queue and explicit safety gates."""

import atexit
import multiprocessing as mp
import queue
import signal
import time
import traceback
from collections import deque

from .checks import needs_pad
from .controller import Controller
from .engine import Engine, Monitor
from .transport import Discovery, Simulator, Stream


def neutral(p):
    values = [0] * 6
    s = p["steering"]
    for slot in (p["handbrake"], *p["pedals"]):
        values[2 + int(slot["input"][1])] = round(
            slot["maximum"] if slot["invert"] else slot["minimum"]
        )
    if s["source"] != "encoder":
        values[2 + int(s["source"][1])] = round(s["pot_mid"])
    return values


def matching(profiles, index, exe):
    return next(
        (
            i
            for i, p in enumerate(profiles)
            if exe and p["auto_switch"] and p["match_exe"].casefold() == exe.casefold()
        ),
        index,
    )


def permitted(p, exe):
    return bool(exe and (not p["focus_only"] or exe.casefold() == p["match_exe"].casefold()))


def worker(items, index, commands, frames, stop, flags, testing):
    from .windows import Hotkeys, Native, c, foreground, installed, recover, wheel_issue

    frames.cancel_join_thread()
    parent = mp.parent_process()
    log = deque(maxlen=120)
    samples = deque(maxlen=150)
    sim = Simulator()
    sim.values = neutral(items[index])
    hot = Hotkeys()
    live = False
    simulator = True
    controller = None
    absolute = None
    replay = False
    overlay = False
    requested = "Auto"
    discovery = port = None
    stream = Stream()
    firmware = ""
    status = "Simulator"
    revision = ack = 0
    issue = ""
    exe = ""
    hwnd = None
    last_focus = last_frame = peak = last_time = 0
    auto = True
    capturing = False
    driver = installed()
    wheel_status = "" if testing else wheel_issue()

    def notify(a):
        nonlocal overlay, revision
        if a == "overlay":
            overlay = not overlay
        elif a in ("next_profile", "prev_profile"):
            select((index + (1 if a == "next_profile" else -1)) % len(items))
        elif a.startswith(("dz_", "sens_")) or a.endswith("_mode"):
            if controller and live and a.endswith("_mode"):
                disarm()
            revision += 1

    e = Engine(items[index], notify=notify)

    def register():
        if not testing and not capturing:
            hot.register(e.p["system"])

    def select(i):
        nonlocal index, revision, live
        if live and (controller or (not items[i]["focus_only"] and e.p["focus_only"])):
            disarm()
        index = i
        e.configure(items[i])
        if simulator and not replay:
            sim.values = neutral(e.p)
            sim.prev = None
            e.disconnect("Profile selected")
        if live:
            e.out = Native(flags, e.p["backend"])
            e.gate(permitted(e.p, exe))
        register()
        revision += 1

    def disarm():
        nonlocal live
        live = False
        try:
            e.release()
        finally:
            recover(flags)
            e.out = Monitor()
            e.release()
            e.allowed = True

    def close_port(reason):
        nonlocal port, discovery, stream, firmware, status
        if live:
            disarm()
            issue_text = "Disconnected. Re-arm after reconnecting."
            log.append(issue_text)
        e.disconnect(reason)
        if port:
            try:
                port.close()
            except OSError:
                pass
        if discovery:
            discovery.close()
        port = discovery = None
        stream = Stream()
        firmware = ""
        status = reason

    def cleanup():
        try:
            e.release()
        finally:
            recover(flags)

    atexit.register(cleanup)
    for sig in (signal.SIGINT, signal.SIGTERM, signal.SIGBREAK):
        signal.signal(sig, lambda *_: stop.set())
    timer = c.windll.winmm
    timer.timeBeginPeriod(1)
    register()
    try:
        while not stop.is_set():
            now = time.perf_counter()
            if last_time:
                peak = max(peak, (now - last_time) * 1000)
            last_time = now
            try:
                if now - last_focus >= 0.012:
                    if parent and not parent.is_alive():
                        break
                    last_focus = now
                    window, exe = (None, "") if testing else foreground()
                    if not simulator and auto and window != hwnd and not capturing:
                        i = matching(items, index, exe)
                        if i != index:
                            select(i)
                    if live:
                        e.gate(permitted(e.p, exe), window != hwnd)
                    if any(flags) and not live:
                        recover(flags)
                    hwnd = window
                lines = []
                for a in list(hot.poll()):
                    e.action(a)
                for _ in range(64):
                    try:
                        op, v = commands.get_nowait()
                    except queue.Empty:
                        break
                    if op == "action":
                        if lines:
                            e.tick(now, lines, absolute)
                            lines.clear()
                        e.action(v)
                        if v == "panic" and replay:
                            replay = e.replaying = False
                            absolute = None
                            sim = Simulator()
                            sim.values = neutral(e.p)
                            e.disconnect("Replay stopped")
                    elif op == "calibrate":
                        auto = not v
                    elif op == "capture":
                        capturing = bool(v)
                        if capturing:
                            disarm()
                            hot.close()
                        else:
                            register()
                    elif op == "profiles":
                        items, i, ack = v
                        new = items[i]
                        if live and any(
                            e.p[k] != new[k]
                            for k in (
                                "steering",
                                "buttons",
                                "alternate",
                                "system",
                                "handbrake",
                                "pedals",
                                "backend",
                            )
                        ):
                            disarm()
                            issue = "Control mapping changed. Review and re-arm."
                        if (
                            i != index
                            or e.p["profile"] != new["profile"]
                            or e.p["backend"] != new["backend"]
                        ):
                            select(i)
                        else:
                            if (
                                any(
                                    e.p[k] != new[k]
                                    for k in (
                                        "buttons",
                                        "alternate",
                                        "system",
                                        "handbrake",
                                        "pedals",
                                    )
                                )
                                or e.p["steering"] != new["steering"]
                            ):
                                e.release()
                            if live and (
                                e.p["focus_only"] != new["focus_only"]
                                or e.p["match_exe"] != new["match_exe"]
                            ):
                                disarm()
                            changed = e.p["system"] != new["system"]
                            previous = e.p
                            e.p = new
                            if (
                                simulator
                                and not replay
                                and previous["steering"]["source"] != new["steering"]["source"]
                            ):
                                sim.values = neutral(e.p)
                                sim.prev = None
                            if live:
                                e.gate(permitted(e.p, exe))
                            if changed:
                                register()
                            revision += 1
                    elif op == "select":
                        select(v)
                    elif op == "checkDriver" and not testing and not live:
                        driver = installed()
                        wheel_status = wheel_issue()
                    elif op == "source":
                        disarm()
                        close_port("Switching source")
                        simulator, requested = v
                        lines.clear()
                        absolute = None
                        replay = False
                        e.replaying = False
                        controller = (
                            Controller(int(requested[-1]) - 1)
                            if not simulator and requested.startswith("XINPUT")
                            else None
                        )
                        sim = Simulator()
                        if simulator:
                            sim.values = neutral(e.p)
                        issue = ""
                    elif op == "arm":
                        disarm()
                        issue = ""
                        if v and not simulator and not testing and not capturing and auto:
                            if e.p["backend"] == "vjoy" and needs_pad(e.p):
                                wheel_status = wheel_issue()
                            if e.p["backend"] == "vjoy" and needs_pad(e.p) and wheel_status:
                                issue = wheel_status
                            elif e.p["focus_only"] and not e.p["match_exe"]:
                                issue = "Set a game .exe under Profiles before arming."
                            elif not e.online:
                                issue = "Connect an input device first."
                            elif controller and e.p["backend"] == "xbox" and needs_pad(e.p):
                                issue = "Use the Gamepad preset or vJoy to avoid an XInput feedback loop."
                            else:
                                live = True
                                e.require_center = True
                                e.out = Native(flags, e.p["backend"])
                                e.gate(permitted(e.p, exe))
                    elif op == "replay" and simulator:
                        lines.clear()
                        e.disconnect("Replay")
                        replay = e.replaying = v
                        sim = Simulator()
                        sim.values = neutral(e.p)
                        absolute = 0 if v else None
                    elif op == "sample" and simulator and replay:
                        absolute, sim.values = v
                        lines.extend(sim.lines(now))
                    elif op == "resetSim" and simulator and not replay:
                        lines.clear()
                        e.disconnect("Reset")
                        sim = Simulator()
                        sim.values = neutral(e.p)
                    elif op == "sim" and simulator and not replay:
                        sim.values = v
                        lines.extend(sim.lines(now))
                    elif op == "knob" and simulator:
                        lines.append("Press")
                    elif op == "silent" and simulator:
                        sim.silent = v
                    elif op == "led" and port:
                        port.write(f"LED 13 {int(v)}\n".encode())
                if simulator:
                    status = "Simulator" if not sim.silent else "Simulated dropout"
                    lines.extend(sim.lines(now))
                elif controller:
                    try:
                        reading = controller.poll(now)
                        if reading:
                            absolute, sim.values = reading
                            status = f"Controller {controller.slot + 1}"
                            lines.extend(sim.lines(now))
                    except ConnectionError as ex:
                        if live:
                            disarm()
                        if e.online:
                            e.disconnect(str(ex))
                        absolute = None
                        sim.prev = None
                        status = str(ex)
                elif port is None:
                    if not discovery:
                        discovery = Discovery(requested)
                    status = discovery.message
                    try:
                        port, firmware = discovery.found.get_nowait()
                        discovery = None
                        log.append(firmware)
                        opened = now
                        status = port.port
                    except queue.Empty:
                        pass
                else:
                    try:
                        if port.in_waiting > 8192:
                            raise OSError("Serial backlog")
                        lines.extend(stream.feed(port.read(min(8192, port.in_waiting))))
                        if now - max(opened, e.last) >= 1 or e.stale(now):
                            lines = []
                            close_port("Serial timeout")
                    except OSError as ex:
                        close_port(str(ex))
                if lines:
                    log.extend(lines)
                if "FAULT expander" in lines and port:
                    issue = "Switch expander disconnected. Check A4/A5 and reconnect."
                    close_port("Expander fault")
                    lines = []
                start = time.perf_counter()
                if live and any(line.startswith("HELLO wheelstudio ") for line in lines):
                    disarm()
                    issue = "Board restarted. Re-arm when ready."
                e.tick(now, lines, absolute)
                cost = (time.perf_counter() - start) * 1000
                if now - last_frame >= 0.016:
                    samples.append(round(peak, 3))
                    frame = dict(
                        ack=ack,
                        index=index,
                        revision=revision,
                        profile=e.p,
                        online=e.online,
                        paused=e.paused,
                        status=status,
                        firmware=firmware,
                        controller=controller is not None,
                        requested=requested,
                        sim=simulator,
                        precision=e.precision,
                        inputX=e.position
                        / e.p["steering"]["full_lock_counts"]
                        * (-1 if e.p["steering"]["invert"] else 1),
                        live=live,
                        gate=e.allowed,
                        overlay=overlay,
                        issue=issue
                        or (
                            "Return wheel to center or recenter"
                            if e.require_center and e.allowed
                            else ""
                        ),
                        hot=", ".join(hot.errors),
                        driver=driver,
                        wheelIssue=wheel_status,
                        exe=exe,
                        angle=e.angle,
                        count=e.count,
                        raw=e.raw.copy(),
                        levels=e.levels.copy(),
                        mask=e.mask,
                        word=e.word if e.word != None else -1,
                        glitches=e.glitches,
                        jitter=e.jitter,
                        lost=e.lost,
                        bad=e.bad,
                        net=e.net,
                        value=e.value,
                        down=sorted(e.out.down),
                        axes=e.out.axes.copy(),
                        events=list(e.out.events)[-10:],
                        cost=round(cost, 3),
                        gap=round(peak, 2),
                        age=round((now - e.last) * 1000) if e.online else -1,
                        samples=list(samples),
                        log="\n".join(log),
                        reason=e.reason,
                    )
                    try:
                        frames.put_nowait(frame)
                    except queue.Full:
                        pass
                    peak = 0
                    last_frame = now
            except (Exception, SystemExit) as ex:
                issue = f"Disarmed: {type(ex).__name__} {ex}"
                log.append(traceback.format_exc()[-600:])
                try:
                    disarm()
                except (Exception, SystemExit):
                    recover(flags)
                e.paused = True
                close_port("Recovering")
                time.sleep(0.05)
            time.sleep(max(0.0001, 0.001 - (time.perf_counter() - now)))
    finally:
        hot.close()
        cleanup()
        close_port("Exit")
        timer.timeEndPeriod(1)
        atexit.unregister(cleanup)


class Service:
    def __init__(self, items, index, testing=False):
        self.commands = mp.Queue()
        self.frames = mp.Queue(2)
        self.stop = mp.Event()
        self.flags = mp.RawArray("B", 256)
        self.process = mp.Process(
            target=worker,
            args=(items, index, self.commands, self.frames, self.stop, self.flags, testing),
            daemon=True,
        )
        self.process.start()
        self.closed = False
        atexit.register(self.close)

    def send(self, op, v=None):
        if not self.closed:
            self.commands.put((op, v))

    def latest(self):
        if not self.process.is_alive():
            from .windows import recover

            recover(self.flags)
            raise RuntimeError("Engine stopped. Outputs released. Restart Wheel Studio.")
        f = None
        for _ in range(3):
            try:
                f = self.frames.get_nowait()
            except queue.Empty:
                break
        return f

    def close(self):
        if self.closed:
            return
        self.closed = True
        self.stop.set()
        self.process.join(2)
        if self.process.is_alive():
            self.process.terminate()
            self.process.join(1)
        from .windows import recover

        recover(self.flags)
        self.commands.cancel_join_thread()
        atexit.unregister(self.close)
