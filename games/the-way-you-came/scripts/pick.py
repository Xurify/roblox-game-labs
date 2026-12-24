"""Reads what scripts/seeds.luau printed and lists the seeds that pass the gates of design section 2, best first.
python scripts/pick.py <files...>"""
import re, sys
rows = []
for f in sys.argv[1:]:
    for l in open(f):
        m = re.match(r"(\d+) seed (\d+) try (\d+) len (\d+) score ([\d.inf]+)", l)
        if not m or "STUCK" in l: continue
        d = {h: dict(c=int(c), w=float(w), g=float(g), do=float(do), sec=int(sec)) for h, c, w, g, do, sec in re.findall(r"\| (\w+) caught (\d+)% wait ([\d.]+) gate ([\d.]+) door ([\d.]+) sec (\d+)", l)}
        r, w, c, s = d["right"], d["wait"], d["clumsy"], d["slow"]
        if (r["c"] >= 45 or m[1] == "1") and w["c"] == 0 and w["w"] <= 3.6 and c["c"] <= 17 and s["c"] <= 17 and float(m[5]) < 5:
            rows.append((round(c["c"] + s["c"] + w["w"] * 2 + w["do"] + c["w"] + w["g"] * .5, 1), f"{m[1]}:{m[2]}", "try", int(m[3]), "len", int(m[4]), "wait", w["w"], "gate", w["g"], "door", w["do"], "sec", w["sec"]))
rows.sort()
for r in rows[:9]: print(*r)
