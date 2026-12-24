"""Takes the pictures of the manual in the hidden Studio (lab/lab.py), with this folder's Manual/ as one more part of the client.

  python manual/camera/shoot.py <out folder> <sets, with commas> [seconds] [size]
"""
import json, os, subprocess, sys
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
GAME = os.path.dirname(os.path.dirname(HERE))
LAB = os.path.join(os.path.dirname(os.path.dirname(GAME)), "lab")
out, sets = os.path.abspath(sys.argv[1]), sys.argv[2]
seconds = sys.argv[3] if len(sys.argv) > 3 else "240"
size = sys.argv[4] if len(sys.argv) > 4 else "1600x900"
os.makedirs(out, exist_ok=True)
p = json.load(open(os.path.join(GAME, "default.project.json")))
p["tree"]["Workspace"]["$attributes"] = {"Demo": "Manual", "ManualShow": sets}
p["tree"]["StarterPlayer"]["StarterPlayerScripts"]["Client"]["Manual"] = {"$path": "manual/camera/Manual"}
proj = os.path.join(GAME, "manual-%d.project.json" % os.getpid())
json.dump(p, open(proj, "w"))
place = os.path.join(out, "manual.rbxl")
try:
    subprocess.run([os.path.expanduser("~/.rokit/bin/rojo"), "build", proj, "-o", place], check=True)
finally:
    os.remove(proj)

# the lab saves its pictures small; an edge needs every pixel
save = Image.Image.save
def fine(self, fp, format=None, **kw):
    if str(fp).endswith(".jpg"):
        kw.update(quality=98, subsampling=0)
    return save(self, fp, format, **kw)
Image.Image.save = fine
sys.path.insert(0, LAB)
import lab
route = os.path.join(LAB, "routes-extra", "the-bus-game-demo", "the-bus-game.luau")
sys.argv = ["lab.py", place, out, "--driver", route, "--seconds", seconds, "--size", size]
lab.main()
