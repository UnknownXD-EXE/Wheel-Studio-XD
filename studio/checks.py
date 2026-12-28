"""Mapping checks that do not require touching the user's drivers or hardware."""

from .config import steering_axes


def needs_pad(p):
    return bool(
        steering_axes(p["steering"])
        or any(a["mode"] in ("analog", "combined", "pad") for a in [p["handbrake"], *p["pedals"]])
        or any(
            b["type"] in ("pad", "pad_toggle")
            for layer in ("buttons", "alternate")
            for b in p[layer].values()
        )
    )


def warnings(p):
    s = p["steering"]
    reserved = {b["pin"] for b in p["system"].values() if b["pin"]}
    if s["mode"] == "paddles":
        reserved.update((s["left_pin"], s["right_pin"]))
    hot = {b["hotkey"] for b in p["system"].values() if b["hotkey"]}
    overlaps = set()
    shortcuts = set()
    for layer in ("buttons", "alternate"):
        for pin, b in p[layer].items():
            kind = b["type"]
            if kind == "none":
                continue
            if pin in reserved:
                overlaps.add(pin)
            if kind in ("tap", "hold", "release", "toggle", "turbo", "long", "double", "alternate"):
                shortcuts.add(b["key"])
            if kind in ("long", "double", "alternate"):
                shortcuts.add(b["second"])
            if kind == "macro":
                shortcuts.update(step[0] for step in b["macro"])
            if kind == "combo":
                shortcuts.update(b["combo"].split("+"))
    if s["mode"].startswith("keys_"):
        shortcuts.update((s["left_key"], s["right_key"]))
    if s["mode"] == "zones":
        for zone in s["zones"]:
            shortcuts.update((zone["left"], zone["right"]))
    inputs = {s["source"]} if s["mode"] not in ("monitor", "paddles") else set()
    used_twice = set()
    for a in [p["handbrake"], *p["pedals"]]:
        if a["mode"] == "off":
            continue
        if a["input"] in inputs:
            used_twice.add(a["input"])
        inputs.add(a["input"])
        if a["mode"] in ("hold", "click", "pwm"):
            shortcuts.add(a["key"])
    result = []
    if hot & shortcuts:
        result.append(
            "Output keys also run Studio shortcuts. Check "
            + ", ".join(sorted(hot & shortcuts)).upper()
            + "."
        )
    if overlaps:
        result.append(
            "Steering or Studio shortcuts share mapped switches. Check "
            + ", ".join(sorted(overlaps))
            + "."
        )
    if used_twice:
        result.append("Multiple controls use " + ", ".join(sorted(used_twice)) + ".")
    if not p["system"]["panic"]["hotkey"]:
        result.append("Set a Release all hotkey in Settings for quick access while driving.")
    if p["alternate"] and not any(b["type"] == "layer" for b in p["buttons"].values()):
        result.append("Assign a Layer shift switch to use your alternate bindings.")
    return result
