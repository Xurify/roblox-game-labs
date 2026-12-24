"""Joins the tiles of the posed valley pictures from scrap-titans.luau (PART = "scenes") into whole pictures.

  python lab/routes-extra/manual-pages/scene.py <folder with output.log and tiles> <folder for the pictures>
"""
import os, re, sys
import cv2
import numpy as np

src, out = sys.argv[1:3]
os.makedirs(out, exist_ok=True)
figs = {}
for ln in open(os.path.join(src, "output.log"), encoding="utf8"):
    m = re.search(r"MAN fig (\S+) px (\S+) box (\S+) (\S+) (\S+) (\S+) grid (\d+) (\d+) vp (\S+) (\S+) eye (.*)", ln)
    if m:
        n = [float(x) for x in m.groups()[1:10]]
        figs[m[1]] = {"px": n[0], "box": n[1:5], "eye": [float(x) for x in m[11].split()], "tiles": []}
    m = re.search(r"MAN tile (\S+) (\d+) (\d+) (\S+) (.*)", ln)
    if m:
        figs[m[1]]["tiles"].append((int(m[2]), int(m[3]), float(m[4]), [float(x) for x in m[5].split()]))


def rot(c):
    return np.array(c[3:12]).reshape(3, 3)


for name, f in figs.items():
    files = [(os.path.join(src, f"{name}__{r}_{c}s.jpg"), fov, cf) for r, c, fov, cf in f["tiles"]]
    if not all(os.path.exists(p) for p, _, _ in files):
        print(name, "left out, a tile is missing")
        continue
    px, (x0, x1, y0, y1) = f["px"], f["box"]
    W, H = int(np.ceil((x1 - x0) / px)), int(np.ceil((y1 - y0) / px))
    total, weight = np.zeros((H, W, 3), np.float32), np.zeros((H, W), np.float32)
    for path, fov, cf in files:
        img = cv2.imread(path)
        h, w = img.shape[:2]
        k = h / 2 / np.tan(np.radians(fov) / 2)
        A = np.array([[px, 0, x0 + px / 2], [0, -px, y1 - px / 2], [0, 0, -1]])
        C = np.array([[k, 0, -(w / 2 - 0.5)], [0, -k, -(h / 2 - 0.5)], [0, 0, -1]])
        M = C @ (rot(cf).T @ rot(f["eye"])) @ A
        ys, xs = np.mgrid[0:h, 0:w].astype(np.float32)
        # soft borders, and nothing from the strip with the lab's stand-ins for Roblox's own buttons
        mask = np.clip(np.minimum.reduce([xs - 2, w - 3 - xs, ys - 58, h - 3 - ys]) / 14, 0, 1)
        m = cv2.warpPerspective(mask, M, (W, H), flags=cv2.INTER_LINEAR | cv2.WARP_INVERSE_MAP)
        total += cv2.warpPerspective(img.astype(np.float32), M, (W, H), flags=cv2.INTER_CUBIC | cv2.WARP_INVERSE_MAP, borderMode=cv2.BORDER_REPLICATE) * m[..., None]
        weight += m
    pic = np.clip(total / np.maximum(weight, 1e-4)[..., None], 0, 255).astype(np.uint8)
    # leave out a rim that no tile covered
    good = weight > 0.5
    rows, cols = np.nonzero(good.mean(1) > 0.98)[0], np.nonzero(good.mean(0) > 0.98)[0]
    pic = pic[rows.min():rows.max() + 1, cols.min():cols.max() + 1]
    cv2.imwrite(os.path.join(out, name + ".png"), pic)
    print(name, pic.shape[1], pic.shape[0])
