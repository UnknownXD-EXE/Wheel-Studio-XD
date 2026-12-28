"""Interactive monitor only. Never injects OS input."""

import argparse
import queue
import threading
import time

from studio.config import MODES, PINS, SYSTEM, default, normalize, read
from studio.engine import Engine
from studio.transport import Simulator


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--demo", action="store_true")
    ap.add_argument("--profile")
    args = ap.parse_args()
    p = normalize(read(args.profile)) if args.profile else default()
    e = Engine(p)
    sim = Simulator()
    if args.demo:
        for mode in MODES:
            p["steering"]["mode"] = mode
            try:
                e = Engine(normalize(p))
            except ValueError as error:
                print(mode, "skipped:", error)
                continue
            sim = Simulator()
            right = 1 << PINS.index(p["steering"]["right_pin"])
            for i in range(501):
                t = i * 0.001
                sim.values = [
                    min(i // 2, 110),
                    right if mode == "paddles" and i else (4 if 30 < i < 90 else 0),
                    1023 if i > 100 else 0,
                    0,
                    0,
                    0,
                ]
                e.tick(t, sim.lines(t))
            print(mode, round(e.angle, 1), dict(e.out.axes), list(e.out.events)[-5:])
        return
    print("DRY RUN | pos mask A0 A1 A2 A3 (integers), raw <line>, mute, live, quit, or", *SYSTEM)
    q = queue.Queue()

    def reader():
        try:
            while True:
                q.put(input())
        except EOFError:
            q.put("quit")

    threading.Thread(target=reader, daemon=True).start()
    last = None
    while True:
        now = time.perf_counter()
        lines = []
        if not q.empty():
            cmd = q.get()
            if cmd == "quit":
                break
            if cmd in SYSTEM:
                e.action(cmd)
            elif cmd in ("mute", "live"):
                sim.silent = cmd == "mute"
            elif cmd.startswith("raw "):
                lines = [cmd[4:]]
            else:
                try:
                    vals = list(map(int, cmd.split()))
                    if len(vals) != 6:
                        raise ValueError
                    sim.values = vals
                except ValueError:
                    print("Expected six integers")
        e.tick(now, sim.lines(now) + lines)
        state = (
            e.online,
            e.paused,
            e.p["steering"]["mode"],
            round(e.angle, 2),
            sorted(e.out.down),
            e.out.axes.copy(),
            e.net,
        )
        if state != last:
            print(state)
            last = state
        time.sleep(0.001)


if __name__ == "__main__":
    main()
