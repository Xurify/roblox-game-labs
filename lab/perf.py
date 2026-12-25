"""Frame budget: plays a route and reports how many milliseconds each part of a frame takes. The goal is 240 FPS: 4.17 ms.

  python lab/perf.py <slug> [<slug> ...] [--builds DIR] [--out DIR] [--seconds 110] [--routes DIR]

Runs one Studio at a time: several perf.py take turns, and --wait N waits up to N seconds for other test Studios (playtest.py, lab.py).
A busy PC makes the times useless; the report says so when another Studio was running.
Writes <out>/<slug>/perf.txt and perf.json. Exit code = number of games over budget.
"""
import argparse, contextlib, json, msvcrt, os, re, subprocess, sys, time
import psutil

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from playtest import ROOT, SLUGS, WRAP

BUDGET = 1000 / 240


def others():
    """Test Studios of every checkout on this PC, not only this one."""
    n = 0
    for p in psutil.process_iter(["name", "cmdline"]):
        if (p.info["name"] or "").startswith("RobloxStudio") and "\\lab\\work\\" in " ".join(p.info["cmdline"] or []).replace("/", "\\").lower():
            n += 1
    return n


class Turn:
    """One measured play at a time, whoever asks: a lock file shared by every perf.py on this PC."""

    def __enter__(self):
        self.f = open(os.path.join(HERE, "perf.lock"), "a+")
        while True:
            try:
                self.f.seek(0)
                msvcrt.locking(self.f.fileno(), msvcrt.LK_NBLCK, 1)
                return self
            except OSError:
                time.sleep(1)

    def __exit__(self, *_):
        self.f.seek(0)
        msvcrt.locking(self.f.fileno(), msvcrt.LK_UNLCK, 1)
        self.f.close()


def play(slug, a):
    with Turn() if not a.busy else contextlib.nullcontext():  # count-only runs may overlap
        end = time.time() + a.wait
        while not a.busy and others() and time.time() < end:
            time.sleep(1)
        d, _ = measure(slug, a)
        d["others"] = others()
        t = card(d)
        if d["others"]:
            t = f"OTHER STUDIOS ({d['others']}) WERE RUNNING: only the counts are valid\n" + t
        open(os.path.join(a.out, slug, "perf.txt"), "w", encoding="utf8").write(t)
        return d, t


def measure(slug, a):
    out = os.path.join(a.out, slug)
    os.makedirs(out, exist_ok=True)
    place = os.path.join(a.builds, slug + ".rbxl") if a.builds else os.path.join(ROOT, "games", slug, "build", slug + ".rbxl")
    read = lambda p: open(p, encoding="utf8").read()
    wrap = os.path.join(out, "_perf.luau")
    open(wrap, "w", encoding="utf8").write(WRAP % (read(os.path.join(HERE, "perf.luau")).replace("PICTURES = false", "PICTURES = true" if a.pictures else "PICTURES = false", 1), read(os.path.join(a.routes, slug + ".luau")), a.seconds - 20))
    r = subprocess.run([sys.executable, os.path.join(HERE, "lab.py"), place, out, "--driver", wrap, "--seconds", str(a.seconds)] + (["--device", a.device] if a.device else []),
                       capture_output=True, text=True, encoding="utf8", errors="replace", timeout=a.seconds + 600)
    p = os.path.join(out, "output.log")
    log = open(p, encoding="utf8", errors="replace").read() if os.path.exists(p) else ""
    d = {"slug": slug, "rows": {}, "seconds": [], "long": [], "about": "", "missing": []}
    for ln in log.splitlines():
        m = re.search(r"LAB_PERF (\w+)\|(.*)", ln)
        if not m:
            continue
        k, f = m.group(1), m.group(2).split("|")
        if k == "row":
            d["rows"][f[0]] = dict(zip(("n", "p50", "p95", "p99", "p999", "max", "over"), map(float, f[1:])))
        elif k == "second":
            d["seconds"].append([int(f[0]), int(f[1]), int(f[2]), float(f[3])])
        elif k == "long":
            d["long"].append([float(x) for x in f])
        elif k == "about":
            d["about"] = ", ".join(f)
        elif k == "missing":
            d["missing"].append(f[0])
    if not d["rows"]:
        d["broken"] = (r.stdout + r.stderr)[-600:]
    json.dump(d, open(os.path.join(out, "perf.json"), "w", encoding="utf8"), indent=1)
    t = card(d)
    open(os.path.join(out, "perf.txt"), "w", encoding="utf8").write(t)
    return d, t


PARTS = ("mainWork", "renderCpu", "gpu")  # these run side by side, so each one has the whole 4.17 ms


def over(d):
    return [k for k in PARTS if d["rows"].get(k, {"p95": 0})["p95"] > BUDGET]


def card(d):
    if not d["rows"]:
        return f"== {d['slug']}: NO REPORT\n{d.get('broken')}"
    L = [f"== {d['slug']}: {d['about']}" + (f"; not available: {' '.join(d['missing'])}" if d["missing"] else "")]
    L.append("  240 FPS: " + "; ".join(f"{k} p95 {d['rows'][k]['p95']:.2f} ms {'OVER' if k in over(d) else 'ok'}" for k in PARTS if k in d["rows"])
             + f"; stalls: {sum(o for s, n, o, w in d['seconds'])} frames over 25 ms")
    for k, v in d["rows"].items():
        L.append(f"  {k:22} median {v['p50']:10.2f}  p95 {v['p95']:10.2f}  p99 {v['p99']:10.2f}  p99.9 {v['p999']:10.2f}  worst {v['max']:10.2f}  n {v['n']:.0f}")
    L.append("  worst seconds (at s: longest frame in ms): " + ", ".join(f"{s}s: {w:.0f}" for s, n, o, w in d["seconds"]))
    if d.get("long"):
        L.append("  longest frames (at s: ms = scripts before drawing + scripts and physics after + heartbeat; the engine's drawing work beside them)")
        L += [f"    {t:6.1f}: {w:4.0f} = {b:5.1f} + {e:5.1f} + {h:5.1f}; drawing {r:5.1f}" for t, w, b, e, h, r in sorted(d["long"], key=lambda x: -x[1])]
    return "\n".join(L)


if __name__ == "__main__":
    ap = argparse.ArgumentParser()
    ap.add_argument("slugs", nargs="+")
    ap.add_argument("--out", default=os.path.join(HERE, "out", "perf"))
    ap.add_argument("--builds", default="")
    ap.add_argument("--routes", default=os.path.join(HERE, "routes"))
    ap.add_argument("--seconds", type=int, default=110)
    ap.add_argument("--busy", action="store_true", help="run beside other Studios; only the counts are valid then")
    ap.add_argument("--pictures", action="store_true", help="also save the route's pictures; they cause stalls, so do not use the times")
    ap.add_argument("--wait", type=int, default=0, help="seconds to wait for other test Studios to end")
    ap.add_argument("--device", default="", help="device simulator id: screen size and touch of a phone, still this PC's processor")
    a = ap.parse_args()
    bad = 0
    for s in SLUGS if a.slugs == ["all"] else a.slugs:
        d, t = play(s, a)
        bad += bool(not d["rows"] or over(d))
        print(t, flush=True)
    sys.exit(bad)
