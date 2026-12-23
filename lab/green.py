"""How much of a picture is painted plain green: python lab/green.py <green_*.jpg> ...
Prints the share of the whole picture, of the middle third (by width and height), and the highest row of the block at the bottom centre."""
import sys
import numpy as np
from PIL import Image

for p in sys.argv[1:]:
    a = np.asarray(Image.open(p).convert("RGB"), float)
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    m = (g > 120) & (g > r * 1.35) & (g > b * 1.35)
    h, w = m.shape
    mid = m[h // 3 : h * 2 // 3, w // 3 : w * 2 // 3]
    col = m[:, w // 2 - 40 : w // 2 + 40].mean(1) > 0.5
    y = h
    while y > 0 and col[y - 1]:
        y -= 1
    print(f"{p}: all {m.mean():.1%}, middle ninth {mid.mean():.1%}, dashboard {1 - y / h:.1%} of the height")
