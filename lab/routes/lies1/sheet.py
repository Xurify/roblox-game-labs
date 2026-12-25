from PIL import Image
import glob, sys
n = sys.argv[1]
c = [Image.open(f).convert("RGB") for f in sorted(glob.glob(f"lab/out/lies{n}/the-way-you-came/[0-9]_*.jpg"))]
c = [i.resize((760, int(760 * i.height / i.width))) for i in c]
if c:
    h = max(i.height for i in c)
    s = Image.new("RGB", (1520, h * ((len(c) + 1) // 2)))
    for k, i in enumerate(c):
        s.paste(i, ((k % 2) * 760, (k // 2) * h))
    s.save(f"lab/out/lies/sheet{n}.jpg", quality=85)
