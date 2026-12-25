"""Looks for colours of the houses that nobody mixes up: python3 scripts/colours.py [seconds] [seed]
Every pair of houses, seen by six kinds of eyes and light: day, the warm lamps of the bus, a dim bus, and by people without one kind
of cone (Machado 2009, full strength). Prints the closest pairs of today, then a set in which the closest pair is as far apart as
possible while every colour stays near the one it has. tests/houses.spec.luau holds the result."""
import re, sys, time
import numpy as np

HOLD = {"lantern", "fam_16", "fam_17"}  # chosen by the owner or part of the story
town = open("src/shared/Town.luau").read()
homes = re.findall(r'(\w+) = \{\s*place = "\w+",\s*kind = "\w+",\s*colour = "(\w+)",\s*number = (\d+)', town)
A = np.array([[1, 0, 0], [0, 1, 0], [0, 0, 1.0]])
EYES = [A,
    A * np.array([1.0, 0.78, 0.5]),  # under the lamps (Bus, 255 206 140 and the like, in linear light)
    A * np.array([1.0, 0.78, 0.5]) * 0.3,
    np.array([[0.152286, 1.052583, -0.204868], [0.114503, 0.786281, 0.099216], [-0.003882, -0.048116, 1.051998]]),
    np.array([[0.367322, 0.860646, -0.227968], [0.280085, 0.672501, 0.047413], [-0.01182, 0.04294, 0.968881]]),
    np.array([[1.255528, -0.076749, -0.178779], [-0.078411, 0.930809, 0.147602], [0.004733, 0.691367, 0.3039]])]
LMS = np.array([[0.4122214708, 0.5363325363, 0.0514459929], [0.2119034982, 0.6806995451, 0.1073969566], [0.0883024619, 0.2817188376, 0.6299787005]])
LAB = np.array([[0.2104542553, 0.793617785, -0.0040720468], [1.9779984951, -2.428592205, 0.4505937099], [0.0259040371, 0.7827717662, -0.808675766]])
# what is asked of each: healthy eyes should see it at a glance, all others at least side by side
GOAL = np.array([0.135, 0.12, 0.08, 0.09, 0.09, 0.09])


def lab(rgb):
    lin = np.where(rgb <= 0.04045, rgb / 12.92, ((rgb + 0.055) / 1.055) ** 2.4)
    seen = np.clip(np.einsum("eij,nj->eni", np.array(EYES), lin), 0, 1)
    return np.einsum("ij,enj->eni", LAB, np.cbrt(np.einsum("ij,enj->eni", LMS, seen)))


def dist(rgb):
    q = lab(rgb)
    return np.sqrt(((q[:, :, None] - q[:, None]) ** 2).sum(-1))


I, J = np.triu_indices(len(homes), 1)
start = np.array([[int(h[1][k : k + 2], 16) for k in (0, 2, 4)] for h in homes]) / 255
base = lab(start)[0]


def cost(rgb):
    short = np.clip(1 - dist(rgb)[:, I, J] / GOAL[:, None], 0, None)
    move = np.sqrt(((lab(rgb)[0] - base) ** 2).sum(-1))
    # the number on the cap has to be readable: cream or dark, 3 to 1
    lin = np.where(rgb <= 0.04045, rgb / 12.92, ((rgb + 0.055) / 1.055) ** 2.4) @ [0.2126, 0.7152, 0.0722]
    ink = np.maximum((0.927 + 0.05) / (lin + 0.05), (lin + 0.05) / (0.0137 + 0.05))
    return (short**2).sum() * 40 + short.max() * 12 + (move**2).sum() * 6 + np.clip(3.2 - ink, 0, None).sum() * 5


def tell(rgb, n=8):
    d = dist(rgb)[:, I, J]
    worst = (d / GOAL[:, None]).min(0)
    for k in np.argsort(worst)[:n]:
        print("  %s/%s" % (homes[I[k]][2], homes[J[k]][2]), " ".join("%.3f" % x for x in d[:, k]))


if __name__ == "__main__":
    print("now: day, lamps, dim, no red, no green, no blue")
    tell(start)
    seconds, rng = float(sys.argv[1]) if len(sys.argv) > 1 else 40, np.random.default_rng(int(sys.argv[2]) if len(sys.argv) > 2 else 1)
    free = [k for k, h in enumerate(homes) if h[0] not in HOLD]
    x, best = start.copy(), start.copy()
    e = low = cost(x)
    t0 = time.time()
    while (u := (time.time() - t0) / seconds) < 1:
        y = x.copy()
        k = rng.choice(free)
        y[k] = np.clip(y[k] + rng.normal(0, 0.09 * (1 - u) + 0.006, 3), 0.03, 0.985)
        f = cost(y)
        if f < e or rng.random() < np.exp((e - f) / (0.25 * (1 - u) ** 2 + 1e-4)):
            x, e = y, f
            if e < low:
                best, low = x.copy(), e
    best = np.round(best * 255) / 255
    print("found, cost %.3f" % low)
    tell(best)
    for h, c, w in zip(homes, best, start):
        new = "%02X%02X%02X" % tuple(int(round(v * 255)) for v in c)
        print(h[0], h[2], h[1], "->", new)
