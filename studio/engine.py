"""Deterministic controller. All times are monotonic seconds supplied by the caller."""

import math
from collections import deque

from .config import MODES, PAD_MODES, PINS, steering_axes


def clamp(x, lo=-1, hi=1):
    return max(lo, min(hi, x))


def sign(x):
    return (x > 0) - (x < 0)


def blend(dt, ms):
    return -math.expm1(-1000 * dt / ms) if ms else 1


def response(s, norm):
    u = min(1, norm * s["sensitivity"])
    if s["shape"] == "smoothstep":
        return u * u * (3 - 2 * u)
    if s["shape"] == "custom":
        points = [0, *s["points"], 1]
        i = min(3, int(u * 4))
        return points[i] + (points[i + 1] - points[i]) * (4 * u - i)
    return u ** s["curve"]


def parse(line):
    if line == "Press":
        return "press", 1
    parts = line.split()
    try:
        if len(parts) == 3:
            tag, c, v = parts
            if tag == "HELLO" and c == "wheelstudio":
                return "hello", v
            if tag == "Analog:" and 0 <= int(c) <= 3 and 0 <= int(v) <= 1023:
                return "A" + str(int(c)), int(v)
        if len(parts) == 2:
            tag, v = parts
            v = int(v)
            if tag == "Position:" and -32768 <= v <= 65535:
                return "pos", v & 65535
            if tag == "Btn:" and 0 <= v <= 65535:
                return "btn", v
            if tag == "Hand:" and 0 <= v <= 1023:
                return "A0", v
            if tag == "Lost:" and 0 <= v <= 65535:
                return "lost", v
    except ValueError:
        pass
    return None


class Monitor:
    def __init__(self):
        self.events = deque(maxlen=60)
        self.down = set()
        self.axes = {}

    def key(self, k, on):
        (self.down.add if on else self.down.discard)(k)
        self.events.append(("+" if on else "-") + k)

    def move(self, x, absolute=False):
        self.events.append(("cursor " if absolute else "move ") + str(round(x, 4)))

    def scroll(self, n):
        self.events.append("scroll " + str(n))

    def pad(self, axes):
        self.axes = axes.copy()

    def reset(self):
        for k in list(self.down):
            self.key(k, False)
        self.axes.clear()


class Engine:
    def __init__(self, profile, out=None, notify=None):
        self.p = profile
        self.out = out or Monitor()
        self.notify = notify or (lambda a: None)
        self.paused = False
        self.replaying = False
        self.allowed = True
        self.online = False
        self.reason = "Waiting for data"
        self.count = self.zero = self.mask = self.bad = self.glitches = self.jitter = self.lost = 0
        self.last_dir = self.last_motion = self.last = self.now = self.previous = 0
        self.word = None
        self.absolute = None
        self.initial = True
        self.require_center = False
        self.raw = {}
        self.seen = {}
        self.levels = [0.0] * 4
        self.owners = {}
        self.release()

    @property
    def active(self):
        return self.online and self.allowed and not self.paused

    def hold(self, owner, keys=()):
        """Each owner holds an ordered chord. Release only after the last owner leaves."""
        old = self.owners.get(owner, ())
        if old == keys:
            return
        self.owners.pop(owner, None)
        for k in reversed(old):
            if k not in keys and not any(k in v for v in self.owners.values()):
                self.out.key(k, False)
        for k in keys:
            if k not in old and not any(k in v for v in self.owners.values()):
                self.out.key(k, True)
        if keys:
            self.owners[owner] = keys

    def pulse(self, owner, key, ms):
        self.hold(owner, (key,))
        self.until[owner] = self.now + ms / 1000

    def clear_steer(self):
        self.hold("steer")
        self.until.pop("steer", None)
        self.taps = deque(maxlen=128)
        self.tap_at = self.residue = self.last_count = self.direction = 0
        self.smooth = self.rate = self.net = self.target = self.pending = self.carry = 0.0
        self.cursor = None
        self.phase = self.now
        self.repeat_phase = 0.0
        self.value = 0.0
        self.axis = {}
        self.path = []

    def release(self):
        self.until = {}
        self.clear_steer()
        for owner in list(self.owners):
            self.hold(owner)
        self.out.reset()
        self.held = {}
        self.clicks = {}
        self.sequences = {}
        self.turbo = {}
        self.engaged = [None] * 4
        self.filtered = [None] * 4
        self.cycles = set()
        self.endpoints = [0] * 4
        self.prev_mask = self.mask
        self.last_count = self.position

    def disconnect(self, reason="Disconnected"):
        self.online = False
        self.reason = reason
        self.release()
        self.word = None
        self.absolute = None
        self.initial = True
        self.require_center = False
        self.mask = self.prev_mask = 0
        self.zero = self.count
        self.raw.clear()
        self.seen.clear()
        self.levels = [0.0] * 4

    def gate(self, allowed, changed=False):
        if changed or self.allowed != allowed:
            self.allowed = allowed
            self.release()
            self.require_center = True

    def configure(self, p):
        self.release()
        self.p = p
        self.zero = self.count
        self.last_count = 0

    def action(self, a):
        s = self.p["steering"]
        if a in ("pause", "panic"):
            self.paused = a == "panic" or not self.paused
            self.release()
        elif a == "recenter":
            if self.active and s["mode"] == "mouse" and s["unwind"] and self.net:
                self.out.move(-int(self.net))
            self.zero = self.count
            self.require_center = (
                self.absolute is not None or s["source"] != "encoder" or s["mode"] == "paddles"
            )
            self.clear_steer()
            if self.active and s["mode"] == "cursor":
                self.out.move(0, True)
                self.cursor = 0
            if self.active:
                self.publish()
        elif a in ("dz_up", "dz_down"):
            s["offset"] = clamp(s["offset"] + (250 if a == "dz_up" else -250), 0, 32766)
        elif a in ("sens_up", "sens_down"):
            s["sensitivity"] = round(
                clamp(s["sensitivity"] + (0.05 if a == "sens_up" else -0.05), 0.05, 10), 3
            )
        elif a in ("next_mode", "prev_mode"):
            i = MODES.index(s["mode"])
            for j in range(1, len(MODES) + 1):
                mode = MODES[(i + j * (1 if a == "next_mode" else -1)) % len(MODES)]
                axes = steering_axes(dict(s, mode=mode))
                if (mode != "keys_hold" or s["press"] > s["release"]) and not any(
                    x["axis"] in axes and x["mode"] in ("analog", "combined") for x in self.slots()
                ):
                    break
            self.release()
            s["mode"] = mode
            self.zero = self.count
            self.last_count = 0
        self.notify(a)

    def system_pin(self, pin):
        return next((a for a, b in self.p["system"].items() if b["pin"] == pin), None)

    def buttons(self, mask):
        diff = mask ^ self.prev_mask
        self.prev_mask = self.mask = mask
        if self.initial:
            self.initial = False
            return
        base = self.p["buttons"]
        layer = any(
            mask >> i & 1 and base.get(pin, {}).get("type") == "layer" and not self.system_pin(pin)
            for i, pin in enumerate(PINS)
        )
        # Process falling edges first, even if a simultaneous press changes mode.
        for i in sorted(range(len(PINS)), key=lambda i: bool(mask & (1 << i))):
            pin = PINS[i]
            bit = 1 << i
            if not diff & bit:
                continue
            if mask & bit:
                b = (self.p["alternate"].get(pin) if layer else None) or base.get(pin)
                sys = self.system_pin(pin)
                if sys or (b and b["type"] == "system"):
                    if self.replaying:
                        continue
                    action = sys or b["action"]
                    self.action(action)
                    if action in (
                        "pause",
                        "panic",
                        "next_profile",
                        "prev_profile",
                        "next_mode",
                        "prev_mode",
                    ):
                        return
                    continue
                if not self.active or not b:
                    continue
                self.held[pin] = (b, self.now)
                self.down(pin, b)
            elif pin in self.held:
                b, start = self.held.pop(pin)
                self.hold(pin)
                self.turbo.pop(pin, None)
                if b["type"] == "release":
                    self.pulse("tap" + pin, b["key"], b["tap_ms"])
                if b["type"] == "long":
                    k = b["second" if self.now - start >= b["long_ms"] / 1000 else "key"]
                    self.pulse("tap" + pin, k, b["tap_ms"])

    def down(self, p, b):
        typ = b["type"]
        key = b["key"]
        ms = b["tap_ms"]
        if typ == "hold":
            self.hold(p, (key,))
        elif typ == "tap":
            self.pulse("tap" + p, key, ms)
        elif typ == "mouse_hold":
            self.hold(p, ("mouse:" + b["mouse"],))
        elif typ == "alternate":
            self.pulse("tap" + p, b["second"] if p in self.cycles else key, ms)
            self.cycles.symmetric_difference_update({p})
        elif typ == "pad_toggle":
            name = "toggle" + p
            self.hold(name, () if name in self.owners else ("pad:" + b["pad"],))
        elif typ == "toggle":
            name = "toggle" + p
            self.hold(name, () if name in self.owners else (key,))
        elif typ == "combo":
            self.hold(p, tuple(dict.fromkeys(b["combo"].split("+"))))
        elif typ == "mouse":
            self.pulse("tap" + p, "mouse:" + b["mouse"], ms)
        elif typ == "scroll":
            self.out.scroll(int(b["scroll"]))
        elif typ == "pad":
            self.hold(p, ("pad:" + b["pad"],))
        elif typ == "turbo":
            self.pulse("tap" + p, key, min(ms, 500 / b["hz"]))
            self.turbo[p] = self.now + 1 / b["hz"]
        elif typ == "macro":
            self.sequences[p] = (deque(b["macro"]), self.now)
        elif typ == "double":
            if p in self.clicks and self.now <= self.clicks[p][0]:
                self.clicks.pop(p)
                self.pulse("tap" + p, b["second"], ms)
            else:
                self.clicks[p] = (self.now + b["double_ms"] / 1000, b)

    def timers(self):
        for name, end in list(self.until.items()):
            if self.now >= end:
                self.hold(name)
                del self.until[name]
        for p, (end, b) in list(self.clicks.items()):
            if self.now > end:
                self.pulse("tap" + p, b["key"], b["tap_ms"])
                del self.clicks[p]
        for p, end in list(self.turbo.items()):
            if self.now >= end:
                b = self.held[p][0]
                self.pulse("tap" + p, b["key"], min(b["tap_ms"], 500 / b["hz"]))
                self.turbo[p] = self.now + 1 / b["hz"]
        for p, (seq, end) in list(self.sequences.items()):
            if self.now >= end:
                key, ms, gap = seq.popleft()
                self.pulse("macro" + p, key, ms)
                if seq:
                    self.sequences[p] = (seq, self.now + (ms + max(2, gap)) / 1000)
                else:
                    del self.sequences[p]

    def slots(self):
        return [self.p["handbrake"], *self.p["pedals"]]

    def analog(self, dt):
        for i, a in enumerate(self.slots()):
            if a["input"] not in self.raw:
                continue
            val = clamp((self.raw[a["input"]] - a["minimum"]) / (a["maximum"] - a["minimum"]), 0, 1)
            val = 1 - val if a["invert"] else val
            val = clamp((val * 100 - a["deadzone"]) / (a["saturation"] - a["deadzone"]), 0, 1)
            if self.filtered[i] is not None:
                val = self.filtered[i] + (val - self.filtered[i]) * blend(dt, a["smoothing_ms"])
                if val < 1e-6:
                    val = 0.0
                if val > 1 - 1e-6:
                    val = 1.0
            self.levels[i] = self.filtered[i] = val
            if self.active and a["mode"] == "pwm":
                duty = val ** a["curve"]
                on = (self.now * 1000 % a["period_ms"]) < a["period_ms"] * duty
                self.hold(f"analog{i}", (a["key"],) if on else ())
                continue
            if not self.active or a["mode"] in ("off", "analog", "combined"):
                continue
            high = val * 100 >= a["engage_pct"]
            ends = a["mode"] == "click" and a["both_ends"]
            low = val * 100 <= a["low_end_pct" if ends else "release_pct"]
            edge = 1 if high else -1 if low else 0
            if self.engaged[i] is None:
                self.engaged[i] = high
                self.endpoints[i] = edge
                continue
            was = self.engaged[i]
            on = self.engaged[i] = high or (was and not low)
            if ends:
                fire = edge and edge != self.endpoints[i]
                if edge:
                    self.endpoints[i] = edge
            else:
                fire = on != was and (on or a["tap_on_release"])
            name = f"analog{i}"
            if a["mode"] == "pad" and was != on:
                self.hold(name, ("pad:" + a["pad"],) if on else ())
            elif a["mode"] == "hold" and was != on:
                self.hold(name, (a["key"],) if on else ())
            elif a["mode"] == "click" and fire:
                self.pulse(name, a["key"], a["tap_ms"])

    @property
    def position(self):
        s = self.p["steering"]
        x = self.count - self.zero
        if self.absolute is not None:
            x = self.absolute * s["full_lock_counts"]
        elif s["source"] != "encoder":
            mid = s["pot_mid"]
            delta = self.raw.get(s["source"], mid) - mid
            span = s["pot_max"] - mid if delta > 0 else mid - s["pot_min"]
            x = clamp(delta / span) * s["full_lock_counts"]
        return -x if s["invert"] else x

    @property
    def angle(self):
        s = self.p["steering"]
        if s["mode"] == "paddles":
            return self.rate * s["angle"] / 2
        return self.position * 360 / s["counts_per_turn"]

    @property
    def precision(self):
        return any(b["type"] == "precision" for b, _ in self.held.values())

    def steer(self, dt):
        s = self.p["steering"]
        mode = s["mode"]
        x = self.position
        if mode == "paddles":
            left = (self.mask >> PINS.index(s["left_pin"])) & 1
            right = (self.mask >> PINS.index(s["right_pin"])) & 1
            target = (right - left) * (-1 if s["invert"] else 1)
            speed = s["rate"] if target else s["return_speed"]
            if self.require_center and (left or right):
                return
            self.rate += clamp(target - self.rate, -dt * speed, dt * speed)
            x = self.rate * s["full_lock_counts"]
        dz = s["center_deadzone_counts"]
        lock = s["full_lock_counts"]
        if self.require_center:
            if abs(x) > dz:
                return
            self.require_center = False
        norm = clamp((abs(x) - dz) / (lock - dz), 0, 1)
        target = sign(x) * response(s, norm)
        if self.precision:
            target *= s["precision_pct"] * 0.01
        self.smooth += (target - self.smooth) * blend(dt, s["smoothing_ms"])
        if abs(self.smooth - target) < 1e-6:
            self.smooth = target
        y = self.smooth
        direction = sign(y)
        mag = abs(y)
        key = s["left_key" if direction < 0 else "right_key"]
        self.value = y
        if mode == "mouse":
            target = y * (lock - dz) * s["pixels_per_count"]
            limit = s["game_full_lock_px"]
            if limit:
                target = clamp(target, -limit, limit)
            self.pending += target - self.target
            self.target = target
            part = self.pending * blend(dt, s["tau_ms"])
            if abs(self.pending - part) < 1e-5:
                part = self.pending
            self.pending -= part
            self.carry += part
            dx = int(round(self.carry))
            if dx:
                self.out.move(dx)
                self.carry -= dx
                self.net += dx
        elif mode == "cursor":
            if self.cursor != y:
                self.out.move(y, True)
                self.cursor = y
        elif mode == "monitor":
            return
        elif mode == "split":
            self.axis.update(LT=max(0, -y), RT=max(0, y))
        elif mode in PAD_MODES:
            if mode == "spring":
                step = dt * (s["rate"] if y else s["return_speed"])
                self.rate += clamp(y - self.rate, -step, step)
                y = self.value = self.rate
            if mode == "rate":
                self.rate = clamp(self.rate + y * dt * s["rate"])
                y = self.value = self.rate
            off = s["offset"] / 32767
            self.axis[s["axis"]] = sign(y) * (off + (1 - off) * abs(y)) if y else 0
        elif mode == "keys_hold":
            v = mag * lock
            if s["units"] == "degrees":
                v *= 360 / s["counts_per_turn"]
            if direction != self.direction or v <= s["release"]:
                self.direction = 0
            if v >= s["press"]:
                self.direction = direction
            self.hold("steer", (key,) if self.direction else ())
        elif mode == "keys_repeat":
            # Preserve the fraction of a cycle while changing speed. Never replay
            # a backlog of delayed taps after a stall or direction change.
            distance = mag * (s["angle"] / 2 if s["units"] == "degrees" else lock)
            turn = direction if distance >= s["press"] else 0
            if not turn or turn != self.direction:
                self.hold("steer")
                self.until.pop("steer", None)
                self.repeat_phase = 1.0
                self.direction = turn
            if not turn:
                return
            if mag >= 0.995:
                self.until.pop("steer", None)
                self.hold("steer", (key,))
                self.repeat_phase = 1.0
                return
            hz = 2 + mag * (s["max_taps_hz"] - 2)
            self.repeat_phase += dt * hz
            if self.repeat_phase >= 1:
                self.repeat_phase %= 1
                self.pulse("steer", key, min(s["tap_ms"], 750 / s["max_taps_hz"]))
        elif mode == "keys_tap":
            threshold = s["press"] * (s["counts_per_turn"] / 360 if s["units"] == "degrees" else 1)

            def beyond(u):
                return sign(u) * max(0, abs(u) - max(dz, threshold))

            steps = []
            for point in self.path or (x,):
                before, after = beyond(self.last_count), beyond(point)
                self.last_count = point
                steps.extend([(before, 0), (0, after)] if before * after < 0 else [(before, after)])
            self.path.clear()
            for a, b in steps:
                delta = b - a
                if not delta:
                    continue
                if sign(delta) != self.direction:
                    self.residue = 0
                self.direction = sign(delta)
                if not s["return_taps"] and abs(a) > abs(b):
                    continue
                self.residue += abs(delta)
                n, self.residue = divmod(self.residue, s["every"])
                for _ in range(min(128, int(n))):
                    self.taps.append(s["left_key" if delta < 0 else "right_key"])
            if self.taps and self.now >= self.tap_at:
                self.pulse("steer", self.taps.popleft(), s["tap_ms"])
                self.tap_at = self.now + (s["tap_ms"] + 5) / 1000
        else:
            zone = min(2, int(mag * 3)) if mode == "zones" else 0
            if (direction, zone) != self.direction:
                self.direction = (direction, zone)
                self.phase = self.now
            if mode == "zones":
                z = s["zones"][zone]
                key = z["left" if direction < 0 else "right"]
                period = 1 / z["hz"]
                duty = min(0.7, s["tap_ms"] * 0.001 / period)
            else:
                period = s["pwm_period_ms"] * 0.001
                duty = mag
            on = direction and (self.now - self.phase) % period < period * duty
            self.hold("steer", (key,) if on else ())

    def publish(self):
        axes = self.axis.copy()
        for i, a in enumerate(self.slots()):
            if a["mode"] == "combined" and a["input"] in self.raw:
                axis = a["axis"]
                axes[axis] = (
                    axes.get(axis, 0) + (-1 if a["negative"] else 1) * self.levels[i] ** a["curve"]
                )
            if a["mode"] == "analog" and a["input"] in self.raw:
                axes[a["axis"]] = self.levels[i] ** a["curve"]
        self.out.pad(axes)

    def stale(self, now):
        """The firmware refreshes every channel even if its reading is unchanged."""
        return [name for name, t in self.seen.items() if now - t >= 1]

    def tick(self, now, lines=(), absolute=None):
        self.now = now
        dt = min(0.05, max(0, now - self.previous))
        self.previous = now
        if self.online and now - self.last >= 1:
            self.disconnect("Serial timeout")
        if absolute is not None:
            self.absolute = clamp(absolute)
        for line in lines:
            parsed = parse(line)
            if not parsed:
                self.bad += 1
                continue
            tag, v = parsed
            if tag == "hello":
                if self.online:
                    self.disconnect("Board restarted")
                continue
            self.last = now
            if tag not in ("pos", "lost", "press"):
                self.seen[tag] = now
            self.online = True
            self.reason = ""
            if tag == "pos":
                if self.word is None:
                    self.word = v
                    self.zero = self.count
                    self.last_count = 0
                delta = ((v - self.word + 32768) & 65535) - 32768
                if abs(delta) > 400:
                    self.glitches += 1
                    continue
                self.seen["pos"] = now
                self.word = v
                self.count += delta
                if delta:
                    s = self.p["steering"]
                    if (
                        self.active
                        and not self.require_center
                        and s["mode"] == "keys_tap"
                        and self.absolute is None
                        and s["source"] == "encoder"
                    ):
                        self.path.append((self.count - self.zero) * (-1 if s["invert"] else 1))
                    if (
                        self.last_dir == -delta
                        and abs(delta) == 1
                        and now - self.last_motion < 0.025
                    ):
                        self.jitter += 1
                    self.last_motion = now
                    self.last_dir = delta
            elif tag == "btn":
                self.buttons(v)
            elif tag == "press":
                a = self.system_pin("SW")
                if a:
                    self.action(a)
            elif tag == "lost":
                self.lost = v
            else:
                self.raw[tag] = v
        if not self.online:
            return
        self.analog(dt)
        if self.active:
            self.timers()
            self.steer(dt)
            self.publish()
