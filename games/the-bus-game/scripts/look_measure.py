"""How far a picture of the game is from the look of the mock-up: python scripts/look_measure.py <mock-up> <picture>...
mean 0-255, black = share darker than 25, blown = share with a channel from 250 up, sat = mean saturation, grain = median difference to a soft copy"""
import sys
import numpy as np
from PIL import Image, ImageFilter
for p in sys.argv[1:]:
    im = Image.open(p).convert("RGB").resize((960, 540)); a = np.asarray(im).astype(float); L = a @ [.2126, .7152, .0722]
    g = im.convert("L"); soft = np.asarray(g.filter(ImageFilter.GaussianBlur(3))).astype(float)
    print(f"{p[-40:]:40} mean {L.mean():4.0f}  black {100 * (L < 25).mean():4.1f}%  blown {100 * (a.max(2) >= 250).mean():4.1f}%  sat {np.asarray(im.convert('HSV'))[..., 1].mean() / 2.55:3.0f}%  grain {np.median(np.abs(np.asarray(g).astype(float) - soft)):.1f}")
