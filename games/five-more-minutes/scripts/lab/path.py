"""Reads the CAM lines of a run: does the camera jump?  python scripts/lab/path.py <output.log> [picture.png]
A jump of place = a step much longer than speed times time; a jump of speed = a change in one frame that its neighbours do not share."""
import re, sys
from statistics import median
rows = []
for l in open(sys.argv[1], encoding="utf8", errors="ignore"):
    m = re.search(r"CAM ([\d.]+) (\S+) (\S+) (\S+) .*turn=(\S+) fov=(\S+) (\w+)", l)
    if m:
        t, x, y, z, turn, fov = map(float, m.groups()[:6])
        rows.append((t, x, y, z, turn, fov, m.group(7)))
v = [0.0]
for a, b in zip(rows, rows[1:]):
    d = sum((b[i] - a[i]) ** 2 for i in (1, 2, 3)) ** 0.5
    v.append(d / max(b[0] - a[0], 1e-3))
acc = [0.0] + [abs(q - p) / max(b[0] - a[0], 1e-3) for p, q, a, b in zip(v, v[1:], rows, rows[1:])]
out = {}
for i, r in enumerate(rows):
    o = out.setdefault(r[6], [0, 0, 0, 0, 0, 0.0])
    o[0] += 1
    o[1] = max(o[1], v[i])
    o[2] = max(o[2], acc[i])
    o[3] = max(o[3], r[4])
    near = median(acc[max(0, i - 3):i + 4])
    whole = all(rows[j][0] - rows[j - 1][0] < 0.4 for j in range(max(1, i - 1), i + 1))  # lines the log has lost are no jump
    if whole and acc[i] > 260 and acc[i] > 6 * near + 60:
        o[4] += 1
        print("  look at", r[6], "t=%.2f" % r[0], "speed %.0f -> %.0f" % (v[i - 1], v[i]))
for k, o in out.items():
    print(f"{k:6} frames {o[0]:4}  fastest {o[1]:6.0f} studs/s  strongest pull {o[2]:6.0f} studs/s2  fastest turn {o[3]:4.0f} deg/s  jumps {o[4]}")
if len(sys.argv) > 2:
    from PIL import Image, ImageDraw
    W, H = 1400, 420
    im = Image.new("RGB", (W, H), "white"); d = ImageDraw.Draw(im)
    T = rows[-1][0] or 1
    ys = [r[2] for r in rows]; lo, hi, top = min(ys), max(ys), max(v)
    P = lambda t, k: (30 + t / T * (W - 60), H - 30 - k * (H - 60))
    d.line([P(r[0], (r[2] - lo) / (hi - lo + 1e-6)) for r in rows], fill=(40, 60, 160), width=3)
    d.line([P(r[0], s / top) for r, s in zip(rows, v)], fill=(200, 60, 50), width=2)
    last = ""
    for r in rows:
        if r[6] != last:
            last = r[6]; x = P(r[0], 0)[0]; d.line([(x, 20), (x, H - 30)], fill=(190, 190, 190)); d.text((x + 4, 14), last, fill="black")
    d.text((30, H - 22), "blue: height of the camera %.0f to %.0f studs, red: its speed, 0 to %.0f studs/s, %.1f s" % (lo, hi, top, T), fill="black")
    im.save(sys.argv[2])
