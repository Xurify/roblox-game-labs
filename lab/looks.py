"""Does it still look as good? Photographs two builds of a game from the same spots and puts them side by side.

  python lab/looks.py <slug> --before OLD.rbxl [--after NEW.rbxl] [--out DIR] [--at 30]

The play route runs until second --at (past the title), then the camera visits 7 views and up to 14 close-ups.
Writes <out>/<slug>/pairs_1.jpg ... (left before, right after, most changed first) and looks.txt with the difference per picture.
The number only sorts the pictures: moving water, clouds and people always differ. Judge with your eyes.
"""
import argparse, os, re, subprocess, sys
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
WRAP = """local function _looks()
%s
end
local function _drv()
%s
end
return function(Lab)
	local finish = Lab.finish
	Lab.finish = function() end
	local route = task.spawn(function()
		pcall(function() _drv()(Lab) end)
	end)
	task.wait(%d)
	pcall(task.cancel, route)
	_looks()(Lab, %s)
	task.wait(0.5)
	Lab.finish = finish
end
"""


def shoot(slug, place, out, at, spots, route):
    os.makedirs(out, exist_ok=True)
    for old in os.listdir(out):  # a picture left from an earlier run would be compared with a new one
        if old.endswith(".jpg") or old == "output.log":
            os.remove(os.path.join(out, old))
    read = lambda p: open(p, encoding="utf8").read()
    lua = "nil"
    if spots:
        lua = "{" + ",".join('{"%s",CFrame.new(%s),%s}' % s for s in spots) + "}"
    wrap = os.path.join(out, "_looks.luau")
    open(wrap, "w", encoding="utf8").write(WRAP % (read(os.path.join(HERE, "looks.luau")), read(route), at, lua))
    subprocess.run([sys.executable, os.path.join(HERE, "lab.py"), place, out, "--driver", wrap, "--seconds", str(at + 60)],
                   capture_output=True, text=True, encoding="utf8", errors="replace", timeout=at + 600)
    log = open(os.path.join(out, "output.log"), encoding="utf8", errors="replace").read()
    return re.findall(r"LAB_LOOK ([^|]+)\|([^|]+)\|(\d+)", log)


def differ(a, b):
    f = lambda im: np.asarray(im.convert("RGB").resize((320, 180)).filter(ImageFilter.GaussianBlur(1.5)), float)
    return float(np.abs(f(a) - f(b)).mean())


if __name__ == "__main__":
    ap = argparse.ArgumentParser()
    ap.add_argument("slug")
    ap.add_argument("--before", required=True)
    ap.add_argument("--after", default="")
    ap.add_argument("--out", default=os.path.join(HERE, "out", "looks"))
    ap.add_argument("--at", type=int, default=30)
    ap.add_argument("--route", default="")
    a = ap.parse_args()
    out = os.path.join(a.out, a.slug)
    after = a.after or os.path.join(ROOT, "games", a.slug, "build", a.slug + ".rbxl")
    route = a.route or os.path.join(HERE, "routes", a.slug + ".luau")
    spots = shoot(a.slug, a.before, os.path.join(out, "before"), a.at, None, route)
    if not spots:
        sys.exit("the first build printed no spots: read " + os.path.join(out, "before", "output.log"))
    shoot(a.slug, after, os.path.join(out, "after"), a.at, spots, route)
    pairs, missing = [], []
    for name, _, _ in spots:
        x, y = (os.path.join(out, s, name + ".jpg") for s in ("before", "after"))
        if os.path.exists(x) and os.path.exists(y):
            p, q = Image.open(x), Image.open(y)
            pairs.append((differ(p, q), name, x, y))
        else:
            missing.append(name)
    pairs.sort(reverse=True)
    W, H = 900, 506
    for n in range(0, len(pairs), 4):
        part = pairs[n:n + 4]
        s = Image.new("RGB", (W * 2 + 6, len(part) * (H + 20)), "white")
        d = ImageDraw.Draw(s)
        for i, (v, name, x, y) in enumerate(part):
            for k, f in enumerate((x, y)):
                s.paste(Image.open(f).convert("RGB").resize((W, H)), (k * (W + 6), i * (H + 20) + 20))
            d.text((4, i * (H + 20) + 4), f"{name}: left before, right after, difference {v:.1f}", fill="black")
        s.save(os.path.join(out, f"pairs_{n // 4 + 1}.jpg"), quality=88)
    t = "\n".join(f"{v:5.1f} {n}" for v, n, _, _ in pairs)
    open(os.path.join(out, "looks.txt"), "w").write(t)
    print(f"{len(pairs)} pairs in {out}\n{t}")
    if missing:
        print("NOT COMPARED, no picture:", ", ".join(missing))
