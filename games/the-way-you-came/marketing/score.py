"""The sound of the trailer: a music box and its wooden copy (made here), and real recordings (sounds/). -> score.wav

The tune does what the dolls do: the box plays a phrase while you walk in, wood plays the same one when your doll does."""
import json, re, subprocess, wave
from pathlib import Path
import numpy as np
from scipy.signal import fftconvolve, butter, sosfilt, resample_poly
from cutlist import BEAT as B, starts
HERE, SR = Path(__file__).resolve().parent, 48000
AT, TOTAL = starts()
N = int(TOTAL * B * SR); dry = np.zeros((N + SR * 5, 2)); wet = np.zeros_like(dry)
rng = np.random.default_rng(3)
hz = lambda m: 440 * 2 ** ((m - 69) / 12)
T = lambda s: np.arange(int(s * SR)) / SR

def put(sig, sec, gain, pan=0., room=.25):
    i = int(sec * SR); sig = sig[:max(0, len(dry) - i)]; a = (pan + 1) * np.pi / 4
    for c, g in ((0, np.cos(a)), (1, np.sin(a))):
        s = sig if sig.ndim == 1 else sig[:, c] * 1.2
        dry[i:i + len(sig), c] += s * gain * g; wet[i:i + len(sig), c] += s * gain * g * room
_c = {}
def rec(name, rate=1., cut=None, low=None):
    k = (name, rate, cut, low)
    if k not in _c:
        f = next((HERE / "sounds").glob(name + ".*"))
        b = subprocess.run(["ffmpeg", "-v", "error", "-i", str(f), "-af", f"asetrate={int(48000 * rate)},aresample=48000" if rate != 1 else "anull", "-ar", "48000", "-ac", "2", "-f", "f32le", "-"], capture_output=True, check=True).stdout
        if rate != 1:  # first to 48 kHz, then slower or faster
            b0 = subprocess.run(["ffmpeg", "-v", "error", "-i", str(f), "-ar", "48000", "-ac", "2", "-f", "f32le", "-"], capture_output=True, check=True).stdout
            x = np.frombuffer(b0, np.float32).reshape(-1, 2); x = resample_poly(x, 100, int(100 * rate), axis=0)
        else: x = np.frombuffer(b, np.float32).reshape(-1, 2)
        x = x / max(1e-6, abs(x).max())
        if cut: x = x[int(cut[0] * SR):int(cut[1] * SR)].copy(); n = min(len(x) // 4, int(.05 * SR)); x[-n:] *= np.linspace(1, 0, n)[:, None]; x[:200] *= np.linspace(0, 1, 200)[:, None]
        if low: x = sosfilt(butter(2, low, "low", fs=SR, output="sos"), x, axis=0)
        _c[k] = x.astype(np.float64)
    return _c[k]
def box(m, long=1.):
    t = T(2.8); f = hz(m)
    s = np.sin(2*np.pi*f*t)*np.exp(-t*2.1/long) + .24*np.sin(2*np.pi*2.002*f*t)*np.exp(-t*4.2) + .12*np.sin(2*np.pi*3.01*f*t)*np.exp(-t*9) + .07*np.sin(2*np.pi*5.42*f*t)*np.exp(-t*24)
    pluck = rng.standard_normal(len(t)) * np.exp(-t * 420) * .10
    return (s + pluck) * np.minimum(1, t / .002) * np.minimum(1, (2.8 - t) / .15)
def wood(m):
    t = T(.9); f = hz(m - 12)
    s = np.sin(2*np.pi*f*t)*np.exp(-t*7.5) + .5*np.sin(2*np.pi*3.93*f*t)*np.exp(-t*24) + .22*np.sin(2*np.pi*9.2*f*t)*np.exp(-t*55)
    k = sosfilt(butter(2, [500, 2600], "band", fs=SR, output="sos"), rng.standard_normal(len(t)) * np.exp(-t * 130)) * 1.1
    return (s + k) * np.minimum(1, t / .0015)
def bass(m, d=.5):
    t = T(d + .3); f = hz(m); ph = 2*np.pi*f*t
    return (np.sin(ph) + .5*np.sin(2*ph)*np.exp(-t*4) + .22*np.sin(3*ph)*np.exp(-t*7)) * np.minimum(1, t / .008) * np.exp(-t * 2.2) * np.clip((d + .3 - t) / .25, 0, 1)
def pad(ms, sec, soft=.8):
    t = T(sec + 1); s = np.zeros((len(t), 2))
    for m in ms:
        for c in (0, 1):
            for det in (-.13, .11): 
                f = hz(m + det * (1 if c else -1)); s[:, c] += np.sin(2*np.pi*f*t + rng.random()*6) + .28*np.sin(4*np.pi*f*t + 1) + .1*np.sin(6*np.pi*f*t)
    return s * (np.clip(t / soft, 0, 1) * np.clip((t[-1] - t) / 1., 0, 1))[:, None] / len(ms)
def thump(deep=46):
    t = T(1.1); f = deep * (1 + 1.6 * np.exp(-t * 28)); return np.sin(2*np.pi*np.cumsum(f)/SR) * np.exp(-t * 4.6) * np.minimum(1, t / .002)

# ------------------------------------------------------------------ the tune: root, third, fifth, a wrong note, fifth, third, second
PH = [(0, 0), (.5, 1), (1, 2), (1.5, 3), (2, 2), (3, 1), (3.5, 4)]
CH = {"Am": (69, 72, 76, 75, 71, 45), "F": (65, 69, 72, 71, 67, 41), "Dm": (62, 65, 69, 68, 64, 38), "C": (72, 76, 79, 78, 74, 48), "G": (67, 71, 74, 73, 69, 43), "E": (64, 68, 71, 70, 66, 40), "CC": (72, 76, 79, 81, 74, 48), "GG": (67, 71, 74, 76, 69, 43)}
def phrase(ins, chord, beat, gain, pan=0., up=0, n=99, room=.3):
    for b, i in PH[:n]: put(ins(CH[chord][i] + up), (beat + b) * B, gain, pan, room)
def pads(chord, beat, beats, gain): c = CH[chord]; put(pad((c[5], c[0] - 12, c[1] - 12, c[2] - 12), beats * B), beat * B, gain, 0, .5)

def music():
    pads("Am", 0, 4, .10); pads("F", 4, 4, .10); pads("C", 8, 4, .11); pads("Am", 12, 12, .085)
    for b, m in ((0, 76), (1.5, 75), (2, 76), (4, 72), (5.5, 71), (6, 72), (8, 79), (8.5, 76), (9, 72), (10, 74), (10.5, 76)): put(box(m), b * B, .22, .1, .5)
    phrase(box, "Am", 12, .30, -.25)                                 # you
    phrase(wood, "Am", 18, .46, .3)                                  # your doll: the same, in wood
    put(bass(45, 1.4), 16 * B, .30); put(bass(45, 1.4), 20 * B, .30)
    pads("F", 24, 4, .11); pads("E", 28, 3.4, .13)
    for k in range(4): phrase(wood, "F", 24 + k * .5, .27, -.6 + k * .4, -(k % 2) * 12, 5)   # four of them
    for b in range(24, 28): put(bass(41), b * B, .42)
    for i in range(12): put(wood([64, 68, 71, 70][i % 4]), (28 + i * .25) * B, .12 + i * .022, (-1) ** i * .5)
    for b in range(28, 31): put(bass(40), b * B, .45)
    # doors: nothing but the box
    for b, m in ((33, 69), (33.5, 72), (34, 76), (34.5, 75), (36, 76)): put(box(m, 1.4), b * B, .20, 0, .8)
    for i, m in enumerate((76, 75, 76, 80)): put(box(m), (38 + i * .5) * B, .16 + i * .03, 0, .6)
    # the fast cuts
    for i, c in enumerate(("Am", "F", "C", "G", "Am", "E")):
        b = 40 + i * 4; r = CH[c][5]; pads(c, b, 4, .11)
        phrase(box, c, b, .24, -.35, 12 if c in ("F", "G", "E") else 0); phrase(wood, c, b + .5, .27, .4)
        for k in range(8): put(bass(r + (12 if k % 4 == 3 else 0), .22), (b + k * .5) * B, .40 if k % 2 == 0 else .24)
        for k in range(4):
            put(rec("chop", 1.25, (0, .25)), (b + k + .5) * B, .10, .25, .2)
            if k % 2 == 0: put(thump(52), (b + k) * B, .42, 0, .1)
    # the dance: major, the wood joins in with the dolls
    for i, c in enumerate(("CC", "GG")):
        b = 64 + i * 4; r = CH[c][5]; pads(c, b, 4, .09); phrase(box, c, b, .30, -.2)
        for k in range(4):
            put(bass(r, .3), (b + k) * B, .46); put(bass(r + 7, .2), (b + k + .5) * B, .26); put(thump(56), (b + k) * B, .30 if i == 0 else .5, 0, .1)
            if i: put(rec("bookPlace2", 1.3, (0, .3)), (b + k + .5) * B, .32, .3, .3); put(rec("chop", 1.5, (0, .2)), (b + k + .5) * B, .16, -.3, .3)
        if i: phrase(wood, c, b, .40, .3); phrase(wood, c, b + .5, .22, -.5, -12)
    # the title, and one more
    pads("Am", 72, 4, .13); pads("F", 76, 4, .11); put(thump(41), 72 * B, .8, 0, .4); put(bass(33, 2.5), 72 * B, .5)
    for i, m in enumerate((57, 64, 69, 72, 76)): put(box(m, 1.8), (72 + i * .06) * B, .2, -.4 + i * .2, .8)
    phrase(box, "Am", 73, .22, .1, 0, 5, .7)
    for b, m in ((77, 72), (77.5, 76), (78, 75)): put(box(m, 1.6), b * B, .18, 0, .8)
    phrase(wood, "Am", 82, .42, .1, 0, 3)                            # it dances: three notes of wood

# ------------------------------------------------------------------ what you hear in the pictures
def steps(shot, first, every, count, gain, wooden, pan=(0, 0), swell=(1, 1)):
    for i in range(count):
        k = i / max(1, count - 1); t = AT[shot] * B + first + i * every
        n = rec(f"footstep0{(i * 3 + 1) % 10}", .92 if wooden else 1.05); g = gain * (swell[0] + (swell[1] - swell[0]) * k)
        put(n, t, g, pan[0] + (pan[1] - pan[0]) * k, .25)
        if wooden: put(rec("bookPlace1", 1.5 + (i % 2) * .15, (0, .18)), t, g * .55, pan[0], .3)
def at(shot, beat, name, gain, rate=1., pan=0., cut=None, room=.3, low=None): put(rec(name, rate, cut, low), (AT[shot] + beat) * B, gain, pan, room)
def pictures():
    w = rec("wind", 1, (2, 32), 1400); e = np.ones(len(w)); n = len(w)
    t = np.arange(n) / SR / B; e = np.interp(t, [0, 1, 7, 9, 14, 24, 40, 41], [0, 1, .7, .22, .16, .12, .10, 0]); put(w * e[:, None], 0, .34, 0, 0)
    w2 = rec("wind", 1, (6, 14), 1400); e = np.interp(np.arange(len(w2)) / SR / B, [0, 1, 10, 12.2], [0, 1, 1, 0]); put(w2 * e[:, None], AT["title"] * B, .26, 0, 0)
    tick = rec("ticking_clock", 1, (0, 7.9)); e = np.interp(np.arange(len(tick)) / SR, [0, .5, 5, 7.9], [0, 1, 1, .6]); put(tick * e[:, None], (AT["you"]) * B, .10, -.5, .3); put(tick[:int(4.4 * SR)] , AT["doors"] * B, .16, .4, .5)
    at("door", 5, "creak2", .20, .85, .1)
    steps("find", .1, .40, 4, .22, False); at("find", 2.75, "cloth2", .5); at("find", 2.9, "clothBelt", .3)
    steps("you", .18, .40, 5, .34, False, (.1, -.4))
    at("doll", .15, "chop", .55, .7, .1); at("doll", .55, "chop", .55, .72, .1)          # the knock before a doll
    at("doll", 1.1, "creaky_door_hinge", .16, 1.1, .1, (0, 1.6)); steps("doll", 1.75, .40, 6, .42, True, (.1, -.4))
    for i, o in enumerate((0, .13, .27)): steps("many", .02 + o, .53, 5, .30, True, (-.4 + i * .4, -.4 + i * .4), (.7, 1.2))
    at("many", 0, "doorClose_4", .5, .7)
    steps("behind", .02, .3, 2, .25, False); steps("behind", .62, .42, 4, .5, True, (0, 0), (.6, 1.3))
    for k in range(3): at("behind", .1 + k * 1.2, "heartbeat_slow_0", .55 + .2 * k, 1.5, 0, (0, .75), .05)
    at("doors", 0, "doorClose_1", .75, .55, 0, None, .9)
    for i, s in enumerate(("mirrors", "sofias", "train", "ceiling", "dark", "hand", "giant")):
        put(thump(44), AT[s] * B, .60, 0, .2); at(s, 0, ("doorClose_1", "bookPlace3", "doorClose_4", "chop", "doorClose_1", "doorOpen_1", "doorClose_4")[i], .42, .8)
    at("train", .3, "metalLatch", .3, .8); [at("train", .4 + k * .5, "metalLatch", .16, 1.1 + .1 * (k % 2), .2) for k in range(5)]
    at("ceiling", .7, "creak3", .5, .6); steps("dark", .2, .42, 4, .3, True, (.5, -.2))
    at("hand", .8, "creak1", .5, .5); at("hand", 1.6, "cloth3", .4, .6); at("hand", 2.2, "creak2", .35, .6)
    at("giant", 0, "creaky_door_hinge", .42, .45, 0, (0, 2.3)); at("giant", 1.5, "thunder", .5, .7, 0, (0, 3), .2, 900)
    at("dance", 0, "cloth1", .2); at("title", 0, "doorClose_1", .8, .6, 0, None, .7)
    at("title", 8.25, "creaky_door_hinge", .34, 1.15, -.1, (0, 1.2)); steps("title", 8.75 * B, .26, 3, .4, True)
    for c, b in (("door", 2), ("doll", 3.6), ("many", .5), ("doors", 3.5), ("sofias", .3), ("dance", 4.2), ("title", .5), ("title", 1.5)): at(c, b, "cloth3", .20, 1.3, -.4, None, .1)

def save(x, path):
    with wave.open(str(path), "wb") as w: w.setnchannels(2); w.setsampwidth(2); w.setframerate(SR); w.writeframes((np.clip(x, -1, 1) * 32767).astype("<i2").tobytes())
def loud(path):
    e = subprocess.run(["ffmpeg", "-hide_banner", "-nostats", "-i", str(path), "-af", "loudnorm=print_format=json", "-f", "null", "-"], capture_output=True, text=True).stderr
    j = json.loads(re.search(r"\{[^{}]*\}\s*$", e[:e.rfind("}") + 1]).group()); return float(j["input_i"]), float(j["input_tp"])
def main():
    music(); pictures()
    t = T(2.2); ir = rng.standard_normal((len(t), 2)) * (np.exp(-t * 3.1) * np.minimum(1, t / .012))[:, None]
    ir = sosfilt(butter(2, [180, 4200], "band", fs=SR, output="sos"), ir, axis=0); ir /= np.sqrt((ir ** 2).sum(0))
    x = dry + .9 * np.stack([fftconvolve(wet[:, c], ir[:, c])[:len(dry)] for c in (0, 1)], 1)
    x = sosfilt(butter(2, 28, "high", fs=SR, output="sos"), x[:N], axis=0)
    # silence before the doors: everything stops with the bang
    x *= np.clip((N - np.arange(N)) / (.5 * SR), 0, 1)[:, None]
    x /= abs(x).max()
    for _ in range(5):
        save(np.tanh(x * 1.0), HERE / "score.wav"); i, tp = loud(HERE / "score.wav"); x *= 10 ** ((-14.5 - i) / 20)
    x = np.tanh(x) * .84; save(x, HERE / "score.wav"); print("score LUFS / true peak:", loud(HERE / "score.wav"), f"{N / SR:.2f} s")
    m = abs(x).max(1); print("level by beat:", " ".join(f"{20*np.log10(np.sqrt((x[int(b*B*SR):int((b+4)*B*SR)]**2).mean())+1e-9):.0f}" for b in range(0, TOTAL, 4)))
if __name__ == "__main__": main()
