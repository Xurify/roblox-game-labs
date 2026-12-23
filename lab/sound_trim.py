"""Measures every cut and loop of a game's sound library and writes the level that makes them all equally loud.
python lab/sound_trim.py nobody-got-on            fetches what is missing, rewrites the last number of every line, writes docs/sounds.md
Loudness is weighted like the ear hears it (little bass, a bit more treble). A cut counts by its loudest 80 ms, a loop by all of it.
It also says when a cut starts too late or in the middle of something loud."""
import json, os, re, subprocess, sys
import numpy as np
from scipy import signal
import sound_draw as draw

HERE = os.path.dirname(os.path.abspath(__file__))
GAME = os.path.join(HERE, "..", "games", sys.argv[1])
LIB = os.path.join(GAME, "src/client/Sounds/Library.luau")
AIM = 0.1  # -20 dB
R = draw.RATE
HIGH = signal.butter(2, 90 / (R / 2), "high", output="sos")
SHELF = signal.butter(1, 1500 / (R / 2), "high", output="sos")


def weigh(w):
    x = signal.sosfilt(HIGH, w)
    return x + 0.58 * signal.sosfilt(SHELF, x)


src = open(LIB, encoding="utf8").read()
ids = list(dict.fromkeys(re.findall(r"\{ (\d{7,}),", src)))
missing = [i for i in ids if not os.path.exists(os.path.join(draw.OUT, i + ".json"))]
if missing:
    print("fetching", len(missing))
    subprocess.run([sys.executable, os.path.join(HERE, "sound_look.py"), "--seconds", "76", *missing])
rows, bad = [], []


def level(m):
    i, s, l, tail = m[1], float(m[2]), float(m[3]), m[4]
    loop = tail.count(",") == 1
    w = weigh(draw.load(i))
    if not len(w):
        bad.append(f"{i} does not load")
        return m[0]
    if loop:
        part = w[int(s * R):int(l * R)]
        r = draw.rms(part, 400)
        loud = float(np.sqrt(np.mean(r ** 2)))
        hit = 0
    else:
        part = w[int(s * R):int((s + l) * R)]
        r = np.sqrt(signal.fftconvolve(part ** 2, np.ones(int(.08 * R)) / int(.08 * R), "same").clip(1e-12))
        loud = float(r.max())
        r5 = draw.rms(part, 5)
        hit = float(np.argmax(r5 > r5.max() * 0.25)) * 0.005
        before = w[max(0, int((s - 0.02) * R)):int(s * R)]
        if len(before) and np.abs(before).max() > np.abs(part).max() * 0.3:
            bad.append(f"{i} at {s}: starts in the middle of something")
        if hit > 0.09:
            bad.append(f"{i} at {s}: silent for {hit:.2f} s")
        if len(part) < l * R * 0.98:
            bad.append(f"{i} at {s}: longer than the recording ({len(draw.load(i)) / R:.2f} s)")
    trim = AIM / max(loud, 1e-5)
    rows.append((i, s, l, loop, loud, trim, hit))
    return "{ " + f"{i}, {m[2]}, {m[3]}, " + (tail.split(",")[0].strip() + ", " if loop else "") + f"{trim:.2f}" + " }"


PART = r"\{ (\d{7,}), ([\d.]+), ([\d.]+), ([\d., ]+) \}"
# the passengers keep their own list, but on the same scale
FOLK = os.path.join(GAME, "src/client/Folk/Sounds.luau")
if os.path.exists(FOLK):
    old = open(FOLK, encoding="utf8").read()
    far = [i for i in dict.fromkeys(re.findall(r"\{ (\d{7,}),", old)) if not os.path.exists(os.path.join(draw.OUT, i + ".json"))]
    if far:
        subprocess.run([sys.executable, os.path.join(HERE, "sound_look.py"), "--seconds", "76", *far])
    levelled = re.sub(PART, level, old)
    if levelled != old:
        open(FOLK, "w", encoding="utf8", newline="\n").write(levelled)
    rows.clear()
new = re.sub(PART, level, src)
if new != src:
    open(LIB, "w", encoding="utf8", newline="\n").write(new)
for b in bad:
    print("LOOK AT", b)
known = draw.names(ids)
# which name uses which group
rec = "".join(open(os.path.join(GAME, "src/client/Sounds", f), encoding="utf8").read() for f in ("Recipes.luau", "Places.luau") if os.path.exists(os.path.join(GAME, "src/client/Sounds", f)))
used = {}
for m in re.finditer(r"\n\t([\w]+) = \{(.*?)\n\t\}|\n\t([\w]+) = \{(.*)\},?\n", rec, re.S):
    name, body = (m[1], m[2]) if m[1] else (m[3], m[4])
    for g in re.findall(r's = "(\w+)"', body):
        used.setdefault(g, [])
        if name not in used[g]:
            used[g].append(name)
md = open(os.path.join(GAME, "docs/sounds.md"), encoding="utf8").read() if os.path.exists(os.path.join(GAME, "docs/sounds.md")) else ""
head = md.split("<!-- table -->")[0] if "<!-- table -->" in md else "# Sounds\n\n"
out = [head.rstrip() + "\n", "<!-- table -->", "", "Written by `python lab/sound_trim.py nobody-got-on`. Loudness is before levelling.", "",
       "| Group | Heard in | Asset | Name | By | Used part | Loudness |", "|---|---|---|---|---|---|---|"]
group = {}
for m in re.finditer(r"\n\t(\w+) = \{(.*?)(?=\n\t\w+ = \{|\n\} ::)", new, re.S):
    group[m[1]] = re.findall(r"\{ (\d{7,}), ([\d.]+), ([\d.]+)", "{" + m[2]) or [re.search(r"(\d{7,}), ([\d.]+), ([\d.]+)", m[2]).groups()]
facts = {(r[0], r[1]): r for r in rows}
for g, cuts in group.items():
    for i, s, l in cuts:
        r = facts.get((i, float(s)))
        if not r:
            continue
        n = known.get(i, ["?", "?", 0, ""])
        part = f"{float(s):.2f} to {float(l):.2f} s, again and again" if r[3] else f"{float(s):.2f} s, {float(l):.2f} s long"
        where = "all the time, by itself" if r[3] else ", ".join(used.get(g, ["-"]))
        out.append(f"| {g} | {where} | [{i}](https://create.roblox.com/store/asset/{i}) | {n[0]} | {n[1]} | {part} | {20 * np.log10(r[4]):.0f} dB |")
open(os.path.join(GAME, "docs/sounds.md"), "w", encoding="utf8", newline="\n").write("\n".join(out) + "\n")
odd = sorted({known.get(i, ["", "?"])[1] for i in ids} - {"ProSoundEffects", "APMOfficial"})
print(len(ids), "recordings,", len(rows), "cuts and loops; biggest level", max(r[5] for r in rows), "; other creators:", odd)
print("groups nobody uses:", [g for g in group if g not in used and not facts[(group[g][0][0], float(group[g][0][1]))][3]])
print("groups that do not exist:", [g for g in used if g not in group])
