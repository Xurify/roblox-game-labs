"""Draws what carve.luau wrote: python carve.py in.json out.jpg [width]"""
import json, sys, numpy as np
from PIL import Image, ImageDraw
d = json.load(open(sys.argv[1])); W = int(sys.argv[3]) if len(sys.argv) > 3 else 800; H = W * 9 // 16
L = np.array([-.35, .8, .55]); L = L / np.linalg.norm(L)
ims = []
for name, sc in sorted(d["scenes"].items()):
    img = np.zeros((H, W, 3)); img[:] = np.array([.62, .3, .16]); zb = np.full((H, W), 1e9)
    foc = H / 2 / np.tan(np.radians(sc["fov"]) / 2)
    for part in sc["parts"]:
        v = np.array(part["v"]); c = np.array(part["c"]); f = np.array(part["f"]).reshape(-1, 3) - 1
        n = np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]])
        vn = np.zeros_like(v); 
        key = {}
        ids = np.array([key.setdefault(tuple(np.round(p * 400).astype(int)), len(key)) for p in v])
        acc = np.zeros((len(key), 3))
        for k in range(3): np.add.at(acc, ids[f[:, k]], n)
        vn = acc[ids]; vn /= np.linalg.norm(vn, axis=1, keepdims=True) + 1e-9
        z = -v[:, 2]; sx = W / 2 + v[:, 0] / z * foc; sy = H / 2 - v[:, 1] / z * foc
        lit = .42 + .62 * np.clip(vn @ L, 0, 1) + .12 * np.clip(vn[:, 2], 0, 1)
        for t in f:
            if (z[t] < .1).any(): continue
            x, y = sx[t], sy[t]
            x0, x1, y0, y1 = max(0, int(x.min())), min(W - 1, int(x.max()) + 1), max(0, int(y.min())), min(H - 1, int(y.max()) + 1)
            if x0 > x1 or y0 > y1: continue
            a = (x[1] - x[0]) * (y[2] - y[0]) - (x[2] - x[0]) * (y[1] - y[0])
            if a >= 0: continue  # seen from behind
            gx, gy = np.meshgrid(np.arange(x0, x1 + 1), np.arange(y0, y1 + 1))
            w1 = ((gx - x[0]) * (y[2] - y[0]) - (x[2] - x[0]) * (gy - y[0])) / a
            w2 = ((x[1] - x[0]) * (gy - y[0]) - (gx - x[0]) * (y[1] - y[0])) / a
            w0 = 1 - w1 - w2; m = (w0 >= -1e-6) & (w1 >= -1e-6) & (w2 >= -1e-6)
            zz = w0 * z[t[0]] + w1 * z[t[1]] + w2 * z[t[2]]
            m &= zz < zb[y0:y1 + 1, x0:x1 + 1]
            if not m.any(): continue
            col = sum(w[..., None] * (c[i] * lit[i])[None, None] for w, i in ((w0, t[0]), (w1, t[1]), (w2, t[2])))
            zb[y0:y1 + 1, x0:x1 + 1][m] = zz[m]; img[y0:y1 + 1, x0:x1 + 1][m] = col[m]
    im = Image.fromarray((np.clip(img, 0, 1) * 255).astype("uint8")); ImageDraw.Draw(im).text((8, 8), name); ims.append(im)
o = Image.new("RGB", (W * min(2, len(ims)), H * ((len(ims) + 1) // 2)))
for i, m in enumerate(ims): o.paste(m, (i % 2 * W, i // 2 * H))
o.save(sys.argv[2], quality=90)
