"""Plays a route of the bus game and writes down what sounds (nobody can hear in the lab, so we look at it).
python lab/sound_play.py ROUTE SECONDS NAME        ROUTE = a folder in lab/routes-extra
Some routes have parts: SOUND_PART=a, b or c.
  -> lab/out/NAME/nobody-got-on/output.log, lab/out/NAME/chart.png and a summary"""
import os, subprocess, sys

HERE = os.path.dirname(os.path.abspath(__file__))
route, seconds, name = sys.argv[1], int(sys.argv[2]), sys.argv[3]
game = "nobody-got-on"
out = os.path.join(HERE, "out", name)
made = os.path.join(out, "route")
os.makedirs(made, exist_ok=True)
body = open(os.path.join(HERE, "routes-extra", route, game + ".luau"), encoding="utf8").read()
probe = open(os.path.join(HERE, "sound_probe.luau"), encoding="utf8").read()
with open(os.path.join(made, game + ".luau"), "w", encoding="utf8", newline="\n") as f:
    f.write('local PART = "%s"\n' % os.environ.get("SOUND_PART", "a") + "local probe = (function()\n" + probe + "\nend)()\nlocal route = (function()\n" + body +
            "\nend)()\nreturn function(Lab)\n\ttask.spawn(probe, Lab)\n\troute(Lab)\nend\n")
env = dict(os.environ, LAB_STUDIOS=os.environ.get("LAB_STUDIOS", "6"))
subprocess.run([sys.executable, os.path.join(HERE, "playtest.py"), game, "--routes", made, "--seconds", str(seconds), "--out", out] + sys.argv[4:],
               env=env, cwd=os.path.dirname(HERE), stdout=open(os.path.join(out, "play.txt"), "w"), stderr=subprocess.STDOUT)
import sound_chart
sound_chart.main(out)
