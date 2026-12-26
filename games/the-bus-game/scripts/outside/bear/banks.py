"""Paints the two walls of the storm (Storm/Fur/BankA, BankB): python scripts/outside/bear/banks.py
Heaps of soft balls that melt into each other, lit from the upper left. The rendered fur looked like rock in Roblox (photographed 25 December 2026), separate balls like
pebbles, and one surface with bumps on it like cliffs again."""
import os
from concurrent.futures import ProcessPoolExecutor

import numpy as np

W, H, K = 372, 248, 2  # K = drawn larger, then made small: soft edges. Two files of text, each below Roblox' 200,000 characters
HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "../../../src/client/Storm/Fur")


def smooth(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def blur(q, s):
    """Gaussian, with the edge repeated outside"""
    r = int(s * 3) + 1
    k = np.exp(-0.5 * (np.arange(-r, r + 1) / s) ** 2)
    k /= k.sum()
    for axis in (0, 1):
        pad = [(r, r) if a == axis else (0, 0) for a in (0, 1)]
        q = np.apply_along_axis(lambda v: np.convolve(v, k, "valid"), axis, np.pad(q, pad, "edge"))
    return q


# towers: x, top, radius, as parts of the wide and the high
TOWERS = {
    "BankA": [(.10, .50, .17), (.27, .25, .24), (.42, .15, .22), (.57, .27, .22), (.74, .20, .20), (.90, .46, .18)],
    "BankB": [(.09, .42, .18), (.24, .16, .22), (.40, .33, .21), (.56, .36, .20), (.72, .17, .23), (.90, .38, .19)],
}


def puffs(rng, name, w, h):
    """Balls x, y, z, r: a few big heads, smaller ones that swell out of them, and out of those smaller ones again"""
    list_ = []
    def grow(x, y, z, r, depth):
        list_.append((x, y, z, r))
        if depth == 0:
            return
        for i in range(11 if depth == 2 else 4):
            # all over the side one sees, more of them at the top
            a = rng.uniform(-np.pi, np.pi)
            up = rng.uniform(-0.45, 1)
            out = np.sqrt(1 - up * up)
            k = rng.uniform(0.34, 0.56)
            grow(x + r * 0.8 * out * np.sin(a), y - r * 0.8 * up, z + r * 0.8 * out * abs(np.cos(a)), r * k, depth - 1)
    for x, top, r in TOWERS[name]:
        cx, cy, R = x * w, (top + r) * h, r * h
        grow(cx, cy, 0, R, 2)
        y = cy + R * 0.9
        while y < h * 1.1:  # what it stands on: broader and nearer, down to the ground
            grow(cx + rng.uniform(-0.5, 0.5) * R, y, R * 0.45, R * rng.uniform(0.85, 1.1), 1)
            y += R * 0.8
    return list_


def bank(name, seed):
    rng = np.random.default_rng(seed)
    w, h = W * K, H * K
    Y, X = np.mgrid[0:h, 0:w].astype(np.float64)
    melt = h * 0.012  # how softly one ball runs into the next
    top, edge = np.zeros_like(X), np.zeros_like(X)
    for x, y, z, r in puffs(rng, name, w, h):
        d = np.sqrt((X - x) ** 2 + (Y - y) ** 2)
        high = z + np.where(d < r * 0.96, np.sqrt(np.maximum(r * r - d * d, 0)), r * 0.28 - (d - r * 0.96) * 3.4)
        top += np.exp(np.clip((high - h * 0.3) / melt, -300, 300))
        edge += np.exp(np.clip((r - d) / (h * 0.008), -300, 60))
    z = blur(np.log(top + 1e-200) * melt, 1.5 * K)
    thick = smooth(-0.004 * h, 0.02 * h, np.log(edge + 1e-200) * h * 0.008)
    gy, gx = np.gradient(z)
    n = 1 / np.sqrt(1 + gx * gx + gy * gy)
    lit = (0.34 * gx + 0.7 * gy + 0.62) * n
    light = 0.3 + 0.7 * smooth(-0.5, 1.0, lit)
    # between the balls it is a little darker
    light *= 1 - 0.22 * np.clip((blur(z, 7 * K) - z) / (h * 0.03), 0, 1)
    # light goes through a cloud: the shade is never hard
    light = 0.5 * light + 0.3 * blur(light, 3 * K) + 0.2 * blur(light, 16 * K)
    # darker and quieter towards the ground
    down = smooth(0.4, 1, Y / h)
    light = np.clip(light * (1 - 0.45 * down) + 0.1 * down, 0, 1)
    # the next piece lies over the soft sides, and the foot fades away
    side = X / w
    thick *= smooth(0, 0.16, side) * smooth(0, 0.16, 1 - side) * (1 - smooth(0.88, 0.99, Y / h))
    small = lambda v: v.reshape(H, K, W, K).mean((1, 3))
    return small(light * thick) / np.maximum(small(thick), 1e-3), small(thick)


def code(v):
    return np.clip(np.floor(v * 63 + 0.5), 0, 63).astype(np.uint8) + 48


def paint(name, seed):
    light, thick = bank(name, seed)
    pair = np.stack([code(light), code(thick)], 2).reshape(H, W * 2)
    text = "\n".join(bytes(row).decode("ascii") for row in pair)
    assert "]===]" not in text
    with open(os.path.join(OUT, name + ".luau"), "w", encoding="ascii", newline="\n") as f:
        f.write("--!strict\n-- Painted by scripts/outside/bear/banks.py, do not edit. Two characters a point: light, density, 0 to 63 from \"0\" on\n")
        f.write("return { wide = %d, high = %d, text = [===[\n%s]===] }\n" % (W, H, text))


if __name__ == "__main__":
    with ProcessPoolExecutor(2) as pool:
        list(pool.map(paint, ("BankA", "BankB"), (4, 9)))
