"""python scripts/skins.py <folder of scripts/skins.luau>      one sheet of every painted surface"""
import glob, os, sys
from PIL import Image, ImageDraw

where = sys.argv[1]
ims = []
for f in sorted(glob.glob(os.path.join(where, "*.raw"))):
    name, n = os.path.basename(f)[:-4].rsplit("_", 1)
    if "-relief" in name and len(sys.argv) < 3:
        continue
    ims.append((name, Image.frombytes("RGBA", (int(n), int(n)), open(f, "rb").read()).convert("RGB")))
s = 480
cols = min(4, len(ims))
sheet = Image.new("RGB", (s * cols, s * ((len(ims) + cols - 1) // cols)))
for i, (name, im) in enumerate(ims):
    sheet.paste(im.resize((s, s), Image.LANCZOS), (i % cols * s, i // cols * s))
    ImageDraw.Draw(sheet).text((i % cols * s + 6, i // cols * s + 6), name, fill="white", stroke_width=2, stroke_fill="black")
sheet.save(os.path.join(where, "sheet.jpg"), quality=88)
