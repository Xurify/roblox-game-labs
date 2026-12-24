"""Turns the pairs (before a white and a black wall) into pictures without a background, cut to size.

  python manual/camera/cut.py <folder of the lab> <out folder> [names ...]
"""
import os, sys
from concurrent.futures import ThreadPoolExecutor
import cv2
import numpy as np

def matte(w, k):
    w, k = w.astype(np.float32), k.astype(np.float32)
    # what the wall adds, compared with what it adds where nothing stands
    full = np.median(np.concatenate([(w - k)[-40:, :60].reshape(-1, 3), (w - k)[-40:, -60:].reshape(-1, 3)]), axis=0)
    a = 1 - ((w - k) / np.maximum(full, 1)).mean(axis=2)
    a = np.clip((a - 0.04) / 0.92, 0, 1)
    rgb = np.clip(k / np.maximum(a, 0.04)[..., None], 0, 255)
    # colour of the soft edge from the solid inside
    solid = (a > 0.97).astype(np.uint8)
    blur = cv2.GaussianBlur(k * solid[..., None], (0, 0), 2.2)
    much = cv2.GaussianBlur(solid.astype(np.float32), (0, 0), 2.2)
    near = blur / np.maximum(much, 1e-3)[..., None]
    edge = (a < 0.97) & (much > 0.05)
    rgb[edge] = near[edge]
    return rgb, a

def keep(a, least=0.002):
    n, lab, st, _ = cv2.connectedComponentsWithStats((a > 0.3).astype(np.uint8), connectivity=8)
    if n < 2:
        return a
    big = st[1:, 4].max()
    good = np.zeros(n, bool)
    good[1:] = st[1:, 4] > big * least
    m = cv2.dilate(good[lab].astype(np.uint8), np.ones((5, 5), np.uint8))
    return a * m

def strips(src, name, c, log):
    """The three strips of a big thing, laid onto one picture."""
    rows = [l for l in log if l[0] == name]
    whole = np.radians(rows[0][4])
    out, tall = None, 2000
    f = tall / 2 / np.tan(whole / 2)
    for _, row, nod, fov, _w in rows:
        im = cv2.imread(os.path.join(src, f"{name}_{row + 1}__f{c}.jpg"))
        if im is None:
            return None
        h, w = im.shape[:2]
        im[:110, :170] = im[125, 5]
        g = h / 2 / np.tan(np.radians(fov) / 2)
        if out is None:
            wide = int(w * f / g) // 2 * 2
            out = np.zeros((tall, wide, 3), np.float32)
            have = np.zeros((tall, wide), np.float32)
        t = np.radians(nod)
        up = np.array([[1, 0, 0], [0, np.cos(t), np.sin(t)], [0, -np.sin(t), np.cos(t)]]).T  # y down, z forward
        a = np.array([[g, 0, w / 2], [0, g, h / 2], [0, 0, 1]])
        b = np.array([[f, 0, wide / 2], [0, f, tall / 2], [0, 0, 1]])
        H = b @ up @ np.linalg.inv(a)
        ramp = np.minimum(np.arange(h), np.arange(h)[::-1]).astype(np.float32)
        m = np.repeat((np.clip(ramp - 3, 0, 60) / 60 + 1e-6)[:, None], w, axis=1)
        m[:110, :170] *= 1e-3  # there only the guess, unless another strip knows better
        size = (wide, tall)
        m = cv2.warpPerspective(m, H, size)
        out += cv2.warpPerspective(im.astype(np.float32), H, size, flags=cv2.INTER_CUBIC) * m[..., None]
        have += m
    # outside of all strips: the wall
    out = np.where(have[..., None] > 1e-7, out / np.maximum(have, 1e-7)[..., None], 255 if c == "w" else 0)
    return np.clip(out, 0, 255).astype(np.uint8)

def cut(src, name, kind, log=()):
    if any(l[0] == name for l in log):
        return trim(name, *(strips(src, name, c, log) for c in "wk"))
    w = cv2.imread(os.path.join(src, f"{name}__{kind}w.jpg"))
    k = cv2.imread(os.path.join(src, f"{name}__{kind}k.jpg"))
    if w is None or k is None:
        return None
    # the buttons of the lab in the corner
    w[:110, :170], k[:110, :170] = w[125, 5], k[125, 5]
    if kind == "t":
        w, k = (cv2.rotate(x, cv2.ROTATE_90_COUNTERCLOCKWISE) for x in (w, k))
    return trim(name, w, k)

def trim(name, w, k):
    if w is None or k is None:
        return None
    rgb, a = matte(w, k)
    a = keep(a)
    ys, xs = np.where(a > 0.05)
    if len(ys) < 50:
        print("empty", name)
        return None
    y0, y1, x0, x1 = ys.min(), ys.max() + 1, xs.min(), xs.max() + 1
    touch = [n for n, t in (("top", y0 < 2), ("bottom", y1 > a.shape[0] - 2), ("left", x0 < 2), ("right", x1 > a.shape[1] - 2)) if t]
    if touch:
        print("touches the edge:", name, touch)
    return np.dstack([rgb, a * 255])[y0:y1, x0:x1].astype(np.uint8)

if __name__ == "__main__":
    src, out = sys.argv[1:3]
    only = sys.argv[3:]
    os.makedirs(out, exist_ok=True)
    seen = set()
    log, todo = [], []
    for l in open(os.path.join(src, "output.log"), encoding="utf8", errors="replace"):
        if "STRIP " in l:
            q = l.split("STRIP ")[1].split()
            log.append((q[0], int(q[1]), *map(float, q[2:5])))
    for f in sorted(os.listdir(src)):
        if "__" not in f or f.endswith("__s.jpg"):
            continue
        name, end = f[:-4].rsplit("__", 1)
        if name[:-2] in {l[0] for l in log}:  # one strip of three
            name = name[:-2]
        if name in seen or (only and name not in only):
            continue
        seen.add(name)
        todo.append((name, end[0]))

    def one(job):
        im = cut(src, *job, log)
        if im is not None:
            cv2.imwrite(os.path.join(out, job[0] + ".png"), im)
    with ThreadPoolExecutor(8) as pool:
        list(pool.map(one, todo))
