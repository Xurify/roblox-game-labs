"""Two tours of census.sh next to each other: python pairs.py <before folder> <after folder>
Prints the counts and the mean difference of every view and saves <after>/pair_<view>.jpg (before on top)."""
import glob, os, re, sys
import numpy as np
from PIL import Image

A, B = sys.argv[1:3]
def scenes(d):
    log = open(os.path.join(d, "output.log"), encoding="utf8", errors="replace").read()
    return {m[0]: [int(x) for x in m[1].split("|")] for m in re.findall(r"CENSUS scene\|(\w+)\|([\d|]+)", log)}
a, b = scenes(A), scenes(B)
print(f"{'view':10} {'shadow draws':>16} {'shadow triangles':>22} {'draws':>12} {'triangles':>20}   mean diff, pixels off by more than 16")
for f in sorted(glob.glob(os.path.join(A, "[0-9]_*.jpg"))):
    n = os.path.basename(f)[2:-4]
    g = os.path.join(B, os.path.basename(f))
    if not os.path.exists(g):
        print(n, "missing"); continue
    p, q = Image.open(f).convert("RGB"), Image.open(g).convert("RGB")
    w = min(p.width, q.width)  # the window is not always equally wide; the view is centred
    cut = lambda i: i.crop(((i.width - w) // 2, 0, (i.width - w) // 2 + w, i.height))
    p, q = cut(p), cut(q)
    d = np.abs(np.asarray(p, float) - np.asarray(q, float))
    s = Image.new("RGB", (w, p.height * 2 + 4)); s.paste(p, (0, 0)); s.paste(q, (0, p.height + 4))
    s.save(os.path.join(B, f"pair_{n}.jpg"), quality=92)
    if n not in a or n not in b:
        print(f"{n:10} picture only {d.mean():65.2f}"); continue
    x, y = a[n], b[n]
    pair = lambda i, k=1: f"{x[i] / k:.2f}M>{y[i] / k:.2f}M {100 * (y[i] / x[i] - 1):+.0f}%" if k > 1 else f"{x[i]}>{y[i]} {100 * (y[i] / x[i] - 1):+.0f}%"
    print(f"{n:10} {pair(0):>16} {pair(1, 1e6):>22} {pair(2):>12} {pair(3, 1e6):>20}   {d.mean():.2f}, {(d.max(2) > 16).mean() * 100:.1f}%")
