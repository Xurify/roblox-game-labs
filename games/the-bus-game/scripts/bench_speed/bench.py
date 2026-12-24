"""Real-pain speed benchmark for The Bus Game.

Runs interleaved cold-start Studio runs for build A (before) and build B (after),
collects startup timings (Ready, Title, Controllable, Outside, Kit.Mesh stats),
checks the 60 s 1-fps picture strip for black frames, and summarizes median & worst.

Usage:
  python games/the-bus-game/scripts/bench_speed/bench.py --a OLD.rbxl --b NEW.rbxl --runs 5 --out DIR
  python games/the-bus-game/scripts/bench_speed/bench.py --a OLD.rbxl --runs 1 --shots --out DIR
"""
import argparse, json, os, re, statistics, subprocess, sys, time
import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
GAME = os.path.dirname(os.path.dirname(HERE))
ROOT = os.path.dirname(os.path.dirname(GAME))
LAB_PY = os.path.join(ROOT, "lab", "lab.py")
ROUTE = os.path.join(HERE, "bench_route.luau")


def mean_lum(path):
    im = Image.open(path).convert("RGB").resize((160, 90))
    a = np.asarray(im, float)
    return float((a @ [0.299, 0.587, 0.114]).mean())


def parse_log(log_path):
    out = {
        "ready": None,
        "title": None,
        "ctrl": None,
        "outside": None,
        "outside_after_title": None,
        "client_ready_s": None,
        "startup_line": "",
        "pieces": None,
        "triangles": None,
        "work_s": None,
        "baking_s": None,
        "errors": [],
        "first_stop": None,
    }
    if not os.path.exists(log_path):
        return out
    text = open(log_path, encoding="utf8", errors="replace").read()
    for ln in text.splitlines():
        if " Error " in ln[:16] or "LAB_DRIVER_ERR" in ln:
            out["errors"].append(ln.strip()[:220])
        m = re.search(r"LAB_LOG [\d.]+ BENCH_READY ([\d.]+)", ln)
        if m:
            out["ready"] = float(m.group(1))
        m = re.search(r"LAB_LOG [\d.]+ BENCH_TITLE ([\d.]+)", ln)
        if m:
            out["title"] = float(m.group(1))
        m = re.search(r"LAB_LOG [\d.]+ BENCH_CONTROLLABLE ([\d.]+)", ln)
        if m:
            out["ctrl"] = float(m.group(1))
        m = re.search(r"LAB_LOG [\d.]+ BENCH_OUTSIDE ([\d.]+) attr=([\d.]+)", ln)
        if m:
            out["outside"] = float(m.group(1))
            out["outside_after_title"] = float(m.group(2))
        m = re.search(r"LAB_LOG [\d.]+ BENCH_FIRST_STOP ([\d.]+)", ln)
        if m:
            out["first_stop"] = float(m.group(1))
        m = re.search(r"client ready .* after ([\d.]+) s", ln)
        if m:
            out["client_ready_s"] = float(m.group(1))
        m = re.search(r"start-up: (.*)", ln)
        if m:
            out["startup_line"] = m.group(1).strip()
            s = re.search(r"shapes: (\d+) pieces, (\d+) triangles, ([\d.]+) s of work, ([\d.]+) s of waiting", m.group(1))
            if s:
                out["pieces"] = int(s.group(1))
                out["triangles"] = int(s.group(2))
                out["work_s"] = float(s.group(3))
                out["baking_s"] = float(s.group(4))
    return out


def run_once(place, out_dir, shots, seconds):
    os.makedirs(out_dir, exist_ok=True)
    for f in os.listdir(out_dir):
        if f.endswith(".jpg") or f == "output.log":
            os.remove(os.path.join(out_dir, f))
    src = open(ROUTE, encoding="utf8").read()
    src = src.replace("local SHOTS = true --SHOTS", f"local SHOTS = {'true' if shots else 'false'}")
    drv = os.path.join(out_dir, "_driver.luau")
    open(drv, "w", encoding="utf8").write(src)
    t0 = time.time()
    cmd = [sys.executable, LAB_PY, place, out_dir, "--driver", drv, "--seconds", str(seconds)]
    r = subprocess.run(cmd, capture_output=True, text=True, encoding="utf8", errors="replace", timeout=seconds + 600)
    wall = time.time() - t0
    data = parse_log(os.path.join(out_dir, "output.log"))
    data["wall_s"] = round(wall, 2)
    data["returncode"] = r.returncode
    black = []
    if shots:
        for f in sorted(os.listdir(out_dir)):
            if f.startswith("sec_") and f.endswith(".jpg"):
                lum = mean_lum(os.path.join(out_dir, f))
                if lum < 18:
                    black.append((f, round(lum, 1)))
    data["black_frames"] = black
    json.dump(data, open(os.path.join(out_dir, "bench.json"), "w", encoding="utf8"), indent=1)
    return data


def stats_line(label, vals):
    clean = [v for v in vals if v is not None]
    if not clean:
        return f"  {label}: NO DATA"
    med = statistics.median(clean)
    worst = max(clean)
    return f"  {label:18} median {med:6.2f} s   worst {worst:6.2f} s   vals={[round(x, 2) for x in clean]}"


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--a", required=True, help="Baseline .rbxl")
    ap.add_argument("--b", default="", help="Candidate .rbxl (if omitted, runs A only)")
    ap.add_argument("--runs", type=int, default=3)
    ap.add_argument("--shots", action="store_true", help="Capture 1 fps for first 60 s")
    ap.add_argument("--perf", action="store_true", help="Also run lab/perf.py trip 1 on A and B")
    ap.add_argument("--busy", action="store_true", help="Pass --busy to lab/perf.py when other Studios run")
    ap.add_argument("--seconds", type=int, default=120)
    ap.add_argument("--out", default=os.path.join(ROOT, "lab", "out", "speed-bench"))
    a = ap.parse_args()

    results = {"A": [], "B": []}
    labels = ["A", "B"] if a.b else ["A"]
    for i in range(a.runs):
        for lbl in labels:
            place = a.a if lbl == "A" else a.b
            out_dir = os.path.join(a.out, f"{lbl}_{i+1}")
            print(f"[bench] running {lbl} #{i+1}/{a.runs}: {place}", flush=True)
            d = run_once(place, out_dir, a.shots and i == 0, a.seconds)
            results[lbl].append(d)
            print(
                f"  -> client_ready={d['client_ready_s']} ctrl={d['ctrl']} title={d['title']} "
                f"outside={d['outside_after_title']} pieces={d['pieces']} tris={d['triangles']} "
                f"work={d['work_s']} bake={d['baking_s']} stop={d['first_stop']} errs={len(d['errors'])} black={len(d['black_frames'])}",
                flush=True,
            )
            if d["startup_line"]:
                print(f"  -> {d['startup_line']}", flush=True)

    summary = {}
    for lbl in labels:
        rs = results[lbl]
        print(f"\n== {lbl} ({len(rs)} cold runs) ==")
        for key in ("client_ready_s", "ready", "title", "ctrl", "outside_after_title", "first_stop"):
            print(stats_line(key, [x[key] for x in rs]))
        summary[lbl] = rs
    os.makedirs(a.out, exist_ok=True)
    if a.perf:
        perf_py = os.path.join(ROOT, "lab", "perf.py")
        route_dir = os.path.join(a.out, "perf_routes")
        os.makedirs(route_dir, exist_ok=True)
        import shutil

        shutil.copyfile(os.path.join(HERE, "perf_trip1.luau"), os.path.join(route_dir, "the-bus-game.luau"))
        for lbl in labels:
            src_place = a.a if lbl == "A" else a.b
            bdir = os.path.join(a.out, f"perf_build_{lbl}")
            os.makedirs(bdir, exist_ok=True)
            shutil.copyfile(src_place, os.path.join(bdir, "the-bus-game.rbxl"))
            pout = os.path.join(a.out, f"perf_{lbl}")
            cmd = [sys.executable, perf_py, "the-bus-game", "--builds", bdir, "--routes", route_dir, "--out", pout, "--seconds", "80"]
            if a.busy:
                cmd.append("--busy")
            print(f"\n[bench] perf.py trip 1 ({lbl})...", flush=True)
            pr = subprocess.run(cmd, capture_output=True, text=True, encoding="utf8", errors="replace", timeout=900)
            print(pr.stdout.strip(), flush=True)
            summary[f"perf_{lbl}"] = os.path.join(pout, "the-bus-game", "perf.json")
    json.dump(summary, open(os.path.join(a.out, "summary.json"), "w", encoding="utf8"), indent=1)


if __name__ == "__main__":
    main()
