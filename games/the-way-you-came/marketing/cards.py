"""The words of the trailer (words.md, by Gemini 4 Neon) on the game's own cloth tape: cream cotton, stitched ends, Denk One."""
from functools import lru_cache
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageFilter
HERE = Path(__file__).resolve().parent
CREAM, NAVY, GOLD = (244, 236, 216), (30, 36, 84), (247, 197, 72)
SS = 2  # drawn twice as large

@lru_cache(None)
def tape(text, size, fill=CREAM, pad=None):
    """An RGBA picture of one piece of tape, and where its words begin."""
    f = ImageFont.truetype(str(HERE / "DenkOne-Regular.ttf"), size * SS)
    l, t, r, b = f.getbbox(text)
    pad = (pad or int(size * .62)) * SS
    asc, desc = f.getmetrics()
    w, h = r - l + pad * 2, int((asc + desc) * 1.12)
    rng = np.random.default_rng(len(text) * 7 + size)
    # cotton: fine threads both ways
    weave = rng.normal(0, 2.0, (h, 1)) + rng.normal(0, 2.0, (1, w)) + rng.normal(0, 1.6, (h, w))
    a = np.clip(np.array(fill)[None, None] + weave[..., None], 0, 255)
    shade = np.linspace(4, -9, h)[:, None, None]
    im = Image.fromarray(np.clip(a + shade, 0, 255).astype(np.uint8)).convert("RGBA")
    d = ImageDraw.Draw(im)
    s = max(3, size // 17) * SS
    for x in (int(pad * .36), w - int(pad * .36)):
        y = int(h * .1)
        while y < h * .9:
            d.rounded_rectangle([x - s / 2, y, x + s / 2, min(h * .9, y + s * 3.1)], s / 2, fill=NAVY + (255,))
            y += s * 4.7
    d.text((pad - l, int(h * .5)), text, font=f, fill=NAVY + (255,), anchor="lm")
    return im.resize((w // SS, h // SS), Image.LANCZOS)

def over(frame, im, x, y):
    """Lays an RGBA picture on a frame (h, w, 3), cut at its edges."""
    H, W = frame.shape[:2]
    a = np.asarray(im).astype(np.float32)
    x0, y0, x1, y1 = max(0, x), max(0, y), min(W, x + a.shape[1]), min(H, y + a.shape[0])
    if x1 <= x0 or y1 <= y0: return
    a = a[y0 - y:y1 - y, x0 - x:x1 - x]
    al = a[..., 3:] / 255
    frame[y0:y1, x0:x1] = (frame[y0:y1, x0:x1] * (1 - al) + a[..., :3] * al).astype(np.uint8)

def lay(frame, text, x, y, size, t, left, tilt=-1.4, fill=CREAM):
    """The tape at time t (s) after it comes, `left` seconds before it has to be gone. x, y = middle of its left end."""
    if t < 0 or left <= 0: return
    im = tape(text, size, fill)
    k = min(1, t / .30); k = 1 - (1 - k) ** 3
    q = min(1, left / .16); q = q * q
    w = max(2, int(im.width * k * q))
    im = im.crop((0, 0, w, im.height)) if left > .16 else im.crop((im.width - w, 0, im.width, im.height))
    if w < 8: return
    edge = 26
    big = Image.new("RGBA", (im.width + edge * 2, im.height + edge * 2), (0, 0, 0, 0))
    shadow = Image.new("L", big.size, 0); ImageDraw.Draw(shadow).rectangle([edge, edge + 9, edge + im.width, edge + 9 + im.height], fill=150)
    big.putalpha(shadow.filter(ImageFilter.GaussianBlur(9)))
    big.alpha_composite(im, (edge, edge))
    turn = tilt + 1.6 * np.exp(-t * 7) * np.cos(t * 17)
    r = big.rotate(-turn if tilt > 0 else turn * -1, Image.BICUBIC, expand=True)
    dx = 0 if left > .16 else tape(text, size, fill).width - w
    over(frame, r, int(x - edge + dx - (r.width - big.width) / 2), int(y - r.height / 2))
