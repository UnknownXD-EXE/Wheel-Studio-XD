"""Windows XInput adapter. Poll only when the user selects a controller."""

import ctypes as c

from .config import PAD

# Ordered by Wheel Studio pin, starting at D5.
BUTTONS = (0x1000, 0x2000, 0x4000, 0x8000, 0x100, 0x200, 0x20, 0x10, 0x40, 0x80, 1, 2, 4, 8)
assert len(BUTTONS) == len(PAD)


class State(c.Structure):
    _fields_ = [
        ("packet", c.c_uint32),
        ("buttons", c.c_uint16),
        ("lt", c.c_uint8),
        ("rt", c.c_uint8),
        ("lx", c.c_int16),
        ("ly", c.c_int16),
        ("rx", c.c_int16),
        ("ry", c.c_int16),
    ]


def stick(value, deadzone=4096):
    span = (32768 if value < 0 else 32767) - deadzone
    return (1 if value >= 0 else -1) * max(0, abs(value) - deadzone) / span


def decode(state):
    mask = sum(1 << i for i, bit in enumerate(BUTTONS) if state.buttons & bit)
    y = stick(state.ry)
    return stick(state.lx), [
        0,
        mask,
        round(max(0, -y) * 1023),
        round(state.rt * 1023 / 255),
        round(state.lt * 1023 / 255),
        round(max(0, y) * 1023),
    ]


class Controller:
    def __init__(self, slot):
        self.slot = slot
        self.read = c.WinDLL("xinput1_4").XInputGetState
        self.read.argtypes = [c.c_uint32, c.POINTER(State)]
        self.read.restype = c.c_uint32
        self.state = State()
        self.next_poll = 0

    def poll(self, now):
        if now < self.next_poll:
            return None
        if self.read(self.slot, c.byref(self.state)):
            self.next_poll = now + 0.35
            raise ConnectionError(f"Waiting for controller {self.slot + 1}")
        self.next_poll = now + 0.004
        return decode(self.state)
