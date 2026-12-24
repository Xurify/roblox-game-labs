"""One sheet of all pieces in a folder that scripts/art.luau painted. python scripts/art.py <folder> [background hex] [scale]"""
import glob, os, re, sys
from PIL import Image

where = sys.argv[1]
back = "#" + (sys.argv[2] if len(sys.argv) > 2 else "8a6a4a")
scale = float(sys.argv[3]) if len(sys.argv) > 3 else 1
x = y = high = 0
sheet = Image.new("RGBA", (1800, 1700), back)
for f in sorted(glob.glob(os.path.join(where, "*.rgba"))):
    w, h = map(int, re.search(r"_(\d+)x(\d+)\.rgba", f).groups())
    im = Image.frombytes("RGBA", (w, h), open(f, "rb").read())
    if scale != 1:
        im = im.resize((int(w * scale), int(h * scale)), Image.LANCZOS)
    if x + im.width > sheet.width:
        x, y, high = 0, y + high + 8, 0
    sheet.alpha_composite(im, (x, y))
    x, high = x + im.width + 8, max(high, im.height)
sheet.crop((0, 0, sheet.width, y + high)).convert("RGB").save(os.path.join(where, "sheet.png"))
print(os.path.join(where, "sheet.png"))
