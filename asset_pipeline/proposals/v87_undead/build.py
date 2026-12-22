"""Builds the 14 undead and the 4 new passengers with the method of
../v79_cast (rings, own shells for hair and hats, one skeleton).
Run: /opt/assetpipe/venv/bin/python build.py OUT [names]"""
import os, sys, runpy
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "..", "v79_cast"))
import importlib.util
def load(name, path):
    sp = importlib.util.spec_from_file_location(name, path); m = importlib.util.module_from_spec(sp); sys.modules[name] = m; sp.loader.exec_module(m); return m
undead_anim = load("undead_anim", os.path.join(HERE, "undead_anim.py"))
new = load("undead_figures", os.path.join(HERE, "figures.py"))
import build_cast as bc
bc.FIG.clear(); bc.FIG.update(new.F)
bc.CAST.clear(); bc.CAST.update(new.load())
bc.BACK.update(new.BACK)
bc.UNDEAD = new.UNDEAD
if __name__ == "__main__":
    bc.main()
