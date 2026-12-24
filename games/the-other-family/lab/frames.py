"""Puts the pictures of lab/moments on one sheet for each moment, 12 frames in order, left to right.
python games/the-other-family/lab/frames.py <folder with the jpgs>      writes sheet_<moment>.jpg next to them"""
import collections, glob, os, sys
from PIL import Image

where = sys.argv[1]
moments = collections.defaultdict(list)
for f in sorted(glob.glob(os.path.join(where, "*_[0-9][0-9].jpg"))):
    name = os.path.basename(f)
    if not name.startswith("flag"):
        moments[name.rsplit("_", 1)[0]].append(f)
for name, files in moments.items():
    if len(files) > 12:  # more pictures than fit: 12 of them, evenly
        files = [files[round(i * (len(files) - 1) / 11)] for i in range(12)]
    w = 640
    ims = [Image.open(f).convert("RGB") for f in files]
    h = int(ims[0].height * w / ims[0].width)
    sheet = Image.new("RGB", (w * 3, h * ((len(ims) + 2) // 3)))
    for i, im in enumerate(ims):
        sheet.paste(im.resize((w, h), Image.LANCZOS), (i % 3 * w, i // 3 * h))
    out = os.path.join(where, "sheet_" + name + ".jpg")
    sheet.save(out, quality=86)
    print(out, len(files))
