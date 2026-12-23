"""paint.py dir out.jpg name...   lays the raw pictures of paint.luau side by side on a warm wall"""
import sys, numpy as np
from PIL import Image
d, out = sys.argv[1:3]; ims = []
for n in sys.argv[3:]:
    w, h = map(int, open(f"{d}/{n}.txt").read().split())
    a = np.fromfile(f"{d}/{n}.raw", dtype=np.float32).reshape(h, w, 4)
    al = np.clip(a[..., 3:], 0, 1); rgb = np.clip(a[..., :3], 0, 1)
    ims.append(Image.fromarray(((rgb * al + np.array([.55, .28, .16]) * (1 - al)) * 255).astype("uint8")))
W = 1800; x = y = row = 0; o = Image.new("RGB", (W, 3000), (140, 71, 41))
for m in ims:
    if x + m.width > W: x = 0; y += row + 8; row = 0
    o.paste(m, (x, y)); x += m.width + 8; row = max(row, m.height)
o.crop((0, 0, W, y + row)).save(out, quality=90)
