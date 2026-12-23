"""How much of the driver do you see? Reads the pictures of routes-extra/driver: python lab/driver.py <folder>
Share = loud pixels with the machine in front of it / loud pixels without the machine, from the top of the hair to the
shoulder line (the lower edge of the top quarter of the chest). "all" also counts the chest behind the window edge."""
import glob, os, re, sys
import numpy as np
from PIL import Image


def loud(path):
    a = np.asarray(Image.open(path).convert("RGB"), float)
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    hit = (r - g > 45) & (b - g > 45)
    w = hit.shape[1]
    hit[:, :int(w * 0.18)] = hit[:, int(w * 0.52):] = False  # your Mecha stands left of the middle; a purple foe does not count
    return hit


log = open(os.path.join(sys.argv[1], "output.log"), encoding="utf8", errors="ignore").read()
line = {m[0]: float(m[1]) for m in re.findall(r"DRIVER (\S+) .*?shoulders ([\d.]+)", log)}
for c in sorted(glob.glob(os.path.join(sys.argv[1], "*_c.jpg"))):
    whole, seen = loud(c), loud(c.replace("_c.jpg", "_b.jpg"))
    ys = np.where((whole.sum(1) > 2))[0]
    if not len(ys):
        print(os.path.basename(c)[:-6], "nothing found")
        continue
    tag = os.path.basename(c)[:-6]
    cut = int(line[tag] * len(whole)) if tag in line else ys[-1] + 1
    part = lambda a, b: (a & b).sum() / max(1, b.sum())
    print(f"{tag:10} head and shoulders seen {part(seen[:cut], whole[:cut]):4.0%}, {cut - ys[0]} px tall with hair   all {part(seen, whole):4.0%}")
