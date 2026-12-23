"""Draws what a recording sounds like: loudness on top, pitch (50 Hz to 12 kHz, low at the bottom) below, seconds along the side."""
import json, os, re, urllib.request
import numpy as np
from PIL import Image, ImageDraw, ImageFont

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "out", "waves")
RATE = 24000
W, H, TOP, PAD = 600, 110, 34, 18
FONT = ImageFont.truetype("arial.ttf", 12)
RAMP = np.array([[8, 8, 20], [40, 20, 90], [150, 40, 110], [240, 110, 50], [255, 220, 120], [255, 255, 240]], float)


def load(i):
    p = os.path.join(OUT, str(i) + ".npy")
    return np.load(p).astype(np.float32) / 32768 if os.path.exists(p) else np.zeros(0, np.float32)


def spectra(w, frames, size=2048):
    pad = np.concatenate([np.zeros(size // 2, np.float32), w, np.zeros(size, np.float32)])
    at = (np.linspace(0, max(1, len(w) - 1), frames)).astype(int)
    return np.abs(np.fft.rfft(np.stack([pad[a:a + size] for a in at]) * np.hanning(size), axis=1)) / (size / 4)


def rms(w, ms=20):
    n = int(RATE * ms / 1000)
    m = len(w) // n
    return np.sqrt((w[:m * n].reshape(m, n) ** 2).mean(1) + 1e-12) if m else np.zeros(1)


def names(ids):
    """name, creator, length and description of every number, straight from Roblox (kept in names.json)"""
    p = os.path.join(OUT, "names.json")
    book = json.load(open(p, encoding="utf8")) if os.path.exists(p) else {}
    todo = [str(i) for i in ids if str(i) not in book]
    for k in range(0, len(todo), 40):
        url = "https://apis.roblox.com/toolbox-service/v1/items/details?assetIds=" + ",".join(todo[k:k + 40])
        for d in json.load(urllib.request.urlopen(url, timeout=20))["data"]:
            a = d["asset"]
            book[str(a["id"])] = [a["name"].replace(" (SFX)", "").strip(), d["creator"]["name"], a.get("duration"),
                                  re.sub(r"\s+", " ", (a.get("description") or "").split("Duration:")[0]).strip()]
    if todo:
        json.dump(book, open(p, "w", encoding="utf8"), indent=0, ensure_ascii=False)
    return book


def tile(i, name=""):
    im = Image.new("RGB", (W + 8, H + TOP + PAD + 16), (22, 22, 26))
    d = ImageDraw.Draw(im)
    w = load(i)
    long = len(w) / RATE
    d.text((4, 1), f"{i}  {long:.1f}s  {name}"[:96], font=FONT, fill=(255, 240, 200))
    if len(w) < 500:
        return im
    # loudness, 60 dB high
    r = 20 * np.log10(rms(w, max(5, long * 1000 / W)))
    for x in range(W):
        v = r[min(len(r) - 1, int(x / W * len(r)))]
        h = max(0, min(1, (v + 60) / 60)) * TOP
        d.line((4 + x, 16 + TOP, 4 + x, 16 + TOP - h), fill=(120, 200, 160))
    s = spectra(w, W)
    f = np.geomspace(50, 11900, H)
    bins = f / (RATE / 2) * (s.shape[1] - 1)
    lo = bins.astype(int)
    fr = bins - lo
    m = s[:, lo] * (1 - fr) + s[:, np.minimum(lo + 1, s.shape[1] - 1)] * fr
    db = np.clip((20 * np.log10(m + 1e-9) + 88) / 78, 0, 1).T[::-1]
    idx = db * (len(RAMP) - 1)
    a = np.minimum(idx.astype(int), len(RAMP) - 2)
    rgb = RAMP[a] + (RAMP[a + 1] - RAMP[a]) * (idx - a)[..., None]
    im.paste(Image.fromarray(rgb.astype(np.uint8)), (4, 18 + TOP))
    step = 0.1 if long < 1.2 else 0.25 if long < 3 else 0.5 if long < 7 else 1 if long < 16 else 5 if long < 80 else 10
    for k in range(int(long / step) + 1):
        x = 4 + k * step / long * W
        d.line((x, 18 + TOP + H, x, 22 + TOP + H), fill=(200, 200, 200))
        if k % 2 == 0:
            d.text((x + 2, 18 + TOP + H), f"{k * step:g}", font=FONT, fill=(200, 200, 200))
    for hz in (100, 1000, 5000):
        y = 18 + TOP + H - np.log(hz / 50) / np.log(11900 / 50) * H
        d.line((4, y, 10, y), fill=(255, 255, 255))
    return im


def sheet(ids, path, cols=3):
    known = names(ids)
    t = [tile(i, known.get(str(i), [""])[0]) for i in ids]
    w, h = t[0].size
    im = Image.new("RGB", (w * cols, h * ((len(t) + cols - 1) // cols)))
    for k, x in enumerate(t):
        im.paste(x, (k % cols * w, k // cols * h))
    im.save(path)
    return path
