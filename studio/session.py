from pathlib import Path
import copy
import os
from . import config as cfg

def options():
    return dict(modes=cfg.MODES,pins=cfg.PINS,keys=list(cfg.KEYS),actions=cfg.ACTIONS,
                system=cfg.SYSTEM,hot=cfg.HOT,pad=cfg.PAD,axes=cfg.AXES,themes=cfg.THEMES,blank=cfg.BIND)

class Session:
    def __init__(self,path=None):
        self.path=path or Path(os.environ.get("APPDATA",Path.home()))/"Wheel Studio"/"profiles.json"
        self.items,self.index,self.notice=cfg.load(self.path)
        self.revision=-1
        self.dirty=False

    @property
    def profile(self): return self.items[self.index]

    def update(self,key,value):
        raw=copy.deepcopy(self.profile)
        obj=raw
        parts=key.split(".")
        for part in parts[:-1]:
            obj=obj[int(part) if isinstance(obj,list) else part]
        obj[int(parts[-1]) if isinstance(obj,list) else parts[-1]]=value
        self.replace(raw)

    def replace(self,p):
        updated=self.items.copy()
        updated[self.index]=p
        self.items=cfg.library(updated)
        self.dirty=True

    def add(self,p):
        self.items=cfg.library([*self.items,p])
        self.index=len(self.items)-1
        self.dirty=True

    def remove(self):
        if len(self.items)==1: raise ValueError("Keep one profile")
        del self.items[self.index]
        self.index=min(self.index,len(self.items)-1)
        self.dirty=True

    def save(self):
        cfg.save(self.path,dict(profiles=self.items,active=self.index))
        self.dirty=False

    def info(self):
        return dict(profile=self.profile,names=[p["profile"] for p in self.items],index=self.index,dirty=self.dirty)
