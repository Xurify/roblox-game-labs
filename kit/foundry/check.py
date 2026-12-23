"""Measure every rendered sound: length, loudest point, start delay, end level. Prints only what looks wrong."""
import sys, wave
from pathlib import Path
import numpy as np
bad = 0; n = 0
for p in sorted(Path(__file__).parent.glob("out/*/*.wav")):
    s = p.parent.name
    if s == "_band" or (len(sys.argv) > 1 and s not in sys.argv[1:]): continue
    with wave.open(str(p)) as w: x = np.frombuffer(w.readframes(w.getnframes()), "<i2").reshape(-1, 2) / 32768
    n += 1; why = []
    if len(x) < 400: print(s, p.stem, "EMPTY", len(x)); bad += 1; continue
    m = np.abs(x).max(1); pk = m.max(); on = np.argmax(m > pk * 0.1) / 44100
    loop = p.stem.startswith("_")
    if pk < 0.1: why.append(f"quiet {pk:.3f}")
    if pk > 0.995: why.append("clips")
    if abs(x.mean()) > 0.01: why.append(f"dc {x.mean():.3f}")
    if not loop and m[-60:].max() > 0.03: why.append(f"ends abruptly {m[-60:].max():.2f}")
    if not loop and on > 0.12: why.append(f"late {on*1000:.0f}ms")
    if loop and np.abs(x[0] - x[-1]).max() > 0.12: why.append(f"seam {np.abs(x[0]-x[-1]).max():.2f}")
    if not loop and len(x) > 44100 * 6: why.append(f"long {len(x)/44100:.1f}s")
    if why: bad += 1; print(s, p.stem, "; ".join(why))
print(f"{n} files, {bad} to look at")
