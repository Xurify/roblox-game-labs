"""Rewrites what is known about the recordings of a game from its one table of numbers.
python lab/sound_sheet.py [scrap-titans]
Reads src/client/Sounds.luau, measures any recording not measured yet (hidden Studio, silent), then writes
src/client/SoundFacts.luau (where to start each one and how loud it is) and docs/sounds.md."""
import json, os, re, subprocess, sys, urllib.request

HERE = os.path.dirname(os.path.abspath(__file__))
game = sys.argv[1] if len(sys.argv) > 1 else "scrap-titans"
G = os.path.join(HERE, "..", "games", game)
src = open(os.path.join(G, "src/client/Sounds.luau"), encoding="utf8").read()
takes_src, cues_src = src.split("Sounds.Cues = {", 1)
takes = {m[1]: [int(x) for x in re.findall(r"\d{6,}", m[2])] for m in re.finditer(r"\n\t(\w+) = \{([^}]*)\}", takes_src.split("Sounds.Takes = {", 1)[1])}
ids = sorted({i for t in takes.values() for i in t})
subprocess.run([sys.executable, os.path.join(HERE, "sound_bench.py"), *map(str, ids)], check=True, capture_output=True)
facts = json.load(open(os.path.join(HERE, "sounds.json")))
info = {}
for at in range(0, len(ids), 40):
    url = "https://apis.roblox.com/toolbox-service/v1/items/details?assetIds=" + ",".join(map(str, ids[at:at + 40]))
    for d in json.load(urllib.request.urlopen(urllib.request.Request(url, headers={"User-Agent": "Mozilla/5.0"}), timeout=20))["data"]:
        info[d["asset"]["id"]] = (d["asset"]["name"].strip(), d["creator"]["name"])

SLOW = 0.12  # a hit that takes longer than this to arrive is started later, just before its peak
LONG = {"engine", "birds", "water", "garageMusic", "fightMusic", "win", "lose", "horn", "horn2", "crank", "spray", "winch", "wrench", "servo"}
long_ids = {i for k in LONG for i in takes.get(k, [])}
rows = []
for i in ids:
    f = facts.get(str(i), {})
    if f.get("dead") or "len" not in f:
        print("DOES NOT LOAD", i)
        continue
    start = f["first"]
    if i not in long_ids and f["hit"] - f["first"] > SLOW:
        start = f["hit"] - 0.08
    start = 0 if i in long_ids and f["len"] > 12 else max(0, start - 0.02)
    top = f["top"]
    w = re.search(r"mean=([\d.]+)", f.get("whole", ""))
    if w:  # long ones are levelled on their average, not on one loud moment
        top = float(w[1])
    rows.append((i, start, top, f["len"]))
out = "--!strict\n-- Written by lab/sound_sheet.py from measurements; do not edit. For each recording: where its sound starts\n"
out += "-- (seconds), how loud its loudest moment is (0 to 1), and its length.\nreturn {\n"
out += "".join(f"\t[{i}] = {{ {s:.2f}, {t:.3f}, {l:.2f} }},\n" for i, s, t, l in rows) + "} :: { [number]: { number } }\n"
open(os.path.join(G, "src/client/SoundFacts.luau"), "w", encoding="utf8", newline="\n").write(out)

uses = {}
for m in re.finditer(r'\n\t\[?"?(\w+)"?\]? = \{(.*?)(?=\n\t\[?"?\w+"?\]? = \{|\n\} ::)', cues_src, re.S):
    for t in re.findall(r'take = "(\w+)"', m[2]):
        uses.setdefault(t, [])
        if m[1] not in uses[t]:
            uses[t].append(m[1])
by = {r[0]: r for r in rows}
md = ["# Sounds", "", "Written by `python lab/sound_sheet.py` from `src/client/Sounds.luau`. To swap a sound, change its number there and run that again.",
      "Every recording is from Roblox's own audio library, by ProSoundEffects or APM Music.", "",
      "Attack is the time from the first sound to the loudest moment. Loudness is the loudest moment before levelling, 0 to 1.", "",
      "| Used for | Group | Asset | Name | Creator | Length | Attack | Loudness |", "| --- | --- | --- | --- | --- | --- | --- | --- |"]
for t, lst in takes.items():
    for i in dict.fromkeys(lst):
        f = facts.get(str(i), {})
        n, c = info.get(i, ("?", "?"))
        md.append(f"| {', '.join(uses.get(t, ['plays all the time']))} | {t} | {i} | {n} | {c} | {f.get('len', 0):.1f} s | {max(0, f.get('hit', 0) - f.get('first', 0)):.2f} s | {f.get('top', 0):.2f} |")
os.makedirs(os.path.join(G, "docs"), exist_ok=True)
open(os.path.join(G, "docs/sounds.md"), "w", encoding="utf8", newline="\n").write("\n".join(md) + "\n")
bad = [i for i in ids if info.get(i, ("", ""))[1] not in ("ProSoundEffects", "APMOfficial")]
print(len(ids), "recordings,", len(rows), "load; other creators:", bad)
unused = [t for t in takes if t not in uses and t not in ("engine", "birds", "water", "garageMusic", "fightMusic")]
print("groups no cue uses:", unused, " cues asking for a missing group:", [t for t in uses if t not in takes])
