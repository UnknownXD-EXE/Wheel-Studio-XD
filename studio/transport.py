"""USB discovery runs away from the timing loop. Serial ownership transfers after HELLO."""

import queue
import re
import threading
import time


class Discovery:
    def __init__(self, requested="Auto"):
        self.stop = threading.Event()
        self.found = queue.Queue(1)
        self.message = "Looking for HELLO"
        self.requested = requested
        threading.Thread(target=self.scan, daemon=True).start()

    def scan(self):
        import serial
        from serial.tools import list_ports

        while not self.stop.is_set():
            try:
                names = (
                    [p.device for p in list_ports.comports() if p.vid is not None]
                    if self.requested == "Auto"
                    else [self.requested]
                )
            except OSError:
                names = []
            for name in names:
                if self.stop.is_set():
                    return
                port = None
                try:
                    self.message = "Probing " + name
                    port = serial.Serial(name, 115200, timeout=0.08, write_timeout=0.15)
                    until = time.monotonic() + 3
                    ping = 0
                    while not self.stop.is_set() and time.monotonic() < until:
                        if time.monotonic() >= ping:
                            port.write(b"PING\n")
                            ping = time.monotonic() + 0.75
                        line = port.readline(96).strip()
                        if re.fullmatch(rb"HELLO wheelstudio [!-~]+", line):
                            port.timeout = 0
                            if not self.stop.is_set():
                                self.found.put((port, line.decode("ascii")))
                                port = None
                            return
                except (OSError, ValueError) as ex:
                    self.message = str(ex)
                finally:
                    if port:
                        port.close()
            if not names:
                self.message = "Waiting for USB serial"
            self.stop.wait(1)

    def close(self):
        self.stop.set()
        try:
            self.found.get_nowait()[0].close()
        except queue.Empty:
            pass


class Stream:
    def __init__(self):
        self.buf = b""
        self.discard = False

    def feed(self, data):
        items = (self.buf + data).split(b"\n")
        self.buf = items.pop()
        for line in items:
            if not self.discard and len(line) <= 96:
                yield line.rstrip(b"\r").decode("ascii", "replace")
            self.discard = False
        if len(self.buf) > 96:
            self.buf = b""
            self.discard = True


class Simulator:
    def __init__(self):
        self.values = [0, 0, 0, 0, 0, 0]
        self.prev = None
        self.refresh = 0
        self.silent = False

    def lines(self, now):
        if self.silent:
            return []
        if self.prev == self.values and now < self.refresh:
            return []
        previous = self.prev
        self.prev = self.values.copy()
        self.refresh = now + 0.25
        pos, mask, *raw = self.values
        # Large virtual slider jumps are valid. Preserve the board glitch filter.
        before = previous[0] if previous and abs(previous[0] - pos) <= 600000 else pos
        step = 400 if pos > before else -400
        positions = [f"Position: {x & 65535}" for x in range(before + step, pos, step)]
        return [
            *positions,
            f"Position: {pos & 65535}",
            f"Btn: {mask}",
            *[f"Analog: {i} {v}" for i, v in enumerate(raw)],
        ]
