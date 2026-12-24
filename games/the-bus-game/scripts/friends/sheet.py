"""Pair the hidden clients' screenshots by capture number."""
from pathlib import Path
from PIL import Image, ImageDraw
import sys

folder = Path(sys.argv[1])
frames = sys.argv[2].split(',')
skip = int(sys.argv[3])
sheet = Image.new('RGB', (1040, 315*len(frames)))
for row, frame in enumerate(frames):
    shots = sorted(folder.glob(f's{frame}-*.jpg'))
    for col, shot in enumerate(shots[skip:skip+2]):
        im = Image.open(shot)
        im.thumbnail((520, 295))
        sheet.paste(im,(520*col,315*row))
        ImageDraw.Draw(sheet).text((520*col,315*row+295),shot.name)
sheet.save(folder/'sheet.jpg', quality=90)
