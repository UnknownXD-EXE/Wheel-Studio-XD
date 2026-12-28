import sys
import tempfile
import time
import unittest
from pathlib import Path

from studio.config import binding, default, load, normalize, save
from studio.engine import Engine, parse
from studio.runtime import Service, matching, permitted
from studio.transport import Stream


class Logic(unittest.TestCase):
    def setUp(self):
        self.p = default()
        self.s = self.p["steering"]
        self.h = self.p["handbrake"]
        self.e = Engine(self.p)
        self.keys = self.e.out.down
        self.tick(0, "Position: 0", "Btn: 0")

    def tick(self, t, *lines):
        self.e.tick(t, lines)

    def pos(self, x, t=0.01):
        self.tick(t, f"Position: {x}")

    def test_wrap_glitch(self):
        self.e.disconnect()
        for i, x in enumerate([32767, -32768, -32767, 1234, -32768]):
            self.pos(x, 0.01 * i)
        self.assertEqual((self.e.count, self.e.glitches), (1, 1))

    def test_hold(self):
        self.s.update(mode="keys_hold", press=5, release=2)
        for i, (x, k) in enumerate([(4, ""), (5, "d"), (3, "d"), (2, ""), (-10, "a"), (8, "d")]):
            self.pos(x, i * 0.01)
            self.assertEqual(self.keys, set(k))

    def test_pwm(self):
        self.s.update(mode="keys_pwm")
        self.pos(30, 0)
        n = 0
        for i in range(600):
            self.tick(0.001 * i)
            n += int("d" in self.keys)
        self.assertAlmostEqual(n, 150, delta=6)
        self.pos(120, 0.61)
        self.tick(0.659)
        self.assertIn("d", self.keys)

    def test_variable_rate_taps(self):
        self.s.update(mode="keys_repeat", max_taps_hz=18, tap_ms=25, press=4)
        self.pos(2, 0)
        self.assertFalse(self.keys)
        self.pos(60, 0.001)
        for ms in range(2, 495):
            self.tick(ms / 1000)
        self.assertEqual(self.e.out.events.count("+d"), 5)
        self.pos(-30, 0.50)
        self.assertEqual(self.keys, {"a"})
        self.pos(30, 0.51)
        self.assertEqual(self.keys, {"d"})
        self.pos(0, 0.512)
        self.assertFalse(self.keys)
        self.pos(-120, 0.55)
        self.tick(0.84)
        self.assertEqual(self.keys, {"a"})
        self.pos(-40, 0.85)
        self.tick(0.88)
        self.assertFalse(self.keys)
        self.e.disconnect()
        self.assertFalse(self.keys)

    def test_taps(self):
        self.s.update(mode="keys_tap", press=3, every=2)
        self.pos(9)
        for i in range(11, 150):
            self.tick(i / 1000)
        self.assertEqual(self.e.out.events.count("+d"), 3)
        self.pos(5, 0.16)
        self.assertIn("a", self.keys)

    def test_click(self):
        self.tick(0.1, "Hand: 1023")
        self.assertFalse(self.keys)
        self.tick(0.2, "Analog: 0 0")
        self.tick(0.3, "Analog: 0 950", "Hand: 980")
        self.assertIn("space", self.keys)
        self.tick(0.34, "Hand: 1023")
        self.assertFalse(self.keys)
        self.assertEqual(self.e.out.events.count("+space"), 1)

    def test_hold_lever(self):
        self.h["mode"] = "hold"
        for i, (v, on) in enumerate(
            [(1023, False), (950, False), (0, False), (980, True), (870, True), (800, False)]
        ):
            self.tick(i * 0.1, f"Hand: {v}")
            self.assertEqual("space" in self.keys, on)

    def test_legacy_bottom(self):
        self.h["both_ends"] = True
        self.tick(0.01, "Hand: 1023")
        self.tick(0.1, "Hand: 425")
        self.assertFalse(self.keys)
        self.tick(0.2, "Hand: 85")
        self.assertEqual(self.keys, {"space"})

    def test_both(self):
        self.h["both_ends"] = True
        for i, v in enumerate([0, 950, 1010, 500, 0, 0]):
            self.tick(i * 0.1, f"Hand: {v}")
        self.assertEqual(self.e.out.events.count("+space"), 2)

    def test_stick(self):
        self.pos(1)
        self.assertGreater(self.e.out.axes["LX"] * 32767, 8000)
        self.e.action("recenter")
        self.tick(0.02)
        self.assertEqual(self.e.out.axes["LX"], 0)

    def test_unwind(self):
        self.s.update(mode="mouse", game_full_lock_px=150)
        self.pos(12)
        for i in range(11, 400):
            self.tick(i / 1000)
        self.assertEqual(self.e.net, 150)
        self.e.action("recenter")
        self.assertEqual(self.e.out.events[-1], "move -150")

    def test_rate_cursor_zones(self):
        for m in ("rate", "cursor", "zones"):
            self.s["mode"] = m
            self.e.configure(self.p)
            self.pos(self.e.count + 100, self.e.now + 0.04)
            self.assertGreater(self.e.value, 0)
            self.e.action("recenter")
            self.assertFalse(self.keys)
            self.assertEqual(self.e.value, 0)

    def test_safety(self):
        for kind in ("pause", "panic", "disconnect", "timeout", "focus"):
            self.setUp()
            self.tick(0.01, "Btn: 132")
            self.assertEqual(self.keys, {"h", "shiftleft"})
            if kind == "disconnect":
                self.e.disconnect()
            elif kind == "timeout":
                self.tick(1.02, "garbage")
            elif kind == "focus":
                self.e.gate(False)
            else:
                self.e.action(kind)
            self.assertFalse(self.keys)
            self.assertFalse(self.e.out.axes)

    def test_simultaneous_edges(self):
        self.p["system"]["recenter"]["pin"] = "D5"
        self.tick(0.1, "Btn: 4")
        self.tick(0.2, "Btn: 1")
        self.assertFalse(self.keys)

    def test_focus_interlock(self):
        self.s["mode"] = "keys_hold"
        self.pos(20)
        self.e.gate(True, True)
        self.tick(0.1, "Position: 19")
        self.assertFalse(self.keys)
        self.pos(0, 0.12)
        self.pos(-20, 0.13)
        self.assertEqual(self.keys, {"a"})

    def test_burst(self):
        self.s.update(mode="keys_tap", press=3, every=2)
        self.tick(0.1, "Position: 5", "Position: 3")
        self.tick(0.14)
        self.assertEqual(list(self.e.out.events), ["+d", "-d", "+a"])

    def test_shared(self):
        self.p["buttons"]["D5"] = binding(dict(type="hold", key="h"))
        self.tick(0.1, "Btn: 5", "Btn: 1")
        self.assertEqual(self.keys, {"h"})
        self.tick(0.2, "Btn: 0")
        self.assertFalse(self.keys)

    def test_layer_combo_macro(self):
        self.p["buttons"]["D5"] = binding(dict(type="layer"))
        self.p["alternate"]["D7"] = binding(dict(type="combo"))
        self.tick(0.1, "Btn: 5", "Btn: 4")
        self.assertEqual(self.keys, {"ctrlleft", "shiftleft", "x"})
        self.tick(0.2, "Btn: 0")
        self.assertFalse(self.keys)
        self.p["buttons"]["D5"] = binding(dict(type="macro"))
        self.tick(0.3, "Btn: 1")
        self.assertIn("a", self.keys)
        self.e.action("panic")
        self.tick(0.6)
        self.assertFalse(self.keys)

    def test_button_types(self):
        for typ in ("long", "double", "turbo", "toggle", "pad", "scroll", "mouse", "tap", "system"):
            self.setUp()
            self.p["buttons"]["D5"] = binding(dict(type=typ, action="pause"))
            self.tick(0.01, "Btn: 1")
            self.tick(0.55, "Btn: 0")
            if typ == "long":
                self.assertIn("j", self.keys)
            elif typ == "system":
                self.assertTrue(self.e.paused)
            else:
                self.assertTrue(self.e.out.events)

    def test_raw(self):
        s = Stream()
        self.assertEqual(list(s.feed(b"Btn: 65")), [])
        self.assertEqual(list(s.feed(b"535\r\nPress\n")), ["Btn: 65535", "Press"])
        self.assertIsNone(parse("Btn: 65536"))
        self.assertIsNone(parse("Analog: 4 0"))

    def test_config(self):
        p = normalize(
            {
                "name": "Test",
                "steering": {"full_lock_counts": 90},
                "buttons": {"D7": {"type": "tap"}},
            }
        )
        self.assertEqual(p["steering"]["counts_per_turn"], 72)
        with self.assertRaises(ValueError):
            normalize(dict(handbrake=dict(minimum=600, maximum=200)))
        with tempfile.TemporaryDirectory() as d:
            path = Path(d) / "db.json"
            for _ in range(2):
                save(path, dict(active=0, profiles=[p]))
            path.write_text("{")
            self.assertEqual(load(path)[0], [p])

    def test_theme(self):
        p = default()
        p["theme"].update(preset="glass", background="particles", skins={"D7": {"label": "Horn"}})
        p["theme"]["layout"].reverse()
        self.assertEqual(normalize(p)["theme"]["skins"]["D7"]["shape"], "rounded")
        p["theme"]["media"] = "https://example.invalid/movie.mp4"
        with self.assertRaises(ValueError):
            normalize(p)

    def test_editor(self):
        from studio.session import Session

        with tempfile.TemporaryDirectory() as d:
            session = Session(Path(d) / "profiles.json")
            session.update("steering.offset", 9500)
            session.update("pedals.1.mode", "analog")
            session.update("buttons.D6", dict(type="long", key="shiftleft"))
            session.add(dict(profile="Other"))
            session.save()
            self.assertEqual(Session(session.path).items, session.items)
            with self.assertRaises(ValueError):
                session.update("handbrake.release_pct", 100)

    def test_match(self):
        p = default()
        p["match_exe"] = "BusSimulator.exe"
        self.assertEqual(matching([self.p, p], 0, "bussimulator.exe"), 1)
        self.assertFalse(permitted(p, "other.exe"))
        self.assertTrue(permitted(p, "BUSSIMULATOR.EXE"))

    @unittest.skipUnless(sys.platform == "win32", "Windows process")
    def test_worker(self):
        svc = Service([default()], 0, True)
        try:

            def wait(fn):
                end = time.monotonic() + 5
                while time.monotonic() < end:
                    f = svc.latest()
                    if f and fn(f):
                        return f
                    time.sleep(0.01)
                self.fail("worker timed out")

            wait(lambda f: f["online"])
            svc.send("sim", [24, 4, 1000, 1, 2, 3])
            f = wait(lambda f: "h" in f["down"])
            self.assertEqual(f["angle"], 90)
            p = default()
            p["steering"]["offset"] = 9000
            svc.send("profiles", ([p], 0, 1))
            f = wait(lambda f: f["ack"] == 1)
            self.assertEqual(f["angle"], 90)
            self.assertGreater(f["axes"]["LX"], 0.4)
            svc.send("silent", True)
            f = wait(lambda f: not f["online"])
            self.assertFalse(f["down"])
        finally:
            svc.close()
