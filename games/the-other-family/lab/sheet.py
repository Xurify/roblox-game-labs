"""python lab/sheet.py <folder> [name ...] [--w 960] [--cols 2]    puts named pictures on one sheet (sheet.jpg)"""
import glob, os, sys
from PIL import Image, ImageDraw
args = sys.argv[1:]
def opt(n, d):
    if n in args:
        i = args.index(n); v = int(args[i + 1]); del args[i:i + 2]; return v
    return d
w, cols = opt("--w", 960), opt("--cols", 2)
names = args[1:] or sorted(os.path.basename(f)[:-4] for f in glob.glob(args[0] + "/*.jpg") if not os.path.basename(f).startswith(("flag", "sheet")))
ims = [(n, Image.open(f"{args[0]}/{n}.jpg").convert("RGB")) for n in names if os.path.exists(f"{args[0]}/{n}.jpg")]
h = int(ims[0][1].height * w / ims[0][1].width)
s = Image.new("RGB", (w * cols, h * ((len(ims) + cols - 1) // cols)))
for i, (n, im) in enumerate(ims):
    s.paste(im.resize((w, h), Image.LANCZOS), (i % cols * w, i // cols * h))
    ImageDraw.Draw(s).text((i % cols * w + 8, i // cols * h + h - 18), n, fill="white", stroke_width=2, stroke_fill="black")
s.save(args[0] + "/sheet.jpg", quality=90)
