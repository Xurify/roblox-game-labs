"""Automatic playtest: runs a play route with probe.luau beside it and prints a short scorecard. No agent tokens spent.

  python lab/playtest.py <slug> [<slug> ...]            route = lab/routes/<slug>.luau, build = games/<slug>/build/<slug>.rbxl
  python lab/playtest.py all --out DIR --builds DIR     DIR/<slug>.rbxl instead of the working builds
  options: --seconds N (default 150)  --jobs N (default 4)  --device ID (phone)

Exit code = number of games with a failure. Everything is also saved as <out>/<slug>/card.txt and card.json.
"""
import argparse, concurrent.futures as cf, json, os, re, subprocess, sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
SLUGS = "anvil-brawl catalyst-isles chaos-channel cloudwright dodgeblitz-arena doppel-agents frostline-express primal-hunt prop-panic sandsail-corsairs scrap-titans the-way-you-came".split()
WRAP = """local function _probe()
%s
end
local function _drv()
%s
end
return function(Lab)
	local report = _probe()(Lab)
	local done, limit = false, %d
	local finish = Lab.finish
	Lab.finish = function() end -- a route must not end the run before the report
	local t0 = os.clock()
	task.spawn(function()
		local ok, e = pcall(function() return _drv()(Lab) end)
		if not ok then print("LAB_DRIVER_ERR " .. tostring(e)) end
		done = true
	end)
	while not done and os.clock() - t0 < limit do task.wait(0.2) end
	report()
	task.wait(0.5)
	Lab.finish = finish
end
"""
# limit per measure: above it the game fails that line
LIMITS = {"cover": 12, "hidden": 6, "lens": 6, "overlap": 5, "small": 5, "ride": 45}


def picture(path):
    """Flat, black, blown out or one-colour frames."""
    from PIL import Image
    import numpy as np
    im = Image.open(path).convert("RGB").resize((160, 90))
    a = np.asarray(im, float)
    lum = a @ [0.299, 0.587, 0.114]
    h, s, v = [np.asarray(c, float) for c in im.convert("HSV").split()]
    col = s > 60
    top = 0.0
    if col.mean() > 0.2:
        hist = np.histogram(h[col], bins=18, range=(0, 255))[0].astype(float)
        hist = hist + np.roll(hist, 1)
        top = hist.max() / col.size
    why = []
    if lum.mean() < 18:
        why.append("almost black")
    if lum.std() < 14:
        why.append("flat")
    if (lum > 245).mean() > 0.3:
        why.append("blown out")
    if top > 0.85:
        why.append(f"one colour {top:.0%}")
    return why


def play(slug, a):
    out = os.path.join(a.out, slug)
    os.makedirs(out, exist_ok=True)
    for f in os.listdir(out):  # old pictures and cards of an earlier run would be mistaken for this one
        if f.endswith(".jpg") or f in ("card.txt", "card.json", "output.log"):
            os.remove(os.path.join(out, f))
    place = os.path.join(a.builds, slug + ".rbxl") if a.builds else os.path.join(ROOT, "games", slug, "build", slug + ".rbxl")
    route = os.path.join(a.routes, slug + ".luau")
    wrap = os.path.join(out, "_wrap.luau")
    read = lambda p: open(p, encoding="utf8").read()
    open(wrap, "w", encoding="utf8").write(WRAP % (read(os.path.join(HERE, "probe.luau")), read(route), a.seconds - 20))
    cmd = [sys.executable, os.path.join(HERE, "lab.py"), place, out, "--driver", wrap, "--seconds", str(a.seconds)]
    if a.device:
        cmd += ["--device", a.device]
    r = subprocess.run(cmd, capture_output=True, text=True, encoding="utf8", errors="replace", timeout=a.seconds + 900)
    p = os.path.join(out, "output.log")
    log = open(p, encoding="utf8", errors="replace").read() if os.path.exists(p) else ""
    d = {"slug": slug, "items": {}, "count": {}, "cues": [], "errors": []}
    for ln in log.splitlines():
        if " Error " in ln[:16]:
            d["errors"].append(ln[16:200])
        m = re.search(r"LAB_PROBE (\w+)\|(.*)", ln)
        if not m:
            continue
        k, f = m.group(1), m.group(2).split("|")
        if k == "time":
            d["secs"], d["playing"], d["unread"] = float(f[0]), int(f[2]) / 2, int(f[3])
        elif k == "frames":
            d["fps"], d["slow"], d["worst"], d["stalls"], d["stallAt"] = float(f[0]), float(f[1]), float(f[2]), int(f[3]), f[4]
        elif k == "share":
            d["share"] = {x.split()[0]: float(x.split()[1]) for x in f}
        elif k == "count":
            d["count"][f[0]] = int(f[1])
        elif k == "item":
            d["items"].setdefault(f[0], []).append([float(f[1]), int(f[2]), f[3], "|".join(f[4:])])
        elif k == "sound":
            d["perMin"], d["gap"], d["gapAt"] = float(f[0]), float(f[1]), int(f[2])
        elif k == "cue":
            d["cues"].append([int(f[0]), f[1]])
        elif k in ("played", "silent"):
            d[k] = f[0]
    d["pictures"] = {}
    for f in sorted(os.listdir(out)):
        if f.lower().endswith((".png", ".jpg")):
            why = picture(os.path.join(out, f))
            if why:
                d["pictures"][f] = why
    if "share" not in d:
        d["broken"] = (r.stdout + r.stderr)[-600:]
    json.dump(d, open(os.path.join(out, "card.json"), "w", encoding="utf8"), indent=1)
    t = card(d)
    open(os.path.join(out, "card.txt"), "w", encoding="utf8").write(t)
    return d, t


def named(d):
    return {k: int(v) for k, v in (w.split("=") for w in d.get("played", "").split() if w.count("=") == 1) if v.isdigit()}


def cue_rate(d):  # one cue is several sampled layers, so the engine's own count is far too high
    return sum(named(d).values()) / max(d["secs"], 1) * 60


def top_cue(d):
    n = named(d)
    k = max(n, key=n.get) if n else None
    return f"{n[k]}x {k}" if k else "?"


def fails(d):
    if "share" not in d:
        return ["no report"]
    n = [k for k, lim in LIMITS.items() if d["share"][k] > lim]
    if d["count"].get("under"):
        n.append("under")
    if d["count"].get("offscreen") or d["count"].get("cut"):
        n.append("cut")
    if d["stalls"]:
        n.append("stalls")
    if d["fps"] < 55:
        n.append("fps")
    if d["gap"] > 12:
        n.append("silence")
    if cue_rate(d) > 600:
        n.append("noise")
    if d["errors"]:
        n.append("errors")
    if any(w != "tint" and not w.startswith("one colour") for why in d["pictures"].values() for w in why):
        n.append("picture")
    return n


def card(d):
    if "share" not in d:
        return f"== {d['slug']}: NO REPORT\n{d['broken']}"
    s = d["share"]
    L = [f"== {d['slug']}: {len(fails(d))} fails ({', '.join(fails(d))}); played {d['playing']:.0f} of {d['secs']:.0f} s"]
    L.append(f"  % of time: middle covered {s['cover']:.0f}, player hidden {s['hidden']:.0f}, lens blocked {s['lens']:.0f}, words overlap {s['overlap']:.0f}, small text {s['small']:.0f}; own ride fills {s['ride']:.0f}% of the middle")
    L.append(f"  fps {d['fps']:.0f}, slow frames {d['slow']:.0f}%, stalls {d['stalls']} worst {d['worst']:.0f} ms [{d['stallAt']}]")
    L.append(f"  sound: {cue_rate(d):.0f} cues/min ({d['perMin']:.0f} layers/min), longest silence {d['gap']:.0f} s at {d['gapAt']} s, most played {top_cue(d)}")
    if d.get("played"):
        L.append("  heard: " + d["played"][:160])
    if d.get("silent"):
        L.append("  never heard: " + d["silent"][:200])
    for k in ("cover", "hidden", "ride", "lens", "textOnText", "labelPile", "under", "small", "smallWorld", "cut", "offscreen"):
        for sec, at, what, note in d["items"].get(k, [])[:3]:
            L.append(f"  {k}: {sec:.0f} s from {at} s: {what} ({note})")
    for f, why in d["pictures"].items():
        L.append(f"  picture {f}: {', '.join(why)}")
    if d.get("unread"):
        L.append(f"  ({d['unread']} sculpts could not be read; the camera checks ignore them)")
    for e in d["errors"][:3]:
        L.append("  ERROR " + e)
    return "\n".join(L)


if __name__ == "__main__":
    ap = argparse.ArgumentParser()
    ap.add_argument("slugs", nargs="+")
    ap.add_argument("--out", default=os.path.join(HERE, "out", "play"))
    ap.add_argument("--builds", default="")
    ap.add_argument("--routes", default=os.path.join(HERE, "routes"))
    ap.add_argument("--seconds", type=int, default=150)
    ap.add_argument("--jobs", type=int, default=4)
    ap.add_argument("--device", default="")
    a = ap.parse_args()
    slugs = SLUGS if a.slugs == ["all"] else a.slugs
    bad = 0
    with cf.ThreadPoolExecutor(a.jobs) as ex:
        for f in cf.as_completed([ex.submit(play, s, a) for s in slugs]):
            d, t = f.result()
            bad += bool(fails(d))
            print(t, flush=True)
    sys.exit(bad)
