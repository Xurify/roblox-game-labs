"""python sheet.py <folder of lab/out/trailer> <columns> [shot ...] -> sheet.jpg in lab/out: the stills side by side."""
import sys, glob, os
from pathlib import Path
from PIL import Image
out = Path(__file__).resolve().parents[4] / "lab/out"
d, c, want = out / "trailer" / sys.argv[1], int(sys.argv[2]), sys.argv[3:]
f = [x for s in want for x in sorted(d.glob(f"{s}_[0-9].jpg"))] if want else sorted(d.glob("*_[0-9].jpg"))
w, h = 640, 360
im = Image.new("RGB", (w * c, h * ((len(f) + c - 1) // c)))
for i, x in enumerate(f): im.paste(Image.open(x).convert("RGB").resize((w, h)), (i % c * w, i // c * h))
im.save(out / "sheet.jpg", quality=85); print(len(f))
