"""python3 scripts/kids/sheet.py <out.jpg> <columns> <width of one> <png> ...: many pictures on one cream sheet"""
import sys
from PIL import Image
out, cols, w = sys.argv[1], int(sys.argv[2]), int(sys.argv[3])
pics = [Image.open(p).convert('RGBA') for p in sys.argv[4:]]
h = max(w * p.height // p.width for p in pics)
im = Image.new('RGB', (cols * w, -(-len(pics) // cols) * h), '#F3E7D2')
for n, p in enumerate(pics):
    p = p.resize((w, w * p.height // p.width), Image.LANCZOS)
    im.paste(p, (n % cols * w, n // cols * h + h - p.height), p)
im.save(out, quality=90)
