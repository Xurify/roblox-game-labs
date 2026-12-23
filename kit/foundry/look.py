"""Picture of sounds for judging without ears: spectrogram, level and numbers. look.py out.png a.wav b.wav ..."""
import subprocess
import sys

import numpy as np
import scipy.signal as sg
from PIL import Image, ImageDraw

SR = 44100


def read(p):
    raw = subprocess.run(["ffmpeg", "-v", "error", "-i", p, "-f", "f32le", "-ac", "2", "-ar", str(SR), "-"], capture_output=True).stdout
    return np.frombuffer(raw, np.float32).reshape(-1, 2).astype(float)


def pane(x, name, w=460, h=230):
    m = x.mean(1)
    f, t, z = sg.stft(np.pad(m, 1024), SR, nperseg=1024, noverlap=1024 - max(32, len(m) // w), boundary=None)
    db = 20 * np.log10(np.abs(z) + 1e-7)
    db = np.clip((db - db.max() + 80) / 80, 0, 1)
    lf = np.geomspace(35, 18000, h - 50)
    rows = np.clip(np.searchsorted(f, lf), 1, len(f) - 1)
    img = db[rows][::-1]
    img = np.array(Image.fromarray((img * 255).astype(np.uint8)).resize((w, h - 50)))
    k = img / 255.0
    rgb = np.stack([np.clip(k * 2.2 - 0.5, 0, 1), np.clip(k * 1.8 - 0.8, 0, 1) ** 1.1, np.clip(np.sin(k * 3.1) * 0.75, 0, 1)], 2)
    out = Image.new("RGB", (w, h), (12, 12, 16))
    out.paste(Image.fromarray((rgb * 255).astype(np.uint8)), (0, 14))
    d = ImageDraw.Draw(out)
    e = np.abs(m)
    n = len(e) // w + 1
    for i in range(w):
        s = e[i * n : i * n + n]
        if len(s):
            v = s.max() * 17
            d.line([(i, h - 18 - v), (i, h - 18 + v)], fill=(120, 220, 200))
    if len(m) < 8:
        return out
    cen = (np.abs(np.fft.rfft(m)) ** 2 * np.fft.rfftfreq(len(m), 1 / SR)).sum() / ((np.abs(np.fft.rfft(m)) ** 2).sum() + 1e-9)
    d.text((3, 1), f"{name}  {len(m) / SR:.2f}s  centre {cen:.0f} Hz  peak {np.abs(x).max():.2f}", fill=(240, 240, 240))
    return out


if __name__ == "__main__":
    out, files = sys.argv[1], sys.argv[2:]
    cols = 4
    ps = [pane(read(p), p.replace("\\", "/").split("/")[-1].rsplit(".", 1)[0]) for p in files]
    W, H = ps[0].size
    sheet = Image.new("RGB", (cols * (W + 6), -(-len(ps) // cols) * (H + 6)))
    for i, p in enumerate(ps):
        sheet.paste(p, ((i % cols) * (W + 6), i // cols * (H + 6)))
    sheet.save(out)
