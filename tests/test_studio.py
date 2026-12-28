import csv
import ctypes
import tempfile
import unittest
from pathlib import Path
from unittest.mock import patch

from studio.checks import needs_pad, warnings
from studio.config import ANGLES, MODES, THEMES, binding, default, normalize
from studio.controller import State, decode
from studio.engine import Engine, response
from studio.presets import PRESETS, create
from studio.recording import Recording
from studio.runtime import neutral
from studio.session import Session
from studio.transport import Simulator


class Tuning(unittest.TestCase):
    def setUp(self):
        self.p = default()
        self.s = self.p["steering"]
        self.e = Engine(self.p)
        self.e.tick(0, ["Position: 0", "Btn: 0"])

    def test_presets(self):
        for name in PRESETS:
            p = create(name, [])
            self.assertEqual(p, normalize(p))
            self.assertFalse(warnings(p))
            self.assertEqual(needs_pad(p), name not in ("Keyboard", "Mouse", "Gamepad"))
            self.assertEqual(create(name, [p])["profile"], name + " 2")
            e = Engine(p)
            sim = Simulator()
            sim.values = neutral(p)
            e.tick(0.1, sim.lines(0.1))
            self.assertEqual(e.angle, 0)

    def test_wheel_defaults_and_themes(self):
        with tempfile.TemporaryDirectory() as root:
            session = Session(Path(root) / "library.json")
            self.assertEqual(session.profile["backend"], "vjoy")
            self.assertEqual(session.profile["steering"]["offset"], 0)
            for theme in THEMES:
                session.update("theme.preset", theme)
                session.save()
                self.assertEqual(Session(session.path).profile["theme"]["preset"], theme)
        self.assertEqual(normalize({"schema": 2})["backend"], "xbox")
        self.assertEqual(normalize({"schema": 2})["steering"]["offset"], 8000)

    def test_legacy_theme_upgrade_only_for_unchanged_default(self):
        from studio.config import save

        with tempfile.TemporaryDirectory() as root:
            path = Path(root) / "profiles.json"
            self.p["theme"]["accent"] = "#ff703d"
            other = create("Mouse", [])
            other["theme"].update(accent="#ff703d", reduced=True)
            save(path, dict(profiles=[self.p, other], active=0))
            raw = path.read_bytes()
            session = Session(path)
            self.assertEqual(session.profile["theme"]["accent"], "#54E9CF")
            self.assertTrue(session.items[1]["theme"]["reduced"])
            self.assertEqual(session.items[1]["theme"]["accent"], "#ff703d")
            self.assertEqual(path.read_bytes(), raw)
            session.update("theme.accent", "#ff703d")
            session.save()
            self.assertEqual(Session(path).profile["theme"]["accent"], "#ff703d")

    def test_switch_to_wheel_and_undo(self):
        with tempfile.TemporaryDirectory() as root:
            session = Session(Path(root) / "library.json")
            self.s.update(mode="mouse", counts_per_turn=223.25, invert=True)
            session.replace(self.p)
            session.wheel_axis()
            self.assertEqual(session.profile["backend"], "vjoy")
            self.assertEqual(session.profile["steering"]["mode"], "stick")
            self.assertEqual(session.profile["steering"]["offset"], 0)
            self.assertEqual(session.profile["steering"]["counts_per_turn"], 223.25)
            self.assertTrue(session.profile["steering"]["invert"])
            session.history(False)
            self.assertEqual(session.profile, normalize(self.p))

    def test_reuse_calibration(self):
        self.s.update(counts_per_turn=220, invert=True)
        self.p["pedals"][0].update(minimum=44, maximum=882, invert=True)
        p = create("GT sprint", [self.p], self.p)
        self.assertEqual(p["steering"]["angle"], 540)
        self.assertEqual(p["steering"]["full_lock_counts"], 165)
        self.assertTrue(p["steering"]["invert"])
        self.assertEqual(p["pedals"][0]["minimum"], 44)
        self.assertEqual(p["pedals"][0]["mode"], "analog")
        self.assertFalse(create("Classic", [], self.p)["steering"]["invert"])
        self.assertFalse(create("Gamepad", [], self.p)["pedals"][0]["invert"])
        self.assertFalse(create("Rally", [])["steering"]["invert"])
        self.assertEqual(self.s["angle"], 900)

    def test_legacy_and_limits(self):
        p = normalize({"name": "Old", "steering": {"angle": 540}, "theme": "dark"})
        self.assertEqual(p["steering"]["source"], "encoder")
        for angle in ANGLES:
            self.assertEqual(
                normalize({"steering": {"angle": angle}})["steering"]["full_lock_counts"],
                angle * 96 / 720,
            )
        for invalid in (
            {"points": [0.5, 0.4, 0.9]},
            {"left_pin": "D6"},
            {"pot_mid": 0},
            {"axis": "RT"},
            {"shape": "bad"},
        ):
            with self.assertRaises(ValueError):
                normalize({"steering": invalid})

    def test_curve_shapes(self):
        for shape in ("power", "smoothstep", "custom"):
            self.s.update(shape=shape)
            values = [response(self.s, i / 100) for i in range(101)]
            self.assertEqual(values, sorted(values))
            self.assertEqual((values[0], values[-1]), (0, 1))
        self.assertAlmostEqual(response(self.s, 0.5), 0.4)

    def test_absolute_and_pot(self):
        self.s.update(source="A3", pot_min=100, pot_mid=400, pot_max=900, axis="RX", offset=0)
        for i, (raw, expected) in enumerate(
            ((100, -1), (250, -0.5), (400, 0), (650, 0.5), (1023, 1))
        ):
            self.e.tick(0.01 * i, [f"Analog: 3 {raw}"])
            self.assertAlmostEqual(self.e.out.axes["RX"], expected)
        self.e.tick(0.1, absolute=-0.32)
        self.assertAlmostEqual(self.e.out.axes["RX"], -0.32)
        self.e.gate(True, True)
        self.e.tick(0.2, absolute=0.3)
        self.assertFalse(self.e.out.axes)
        self.e.tick(0.3, absolute=0)
        self.assertEqual(self.e.out.axes["RX"], 0)

    def test_paddles_and_spring(self):
        for mode in ("paddles", "spring"):
            self.s.update(mode=mode, offset=0, rate=2, return_speed=4)
            self.e.configure(self.p)
            t = self.e.now + 0.05
            self.e.tick(t, ["Btn: 2", "Position: 120"])
            self.assertAlmostEqual(self.e.value, 0.1)
            self.e.tick(t + 0.05, ["Btn: 0", "Position: 0"])
            self.assertEqual(self.e.value, 0)

    def test_mode_cycle_skips_axis_conflicts(self):
        self.s.update(mode="cursor", axis="RX")
        self.p["pedals"][0].update(mode="analog", axis="RX")
        self.e.action("next_mode")
        self.assertEqual(self.s["mode"], "split")
        self.e.tick(0.1, ["Position: -60"])
        self.assertEqual(self.e.out.axes, {"LT": 0.5, "RT": 0})
        self.e.action("next_mode")
        self.e.tick(0.2)
        self.assertEqual(self.s["mode"], "monitor")
        self.assertFalse(self.e.out.axes)
        for _ in range(len(MODES)):
            self.e.action("prev_mode")
            normalize(self.p)

    def test_combined_and_conditioning(self):
        a, b, _ = self.p["pedals"]
        a.update(mode="combined", axis="LY", deadzone=10, saturation=90)
        b.update(mode="combined", axis="LY", negative=True)
        normalize(self.p)
        self.e.tick(0.01, ["Analog: 1 10", "Analog: 2 1023"])
        self.assertEqual(self.e.out.axes["LY"], -1)
        self.e.tick(0.02, ["Analog: 1 950"])
        self.assertEqual(self.e.out.axes["LY"], 0)
        a["smoothing_ms"] = 40
        self.e.tick(0.03, ["Analog: 1 0"])
        self.assertTrue(-1 < self.e.out.axes["LY"] < 0)
        b.update(negative=False)
        with self.assertRaises(ValueError):
            normalize(self.p)
        b.update(mode="analog")
        with self.assertRaises(ValueError):
            normalize(self.p)

    def test_digital_pedals(self):
        a, b, _ = self.p["pedals"]
        a.update(mode="pad", pad="B")
        b.update(mode="pwm", key="s", period_ms=100)
        self.e.tick(0.01, ["Analog: 1 0", "Analog: 2 512"])
        self.assertEqual(self.e.out.down, {"s"})
        self.e.tick(0.075, ["Analog: 1 1023"])
        self.assertEqual(self.e.out.down, {"pad:B"})
        self.e.action("panic")
        self.e.tick(0.1)
        self.assertFalse(self.e.out.down)

    def test_switch_actions(self):
        for kind, pressed, released in [
            ("release", set(), {"h"}),
            ("mouse_hold", {"mouse:left"}, set()),
            ("pad_toggle", {"pad:A"}, {"pad:A"}),
            ("alternate", {"h"}, {"h"}),
        ]:
            self.p["buttons"]["D5"] = binding({"type": kind})
            self.e.release()
            t = self.e.now + 0.1
            self.e.tick(t, ["Btn: 1"])
            self.assertEqual(self.e.out.down, pressed)
            self.e.tick(t + 0.01, ["Btn: 0"])
            self.assertEqual(self.e.out.down, released)
        self.e.tick(0.8, ["Btn: 1"])
        self.assertEqual(self.e.out.down, {"j"})

    def test_precision(self):
        self.p["buttons"]["D5"] = binding({"type": "precision"})
        self.e.tick(0.1, ["Btn: 1", "Position: 120"])
        self.assertAlmostEqual(self.e.value, 0.45)
        self.e.tick(0.2, ["Btn: 0"])
        self.assertEqual(self.e.value, 1)

    def test_conflicts(self):
        self.p["system"]["pause"]["pin"] = "D7"
        self.p["buttons"]["D7"] = binding(dict(type="hold", key="f8"))
        self.assertEqual(len(warnings(self.p)), 2)

    def test_stale_partial_stream(self):
        self.e.tick(0.6, ["Btn: 4", "Position: 1"])
        self.e.tick(1.1, ["Position: 3"])
        self.assertEqual(self.e.stale(1.61), ["btn"])
        self.e.disconnect()
        self.assertFalse(self.e.stale(2))
        self.assertFalse(self.e.out.down)

    def test_simulator_large_sweep(self):
        sim = Simulator()
        self.e.tick(0.01, sim.lines(0.01))
        for i, pos in enumerate((300000, -300000, 0)):
            sim.values[0] = pos
            self.e.tick(0.1 + i * 0.1, sim.lines(0.1 + i * 0.1))
            self.assertEqual(self.e.count, pos)
            self.assertEqual(self.e.glitches, 0)

    def test_xinput(self):
        self.assertEqual(ctypes.sizeof(State), 16)
        state = State(buttons=0x1101, rt=255, lt=0, lx=-32768, ry=32767)
        self.assertEqual(decode(state), (-1, [0, 1041, 0, 1023, 0, 1023]))
        self.assertEqual(decode(State(lx=4000, ry=0)), (0, [0] * 6))

    def test_auto_axis_selection(self):
        with tempfile.TemporaryDirectory() as d:
            s = Session(Path(d) / "settings.json")
            s.update("steering.axis", "RY")
            s.map_pedal(0, "analog")
            self.assertNotEqual(s.profile["handbrake"]["axis"], "RY")
            s.map_pedal(1, "combined")
            s.map_pedal(2, "combined")
            gas, brake, _ = s.profile["pedals"]
            self.assertEqual(gas["axis"], brake["axis"])
            self.assertNotEqual(gas["negative"], brake["negative"])
            s.map_pedal(1, "analog")
            self.assertNotEqual(s.profile["pedals"][0]["axis"], brake["axis"])

    def test_profile_history(self):
        with tempfile.TemporaryDirectory() as directory:
            s = Session(Path(directory) / "settings.json")
            s.update("steering.mode", "spring")
            s.add(create("Rally", s.items))
            s.remove()
            s.history(False)
            self.assertEqual(s.profile["profile"], "Rally")
            s.history(False)
            self.assertEqual(s.profile["steering"]["mode"], "spring")
            s.history(True)
            s.save()
            self.assertEqual(Session(s.path).items, s.items)

    @patch("studio.recording.monotonic")
    def test_recorder(self, now):
        r = Recording()
        messages = []

        def send(op, v):
            messages.append((op, v))

        f = dict(online=True, sim=True, angle=0, value=0, mask=0, inputX=0.5, raw={"A1": 33})
        now.return_value = 0
        r.start()
        r.update(f, send)
        now.return_value = 0.04
        r.update(f, send)
        r.stop(send)
        r.play(send, 0.5)
        r.update(f, send)
        self.assertEqual(messages[-1], ("sample", (0.5, [0, 0, 0, 33, 0, 0])))
        now.return_value = 0.2
        r.update(f, send)
        r.update(f, send)
        self.assertEqual(messages[-1], ("replay", False))
        with tempfile.TemporaryDirectory() as d:
            file = Path(d) / "run.csv"
            r.export(file)
            self.assertEqual(len(list(csv.reader(file.read_text().splitlines()))), 3)
        r.start()
        now.return_value = 121
        r.update(f, send)
        self.assertFalse(r.recording)

    def test_replay_blocks_system_commands(self):
        self.p["system"]["pause"]["pin"] = "D7"
        self.e.replaying = True
        self.e.tick(0.1, ["Btn: 4"])
        self.assertFalse(self.e.paused)
