"""Twelve pictures of one change on one sheet, in order.  python scripts/lab/sheet.py <run folder> <name> [first last]  -> <run folder>/../<name>.jpg"""
import glob, os, sys
from PIL import Image
folder, name = sys.argv[1], sys.argv[2]
files = sorted(glob.glob(os.path.join(folder, name + "_[0-9]*.jpg")))
if len(sys.argv) > 4:
    files = files[int(sys.argv[3]) - 1:int(sys.argv[4])]
if len(files) > 12:
    files = [files[round(i * (len(files) - 1) / 11)] for i in range(12)]
W, G = 640, 6
first = Image.open(files[0]); H = round(W * first.height / first.width)
rows = (len(files) + 3) // 4
sheet = Image.new("RGB", (4 * W + 3 * G, rows * H + (rows - 1) * G), "white")
for i, f in enumerate(files):
    sheet.paste(Image.open(f).convert("RGB").resize((W, H), Image.LANCZOS), ((i % 4) * (W + G), (i // 4) * (H + G)))
out = os.path.join(folder, "..", name + ".jpg"); sheet.save(out, quality=88)
print(os.path.normpath(out), len(files), [os.path.basename(f)[-7:-4] for f in files])
