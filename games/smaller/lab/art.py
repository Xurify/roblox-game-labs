"""Turns the raw pictures of art.luau into one page:  python lab/art.py <folder>"""
import glob, os, re, sys
from PIL import Image

d = sys.argv[1]
ims = []
for f in sorted(glob.glob(os.path.join(d, "*.raw"))):
    n, w, h = re.search(r"([^\\/]+)\.(\d+)x(\d+)\.raw$", f).groups()
    im = Image.frombytes("RGBA", (int(w), int(h)), open(f, "rb").read())
    im.save(os.path.join(d, n + ".png"))
    os.remove(f)
for f in sorted(glob.glob(os.path.join(d, "*.png"))):
    if not os.path.basename(f).startswith("_"):
        ims.append(Image.open(f).convert("RGBA"))
ims.sort(key=lambda i: -i.height)
W, x, y, row = 1700, 10, 10, 0
page = Image.new("RGBA", (W, 2600), (122, 74, 52, 255))
for im in ims:
    if x + im.width > W:
        x, y, row = 10, y + row + 8, 0
    page.alpha_composite(im, (x, y))
    x += im.width + 8
    row = max(row, im.height)
page.crop((0, 0, W, y + row + 10)).convert("RGB").save(os.path.join(d, "_page.jpg"), quality=92)
