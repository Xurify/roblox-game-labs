"""Check every game's committed build: check.sh, git state, desktop run, phone run, two-player run.

python verify.py <outdir> [--only a,b] [--skip mp,phone,check]
Works on snapshots of each .rbxl, so builders can keep building. Studio stays on the hidden desktop.
"""
import argparse, os, re, shutil, subprocess, sys
from concurrent.futures import ThreadPoolExecutor

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
BASH = r"C:\Program Files\Git\bin\bash.exe"
GAMES = "anvil-brawl catalyst-isles chaos-channel cloudwright dodgeblitz-arena doppel-agents frostline-express primal-hunt prop-panic sandsail-corsairs scrap-titans".split()
OK_WARN = re.compile(r"datastore|publish this place", re.I)

ap = argparse.ArgumentParser()
ap.add_argument("out")
ap.add_argument("--only", default=",".join(GAMES))
ap.add_argument("--skip", default="")
a = ap.parse_args()
skip = set(a.skip.split(","))
out = os.path.abspath(a.out)
os.makedirs(out, exist_ok=True)


def run(cmd, cwd, limit):
    try:
        r = subprocess.run(cmd, cwd=cwd, capture_output=True, text=True, encoding="utf8", errors="replace", timeout=limit)
        return r.returncode, r.stdout + r.stderr
    except subprocess.TimeoutExpired as e:
        return 124, "TIMEOUT " + str(e.stdout or "")[-300:]


def git(g, *args):
    return run(["git", *args], os.path.join(ROOT, "games", g), 20)[1].strip()


def check(g):
    code, t = run([BASH, "-lc", 'export PATH="$HOME/.rokit/bin:$PATH"; bash scripts/check.sh'], os.path.join(ROOT, "games", g), 240)
    open(os.path.join(out, g + ".check.txt"), "w", encoding="utf8").write(t)
    return f"check.sh {'PASS' if code == 0 else 'FAIL ' + str(code)}", [] if code == 0 else t.splitlines()[-8:]


def single(g, kind, extra):
    d = os.path.join(out, f"{g}-{kind}")
    code, t = run([sys.executable, os.path.join(HERE, "lab.py"), os.path.join(out, g + ".rbxl"), d, *extra], out, 700)
    m = re.search(r"lab: .*", t)
    log = os.path.join(d, "output.log")
    lines = open(log, encoding="utf8").read().splitlines() if os.path.exists(log) else []
    bad = [x for x in lines if x[7:12] == "Error" or (x[7:14] == "Warning" and not OK_WARN.search(x))]
    ready = sum("client ready" in x or "server ready" in x for x in lines)
    fps = re.findall(r"fps=(\d+)", t)
    if code == 3:
        return f"{kind} NOT RUN", [x for x in t.splitlines() if "NOT RUN" in x]
    if not m or not lines:
        return f"{kind} NO RESULT ({code})", t.splitlines()[-5:]
    uniq = {re.sub(r"^\s*[\d.]+\s+", "", x): 0 for x in bad}
    return f"{kind} bad={len(bad)} ready={ready}/2 fps={fps[-1] if fps else '?'}", list(uniq)[:8]


def mp(g):
    d = os.path.join(out, f"{g}-mp")
    code, t = run([sys.executable, os.path.join(HERE, "mp.py"), os.path.join(out, g + ".rbxl"), d, "--players", "2", "--seconds", "45"], out, 700)
    open(os.path.join(out, g + ".mp.txt"), "w", encoding="utf8").write(t)
    if code == 3:
        return "two-player NOT RUN", [x for x in t.splitlines() if "NOT RUN" in x]
    seen = {m[1]: m for m in re.finditer(r"LAB_MP (\S+) things (\d+) fps (\d+) (.*)", t)}
    both = [n for n, m in seen.items() if m[4].count("@") == 2 and "@nil" not in m[4]]
    lines = [x.strip() for x in t.splitlines()]
    bad = [x for x in lines if re.match(r"(Error|Warning):", x) and not OK_WARN.search(x)]
    vis = [x for x in lines if "visible desktop" in x.lower() and not x.endswith("[]")]
    return f"two-player clients={len(seen)} both-seen={len(both)} fps={'/'.join(m[3] for m in seen.values())} bad={len(bad)}", list(dict.fromkeys(bad))[:8] + vis


def game(g):
    src = os.path.join(ROOT, "games", g, "build", g + ".rbxl")
    jobs = []
    head, notes = [], []
    if "check" not in skip:
        r = check(g)
        head.append(r[0]); notes += r[1]
    shutil.copy(src, os.path.join(out, g + ".rbxl"))
    with ThreadPoolExecutor(3) as ex:
        jobs.append(ex.submit(single, g, "desktop", ["--seconds", "60", "--shots", "5,20,45"]))
        if "phone" not in skip:
            jobs.append(ex.submit(single, g, "phone", ["--seconds", "30", "--shots", "8,24", "--device", "iphone_XR"]))
        if "mp" not in skip:
            jobs.append(ex.submit(mp, g))
        for j in jobs:
            r = j.result()
            head.append(r[0]); notes += [f"[{r[0].split()[0]}] {x}" for x in r[1]]
    dirty = len([x for x in git(g, "status", "--porcelain", "--", ".").splitlines() if x])
    head.append(f"git {git(g, 'log', '-1', '--format=%h', '--', '.')} dirty={dirty} remotes={len(git(g, 'remote').split())}")
    return g, head, notes


with ThreadPoolExecutor(11) as ex:
    for f in [ex.submit(game, g) for g in a.only.split(",")]:
        g, head, notes = f.result()
        print(f"== {g}: " + " | ".join(head), flush=True)
        for n in notes:
            print("     " + n[:230], flush=True)
