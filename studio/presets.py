"""Starting points for new profiles. Never overwrite existing user mappings."""

from .config import binding, default, normalize

PRESETS = {
    "GT sprint": "540° • Wheel axis, analog pedals, paddle shifts and pit limiter",
    "Rally": "720° • Quick response, analog handbrake and sequential shifting",
    "Truck": "1800° • Progressive steering, range switch, horn and indicators",
    "Keyboard": "360° • Proportional A/D steering and W/S pedals, no driver",
    "Mouse": "900° • Relative movement, W/S pedals and switchable look",
    "Twin paddles": "D5 / D6 steer • Spring return, analog throttle and brake",
    "Gamepad": "XInput • Left stick to A/D, triggers to W/S, no driver",
    "Classic": "270° • Potentiometer on A3 and combined throttle / brake",
}


def create(name, existing, calibration=None):
    if name not in PRESETS:
        raise ValueError("Unknown starting profile")
    p = default()
    p["profile"] = name
    p["backend"] = "vjoy"
    used = {x["profile"].casefold() for x in existing}
    n = 2
    while p["profile"].casefold() in used:
        p["profile"] = f"{name} {n}"
        n += 1
    s = p["steering"]
    gas, brake, clutch = p["pedals"]
    s.update(angle=540, offset=0, smoothing_ms=12)
    gas.update(mode="analog", deadzone=2, saturation=98)
    brake.update(mode="analog", deadzone=2, saturation=98)
    clutch.update(mode="analog")
    p["buttons"] = {}

    def bind(pin, kind, key="h", **kwargs):
        p["buttons"][pin] = binding(dict(type=kind, key=key, **kwargs))

    bind("D5", "tap", "q")
    bind("D6", "tap", "e")
    bind("D7", "hold")
    bind("D8", "precision")
    bind("D9", "toggle", "l")
    bind("D10", "hold", "space")
    bind("D11", "tap", "c")
    bind("D12", "hold", "shiftleft")
    if name == "Rally":
        s.update(angle=720, curve=0.85, smoothing_ms=5)
        p["handbrake"].update(mode="analog")
    elif name == "Truck":
        s.update(angle=1800, shape="custom", smoothing_ms=35)
        bind("D5", "tap", "[")
        bind("D6", "tap", "]")
        bind("D9", "toggle", "r")
    elif name in ("Keyboard", "Mouse", "Gamepad"):
        s.update(mode="keys_pwm", angle=360, smoothing_ms=0)
        if name == "Mouse":
            s.update(mode="mouse", angle=900, pixels_per_count=8)
            bind("D9", "mouse_hold", mouse="right")
        if name == "Gamepad":
            bind("D5", "hold", "space")
            bind("D6", "tap", "c")
            bind("D9", "tap", "q")
            bind("D10", "tap", "e")
        gas.update(mode="pwm", key="w")
        brake.update(mode="pwm", key="s")
        clutch.update(mode="hold", key="shiftleft", engage_pct=55, release_pct=40)
    elif name == "Twin paddles":
        s.update(mode="paddles", rate=1.8, return_speed=3.5)
        p["buttons"].pop("D5")
        p["buttons"].pop("D6")
    elif name == "Classic":
        s.update(angle=270, source="A3", center_deadzone_counts=1)
        gas.update(mode="combined", axis="LY")
        brake.update(mode="combined", axis="LY", negative=True)
        clutch.update(mode="off")
    else:
        bind("D9", "tap", "p")
    if calibration is not None and name != "Gamepad":
        wheel = calibration["steering"]
        if s["source"] == wheel["source"]:
            for key in ("counts_per_turn", "pot_min", "pot_mid", "pot_max", "invert"):
                s[key] = wheel[key]
        for new, old in zip(
            [p["handbrake"], *p["pedals"]],
            [calibration["handbrake"], *calibration["pedals"]],
        ):
            if new["input"] == old["input"]:
                for key in ("minimum", "maximum", "invert"):
                    new[key] = old[key]
    return normalize(p)
