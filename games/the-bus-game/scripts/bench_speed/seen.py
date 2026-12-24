"""Which shadows can nobody see? Compares the pictures of census.luau ("seen"): python seen.py <out folder>
Each group was photographed with its shadow on, off and on again. Noise = on against on: people and lamps move all the time."""
import glob, os, re, sys
import numpy as np
from PIL import Image, ImageFilter

out = sys.argv[1]
load = lambda f: np.asarray(Image.open(f).convert("RGB").resize((806, 429)).filter(ImageFilter.GaussianBlur(1)), np.int16)
find = lambda n: (glob.glob(os.path.join(out, n + ".jpg")) + [None])[0]
rows = []
for ln in open(os.path.join(out, "census.txt"), encoding="utf8"):
    m = re.match(r"seen\|(\w+)\|(\d+)\|([^|]+)\|(-?\d+)\|(-?\d+)", ln)
    if m:
        rows.append((int(m[2]), m[3], int(m[4]), int(m[5])))
for i, (n, name, draws, tris) in enumerate(rows):
    a, b = find(f"g{n:02d}_on"), find(f"g{n:02d}_off")
    c = find(f"g{rows[i + 1][0]:02d}_on") if i + 1 < len(rows) else find("g99_on")
    if not (a and b and c):
        print(f"{name}: a picture is missing")
        continue
    a, b, c = load(a), load(b), load(c)
    off = np.minimum(np.abs(a - b), np.abs(c - b)).max(2)  # differs from both neighbours in time
    noise = np.abs(a - c).max(2)
    print(f"{name:52} draws {draws:4} tris {tris:8}  changed {(off > 10).mean() * 100:6.2f}%  most {np.percentile(off, 99.9):4.0f}  noise {(noise > 10).mean() * 100:6.2f}%")
