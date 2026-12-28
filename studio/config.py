"""Versioned, bounded, declarative profiles. No executable macro payloads."""

import copy
import json
import math
import os
import re
import tempfile
from pathlib import Path

MODES = "mouse stick keys_hold keys_tap keys_pwm keys_repeat zones rate cursor spring paddles split monitor".split()
ACTIONS = "none hold tap toggle long double combo macro mouse scroll pad turbo layer system release mouse_hold pad_toggle alternate precision".split()
SYSTEM = "pause recenter next_mode prev_mode next_profile prev_profile dz_down dz_up sens_down sens_up panic overlay".split()
PINS = [f"D{i}" for i in range(5, 13)] + [f"B{i}" for i in range(9, 17)]
AXES = "LT RT LX LY RX RY".split()
PAD = "A B X Y LEFT_SHOULDER RIGHT_SHOULDER BACK START LEFT_THUMB RIGHT_THUMB DPAD_UP DPAD_DOWN DPAD_LEFT DPAD_RIGHT".split()
KEYS = {}
for base, row in [
    (
        1,
        "esc 1 2 3 4 5 6 7 8 9 0 - = backspace tab q w e r t y u i o p [ ] enter ctrlleft a s d f g h j k l ; ' "
        + chr(96)
        + " shiftleft \\ z x c v b n m , . / shiftright multiply altleft space capslock",
    ),
    (
        59,
        "f1 f2 f3 f4 f5 f6 f7 f8 f9 f10 numlock scrolllock num7 num8 num9 subtract num4 num5 num6 add num1 num2 num3 num0 decimal",
    ),
    (87, "f11 f12"),
]:
    KEYS.update({key: i for i, key in enumerate(row.split(), base)})
KEYS.update(
    {
        k: 256 + v
        for k, v in dict(
            ctrlright=29,
            altright=56,
            divide=53,
            numenter=28,
            home=71,
            up=72,
            pageup=73,
            left=75,
            right=77,
            end=79,
            down=80,
            pagedown=81,
            insert=82,
            delete=83,
            winleft=91,
            winright=92,
            apps=93,
        ).items()
    }
)
HOT = (
    [""]
    + [f"f{i}" for i in range(1, 25)]
    + ["home", "end", "insert", "delete", "pageup", "pagedown", "scrolllock"]
)
ANGLES = [180, 270, 360, 450, 540, 720, 900, 1080, 1260, 1440, 1800, 2160]
STICKS = ["LX", "RX", "LY", "RY"]
PAD_MODES = {"stick", "rate", "spring", "paddles"}
THEMES = ["dark", "neon", "glass", "minimal", "sunset", "forest", "redline", "graphite"]
CARDS = ["Wheel", "Pedals", "Switches", "Output"]
THEME = dict(
    preset="dark",
    accent="#54E9CF",
    background="solid",
    media="",
    speed=1.0,
    sound=False,
    reduced=False,
    hud="top_left",
    hud_opacity=95,
    layout=CARDS,
    skins={},
)
BIND = dict(
    type="none",
    key="h",
    second="j",
    tap_ms=30,
    long_ms=500,
    double_ms=280,
    combo="ctrlleft+shiftleft+x",
    macro=[["a", 30, 100], ["d", 30, 0]],
    mouse="left",
    scroll=1,
    pad="A",
    hz=8,
    action="recenter",
)
STEER = dict(
    mode="stick",
    angle=900,
    counts_per_turn=96,
    full_lock_counts=120,
    axis="LX",
    source="encoder",
    pot_min=0,
    pot_mid=512,
    pot_max=1023,
    return_speed=3.0,
    left_pin="D5",
    right_pin="D6",
    precision_pct=45,
    shape="power",
    points=[0.15, 0.4, 0.7],
    invert=False,
    center_deadzone_counts=0,
    smoothing_ms=0,
    curve=1.0,
    sensitivity=1.0,
    tau_ms=25,
    pixels_per_count=30,
    game_full_lock_px=0,
    unwind=True,
    offset=8000,
    left_key="a",
    right_key="d",
    units="counts",
    press=4,
    release=2,
    every=2,
    tap_ms=30,
    return_taps=True,
    pwm_period_ms=60,
    max_taps_hz=18,
    rate=1.2,
    zones=[
        dict(left=l, right=r, hz=h)
        for l, r, h in [("a", "d", 4), ("q", "e", 9), ("left", "right", 16)]
    ],
)


def pedal(i):
    return dict(
        input=f"A{i}",
        mode="off" if i else "click",
        key="space",
        minimum=0,
        maximum=1023,
        deadzone=0,
        saturation=100,
        smoothing_ms=0,
        pad="A",
        period_ms=80,
        negative=False,
        invert=False,
        engage_pct=90,
        release_pct=80,
        tap_ms=30,
        tap_on_release=False,
        both_ends=False,
        low_end_pct=10,
        axis=["RY", "RT", "LT", "LY"][i],
        curve=1.0,
    )


def default():
    return dict(
        schema=2,
        profile="Road",
        match_exe="",
        focus_only=True,
        auto_switch=True,
        backend="xbox",
        steering=copy.deepcopy(STEER),
        handbrake=pedal(0),
        pedals=[pedal(i) for i in range(1, 4)],
        buttons={"D7": dict(BIND, type="hold"), "D12": dict(BIND, type="hold", key="shiftleft")},
        alternate={},
        theme=copy.deepcopy(THEME),
        system={
            k: dict(
                hotkey={
                    "pause": "f8",
                    "recenter": "f9",
                    "dz_down": "f10",
                    "dz_up": "f11",
                    "panic": "f7",
                    "overlay": "f6",
                }.get(k, ""),
                pin="SW" if k == "recenter" else "",
            )
            for k in SYSTEM
        },
    )


def check(cond, msg):
    if not cond:
        raise ValueError(msg)


def fields(base, data):
    check(isinstance(data, dict), "Expected a JSON object")
    obj = copy.deepcopy(base)
    for k, v in data.items():
        check(k in base, "Unknown field " + k)
        b = base[k]
        if type(b) in (float, int):
            check(type(v) in (float, int) and math.isfinite(v), k + " must be numeric")
        else:
            check(type(b) == type(v), "Invalid " + k)
        obj[k] = v
    return obj


def limits(o, **spec):
    for k, (lo, hi) in spec.items():
        check(lo <= o[k] <= hi, f"{k} must be {lo}–{hi}")


def choice(v, options):
    check(isinstance(v, str) and v in options, "Invalid selection " + str(v)[:60])


def theme(d):
    t = fields(THEME, d)
    choice(t["preset"], THEMES)
    choice(t["background"], ["solid", "image", "video", "gradient", "particles"])
    check(sorted(t["layout"]) == sorted(CARDS), "Invalid card order")
    choice(t["hud"], ["top_left", "top_right", "bottom_left", "bottom_right"])
    limits(t, speed=(0.1, 3), hud_opacity=(25, 100))

    def color(c):
        check(re.fullmatch("#[0-9a-fA-F]{6}", c), "Use #RRGGBB")

    check(
        not t["media"] or re.fullmatch(r"file:///[a-zA-Z]:/[^\\\r\n]*", t["media"]),
        "Use a local media file",
    )
    color(t["accent"])
    for pin, v in t["skins"].items():
        choice(pin, PINS)
        b = fields(dict(icon="", label=pin, color=t["accent"], shape="rounded"), v)
        color(b["color"])
        choice(b["shape"], ["square", "rounded", "circle"])
        t["skins"][pin] = b
    return t


def binding(data):
    b = fields(BIND, data)
    choice(b["type"], ACTIONS)
    for k in [b["key"], b["second"], *b["combo"].split("+")]:
        choice(k, KEYS)
    choice(b["pad"], PAD)
    choice(b["action"], SYSTEM)
    choice(b["mouse"], ["left", "right", "middle"])
    limits(
        b, tap_ms=(1, 1000), long_ms=(50, 5000), double_ms=(60, 1000), hz=(1, 40), scroll=(-12, 12)
    )
    check(0 < len(b["macro"]) <= 64, "Macro needs 1–64 steps")
    for key, ms, gap in b["macro"]:
        choice(key, KEYS)
        check(
            type(ms) == int and type(gap) == int and 1 <= ms <= 5000 and 0 <= gap <= 10000,
            "Invalid macro timings",
        )
    return b


def steering_axes(s):
    if s["mode"] in PAD_MODES:
        return {s["axis"]}
    if s["mode"] == "split":
        return {"LT", "RT"}
    return set()


def normalize(raw):
    d = copy.deepcopy(raw)
    check(isinstance(d, dict) and d.get("schema", 1) in (1, 2), "Unsupported profile version")
    if d.get("schema", 1) == 1:
        if "name" in d:
            d["profile"] = d.pop("name")
        if isinstance(d.get("theme"), str):
            d["theme"] = dict(preset=d["theme"])
        d["schema"] = 2
    base = default()
    p = fields(base, d)
    check(0 < len(p["profile"].strip()) <= 60, "Enter a profile name")
    check(
        not p["match_exe"] or re.fullmatch(r'[^\\/:*?"<>|]+\.exe', p["match_exe"], re.I),
        "Use a process name ending in .exe",
    )
    choice(p["backend"], ["xbox", "vjoy"])
    s = p["steering"] = fields(STEER, p["steering"])
    choice(s["mode"], MODES)
    choice(s["units"], ["degrees", "counts"])
    choice(s["left_key"], KEYS)
    choice(s["right_key"], KEYS)
    if "full_lock_counts" in d.get("steering", {}) and "counts_per_turn" not in d["steering"]:
        s["counts_per_turn"] = 720 * s["full_lock_counts"] / s["angle"] if s["angle"] else 0
    choice(s["axis"], STICKS)
    choice(s["source"], ["encoder", "A0", "A1", "A2", "A3"])
    choice(s["shape"], ["power", "smoothstep", "custom"])
    for side in ("left_pin", "right_pin"):
        choice(s[side], PINS)
    check(s["left_pin"] != s["right_pin"], "Use two distinct steering switches")
    check(s["angle"] in ANGLES, "Choose a supported angle")
    check(
        0 <= s["pot_min"] < s["pot_mid"] < s["pot_max"] <= 1023,
        "Check steering pot endpoints and center",
    )
    check(
        len(s["points"]) == 3
        and all(type(x) in (int, float) and 0 <= x <= 1 for x in s["points"])
        and sorted(s["points"]) == s["points"],
        "Curve points must increase from 0 to 1",
    )
    limits(s, return_speed=(0.1, 12), precision_pct=(1, 100))
    s["full_lock_counts"] = s["angle"] * s["counts_per_turn"] / 720
    limits(
        s,
        counts_per_turn=(1, 100000),
        center_deadzone_counts=(0, s["full_lock_counts"] * 0.99),
        smoothing_ms=(0, 500),
        curve=(0.1, 5),
        sensitivity=(0.05, 10),
        tau_ms=(0, 500),
        pixels_per_count=(0.01, 2000),
        game_full_lock_px=(0, 1000000),
        offset=(0, 32766),
        press=(0.01, 100000),
        release=(0, 100000),
        every=(1, 10000),
        tap_ms=(1, 500),
        pwm_period_ms=(20, 150),
        max_taps_hz=(2, 25),
        rate=(0.01, 10),
    )
    check(s["mode"] != "keys_hold" or s["release"] < s["press"], "Release must be below press")
    check(len(s["zones"]) == 3, "Three zones required")
    for i, z in enumerate(s["zones"]):
        z = s["zones"][i] = fields(STEER["zones"][i], z)
        choice(z["left"], KEYS)
        choice(z["right"], KEYS)
        limits(z, hz=(1, 40))
    check(len(p["pedals"]) == 3, "Three pedal slots required")
    slots = [fields(pedal(i), v) for i, v in enumerate([p["handbrake"], *p["pedals"]])]
    p["handbrake"], p["pedals"] = slots[0], slots[1:]
    axes = steering_axes(s)
    paired = {}
    for a in slots:
        choice(a["mode"], ["off", "click", "hold", "analog", "pwm", "pad", "combined"])
        choice(a["key"], KEYS)
        choice(a["pad"], PAD)
        limits(a, period_ms=(20, 250), smoothing_ms=(0, 500))
        check(0 <= a["deadzone"] < a["saturation"] <= 100, "Deadzone must be below saturation")
        choice(a["axis"], AXES)
        choice(a["input"], ["A0", "A1", "A2", "A3"])
        limits(
            a,
            low_end_pct=(0, 99),
            minimum=(0, 1022),
            maximum=(1, 1023),
            engage_pct=(1, 100),
            release_pct=(0, 99),
            tap_ms=(1, 1000),
            curve=(0.1, 5),
        )
        check(
            a["minimum"] < a["maximum"] and a["release_pct"] < a["engage_pct"],
            "Check calibration and hysteresis",
        )
        if a["both_ends"]:
            check(a["low_end_pct"] < a["engage_pct"], "Bottom end must be below engage")
        if a["mode"] == "combined":
            axis = a["axis"]
            check(axis in STICKS, "Combined pedals require a stick axis")
            check(
                axis not in axes and a["negative"] not in paired.setdefault(axis, set()),
                "Choose a free axis or reverse this pedal",
            )
            paired[axis].add(a["negative"])
        if a["mode"] == "analog":
            check(a["axis"] not in paired, "Axis in use by combined pedals")
            check(a["axis"] not in axes, "Axis already mapped")
            axes.add(a["axis"])
    for layer in ("buttons", "alternate"):
        for pin, v in p[layer].items():
            choice(pin, PINS)
            p[layer][pin] = binding(v)
    p["system"] = fields(base["system"], p["system"])
    for k, v in p["system"].items():
        b = p["system"][k] = fields(base["system"][k], v)
        choice(b["hotkey"], HOT)
        choice(b["pin"], ["", "SW", *PINS])
    for field in ("pin", "hotkey"):
        vals = [v[field] for v in p["system"].values() if v[field]]
        check(len(vals) == len(set(vals)), "Duplicate system " + field)
    p["theme"] = theme(p["theme"])
    return p


def library(items):
    check(isinstance(items, list) and 1 <= len(items) <= 64, "Keep 1 to 64 profiles")
    return validate_library([normalize(p) for p in items])


def validate_library(items):
    """Check cross-profile invariants on an already normalized library."""
    check(1 <= len(items) <= 64, "Keep 1 to 64 profiles")
    for key in ("profile", "match_exe"):
        values = [p[key].casefold() for p in items if p[key]]
        check(len(values) == len(set(values)), "Duplicate " + key)
    check(len(json.dumps(items, indent=2).encode()) < 7_950_000, "Combined profiles are too large")
    return items


def read(path):
    path = Path(path)
    check(path.stat().st_size <= 8_000_000, "File too large")
    return json.loads(path.read_text(encoding="utf-8-sig"))


def save(path, data):
    path = Path(path)
    path.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.NamedTemporaryFile("w", encoding="utf8", dir=path.parent, delete=False) as f:
        tmp = Path(f.name)
        json.dump(data, f, ensure_ascii=False, indent=2, allow_nan=False)
        f.flush()
        os.fsync(f.fileno())
    try:
        if path.exists():
            bak = path.with_suffix(".bak")
            bak.write_bytes(path.read_bytes())
        os.replace(tmp, path)
    finally:
        tmp.unlink(missing_ok=True)


def load(path):
    if not path.exists():
        # New wheels use a linear DirectInput axis. Preserve the legacy
        # Xbox defaults when filling missing fields in imported profiles.
        road = default()
        road["backend"] = "vjoy"
        road["steering"]["offset"] = 0
        for pin, kind, key in [
            ("D5", "tap", "q"),
            ("D6", "tap", "e"),
            ("D8", "precision", "h"),
            ("D9", "toggle", "l"),
            ("D10", "hold", "space"),
            ("D11", "tap", "c"),
        ]:
            road["buttons"][pin] = binding(dict(type=kind, key=key))
        return [road], 0, ""
    for file in (path, path.with_suffix(".bak")):
        try:
            data = read(file)
            items = library(data["profiles"])
            # Upgrade only the unchanged 2.x appearance. Reading never writes
            # the library, and choosing the old accent again remains possible.
            if "appearanceVersion" not in data:
                for profile in items:
                    theme_data = profile["theme"]
                    if dict(theme_data, accent=theme_data["accent"].lower()) == dict(
                        THEME, accent="#ff703d"
                    ):
                        theme_data["accent"] = THEME["accent"]
            i = data["active"]
            check(type(i) == int and 0 <= i < len(items), "Bad active index")
            return items, i, "" if file == path else "Recovered backup. Review before saving."
        except Exception:
            continue
    return [default()], 0, "Invalid profiles. Safe defaults loaded."
