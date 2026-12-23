import time, dsp, mat
from mat import *
def t(n,f):
    a=time.time(); f(); b=time.time(); f(); print(f"{n:10s} first {b-a:.2f} then {time.time()-b:.3f}", flush=True)
dsp.seed("p")
t("noise",lambda:noise(1,-3)); t("lp",lambda:lp(noise(1),500)); t("svf",lambda:svf(noise(1),500.0))
t("hit",lambda:hit("bar",500,1.5)); t("clang",lambda:clang(500)); t("thud",lambda:thud()); t("boom",lambda:boom()); t("blast",lambda:blast())
t("rain",lambda:metal_rain()); t("crackle",lambda:crackle(1.0)); t("whoosh",lambda:whoosh()); t("creak",lambda:creak(1.0)); t("throat",lambda:throat(.5,(150,120)))
t("room",lambda:dsp.room(noise(1),"hall")); t("finish",lambda:dsp.finish(noise(1)*ad(1))); t("loud",lambda:dsp.loud(noise(1)))
