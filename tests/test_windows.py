import sys
import unittest
from pathlib import Path
from unittest.mock import patch

from studio.config import normalize, read
from studio.transport import Discovery


class Examples(unittest.TestCase):
    def test_examples(self):
        files = list((Path(__file__).resolve().parents[1] / "examples").glob("*.json"))
        self.assertGreaterEqual(len(files), 2)
        for f in files:
            p = normalize(read(f))
            self.assertEqual(p, normalize(p))

    def test_handshake(self):
        class Port:
            def __init__(self, *args, **kwargs):
                self.replies = iter(
                    [b"Press\n", b"HELLO other 1.0\n", b"HELLO wheelstudio 1.1\r\n"]
                )

            def write(self, data):
                self.tx = data

            def readline(self, n):
                return next(self.replies)

            def close(self):
                self.closed = True

        with patch("serial.Serial", Port):
            d = Discovery("COM3")
            port, banner = d.found.get(timeout=2)
            self.assertEqual(banner, "HELLO wheelstudio 1.1")
            self.assertEqual(port.tx, b"PING\n")
            d.close()
            port.close()


@unittest.skipUnless(sys.platform == "win32", "Win32 only")
class Win32(unittest.TestCase):
    def test_scancodes_and_mouse(self):
        from studio import windows as w

        packets = []

        def record(count, ptr, size):
            msg = ptr._obj
            self.assertEqual(size, 40 if sys.maxsize > 2**32 else 28)
            packets.append(
                (msg.u.kb.scan, msg.u.kb.flags) if msg.type else (msg.u.mouse.dx, msg.u.mouse.flags)
            )
            return 1

        flags = bytearray(256)
        with patch.object(w.user, "SendInput", record):
            out = w.Native(flags, "xbox")
            out.key("shiftleft", True)
            out.key("right", True)
            out.move(-15)
            out.move(0, True)
            out.reset()
        self.assertEqual(packets, [(42, 8), (77, 9), (-15, 1), (32768, 32769), (42, 10), (77, 11)])
        self.assertFalse(any(flags))

    def test_native_pad(self):
        from unittest.mock import MagicMock

        from studio import windows as w

        vg = MagicMock()
        out = w.Native(bytearray(256), "xbox")
        with patch.dict(sys.modules, {"vgamepad": vg}):
            out.key("pad:A", True)
            out.pad({"LX": -1, "RT": 1})
            pad = vg.VX360Gamepad.return_value
            pad.left_joystick.assert_called_with(-32767, 0)
            pad.right_trigger.assert_called_with(255)
            pad.press_button.assert_called_with(vg.XUSB_BUTTON.XUSB_GAMEPAD_A)
            out.reset()
            pad.left_joystick.assert_called_with(0, 0)
            pad.right_trigger.assert_called_with(0)

    def test_hotkeys(self):
        from studio import windows as w

        hk = w.Hotkeys()
        with (
            patch.object(w.user, "RegisterHotKey", return_value=1) as reg,
            patch.object(w.user, "UnregisterHotKey"),
        ):
            hk.register({"recenter": {"hotkey": "f9"}})
            self.assertEqual(
                {args.args[2] for args in reg.call_args_list}, {0x4000, 0x4001, 0x4004, 0x4005}
            )
            hk.close()
