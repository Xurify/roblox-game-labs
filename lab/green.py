"""How much of a picture is painted plain green: python lab/green.py <green_*.jpg> ...
Prints the share of the whole picture, of the middle third (by width and height), and how high the block at the bottom centre reaches."""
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
    low = [y for y in range(h // 2, h) if col[y]]
    top = low[0] if low else h
    window = m[: int(h * 0.68)]  # what is left to see above a dashboard
    print(f"{p}: all {m.mean():.1%}, above the dashboard {window.mean():.1%}, middle ninth {mid.mean():.1%}, dashboard {1 - top / h:.1%} of the height")
