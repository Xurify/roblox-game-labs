"""Mixes the sounds of the bus game outside of Roblox, the way SoundKit does it, to answer two questions nobody can hear in the lab:

python lab/sound_hear.py nobody-got-on ladder           how loud is every name, bus and passengers on one scale? (loudest 80 ms)
python lab/sound_hear.py nobody-got-on mask lab/out/RUN  can the important small sounds be heard over what played in that run?
python lab/sound_hear.py nobody-got-on wav NAME ...     writes lab/out/hear/NAME.wav, to look at (or to listen to)

Loudness is weighted like the ear hears it. 0 dB here = -20 dBFS = "1" in the recipes.
"Heard over it" compares in 21 bands as wide as the ear's: a small sound is heard when it sticks out in at least one of them."""
import json, os, re, subprocess, sys
import numpy as np
from scipy import signal
import sound_draw as draw

HERE = os.path.dirname(os.path.abspath(__file__))
R = draw.RATE
HIGH = signal.butter(2, 90 / (R / 2), "high", output="sos")
SHELF = signal.butter(1, 1500 / (R / 2), "high", output="sos")
rng = np.random.default_rng(7)
_waves = {}


def weigh(w):
    x = signal.sosfilt(HIGH, w)
    return x + 0.58 * signal.sosfilt(SHELF, x)


def db(x):
    return 20 * np.log10(np.maximum(x, 1e-7))


def loud(w, ms=80):
    n = int(R * ms / 1000)
    x = np.concatenate([weigh(w), np.zeros(n)])
    return float(np.sqrt(signal.fftconvolve(x ** 2, np.ones(n) / n, "same").clip(1e-14).max()))


def dump(game):
    lune = os.path.expanduser(r"~\.rokit\bin\lune.exe")
    r = subprocess.run([lune, "run", os.path.join(HERE, "sound_dump.luau"), "games/" + game], cwd=os.path.dirname(HERE), capture_output=True, text=True, encoding="utf8")
    if r.returncode:
        sys.exit(r.stderr[-800:])
    return json.loads(r.stdout)


def wave(i):
    if i not in _waves:
        _waves[i] = draw.load(i)
    return _waves[i]


def passes(w, low=None, high=None):
    if low and high:
        return signal.sosfilt(signal.butter(1, [min(high, low * 0.9) / (R / 2), min(low, 11500) / (R / 2)], "band", output="sos"), w)
    if low and low < 11500:
        return signal.sosfilt(signal.butter(2, low / (R / 2), "low", output="sos"), w)
    if high:
        return signal.sosfilt(signal.butter(2, high / (R / 2), "high", output="sos"), w)
    return w


def cut(take, layer, pitch):
    """one layer of a recipe as it comes out of its player"""
    i, start, long, level = take
    long = min(long, layer.get("cut") or 99)
    w = wave(int(i))[int(start * R):int((start + long) * R)]
    k = pitch * (layer.get("pitch") or 1)
    if len(w) < 40:
        return np.zeros(1)
    w = np.interp(np.arange(0, len(w) - 1, k), np.arange(len(w)), w)
    low = layer.get("low") or (20000 / 2 ** (layer["dull"] / 4) if layer.get("dull") else None)
    w = passes(w, low, layer.get("high"))
    t = np.arange(len(w)) / R
    e = np.ones(len(w))
    if layer.get("rise"):
        e = np.minimum(e, t / layer["rise"])
    fall = layer.get("fall", 0.05)
    if fall:
        e = np.minimum(e, (len(w) / R - t) / fall)
    return w * e * min(level * (layer.get("vol") or 1), 10)


def render(book, name, pick=None, pitch=1.0):
    r = book["recipes"][name]
    parts = []
    for l in r["layers"]:
        if l.get("chance") and pick is not None and pick % 4:
            continue
        list_ = book["cuts"][l["s"]]
        take = list_[(pick if pick is not None else rng.integers(len(list_))) % len(list_)]
        parts.append((int((l.get("at") or 0) * R), cut(take, l, pitch)))
    n = max(a + len(w) for a, w in parts)
    out = np.zeros(n)
    for a, w in parts:
        out[a:a + len(w)] += w
    return out


def ladder(d):
    rows = []
    for title in ("bus", "folk"):
        b = d[title]
        for name in b["recipes"]:
            most = max(len(b["cuts"][l["s"]]) for l in b["recipes"][name]["layers"])
            v = [render(b, name, k) for k in range(most)]
            l = [db(loud(w)) + 20 for w in v]
            rows.append((float(np.mean(l)), min(l), max(l), title, name, b["recipes"][name].get("group", "world"), max(len(w) for w in v) / R))
    rows.sort(reverse=True)
    for m, a, z, title, name, group, long in rows:
        print("%6.1f dB  (%5.1f to %5.1f) %-4s %-6s %-16s %.2f s %s" % (m, a, z, title, group, name, long, "SPREAD" if z - a > 7 else ""))


# ------------------------------------------------------------------ what covers what
EDGES = np.array([60, 120, 200, 300, 400, 510, 630, 770, 920, 1080, 1270, 1480, 1720, 2000, 2320, 2700, 3150, 3700, 4400, 5300, 6400, 9500, 11900])


def bands(w, size=2048, hop=480):
    """energy in every band of the ear, every 20 ms, in dB"""
    x = weigh(np.concatenate([w, np.zeros(size)]))
    f, t, s = signal.stft(x, R, nperseg=size, noverlap=size - hop, boundary=None)
    p = np.abs(s) ** 2
    e = np.stack([p[(f >= a) & (f < b)].sum(0) for a, b in zip(EDGES, EDGES[1:])])
    # a loud band also covers its neighbours above a little
    out = e.copy()
    for i in range(1, len(e)):
        out[i] = np.maximum(out[i], out[i - 1] * 10 ** -1.5)
    return 10 * np.log10(e + 1e-14), 10 * np.log10(out + 1e-14)


def out_of(small, bed):
    """by how many dB the small sound sticks out of the bed in its best band, for the best 60 ms"""
    s, _ = bands(small)
    _, b = bands(bed)
    cover = np.median(b, 1)[:, None]
    d = s - cover
    best = np.sort(d.max(0))[::-1]
    return float(best[min(2, len(best) - 1)]), int(EDGES[int(d.max(1).argmax())])


def curve(dist, reach):
    return float(np.clip(1 - max(dist - 4, 0) / reach, 0, 1) ** 1.5)


# where the beds stand (Night.luau) and which filter they carry; None = no place
BEDS = {
    "motor": ((0, 1, -23), 60, None, "cabin"), "exhaust": ((3, -1.2, 26), 130, None, "out"), "wheels": ((0, -2.2, None), 120, None, "out"),
    "rattle": (None, 0, 3200, "cabin"), "windows": (None, 0, 5000, "cabin"), "rainroof": (None, 0, 7000, "cabin"), "wind": (None, 0, 2600, "cabin"),
    "rainground": (None, 0, None, "out"), "gusts": (None, 0, None, "out"), "sea": (None, 0, None, "out"), "fields": (None, 0, None, "out"),
    "crickets": (None, 0, None, "out"), "hall": (None, 0, 420, "out"),
}


def bed(d, levels, ear, wall=(0.4, 700), turn=1.0, speed=1.0, seconds=4):
    """what somebody hears who sits at `ear` in the bus, from the levels of the beds"""
    total = np.zeros(int(seconds * R))
    for name, v in levels.items():
        if name not in BEDS or v < 1e-3:
            continue
        at, reach, low, where = BEDS[name]
        i, a, z, over, level = d["bus"]["loops"][name]
        w = wave(int(i))
        k = turn if name == "motor" else turn * 0.97 if name == "exhaust" else 0.7 + 0.34 * speed if name == "wheels" else 1
        s = int((a + 1) * R)
        need = int(seconds * k * R) + 2
        w = np.resize(w[s:int(z * R)], need) if len(w) > s else np.zeros(need)
        w = np.interp(np.arange(len(total)) * k, np.arange(need), w)
        if name == "motor":
            low = 3400 - 2500 * np.clip((ear[2] + 17) / 40, 0, 1)
        g = v * level
        if at:
            p = (at[0], at[1], ear[2] if at[2] is None else at[2])
            g *= curve(np.linalg.norm(np.subtract(p, ear)), reach)
        w = passes(w, low)
        if where == "out":
            w = passes(w * wall[0], wall[1])
        total += w * g
    return total


def mask(d, run):
    import sound_chart
    rows, shots, scenes, _ = sound_chart.read(run)
    # the fullest quarter seconds of driving, inside
    ride = [r for r in rows if r.get("phase") == "road" and r.get("cabin_ear", 0) > 0.9 and r.get("speed", 0) > 0.9]
    if not ride:
        sys.exit("no driving in that run")
    kinds = {}
    for r in ride:
        k = "sea" if "sea" in r["beds"] else "rain" if "rainroof" in r["beds"] else "wires" if "crickets" in r["beds"] or "fields" in r["beds"] else "paper"
        kinds.setdefault(k, []).append(r)
    stand = [r for r in rows if r.get("phase") == "stop" and r.get("cabin_ear", 0) > 0.9]
    if stand:
        kinds["standing"] = stand
    seat = lambda row, side: (-4.2 if side == "L" else 4.2, 4.2, [-9, -2.5, 4, 10.5, 17][row - 1])
    ears = {"at the wheel": (-3.6, 6.2, -17), "in the middle": (0, 5, 3)}
    tests = [("bus", "cup_ring", 1), ("bus", "breath", 1), ("bus", "creak", 1), ("folk", "ask_moth", 1), ("folk", "cold_lantern", 1), ("bus", "near", 0), ("bus", "blink", 0),
             ("bus", "badge_in", 0), ("bus", "map_lamp", 0), ("bus", "counter_turn", 0), ("bus", "coin", 0)]
    print("dB above everything else, in the best band (under 0 it is lost, over 6 it is clear); row 1 is near the driver, row 5 the back row")
    for k, list_ in kinds.items():
        names = {n for r in list_ for n in r["beds"]}
        lev = {n: float(np.percentile([r["beds"].get(n, (0,))[0] for r in list_], 70)) for n in names}
        turn = float(np.median([r["turn"] for r in list_]))
        speed = float(np.median([r.get("speed", 0) for r in list_]))
        for who, ear in ears.items():
            b = bed(d, lev, ear, turn=turn, speed=speed)
            line = []
            for book, name, placed in tests:
                r = d[book]["recipes"].get(name)
                if not r:
                    continue
                got = []
                for row in ([1, 3, 5] if placed else [0]):
                    g = curve(np.linalg.norm(np.subtract(seat(row, "L"), ear)), r.get("reach", 60)) if placed else 1
                    v, hz = out_of(render(d[book], name, 0) * g, b)
                    got.append("%.0f" % v)
                line.append(name + " " + "/".join(got))
            print("%-9s %-14s bed %.0f dB | %s" % (k, who, db(np.sqrt(np.mean(weigh(b) ** 2))) + 20, "  ".join(line)))


def main():
    sys.path.insert(0, HERE)
    d = dump(sys.argv[1])
    what = sys.argv[2]
    ids = sorted({str(int(c[0])) for b in ("bus", "folk") for g in d[b]["cuts"].values() for c in g})
    gone = [i for i in ids if not os.path.exists(os.path.join(draw.OUT, i + ".npy"))]
    if gone:
        subprocess.run([sys.executable, os.path.join(HERE, "sound_look.py"), "--seconds", "76", *gone])
    if what == "ladder":
        ladder(d)
    elif what == "mask":
        mask(d, sys.argv[3])
    else:
        from scipy.io import wavfile
        os.makedirs(os.path.join(HERE, "out", "hear"), exist_ok=True)
        for n in sys.argv[3:]:
            b = d["bus"] if n in d["bus"]["recipes"] else d["folk"]
            w = render(b, n, 0)
            p = os.path.join(HERE, "out", "hear", n + ".wav")
            wavfile.write(p, R, (np.clip(w, -1, 1) * 32767).astype(np.int16))
            print(p)


if __name__ == "__main__":
    main()
