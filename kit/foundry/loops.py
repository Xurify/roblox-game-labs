"""Ambience beds, 14 to 18 seconds, seamless. 'amb' and 'amb2' are the names the games ask for."""
from dsp import *  # noqa: F403
from mat import *  # noqa: F403
import dsp

O = 2.0  # crossfade at the seam


def wide(make):
    """Two separate takes, one per ear, share a third in the middle: reads as a place, not a speaker."""
    a, b, c = (soft_mono(make()) for _ in range(3))
    n = min(len(a), len(b), len(c))
    return np.stack([a[:n] + 0.6 * c[:n], b[:n] + 0.6 * c[:n]], 1)


def soft_mono(x):
    return x if x.ndim == 1 else x.mean(1)


def scatter(d, count, make, lo=0.3, hi=1.0, spread=0.9):
    """count separate events at uneven times"""
    at = np.sort(dsp.rng.uniform(0.2, d - 0.4, count))
    return mix([(make(), R(lo, hi), float(t), R(-spread, spread)) for t in at], d)


def forge(d):
    return mix([(wide(lambda: fire(d, 1.0, 9)), 0.8), (wide(lambda: bp(noise(d, -4), 60, 220) * slow(d, 0.5, 0.5, 1)), 1.4), (wide(lambda: wind(d, (420, 700), 0.3, 1.2, 0.6, 0.05)), 0.25)], d)


def rock(d):
    r = wide(lambda: lp(noise(d, -6), 110, 3) * slow(d, 0.35, 0.35, 1.0))
    return mix([(r, 2.0), (scatter(d, 7, lambda: grains(0.7, 26, stonebit(), 0.3), 0.05, 0.16), 1)], d)


def sea(d):
    out = []
    at = -1.0
    while at < d:
        w = R(4.5, 6.5)
        wash = bp(noise(w, -2.5), 180, 5200) * curve(w, [(0, 0), (w * 0.38, 1), (w * 0.5, 0.75), (w, 0)], 2.0)
        foam = hp(noise(w, 0), 3800) * curve(w, [(0, 0), (w * 0.42, 0.1), (w * 0.52, 1), (w, 0)], 1.6) * (0.6 + 0.4 * slow(w, 40))
        if at >= 0:
            p = R(-0.5, 0.5)
            out += [(wash, 0.9, at, p), (foam, 0.22, at, -p)]
        at += R(2.6, 4.2)
    low = wide(lambda: lp(noise(d, -5), 240, 2) * slow(d, 0.3, 0.5, 1))
    return mix(out + [(low, 0.9), (scatter(d, 6, lambda: water(0.4, 0.3), 0.04, 0.1), 1)], d)


def breeze(d):
    return wide(lambda: wind(d, (380, 820), 0.5, 1.6, 0.35, 0.12))


def studio(d):
    hum = sum(np.sin(2 * np.pi * f * T(d) + R(0, 6)) * a for f, a in ((60, 0.5), (120, 0.3), (180, 0.12)))
    return mix([(wide(lambda: lp(noise(d, -4), 900, 2)), 1.0), (hum, 0.05)], d)


def audience(d):
    bed = wide(lambda: soft_mono(crowd(d, 26, "o", "a", (120, 240), (1.0, 1.03, 0.98), 0.9, 0.5, 1.0)))
    return mix([(lp(bed, 1700, 2), 0.7), (wide(lambda: bp(noise(d, -3), 200, 2600) * slow(d, 1.2, 0.6, 1)), 0.5), (scatter(d, 9, lambda: cloth(0.3, 1, 500, 0.2), 0.05, 0.12), 1)], d)


def highwind(d):
    return mix([(wide(lambda: wind(d, (240, 620), 0.6, 2.0, 0.7, 0.1)), 1), (wide(lambda: hp(noise(d, -1), 2500) * slow(d, 0.7, 0.1, 1) ** 2), 0.1), (scatter(d, 4, lambda: creak(0.9, (9, 20, 12), (180, 300, 520), 16, 0.3), 0.06, 0.12), 1)], d)


def gusts(d):
    out = []
    for k in range(5):
        w = R(2.2, 3.6)
        out.append((bp(noise(w, -2), 300, 2400) * curve(w, [(0, 0), (w * R(0.35, 0.6), 1), (w, 0)], 1.8), R(0.5, 1), k * (d / 5) + R(0, 1.2), R(-0.7, 0.7)))
    return mix(out + [(breeze(d), 0.25), (scatter(d, 8, lambda: cloth(0.5, 2, 260, 0.7), 0.05, 0.14), 1)], d)


def arena_hush(d):
    bed = wide(lambda: soft_mono(crowd(d, 40, "a", "o", (110, 260), (1.0, 1.05, 0.97), 0.9, 0.6, 1.0)))
    return room(mix([(lp(bed, 1400, 2), 0.8), (wide(lambda: lp(noise(d, -4.5), 700, 2) * slow(d, 0.5, 0.6, 1)), 0.9)], d), "arena", 0.25, False)


def lowwind(d):
    return wide(lambda: wind(d, (130, 300), 0.5, 1.6, 1.0, 0.03))


def office(d):
    people = wide(lambda: soft_mono(crowd(d, 14, "o", "e", (105, 210), (1.0, 1.06, 0.95), 0.9, 0.3, 1.0)) * slow(d, 2.2, 0.25, 1))
    glass = scatter(d, 6, lambda: hit("glass", R(1700, 2600), 0.3, 0.12, 0.5, 8), 0.02, 0.05)
    hum = np.sin(2 * np.pi * 100 * T(d)) * 0.012 + np.sin(2 * np.pi * 200 * T(d)) * 0.006
    return room(mix([(lp(people, 1100, 2), 0.7), (wide(lambda: lp(noise(d, -4), 600, 2)), 0.6), (glass, 1), (hum, 1)], d), "wood", 0.3, False)


def trainwind(d):
    beat = 60 / 92 * 3 * 2
    joints = []
    t = 0.2
    while t < d - 0.6:
        for off, g in ((0, 1), (0.16, 0.7)):
            joints.append((mix([(thud(R(70, 82), 0.18, 1.5), 1), (hit("bar", R(300, 340), 0.16, 0.06, 0.6, 8), 0.12)]), 0.45 * g, t + off, R(-0.15, 0.15)))
        t += beat / 2
    howl = wide(lambda: wind(d, (300, 540), 0.5, 3.0, 0.8, 0.16))
    return mix(joints + [(howl, 1), (wide(lambda: lp(noise(d, -5), 160, 3)), 1.0), (scatter(d, 5, lambda: creak(0.8, (10, 24, 14), (260, 420, 700), 15, 0.3), 0.04, 0.1), 1)], d)


def stove(d):
    return mix([(wide(lambda: fire(d, 0.8, 14)), 1), (wide(lambda: lp(noise(d, -5), 190, 2) * slow(d, 1.5, 0.5, 1)), 0.9), (scatter(d, 5, lambda: hit("bar", R(700, 1100), 0.12, 0.05, 0.6, 8), 0.02, 0.06), 1)], d)


def cricket(f):
    n = int(R(3, 6))
    one = np.sin(2 * np.pi * f * T(0.028)) * np.hanning(N(0.028))
    return mix([(one, 1, k * 0.046, 0) for k in range(n)])


def frog():
    f = R(150, 260)
    d = R(0.16, 0.26)
    return bp(np.sign(np.sin(2 * np.pi * np.cumsum(np.linspace(f, f * 1.25, N(d))) / SR)) * 0.5 + 0.2 * noise(d), f * 2, f * 7) * np.hanning(N(d)) * (0.5 + 0.5 * np.sin(2 * np.pi * 42 * T(d)))


def owl():
    m = R(310, 350)
    return mix([(pipe((m,), 0.28, 0.5, 0.05, 0.12), 0.8), (pipe((m * 0.97,), 0.6, 0.5, 0.06, 0.25), 1, 0.42)])


def jungle(d):
    out = [(wide(lambda: bp(noise(d, -2), 700, 7000) * slow(d, 0.6, 0.4, 1)), 0.3), (lowwind(d), 0.45)]
    for f, p, g in ((4300, -0.8, 0.16), (4750, 0.7, 0.12), (3900, 0.2, 0.08)):
        at = R(0.1, 0.8)
        while at < d - 0.5:
            out.append((cricket(f * R(0.99, 1.01)), g * R(0.6, 1), at, p))
            at += R(0.55, 1.2)
    out += [(room(scatter(d, 9, frog, 0.1, 0.35), "canyon", 0.35, False), 0.5), (room(scatter(d, 2, owl, 0.3, 0.5), "canyon", 0.55, False), 0.3)]
    return mix(out, d)


def campfire(d):
    return mix([(wide(lambda: fire(d, 0.7, 20)), 1), (wide(lambda: lp(noise(d, -6), 120, 2) * slow(d, 0.6, 0.4, 1)), 0.8)], d)


def toyshop(d):
    out = [(wide(lambda: lp(noise(d, -4), 700, 2) * slow(d, 0.4, 0.7, 1)), 1.0)]
    t, k = 0.0, 0
    while t < d - 0.05:
        out.append((click(2500 if k % 2 else 2050), 0.09, t, 0.55))
        t += 60 / 92
        k += 1
    out += [(scatter(d, 4, lambda: creak(0.7, (8, 18, 9), (300, 520, 900), 16, 0.3), 0.05, 0.1), 1), (scatter(d, 3, lambda: spring(R(500, 700), 0.6, 4), 0.015, 0.03), 1)]
    return room(mix(out, d), "wood", 0.25, False)


def desert(d):
    sand = wide(lambda: hp(noise(d, 0), 3000) * slow(d, 0.8, 0.05, 1) ** 2 * (0.7 + 0.3 * slow(d, 60)))
    return mix([(wide(lambda: wind(d, (260, 560), 0.6, 2.2, 0.6, 0.08)), 1), (sand, 0.16)], d)


def canvas(d):
    return mix([(scatter(d, 22, lambda: cloth(R(0.4, 0.8), int(R(2, 5)), R(200, 340), 0.8), 0.25, 0.8, 0.6), 1), (scatter(d, 7, lambda: creak(0.9, (10, 26, 12), (170, 280, 480), 15, 0.3), 0.08, 0.2), 1), (breeze(d), 0.15)], d)


def yard(d):
    metal = scatter(d, 5, lambda: squeal(R(0.8, 1.4), (R(380, 520), R(420, 620)), 14, 0.1, 0.2, (0, 0.6, 1, 0)), 0.02, 0.05)
    return mix([(wide(lambda: wind(d, (190, 420), 0.5, 1.8, 0.8, 0.05)), 1), (room(metal, "arena", 0.6, False), 1), (scatter(d, 5, lambda: chain(0.6, 12), 0.03, 0.06), 1)], d)


def farrumble(d):
    hum = sum(np.sin(2 * np.pi * f * T(d) * (1 + 0.0004 * k) + R(0, 6)) * a for k, (f, a) in enumerate(((55, 0.5), (110, 0.35), (165, 0.15), (220, 0.1))))
    thumps = room(scatter(d, 6, lambda: thud(R(44, 60), 0.6, 1.8), 0.2, 0.5), "arena", 0.5, False)
    return mix([(wide(lambda: lp(noise(d, -6), 130, 3) * slow(d, 0.4, 0.5, 1)), 2.0), (hum * slow(d, 0.3, 0.4, 1), 0.12), (thumps, 0.5)], d)


BEDS = {
    "anvil-brawl": {"amb": (forge, 14, -26), "amb2": (rock, 14, -28)},
    "catalyst-isles": {"amb": (sea, 18, -25), "amb2": (breeze, 14, -28)},
    "chaos-channel": {"amb": (studio, 12, -32), "amb2": (audience, 16, -28)},
    "cloudwright": {"amb": (highwind, 16, -25), "amb2": (gusts, 16, -27)},
    "dodgeblitz-arena": {"amb": (arena_hush, 16, -27), "amb2": (lowwind, 14, -29)},
    "doppel-agents": {"amb": (office, 16, -30)},
    "frostline-express": {"amb": (trainwind, 60 / 92 * 3 * 8, -25), "amb2": (stove, 14, -27)},
    "primal-hunt": {"amb": (jungle, 18, -27), "amb2": (campfire, 14, -27)},
    "prop-panic": {"amb": (toyshop, 60 / 92 * 24, -31)},
    "sandsail-corsairs": {"amb": (desert, 16, -26), "amb2": (canvas, 14, -26)},
    "scrap-titans": {"amb": (yard, 16, -28), "amb2": (farrumble, 14, -27)},
}
LOOPS = {k: list(v) for k, v in BEDS.items()}


def make(slug, name):
    f, d, lufs = BEDS[slug][name]
    x = loop(hp(st(f(d + O)), 32, 1), d, O)
    x = x * 10 ** ((lufs - loud(x)) / 20)
    top = np.abs(x).max()
    return x * min(1, 0.89 / top)
