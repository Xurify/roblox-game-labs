"""python scripts/fair.py [nights]: the fairness numbers of docs/design.md, six processes at once."""
import subprocess, sys, os
N = sys.argv[1] if len(sys.argv) > 1 else "300"
here = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
lune = os.path.expanduser("~/.rokit/bin/lune.exe")
ps = [subprocess.Popen([lune, "run", "scripts/fair", str(i), "6", N], cwd=here, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True) for i in range(6)]
sums = {}
for p in ps:
    out = p.communicate()[0]
    if p.returncode: print(out[-900:])
    for ln in out.splitlines():
        f = ln.split("|")
        if len(f) < 3: continue
        d = sums.setdefault(int(f[0]), {"name": f[1]})
        for kv in f[2:]:
            k, v = kv.split("="); v = float(v)
            d[k] = max(d.get(k, 0), v) if k == "idle" else d.get(k, 0) + v
print(f"{'':26}{'home%':>6}{'people':>7}{'pay':>6}{'right':>6}{'wrong':>6}{'met':>5}{'cares':>6}{'lost wants':>11}{'bumps':>6}{'mood':>6}{'min':>5}{'idle':>5}{'unfair':>7}")
for c in sorted(sums):
    d = sums[c]; n = d["n"]
    a = lambda k: d[k] / n
    print(f"{d['name']:26}{a('won')*100:6.0f}{a('home'):7.1f}{a('earned'):6.0f}{a('right'):6.2f}{a('wrong'):6.2f}{a('met'):5.1f}{a('cares'):6.1f}{a('expired'):11.1f}{a('bumps'):6.1f}{a('mood'):6.2f}{a('seconds')/60:5.1f}{d['idle']:5.1f}{d['unfair']:7.0f}")
