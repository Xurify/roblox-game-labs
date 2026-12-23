"""Two real players in one bedroom, on the hidden desktop: python scripts/lab/friends.py <out>   (from the game's folder)

Builds the place with friends.client.luau beside the client and starts lab/mp.py. That script lies down, carries a door together,
gets tucked in, is pulled out, and hears the alarm. Read the FRIENDS lines in the logs."""
import json, os, subprocess, sys

here = os.path.dirname(os.path.abspath(__file__))
game = os.path.dirname(os.path.dirname(here))
p = json.load(open(os.path.join(game, "default.project.json"), encoding="utf8"))
p["tree"]["StarterPlayer"]["StarterPlayerScripts"]["Friends"] = {"$path": "scripts/lab/friends.client.luau"}
tmp = os.path.join(game, "friends.project.json")
json.dump(p, open(tmp, "w", encoding="utf8"))
try:
    subprocess.run(["rojo", "build", tmp, "-o", os.path.join(game, "build", "friends.rbxl")], check=True)
finally:
    os.remove(tmp)
lab = os.path.join(game, "..", "..", "lab", "mp.py")
sys.exit(subprocess.run([sys.executable, lab, os.path.join(game, "build", "friends.rbxl"), sys.argv[1], "--players", sys.argv[2] if len(sys.argv) > 2 else "2", "--seconds", "150"]).returncode)
