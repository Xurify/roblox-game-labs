"""The Bus Game without Studio: simulated crews play whole trips with the real rules, and two versions stand side by side.

python lab/crews.py <runs> <folder of the game> [folder of the version before]   -> a table in Markdown
What it cannot see: anything on the screen, the sounds, and whether it is fun.
"""
import os, shutil, subprocess, sys

RUNS = sys.argv[1]
HEADS = ["finished", "lost to storm", "lost to courage", "caught a run", "wrong box a trip", "min a trip", "coins a trip"]


def play(folder):
    lune = shutil.which("lune") or os.path.expanduser("~/.rokit/bin/lune")
    parts = os.cpu_count() or 4
    ps = [
        subprocess.Popen([lune, "run", "scripts/fair", str(i), str(parts), RUNS], cwd=folder, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True)
        for i in range(parts)
    ]
    sums, bad = {}, ""
    for p in ps:
        out = p.communicate()[0]
        if p.returncode:
            bad = bad or out[-1500:]
        for line in out.splitlines():
            f = line.split("|")
            if len(f) < 3 or not f[0].isdigit():
                continue
            d = sums.setdefault(f[1], {})
            for kv in f[2:]:
                k, v = kv.split("=")
                d[k] = d.get(k, 0) + float(v)
    if bad or not sums:
        sys.exit(f"the crews could not play in {folder}:\n{bad or 'no result'}")
    return {name: row(d) for name, d in sums.items()}


def row(d):
    n, trips = d["n"], max(d["tripsN"], 1)
    g = lambda k: d.get(k, 0)
    return [
        f"{g('done') / n:.0%}", f"{g('storm') / n:.0%}", f"{g('scared') / n:.0%}", f"{g('caught') / n:.2f}",
        f"{g('wrong') / trips:.2f}", f"{(g('sec') + g('first')) / trips / 60:.1f}", f"{g('coins') / trips:.0f}",
    ]


now = play(sys.argv[2])
before = play(sys.argv[3]) if len(sys.argv) > 3 else None
print(f"### Simulated crews, {RUNS} runs each\n")
print("| crew | " + " | ".join(HEADS) + " |\n|---|" + "---|" * len(HEADS))
for name, new in now.items():
    old = (before or {}).get(name, new)
    print(f"| {name} | " + " | ".join(b if a == b else f"{a} → **{b}**" for a, b in zip(old, new)) + " |")
if before:
    print("\nBold: different from the version before." if before != now else "\nNo difference from the version before.")
