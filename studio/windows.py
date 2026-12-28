"""Windows-specific output and process monitoring. No device is opened at import."""

import ctypes as c
from ctypes import wintypes as w
from pathlib import Path

from .config import KEYS, PAD
from .engine import Monitor

user = c.WinDLL("user32", use_last_error=True)
kernel = c.WinDLL("kernel32", use_last_error=True)
user.GetForegroundWindow.restype = w.HWND
user.GetWindowThreadProcessId.argtypes = [w.HWND, c.POINTER(w.DWORD)]
kernel.OpenProcess.argtypes = [w.DWORD, w.BOOL, w.DWORD]
kernel.OpenProcess.restype = w.HANDLE
kernel.CloseHandle.argtypes = [w.HANDLE]
kernel.QueryFullProcessImageNameW.argtypes = [w.HANDLE, w.DWORD, w.LPWSTR, c.POINTER(w.DWORD)]


def foreground():
    return window_process(user.GetForegroundWindow())


def window_process(hwnd):
    pid = w.DWORD()
    user.GetWindowThreadProcessId(hwnd, c.byref(pid))
    h = kernel.OpenProcess(0x1000, False, pid.value)
    if not h:
        return hwnd, ""
    try:
        buf = c.create_unicode_buffer(32768)
        length = w.DWORD(len(buf))
        if kernel.QueryFullProcessImageNameW(h, 0, buf, c.byref(length)):
            return hwnd, Path(buf.value).name
        return hwnd, ""
    finally:
        kernel.CloseHandle(h)


def running_targets():
    """Only enumerate titled user windows when the game picker is opened."""
    found = set()
    user.IsWindowVisible.argtypes = [w.HWND]
    user.GetWindowTextLengthW.argtypes = [w.HWND]

    @c.WINFUNCTYPE(w.BOOL, w.HWND, w.LPARAM)
    def visit(hwnd, param):
        if user.IsWindowVisible(hwnd) and user.GetWindowTextLengthW(hwnd):
            name = window_process(hwnd)[1]
            if name.lower().endswith(".exe") and name.lower() not in {
                "wheelstudio.exe",
                "python.exe",
                "pythonw.exe",
                "explorer.exe",
                "shellexperiencehost.exe",
                "textinputhost.exe",
            }:
                found.add(name)
        return True

    user.EnumWindows(visit, 0)
    return sorted(found, key=str.casefold)


def wheel_issue():
    """Inspect vJoy device 1 without acquiring it or sending any game input."""
    try:
        import pyvjoy as vj

        vj._sdk.vJoyEnabled()
        status = vj._sdk.GetVJDStatus(1)
        if status in (vj.VJD_STAT_OWN, vj.VJD_STAT_FREE):
            return ""
        if status == vj.VJD_STAT_BUSY:
            return "vJoy device 1 is in use. Close the other mapper and check again."
    except (Exception, SystemExit):
        # pyvjoy can raise SystemExit when its optional library is unavailable.
        pass
    return "vJoy device 1 is unavailable. Enable it or use mouse or keyboard steering."


def installed():
    import winreg

    try:
        with winreg.OpenKey(
            winreg.HKEY_LOCAL_MACHINE, r"SYSTEM\CurrentControlSet\Services\ViGEmBus"
        ):
            return True
    except OSError:
        return False


class Keyboard(c.Structure):
    _fields_ = [
        ("vk", w.WORD),
        ("scan", w.WORD),
        ("flags", w.DWORD),
        ("time", w.DWORD),
        ("extra", c.c_size_t),
    ]


class Mouse(c.Structure):
    _fields_ = [
        ("dx", w.LONG),
        ("dy", w.LONG),
        ("data", w.DWORD),
        ("flags", w.DWORD),
        ("time", w.DWORD),
        ("extra", c.c_size_t),
    ]


class Payload(c.Union):
    _fields_ = [("kb", Keyboard), ("mouse", Mouse)]


class Input(c.Structure):
    _fields_ = [("type", w.DWORD), ("u", Payload)]


def send(obj):
    if user.SendInput(1, c.byref(obj), c.sizeof(obj)) != 1:
        raise OSError("SendInput refused. Check the game's privilege level.")


MOUSE = {"mouse:left": 2, "mouse:right": 8, "mouse:middle": 32}
NAMES = [*KEYS, *MOUSE]


def inject(name, on):
    if name in MOUSE:
        send(Input(0, Payload(mouse=Mouse(0, 0, 0, MOUSE[name] * (1 if on else 2)))))
    else:
        code = KEYS[name]
        flags = 8 | (1 if code > 255 else 0) | (0 if on else 2)
        send(Input(1, Payload(kb=Keyboard(0, code & 255, flags))))


def recover(flags):
    for i, name in enumerate(NAMES):
        if flags[i]:
            try:
                inject(name, False)
                flags[i] = 0
            except OSError:
                pass


class Native(Monitor):
    def __init__(self, flags, backend):
        super().__init__()
        self.flags = flags
        self.backend = backend
        self.device = None
        self.buttons = set()
        self.dirty = False

    def key(self, k, on):
        if k.startswith("pad:"):
            (self.buttons.add if on else self.buttons.discard)(k[4:])
            self.dirty = True
        else:
            i = NAMES.index(k)
            if on:
                self.flags[i] = 1
            inject(k, on)
            if not on:
                self.flags[i] = 0
        super().key(k, on)

    def move(self, x, absolute=False):
        dx, dy, flags = (round((1 + x) * 32767.5), 32768, 0x8001) if absolute else (int(x), 0, 1)
        send(Input(0, Payload(mouse=Mouse(dx, dy, 0, flags))))
        super().move(x, absolute)

    def scroll(self, n):
        send(Input(0, Payload(mouse=Mouse(0, 0, 120 * n, 0x800))))
        super().scroll(n)

    def pad(self, axes):
        if self.axes == axes and not self.dirty:
            return
        if self.backend == "xbox":
            import vgamepad as vg

            if self.device is None:
                self.device = vg.VX360Gamepad()
            dev = self.device
            dev.reset()
            for k in self.buttons:
                dev.press_button(getattr(vg.XUSB_BUTTON, "XUSB_GAMEPAD_" + k))
            for side, p in (("left", "L"), ("right", "R")):
                getattr(dev, side + "_joystick")(
                    round(axes.get(p + "X", 0) * 32767), round(axes.get(p + "Y", 0) * 32767)
                )
                getattr(dev, side + "_trigger")(round(axes.get(p + "T", 0) * 255))
            dev.update()
        else:
            import pyvjoy as vj

            if self.device is None:
                self.device = vj.VJoyDevice(1)
            d = self.device.data
            for k, attr in zip(
                ("LX", "LY", "LT", "RX", "RY", "RT"), ("X", "Y", "Z", "XRot", "YRot", "ZRot")
            ):
                v = axes.get(k, 0)
                if k.endswith("T"):
                    v = 2 * v - 1
                setattr(d, "wAxis" + attr, round(16384 + 16383 * v))
            d.lButtons = sum(1 << PAD.index(b) for b in self.buttons)
            if not self.device.update():
                raise OSError("vJoy device 1 rejected the output. Check the driver and reconnect.")
        self.dirty = False
        super().pad(axes)

    def reset(self):
        recover(self.flags)
        self.down.clear()
        self.buttons.clear()
        if self.device is not None:
            self.dirty = True
            try:
                self.pad({})
            except Exception:
                self.device = None
                raise
        self.axes.clear()
        self.dirty = False


VK = {f"f{i}": 111 + i for i in range(1, 25)}
VK.update(home=36, end=35, insert=45, delete=46, pageup=33, pagedown=34, scrolllock=145)


class Hotkeys:
    def __init__(self):
        self.ids = {}
        self.errors = []

    def close(self):
        for i in self.ids:
            user.UnregisterHotKey(None, i)
        self.ids.clear()

    def register(self, system):
        self.close()
        self.errors = []
        for index, (a, b) in enumerate(system.items(), 1):
            key = b["hotkey"]
            if not key:
                continue
            for mod in (0, 1, 4, 5):  # unmodified / Alt / Shift / both
                i = index * 16 + mod
                if user.RegisterHotKey(None, i, 0x4000 | mod, VK[key]):
                    self.ids[i] = a
                else:
                    self.errors.append(f"{key} (modifier {mod})")

    def poll(self):
        msg = w.MSG()
        while user.PeekMessageW(c.byref(msg), None, 0x312, 0x312, 1):
            if msg.wParam in self.ids:
                yield self.ids[msg.wParam]
