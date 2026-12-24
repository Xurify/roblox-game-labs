"""Turns the tile pairs of scrap-titans.luau into PNGs without a background.

  python lab/routes-extra/manual/cut.py <folder with output.log and tiles> <folder for the PNGs> [--tall 1400]

Each tile exists before a black and a white wall. What the two have in common is the figure, the difference is what
shines through. The camera only turns between tiles, so they join exactly.
"""
import argparse, json, os, re
import cv2
import numpy as np

ap = argparse.ArgumentParser()
ap.add_argument("src")
ap.add_argument("out")
ap.add_argument("--tall", type=float, default=1650, help="height of a whole picture frame in pixels; the route shoots it at TALL")
ap.add_argument("--shot", type=float, default=2900)
a = ap.parse_args()
os.makedirs(a.out, exist_ok=True)
figs, order = {}, []
for ln in open(os.path.join(a.src, "output.log"), encoding="utf8"):
    m = re.search(r"MAN fig (\S+) px (\S+) box (\S+) (\S+) (\S+) (\S+) grid (\d+) (\d+) vp (\S+) (\S+) eye (.*)", ln)
    if m:
        n = [float(x) for x in m.groups()[1:10]]
        figs[m[1]] = {"px": n[0], "box": n[1:5], "vp": n[7:9], "eye": [float(x) for x in m[11].split()], "tiles": [], "spots": [], "far": 1}
        order.append(m[1])
    m = re.search(r"MAN scale (\S+) (\S+)", ln)
    if m:
        figs[m[1]]["far"] = float(m[2])
    m = re.search(r"MAN spot (\S+) (\S+) (\S+) (\S+)", ln)
    if m:
        figs[m[1]]["spots"].append((m[2], float(m[3]), float(m[4])))
    m = re.search(r"MAN tile (\S+) (\d+) (\d+) (\S+) (.*)", ln)
    if m:
        figs[m[1]]["tiles"].append((int(m[2]), int(m[3]), float(m[4]), [float(x) for x in m[5].split()]))


def rot(c):
    return np.array(c[3:12]).reshape(3, 3)


index = {}
for name in order:
    f = figs[name]
    files = {(r, c, k): os.path.join(a.src, f"{name}__{r}_{c}{k}.jpg") for r, c, _, _ in f["tiles"] for k in "kw"}
    lost = [os.path.basename(p) for p in files.values() if not os.path.exists(p)]
    if lost:
        print(name, "left out, no", *lost)
        continue
    px, (x0, x1, y0, y1) = f["px"], f["box"]
    W, H = int(np.ceil((x1 - x0) / px)), int(np.ceil((y1 - y0) / px))
    sums = {k: np.zeros((H, W, 3), np.float32) for k in "kw"}
    weight = np.zeros((H, W), np.float32)
    for r, c, fov, cf in f["tiles"]:
        img = {k: cv2.imread(files[r, c, k]) for k in "kw"}
        h, w = img["k"].shape[:2]
        t = np.tan(np.radians(fov) / 2)
        A = np.array([[px, 0, x0 + px / 2], [0, -px, y1 - px / 2], [0, 0, -1]])
        B = rot(cf).T @ rot(f["eye"])
        k = h / 2 / t
        C = np.array([[k, 0, -(w / 2 - 0.5)], [0, -k, -(h / 2 - 0.5)], [0, 0, -1]])
        M = C @ B @ A
        # soft borders, and nothing from the strip with the stand-ins for Roblox's buttons
        ys, xs = np.mgrid[0:h, 0:w].astype(np.float32)
        mask = np.clip(np.minimum.reduce([xs - 2, w - 3 - xs, ys - 58, h - 3 - ys]) / 10, 0, 1)
        flags = cv2.INTER_CUBIC | cv2.WARP_INVERSE_MAP
        m = cv2.warpPerspective(mask, M, (W, H), flags=cv2.INTER_LINEAR | cv2.WARP_INVERSE_MAP)
        for q in "kw":
            sums[q] += cv2.warpPerspective(img[q].astype(np.float32), M, (W, H), flags=flags, borderMode=cv2.BORDER_REPLICATE) * m[..., None]
        weight += m
    K, White = (np.clip(sums[q] / np.maximum(weight, 1e-4)[..., None], 0, 255) for q in "kw")
    rim = np.concatenate([White[:6].reshape(-1, 3), White[-6:].reshape(-1, 3)])
    paper, dark = np.median(rim, axis=0), np.median(np.concatenate([K[:6].reshape(-1, 3), K[-6:].reshape(-1, 3)]), axis=0)
    alpha = 1 - ((White - K) / (paper - dark)).mean(axis=2)
    s = a.tall / a.shot
    size = (round(W * s), round(H * s))
    alpha = cv2.resize(alpha, size, interpolation=cv2.INTER_AREA)
    ink = cv2.resize(K - dark * (1 - np.clip(cv2.resize(alpha, (W, H)), 0, 1))[..., None], size, interpolation=cv2.INTER_AREA)
    alpha = np.clip((alpha - 0.02) / 0.955, 0, 1)
    col = np.where(alpha[..., None] > 0, ink / np.maximum(alpha, 0.02)[..., None], 0)
    out = np.dstack([np.clip(col, 0, 255), alpha * 255]).round().astype(np.uint8)
    solid = cv2.morphologyEx((alpha > 0.06).astype(np.uint8), cv2.MORPH_OPEN, np.ones((2, 2), np.uint8))
    yy, xx = np.nonzero(solid)
    bx, by, ex, ey = max(0, xx.min() - 6), max(0, yy.min() - 6), xx.max() + 7, yy.max() + 7
    cut = out[by:ey, bx:ex]
    edge = max((out[0, :, 3] > 40).sum(), (out[-1, :, 3] > 40).sum(), (out[:, 0, 3] > 40).sum(), (out[:, -1, 3] > 40).sum())
    cv2.imwrite(os.path.join(a.out, name + ".png"), cut)
    # where the crop sits on the sheet of its frame, in pixels, measured from the middle of the view
    index[name] = {"w": cut.shape[1], "h": cut.shape[0], "left": round(x0 / px * s + bx, 1), "top": round(-y1 / px * s + by, 1), "holes": int((weight < 0.01).sum()), "touches": int(edge)}
    index[name]["left"], index[name]["top"] = float(index[name]["left"]), float(index[name]["top"])
    index[name]["perUnit"] = round(s / px / f["far"], 2)
    index[name]["spots"] = [(n, round((x - x0) / px * s - bx), round((y1 - y) / px * s - by)) for n, x, y in f["spots"]]
    print(name, {k: v for k, v in index[name].items() if k != "spots"}, "paper", paper.round(), "dark", dark.round())
json.dump(index, open(os.path.join(a.out, "index.json"), "w"), indent=1)
