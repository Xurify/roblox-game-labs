"""python scripts/fair.py [runs] [part of a name]: the table of docs/design.md, played by simulated crews. Three processes, low priority."""
import subprocess, sys, os
N = sys.argv[1] if len(sys.argv) > 1 else "300"
ONLY = sys.argv[2] if len(sys.argv) > 2 else ""
P = 3
here = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
lune = os.path.expanduser("~/.rokit/bin/lune.exe")
low = getattr(subprocess, "IDLE_PRIORITY_CLASS", 0)
ps = [subprocess.Popen([lune, "run", "scripts/fair", str(i), str(P), N, ONLY], cwd=here, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True, creationflags=low) for i in range(P)]
sums = {}
for p in ps:
    out = p.communicate()[0]
    if p.returncode: print(out[-1500:])
    for ln in out.splitlines():
        f = ln.split("|")
        if len(f) < 3: continue
        d = sums.setdefault(int(f[0]), {"name": f[1]})
        for kv in f[2:]:
            k, v = kv.split("="); v = float(v)
            d[k] = max(d.get(k, 0), v) if k in ("gap", "dead") else d.get(k, 0) + v
cols = ["done%", "trips", "float%", "storm%", "scare%", "min", "first", "lead", "caught", "boxed%", "hunt%", "wrong", "gave%", "curls", "slow%", "dng.x%", "jobs%", "few%", "many%", ">8s", "gap", "crowd", "dead", "coins", "box90", "b30", "low", "mugs", "songs", "free1", "free2", "free3", "free4"]
print(f"{'':24}" + "".join(f"{c:>7}" for c in cols))
for c in sorted(sums):
    d = sums[c]; n = d["n"]; g = lambda k: d.get(k, 0)
    t = max(g("tripsN"), 1); jobs = max(g("few") + g("good") + g("many"), 1)
    v = [g("done")/n*100, g("trips")/n, g("float")/n*100, g("storm")/n*100, g("scared")/n*100, g("sec")/max(g("secN"),1)/60, g("first")/max(g("firstN"),1)/60, g("lead")/max(g("trips"),1),
         g("caught")/n, g("boxed")/max(g("aliens"),1)*100, g("hunts")/t*100, g("wrong")/t, g("gave")/max(g("wants"),1)*100, g("curls")/t, g("slowUp")/max(g("curls"),1)*100, g("dangersWrong")/max(g("dangers"),1)*100,
         g("good")/jobs*100, g("few")/jobs*100, g("many")/jobs*100, g("gaps")/t, g("gap"), g("crowd")/t, g("dead"), g("coins")/t, g("box90")/n*100, g("board")/n*100, g("low")/t, g("mugs")/t, g("songs")/t] + [g(f"free{i}")/max(g(f"try{i}"),1)*100 for i in (1,2,3,4)]
    print(f"{d['name']:24}" + "".join(f"{x:7.1f}" if abs(x) < 100 and x != int(x) else f"{x:7.0f}" for x in v))
