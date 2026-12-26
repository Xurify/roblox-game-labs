"""Paints the two walls of the storm (Storm/Fur/BankA, BankB): python scripts/outside/bear/banks.py
One soft cloud surface: a few big towers that melt together, with smaller and smaller round bumps on them, lit from the
upper left. The rendered fur looked like rock in Roblox (photographed 25 December 2026), separate balls like pebbles."""
import os
import numpy as np

W, H, K = 288, 192, 2  # K = drawn larger, then made small: soft edges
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


def bumps(rng, X, Y, cell):
    """Round tops that melt into each other, 0 to 1"""
    n, m = int(X.max() / cell) + 4, int(Y.max() / cell) + 4
    px, py = rng.uniform(0, 1, (m, n)), rng.uniform(0, 1, (m, n))
    gx, gy = X / cell + 1, Y / cell + 1
    ix, iy = np.floor(gx).astype(int), np.floor(gy).astype(int)
    total = np.zeros_like(X)
    for dy in (-1, 0, 1):
        for dx in (-1, 0, 1):
            cx, cy = np.clip(ix + dx, 0, n - 1), np.clip(iy + dy, 0, m - 1)
            d = (gx - ix - dx - px[cy, cx]) ** 2 + (gy - iy - dy - py[cy, cx]) ** 2
            total += np.exp(-9 * d)
    return 1 - np.clip(-np.log(total + 1e-9) / 9, 0, 1)


# towers: x, top, radius, as parts of the wide and the high
TOWERS = {
    "BankA": [(.10, .50, .17), (.27, .25, .24), (.42, .10, .23), (.57, .27, .22), (.74, .20, .20), (.90, .46, .18)],
    "BankB": [(.09, .42, .18), (.24, .16, .22), (.40, .33, .21), (.56, .36, .20), (.72, .08, .25), (.90, .38, .19)],
}


def bank(name, seed):
    rng = np.random.default_rng(seed)
    w, h = W * K, H * K
    Y, X = np.mgrid[0:h, 0:w].astype(np.float64)
    b1, b2, b3 = bumps(rng, X, Y, h * 0.2), bumps(rng, X, Y, h * 0.095), bumps(rng, X, Y, h * 0.045)
    rough = 0.62 * b1 + 0.27 * b2 + 0.11 * b3
    # each tower is a round head on a broad body; what is lower stands nearer
    parts = []
    for x, top, r in TOWERS[name]:
        cx, cy, R = x * w, (top + r) * h, r * h
        dx, dy = (X - cx) / R, (Y - cy) / R
        body = np.where(dy > 0, dy * 0.28, dy)
        parts.append(1 - np.sqrt(dx * dx / (1 + 0.35 * np.clip(dy, 0, 3)) + body * body))
    q = 7.0
    form = np.log(sum(np.exp(q * p) for p in parts)) / q
    field = form + 0.55 * (rough - 0.62)
    thick = smooth(0.0, 0.075, field)
    # the surface: steep near the skyline, flat in the middle
    z = np.sqrt(np.clip(field, 0, 1.2) + 0.02) * h * 0.42 + (0.8 * b1 + 0.2 * b2) * h * 0.075
    z = blur(z, 3 * K)
    gy, gx = np.gradient(z)
    n = 1 / np.sqrt(1 + gx * gx + gy * gy)
    lit = (0.42 * gx + 0.72 * gy + 0.55) * n
    hollow = np.clip((blur(z, 9 * K) - z) / (h * 0.03), -1, 1)
    light = 0.26 + 0.74 * smooth(-0.35, 1.0, lit)
    light *= 1 - 0.2 * np.clip(hollow, 0, 1)
    light += 0.08 * np.clip(-hollow, 0, 1)
    # darker and quieter towards the ground
    down = smooth(0.35, 1, Y / h)
    light = light * (1 - 0.55 * down) + 0.1 * down
    # the next piece lies over the soft sides, and the foot fades away
    side = X / w + 0.03 * (b1 - 0.5)
    thick *= smooth(0, 0.16, side) * smooth(0, 0.16, 1 - side) * (1 - smooth(0.88, 0.99, Y / h))
    # light goes through a cloud: the shade is never hard
    light = np.clip(0.45 * light + 0.55 * blur(light, 4 * K), 0, 1)
    small = lambda v: v.reshape(H, K, W, K).mean((1, 3))
    return small(light * thick) / np.maximum(small(thick), 1e-3), small(thick)


def code(v):
    return np.clip(np.floor(v * 63 + 0.5), 0, 63).astype(np.uint8) + 48


for name, seed in (("BankA", 4), ("BankB", 9)):
    light, thick = bank(name, seed)
    pair = np.stack([code(light), code(thick)], 2).reshape(H, W * 2)
    text = "\n".join(bytes(row).decode("ascii") for row in pair)
    assert "]===]" not in text
    with open(os.path.join(OUT, name + ".luau"), "w", encoding="ascii", newline="\n") as f:
        f.write("--!strict\n-- Painted by scripts/outside/bear/banks.py, do not edit. Two characters a point: light, density, 0 to 63 from \"0\" on\n")
        f.write("return { wide = %d, high = %d, text = [===[\n%s]===] }\n" % (W, H, text))
