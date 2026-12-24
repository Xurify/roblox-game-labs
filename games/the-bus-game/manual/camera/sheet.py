"""Many cut-outs on one flat colour, to look at them: python sheet.py <folder> <out.jpg> <columns> <cell> [names ...]"""
import os, sys
from PIL import Image, ImageDraw
src, out, cols, cell = sys.argv[1], sys.argv[2], int(sys.argv[3]), int(sys.argv[4])
names = sys.argv[5:] or [f[:-4] for f in sorted(os.listdir(src)) if f.endswith(".png")]
rows = -(-len(names) // cols)
s = Image.new("RGB", (cols * cell, rows * cell), "#E8604C")
d = ImageDraw.Draw(s)
for i, n in enumerate(names):
    im = Image.open(os.path.join(src, n + ".png")).convert("RGBA")
    im.thumbnail((cell - 12, cell - 24), Image.LANCZOS)
    x, y = i % cols * cell, i // cols * cell
    s.paste(im, (x + (cell - im.width) // 2, y + 4), im)
    d.text((x + 6, y + cell - 16), n, fill="white")
s.save(out, quality=90)
