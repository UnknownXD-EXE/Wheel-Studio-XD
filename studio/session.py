import copy
import os
from pathlib import Path

from . import config as cfg
from .checks import needs_pad, warnings
from .presets import PRESETS


def options():
    return dict(
        presets=list(PRESETS),
        descriptions=list(PRESETS.values()),
        angles=cfg.ANGLES,
        sticks=cfg.STICKS,
        modes=cfg.MODES,
        pins=cfg.PINS,
        keys=list(cfg.KEYS),
        actions=cfg.ACTIONS,
        system=cfg.SYSTEM,
        hot=cfg.HOT,
        pad=cfg.PAD,
        axes=cfg.AXES,
        themes=cfg.THEMES,
        blank=cfg.BIND,
    )


class Session:
    def __init__(self, path=None):
        self.path = (
            path or Path(os.environ.get("APPDATA", Path.home())) / "Wheel Studio" / "profiles.json"
        )
        self.items, self.index, self.notice = cfg.load(self.path)
        self.revision = -1
        self.past = []
        self.future = []
        self.dirty = False

    @property
    def profile(self):
        return self.items[self.index]

    def checkpoint(self):
        self.past.append((self.items, self.index))
        del self.past[:-32]
        self.future.clear()

    def history(self, forward):
        source, target = (self.future, self.past) if forward else (self.past, self.future)
        if not source:
            return
        target.append((self.items, self.index))
        self.items, self.index = source.pop()
        self.dirty = True

    def update(self, key, value):
        raw = copy.deepcopy(self.profile)
        obj = raw
        parts = key.split(".")
        for part in parts[:-1]:
            obj = obj[int(part) if isinstance(obj, list) else part]
        obj[int(parts[-1]) if isinstance(obj, list) else parts[-1]] = value
        self.replace(raw)

    def wheel_axis(self):
        """Switch older Xbox profiles to a linear wheel axis in one undo step."""
        p = copy.deepcopy(self.profile)
        p["backend"] = "vjoy"
        p["steering"].update(mode="stick", offset=0)
        self.replace(p)

    def map_pedal(self, slot, mode):
        """Retain the requested channel when possible, or find a compatible free one."""
        p = self.profile
        pedals = [p["handbrake"], *p["pedals"]]
        a = dict(pedals[slot], mode=mode)
        path = f"pedals.{slot - 1}" if slot else "handbrake"
        if mode in ("analog", "combined"):
            occupied = cfg.steering_axes(p["steering"])
            partners = {}
            for index, other in enumerate(pedals):
                if index == slot:
                    continue
                axis = other["axis"]
                if other["mode"] == "analog":
                    occupied.add(axis)
                if other["mode"] == "combined":
                    partners.setdefault(axis, set()).add(other["negative"])
            if mode == "combined":
                pair = next((axis for axis, signs in partners.items() if len(signs) == 1), None)
                if pair:
                    a["axis"] = pair
                    a["negative"] = True not in partners[pair]
                    self.update(path, a)
                    return
                a["negative"] = slot == 2
            axes = cfg.STICKS if mode == "combined" else cfg.AXES
            choices = [axis for axis in axes if axis not in occupied and axis not in partners]
            if not choices:
                raise ValueError("No free axis. Switch an existing mapping to Monitor first.")
            if a["axis"] not in choices:
                a["axis"] = choices[0]
        self.update(path, a)

    def replace(self, p):
        updated = self.items.copy()
        updated[self.index] = cfg.normalize(p)
        items = cfg.validate_library(updated)
        if items == self.items:
            return
        self.checkpoint()
        self.items = items
        self.dirty = True

    def add(self, p):
        items = cfg.validate_library([*self.items, cfg.normalize(p)])
        self.checkpoint()
        self.items = items
        self.index = len(self.items) - 1
        self.dirty = True

    def remove(self):
        if len(self.items) == 1:
            raise ValueError("Keep one profile")
        self.checkpoint()
        self.items = self.items.copy()
        del self.items[self.index]
        self.index = min(self.index, len(self.items) - 1)
        self.dirty = True

    def save(self):
        cfg.save(self.path, dict(profiles=self.items, active=self.index, appearanceVersion=3))
        self.dirty = False

    def info(self):
        return dict(
            warnings=warnings(self.profile),
            needsPad=needs_pad(self.profile),
            canUndo=bool(self.past),
            canRedo=bool(self.future),
            profile=self.profile,
            names=[p["profile"] for p in self.items],
            index=self.index,
            dirty=self.dirty,
        )
