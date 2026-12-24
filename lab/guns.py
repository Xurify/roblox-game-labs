"""Sums up the GUN lines of routes-extra/guns: python lab/guns.py <output.log>. Studs and degrees, median (worst)."""
import collections, re, statistics as st, sys

rows = collections.defaultdict(list)
for m in re.finditer(r"GUN ([\d.]+) (\w+) (\w+) start ([\d.]+) server ([\d.]+) line ([\d.]+) barrel ([\d.]+) cross ([\d.]+)", open(sys.argv[1], encoding="utf8", errors="ignore").read()):
    rows[(float(m[1]), m[2], m[3])].append([float(x) for x in m.groups()[3:]])
print(f"{'height':>6} {'where':6} {'gun':9} shots  " + "".join(f"{n:>15}" for n in ("start", "server", "line", "barrel deg", "cross deg")))
for (h, where, gun), r in sorted(rows.items()):
    print(f"{h:6} {where:6} {gun:9} {len(r):5}  " + "".join(f"{st.median(c):7.2f} ({max(c):5.2f})" for c in zip(*r)))
