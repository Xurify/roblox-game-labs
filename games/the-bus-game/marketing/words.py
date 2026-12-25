"""Draws the words: Fredoka One (OFL), cream with a solid navy edge. No glow, no gradient."""
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont
HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[2]
CREAM, NAVY, MUSTARD = "#F3E6CB", "#2A2350", "#F2B53C"

def source(path):
    """Keeps an own copy of every picture and film: the filming folders are emptied at each new run."""
    import shutil
    a = ROOT / path; b = HERE / "source" / Path(path).name
    if a.exists() and a.stat().st_size and (not b.exists() or b.stat().st_mtime < a.stat().st_mtime):
        b.parent.mkdir(exist_ok=True); shutil.copy2(a, b)
    return b

def font(size): return ImageFont.truetype(str(HERE / "FredokaOne-Regular.ttf"), size)

def draw(im, text, x, y, size, fill=CREAM, edge=None, anchor="lm"):
    d = ImageDraw.Draw(im); e = edge or max(4, size // 11); drop = max(3, size // 16)
    f = font(size)
    d.text((x, y + drop), text, font=f, fill=NAVY, anchor=anchor, stroke_width=e, stroke_fill=NAVY)
    d.text((x, y), text, font=f, fill=NAVY, anchor=anchor, stroke_width=e, stroke_fill=NAVY)
    d.text((x, y), text, font=f, fill=fill, anchor=anchor)

def title(im, x, y, size):
    """The Bus Game, on two lines."""
    draw(im, "The", x, y, int(size * .58))
    draw(im, "Bus Game", x, y + int(size * .92), size)
