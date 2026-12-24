"""Puts film-<name>-01.jpg to -12.jpg on one page, four beside each other, in order:  python sheets.py <folder>"""
import glob
import os
import re
import sys

from PIL import Image, ImageDraw

out = sys.argv[1]
films = {}
for f in sorted(glob.glob(os.path.join(out, "film-*.jpg"))):
    m = re.search(r"film-(.+)-(\d+)\.jpg$", f)
    if m:
        films.setdefault(m[1], []).append((int(m[2]), f))
for name, frames in films.items():
    w, h = 640, 330
    page = Image.new("RGB", (w * 4 + 15, h * 3 + 10), (20, 18, 22))
    for i, f in frames:
        im = Image.open(f).convert("RGB").resize((w, h))
        ImageDraw.Draw(im).text((8, h - 18), str(i), fill=(255, 255, 255))
        page.paste(im, (((i - 1) % 4) * (w + 5), (i - 1) // 4 * (h + 5)))
        os.remove(f)
    page.save(os.path.join(out, f"sheet-{name}.jpg"), quality=88)
    print("sheet", name, len(frames), "pictures")
