"""python build.py "door find ..." [--stills 4] [--seconds 200] [--hold 2]: films these shots in a hidden Studio, 1920x1080 at 60.

Makes a copy of the game in lab/out/trailer/<job> whose client reads the rig's clock, without server and Main, and runs it."""
import argparse, re, shutil, subprocess, json, sys, os
from pathlib import Path
HERE = Path(__file__).resolve().parent; GAME = HERE.parents[1]; ROOT = GAME.parents[1]
a = argparse.ArgumentParser(); a.add_argument("shots"); a.add_argument("--stills", type=int, default=0); a.add_argument("--seconds", type=int, default=200); a.add_argument("--hold", type=int, default=1)
a = a.parse_args()
job = "_".join(a.shots.split())[:40] + ("_stills" if a.stills else "")
out = ROOT / "lab/out/trailer" / job; shutil.rmtree(out, ignore_errors=True); (out / "client").parent.mkdir(parents=True)
shutil.copytree(GAME / "src/client", out / "client"); (out / "client/Main.client.luau").unlink()
REAL = {"Furniture.luau", "Make.luau", "Mesh.luau", "Carve.luau", "Sfx.luau"}  # these measure how long the building takes
for f in (out / "client").rglob("*.luau"):
    if f.name in REAL: continue
    s = f.read_text(encoding="utf8")
    s = s.replace("os.clock()", "_G.clock()").replace("workspace:GetServerTimeNow()", "_G.clock()").replace("task.delay(", "_G.delay(").replace("TweenInfo.new(", "_G.tween(")
    s = re.sub(r"task\.wait\((?=[^)])", "_G.wait(", s)
    f.write_text(s, encoding="utf8", newline="\n")
shutil.copy(HERE / "Rig.luau", out / "client/Rig.luau")
shots = (HERE / "Shots.client.luau").read_text(encoding="utf8").replace("--[[JOB]]", "local WANT, STILLS, HOLD = " + json.dumps(a.shots) + f", {a.stills or 'nil'}, {a.hold}")
(out / "client/Shots.client.luau").write_text(shots, encoding="utf8", newline="\n")
p = json.loads((GAME / "default.project.json").read_text(encoding="utf8"))
p["tree"]["ReplicatedStorage"]["Shared"]["$path"] = str(GAME / "src/shared").replace("\\", "/")
del p["tree"]["ServerScriptService"]
p["tree"]["StarterPlayer"]["StarterPlayerScripts"]["Client"]["$path"] = "client"
(out / "default.project.json").write_text(json.dumps(p))
rojo = os.path.expanduser("~/.rokit/bin/rojo.exe")
subprocess.run([rojo, "build", str(out), "-o", str(out / "film.rbxl")], check=True, stdout=subprocess.DEVNULL)
r = subprocess.run([sys.executable, str(ROOT / "lab/lab.py"), str(out / "film.rbxl"), str(out), "--seconds", str(a.seconds), "--size", "1908x1180", "--shots", str(a.seconds - 2)], capture_output=True, text=True, timeout=a.seconds + 400)
t = r.stdout + r.stderr
for l in t.splitlines():
    if re.search(r"^reel|^ERR|SAY|not a pass|Traceback|Error|viewport", l) and "CoreGui" not in l: print(l[:230])
