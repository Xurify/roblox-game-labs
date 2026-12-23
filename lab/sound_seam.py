"""Do the long recordings go over into their own start without a hole or a bump? python lab/sound_seam.py nobody-got-on
Puts the end and the start together exactly as SoundKit does and compares the loudness there with the rest of the recording."""
import os, re, sys
import numpy as np
import sound_draw as draw
from scipy import signal

HERE = os.path.dirname(os.path.abspath(__file__))
R = draw.RATE
src = open(os.path.join(HERE, "..", "games", sys.argv[1], "src/client/Sounds/Library.luau"), encoding="utf8").read()
HIGH = signal.butter(2, 60 / (R / 2), "high", output="sos")
db = lambda x: 20 * np.log10(np.maximum(x, 1e-6))
print("%-11s %6s %6s | in the recording: usual change in 0.1 s, least, most | at the seam: change, least, most | click" % ("", "long", "over"))
for m in re.finditer(r"\n\t(\w+) = \{ (\d{7,}), ([\d.]+), ([\d.]+), ([\d.]+), ([\d.]+) \}", src):
    name, i, a, b, over = m[1], m[2], float(m[3]), float(m[4]), float(m[5])
    w = signal.sosfilt(HIGH, draw.load(i))
    b = min(b, len(w) / R)
    if name in ("radio", "bed"):
        whole = len(draw.load(i)) / R
        print("%-11s %6.1f  plays through and begins again after its own end (%.0f s looked at)" % (name, b, whole))
        continue
    x = w[int(a * R):int(b * R)]
    n = int(over * R)
    if n:
        k = np.linspace(0, np.pi / 2, n)
        mix = x[-n:] * np.cos(k) + x[:n] * np.sin(k)
        seam = np.concatenate([x[-2 * n:-n], mix, x[n:2 * n]])
    else:
        seam = np.concatenate([x[-2 * R:], x[:2 * R]])
    r, s = db(draw.rms(x, 100)), db(draw.rms(seam, 100))
    # a click: a jump between two samples that the recording itself never has
    mid = len(seam) // 2 if not n else n
    jump = np.abs(np.diff(seam[mid - 40:mid + 40])).max() / np.percentile(np.abs(np.diff(x)), 99.9)
    print("%-11s %6.1f %6.1f | %.1f dB  %.0f  %.0f | %.1f dB  %.0f  %.0f | %.1f %s" % (name, b - a, over, np.percentile(np.abs(np.diff(r)), 90), np.percentile(r, 1), np.percentile(r, 99),
          np.abs(np.diff(s)).max(), s.min(), s.max(), jump, "LOOK" if s.min() < r.min() - 1.5 or s.max() > r.max() + 1.5 or jump > 2 else "ok"))
