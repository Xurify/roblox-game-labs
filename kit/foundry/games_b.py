"""Sounds of frostline-express, primal-hunt, prop-panic. The other two and the late additions are in games_c.
Each entry: name = (recipe, volume, takes). Semitone 0 in the games is G4, MIDI 67."""
from dsp import *  # noqa: F403
from mat import *  # noqa: F403
import band as B
import mat as M

G = 67


# Short forms of the material helpers: one centre frequency instead of a range.
def _v(x):
    return x if hasattr(x, "__len__") else (x * 0.55, x * 1.9)


def paper(d, n=60, f=2600, body=0.4):
    return M.paper(d, n * 4, _v(f), body=body)


def crunch(d, n=80, f=1500, pack=0.6):
    return M.crunch(d, n * 3, (f * 0.45, f * 2.0), pack)


def scrape(d, f=1200, grain=80, f0=400, k=60):
    return M.scrape(d, _v(f), grain * 2, "plate", f0)


def chain(d, rate=26, f=2000):
    return M.chain(d, rate, _v(f))


def breath(d, f=(300, 900), voice=0.2, size=1.5):
    return M.breath(d, (f[0] + f[1]) / 2, voice, size)


def glassbit(lo=2200, hi=7000):
    return M.glassbit(lo, hi)


def env(x, pts, power=1.0):
    """Shape a sound by hand, whatever its length or width."""
    e = np.interp(np.arange(len(x)) / SR, [p[0] for p in pts], [p[1] for p in pts]) ** power
    return x * (e if x.ndim == 1 else e[:, None])


def hz(s):
    return B.hz(G + s)


def run(voice, semis, gap, d, v=0.7, at=0.0, amp=0.6, **k):
    """The same instrument on several notes, `gap` seconds apart (0 = a chord)."""
    return [(voice(G + s, d, v, **k), amp, at + i * gap, 0.3 * ((i % 3) - 1)) for i, s in enumerate(semis)]


def rm(kind, wet, *xs, d=None):
    return room(mix(list(xs), d), kind, wet)


def felt(f=420, a=1.0):
    return mix([(thud(f, 0.06, 1.2), 1), (unit(bp(noise(0.05), 1200, 4200) * ad(0.05, 0.002, 0.025)), 0.3 * a)])


def oak(f=300, d=0.2, t60=0.06, soft_=0.8):
    return mix([(wood(f * R(0.98, 1.02), d, t60, soft_, 0.5), 1), (thud(f * 0.4, 0.12), 0.5)])


def slam(f=60, d=0.8, w=130):
    """A heavy wooden thing arriving."""
    return mix([(thud(f, d, 2.0), 1), (wood(w, 0.5, 0.12, 2.2, 0.8), 0.7), (wood(w * 2.3, 0.3, 0.06, 0.8, 0.3), 0.3), (puff(0.25, 500), 0.25)])


# ================================================================= frostline-express: oak, iron, steam, snow
CHIME = (-5, -2, 1, 4)


def whistle(d, drop=0.0, br=0.45, bend=0.05):
    """Four brass pipes on one valve: the breath is there before the note is."""
    f = tuple(hz(s - drop) for s in CHIME)
    p = pipe(f, d, br, 0.12, 0.3, 0.004, 0.45, bend)
    low = pipe(tuple(x / 2 for x in f[:2]), d, 0.2, 0.16, 0.3, 0.004, 0.3, bend)
    air = steam(d + 0.25, 3600, 0.03, d, 0.2)
    return mix([(p, 1), (low, 0.35), (air, 0.28)])


def whistle_long():
    return room(mix([(whistle(0.42), 0.9), (whistle(1.7), 1, 0.68)]), "canyon", 0.42)


def whistle_wrong():
    a = pipe(tuple(hz(s - 1.5) for s in (-5, -2, 1, 4.6)), 1.6, 0.5, 0.2, 0.7, 0.02, 0.5, 0.25)
    n = len(a)
    k = np.linspace(0, 1, n)
    bend = np.interp(np.cumsum(1 - 0.16 * k**2), np.arange(n), a[:, 0] if a.ndim > 1 else a)
    return room(mix([(bend, 1), (pipe((hz(-16.4),), 1.6, 0.3, 0.3, 0.6, 0.01, 0.4), 0.5), (steam(1.8, 2400, 0.1, 1.5, 0.3), 0.3)]), "canyon", 0.55)


def firebox():
    return rm("metal", 0.16, (env(fire(1.6, 1.4, 70), [(0, 0.1), (0.12, 1), (0.5, 0.8), (1.6, 0)]), 1), (whoosh(1.0, (110, 420, 160), 0.8, 1.4, 0.25), 0.8), (thud(52, 0.7, 1.6), 0.7), (clang(330, 0.5, 0.18, 0.7, 1.2), 0.22, 0.01), (grains(0.4, 60, stonebit(500, 2600), 0.12), 0.5))


def door_slide():
    run_ = scrape(0.55, 900, 60, 140, 60)
    return rm("metal", 0.2, (run_, 0.6), (motor(0.55, (40, 75), 9, 0.2), 0.35), (clang(210, 0.9, 0.35, 0.8, 1.4), 0.6, 0.54), (thud(58, 0.5, 2.0), 1, 0.54), (env(wind(0.9, (500, 900), 0.4, 1.4, 0.4, 0.15), [(0, 0), (0.25, 1), (0.6, 0.6), (0.9, 0)]), 0.4))


def guilty():
    return rm("hall", 0.3, (slam(48, 1.0, 118), 1), (wood(240, 0.3, 0.07, 0.6, 0.6), 0.5), (B.timp(G - 29, 0.9, 2.0), 0.55), *run(B.brass, (-17, -5, -1, 2), 0.0, 1.9, 3.4, 0.12, 0.3), *run(B.strings, (-17, -5, 2, 7), 0.0, 2.3, 0.8, 0.12, 0.3), (B.voices(G + 7, 2.2, 0.7, "a"), 0.35, 0.2), *run(B.celesta, (7, 11, 14, 19), 0.09, 1.6, 0.6, 0.3, 0.3))


def innocent():
    return rm("hall", 0.36, (slam(44, 1.0, 98), 0.8), *run(B.cello, (-29, -17, -14), 0.0, 2.6, 0.8, 0.1, 0.4), *run(B.strings, (-11, -5), 0.0, 2.6, 0.5, 0.2, 0.3), *run(B.piano, (1, -5, -11), 0.36, 1.8, 0.45, 0.5, 0.45), (env(wind(2.8, (300, 480), 0.4, 3, 0.6, 0.1), [(0, 0), (1, 1), (2.8, 0)]), 0.16))


def dread():
    at, gap = 0.35, 0.3
    chat = []
    while at < 2.3:
        chat.append((glassbit(1500, 4200)(), 0.16 + at * 0.08, at, R(-0.8, 0.8)))
        at += gap
        gap = max(0.035, gap * 0.83)
    low = roar(2.4, (32, 44, 38, 28), 3.6, 0.7, 0.2, ("u", "o"))
    return rm("metal", 0.25, (boom(30, 2.3, 1.6, 0.8), 0.8), (low, 0.45), (B.cello(G - 34, 2.3, 0.6), 0.4), (B.strings(G - 33, 2.3, 0.4, False, 9.0), 0.25), *chat)


def beast():
    r = roar(2.4, (58, 96, 84, 40), 3.0, 0.8, 0.6, ("o", "a"))
    return room(mix([(r, 1), (roar(2.0, (120, 210, 170, 80), 1.7, 0.9, 0.3, ("a", "a")), 0.35, 0.05), (boom(34, 1.8, 2.2), 0.8), (thud(48, 0.7, 2.2), 0.7), *run(B.strings, (-29, -23, -17, -11), 0.0, 1.8, 0.9, 0.02, 0.25, trem=11.0), (metal_rain(1.2, 30, 500, 3000, 0.4, 0.1), 0.25)]), "metal", 0.3)


def blowup(d=2.0, metal=0.5, rm_="canyon", w=0.3):
    return room(sat(mix([(blast(d, 0.8, 0.8, 0.5), 1), (boom(36, d, 2.4), 0.6), (metal_rain(d * 0.8, 44, 400, 3600, 0.5, 0.1), metal)]), 1.3), rm_, w)


FROST = {
    "hover": (lambda: felt(R(400, 440)), 0.16, 3),
    "tap": (lambda: oak(330, 0.2, 0.06, 0.8), 0.32, 3),
    "back": (lambda: mix([(paper(0.2, 60, 2600, 0.5), 0.5), (oak(250, 0.18, 0.05), 1, 0.09)]), 0.3, 2),
    "open": (lambda: rm("wood", 0.2, (oak(260), 1), (paper(0.4, 40, 2200, 0.6), 0.4, 0.03), *run(B.accordion, (2, 7), 0.07, 0.42, 0.55, 0.08, 0.3)), 0.4, 1),
    "error": (lambda: rm("wood", 0.15, (thud(110, 0.2), 1), *run(B.accordion, (-17, -18), 0.13, 0.17, 0.7, 0.0, 0.5)), 0.36, 1),
    "flap": (lambda: mix([(click(R(1500, 1900), 0.03, 0.007), 0.8), (wood(R(900, 1150), 0.06, 0.018, 0.4), 0.7)]), 0.22, 5),
    "slip": (lambda: mix([(paper(0.28, 80, 3200, 0.5), 0.8), (oak(420, 0.12, 0.03), 0.7, 0.12), (B.celesta(G + 7, 0.6, 0.4), 0.3, 0.14)]), 0.34, 2),
    "page": (lambda: mix([(paper(0.42, 60, 2000, 0.9), 1), (cloth(0.25, 1, 500, 0.3), 0.3), (felt(300), 0.4, 0.17)]), 0.4, 3),
    "signDrop": (lambda: rm("wood", 0.22, (whoosh(0.22, (300, 900, 500), 1.2), 0.35), (slam(82, 0.5, 170), 1, 0.16), (chain(0.4, 26, 1800), 0.35, 0.18), (B.celesta(G + 7, 1.0, 0.5), 0.25, 0.19), (oak(260, 0.15, 0.04), 0.35, 0.36)), 0.6, 2),
    "tick": (lambda: mix([(wood(1150, 0.05, 0.016, 0.4), 1), (felt(380), 0.3)]), 0.2, 3),
    "stamp": (lambda: rm("wood", 0.16, (thud(64, 0.32, 1.8), 1, 0.03), (oak(170, 0.25, 0.07, 1.4), 0.8, 0.03), (paper(0.1, 60, 1800, 0.6), 0.4), (coin(1900, 0.25), 0.08, 0.05)), 0.7, 3),
    "punch": (lambda: mix([(click(2300, 0.05, 0.014), 1), (hit("bar", 1750, 0.16, 0.05, 0.5, 8), 0.4, 0.004), (click(1500, 0.05, 0.012), 0.7, 0.05), (paper(0.08, 50, 3400, 0.4), 0.4, 0.02)]), 0.5, 3),
    "knock": (lambda: rm("wood", 0.4, (slam(92, 0.4, 150), 0.85), (slam(90, 0.4, 146), 0.8, 0.33), (slam(74, 0.6, 132), 1, 0.66), *run(B.cello, (-17, -14), 0.0, 1.8, 0.6, 0.66, 0.4)), 0.85, 1),
    "coin": (lambda: mix([(coin(R(2100, 2400), 0.5), 1), (coin(R(2600, 2900), 0.5), 0.8, 0.06)]), 0.36, 3),
    "scrape": (lambda: rm("metal", 0.12, (scrape(0.34, 1500, 90, 420, 60), 0.8), (grains(0.4, 70, stonebit(600, 3000), 0.16), 0.8, 0.12), (thud(105, 0.2), 0.4, 0.18)), 0.55, 3),
    "roar": (firebox, 0.85, 2),
    "spanner": (lambda: mix([(ratchet(3, 0.05, 2200), 0.7), (hit("bar", R(840, 900), 0.4, 0.12, 0.45, 10), 0.6, 0.02), (thud(140, 0.1), 0.3)]), 0.45, 3),
    "clang": (lambda: rm("metal", 0.2, (clang(R(392, 415), 1.2, 0.7, 0.5), 1), (thud(90, 0.3), 0.5)), 0.6, 3),
    "stir": (lambda: mix([(water(0.4, 0.35), 0.8), (hit("bar", 1560, 0.6, 0.28, 0.5, 8), 0.3, 0.14)]), 0.36, 3),
    "rustle": (lambda: mix([(cloth(0.35, 2, 420, 0.5), 0.8), (paper(0.3, 45, 2600, 0.6), 0.6, 0.04), (felt(260), 0.5, 0.15)]), 0.34, 3),
    "wind": (lambda: mix([(ratchet(4, 0.03, 2600), 0.8), (B.celesta(G + 19, 0.6, 0.4), 0.25, 0.09)]), 0.34, 3),
    "done": (lambda: rm("wood", 0.2, (thud(120, 0.18), 0.6), *run(B.celesta, (7, 14), 0.08, 1.0, 0.7, 0.0, 0.6), *run(B.accordion, (2, 7), 0.0, 0.5, 0.45, 0.08, 0.25)), 0.5, 1),
    "found": (lambda: rm("hall", 0.3, *run(B.celesta, (7, 10, 14), 0.11, 1.4, 0.7, 0.0, 0.7), *run(B.voices, (-5, 2), 0.0, 1.2, 0.5, 0.2, 0.3)), 0.55, 1),
    "reward": (lambda: rm("hall", 0.28, (B.timp(G - 17, 0.8, 1.4), 0.5), *run(B.brass, (-5, -1, 2, 7), 0.09, 1.2, 2.8, 0.0, 0.32), *run(B.strings, (-17, -5, 2), 0.0, 1.7, 0.6, 0.05, 0.25), *run(B.celesta, (14, 19), 0.1, 1.4, 0.6, 0.27, 0.4)), 0.8, 1),
    "bell": (lambda: rm("wood", 0.25, (hit("bell", hz(19), 1.8, 1.7, 0.35, 10, 0.25), 1), (hit("bell", hz(19), 1.6, 1.5, 0.35, 10, 0.25), 0.7, 0.2)), 0.5, 1),
    "alarm": (lambda: rm("metal", 0.25, *[(hit("bell", hz(14), 0.7, 0.6, 0.3, 10, 0.2), 0.7, i * 0.14) for i in range(3)], (slam(56, 0.6, 120), 0.8), *run(B.brass, (-17, -4), 0.0, 0.36, 3.6, 0.02, 0.45), *run(B.brass, (-17, -5), 0.0, 0.8, 3.6, 0.42, 0.45)), 0.85, 1),
    "hit": (lambda: rm("metal", 0.12, (slam(95, 0.25, 190), 1), (clang(420, 0.3, 0.1, 0.6, 1.2), 0.25)), 0.6, 3),
    "heavyHit": (lambda: rm("metal", 0.18, (slam(56, 0.6, 120), 1), (clang(230, 0.7, 0.3, 0.8, 1.4), 0.4)), 0.85, 2),
    "explosion": (lambda: blowup(2.2, 0.5), 1.1, 2),
    "whoosh": (lambda: mix([(whoosh(0.8, (160, 700, 260), 0.9, 1.2, 0.5), 1), (steam(0.5, 3000, 0.1, 0.4, 0.2), 0.25, 0.15)]), 0.5, 2),
    "clack": (lambda: mix([(thud(78, 0.2, 1.6), 1), (hit("bar", 320, 0.2, 0.07, 0.6, 9, 0.7), 0.3), (thud(72, 0.22, 1.6), 0.9, 0.13), (hit("bar", 300, 0.2, 0.07, 0.6, 9, 0.7), 0.26, 0.13)]), 0.4, 4),
    "footWood": (lambda: step("wood", 0.35), 0.24, 5),
    "footSnow": (lambda: step("snow"), 0.28, 5),
    "crackle": (lambda: crackle(0.22, 45, 1500, 7000, 0.4), 0.3, 4),
    "steam": (lambda: rm("metal", 0.12, (steam(1.6, 3200, 0.03, 1.3, 0.4), 1), (whoosh(0.9, (160, 380, 200), 0.8, 1.0, 0.2), 0.35)), 0.5, 2),
    "doorSlide": (door_slide, 0.8, 2),
    "gust": (lambda: env(wind(2.0, (340, 760), 0.7, 2.2, 0.6, 0.2), [(0, 0), (0.7, 1), (1.2, 0.7), (2.0, 0)], 1.4), 0.5, 3),
    "whistleShort": (lambda: rm("canyon", 0.38, (whistle(0.9), 1)), 0.9, 1),
    "whistleLong": (whistle_long, 1.0, 1),
    "whistleWrong": (whistle_wrong, 0.95, 1),
    "guilty": (guilty, 1.05, 1),
    "innocent": (innocent, 0.95, 1),
    "sideLight": (lambda: rm("hall", 0.3, *run(B.strings, (-17, -5, -1, 2, 7), 0.0, 1.8, 0.7, 0.0, 0.32), *run(B.celesta, (7, 11, 14, 19), 0.1, 1.4, 0.6, 0.14, 0.4), (B.timp(G - 17, 0.6, 1.4), 0.4)), 0.8, 1),
    "sideDark": (lambda: rm("hall", 0.36, (boom(33, 2.0, 1.8), 0.7), *run(B.cello, (-29, -17, -16, -11), 0.0, 2.0, 0.8, 0.0, 0.34), *run(B.strings, (-11, -10), 0.0, 1.9, 0.5, 0.1, 0.25, trem=10.0), (B.voices(G - 11, 1.9, 0.6, "u"), 0.4, 0.1)), 0.9, 1),
    "lampsOut": (lambda: rm("metal", 0.35, (click(900, 0.08, 0.02), 0.9), (slam(50, 0.8, 110), 1, 0.05), (motor(1.3, (150, 32), 3, 0.2, (1, 0.7, 0.3, 0)), 0.45, 0.05), (env(wind(1.6, (300, 220), 0.3, 2, 0.6, 0.08), [(0, 0), (0.5, 1), (1.6, 0)]), 0.35, 0.05)), 0.95, 1),
    "lampOut": (lambda: mix([(hit("glass", R(2300, 2900), 0.2, 0.05, 0.4, 7), 0.6), (pop(260, 0.08, 1.6), 0.8, 0.02), (steam(0.3, 5200, 0.004, 0.2, 0.2), 0.2, 0.03)]), 0.4, 3),
    "buzz": (lambda: mix([(arc(0.12, 100), 1), (click(2200, 0.03, 0.006), 0.4)]), 0.26, 4),
    "heart": (lambda: mix([(thud(52, 0.28, 1.6, 1.0, 0.0), 1), (thud(46, 0.3, 1.5, 1.0, 0.0), 0.8, 0.19)]), 0.6, 1),
    "snapped": (lambda: rm("wood", 0.2, (grains(0.5, 50, glassbit(1800, 7000), 0.12), 0.9), (hit("glass", 2100, 0.4, 0.14, 0.4, 7), 0.6), (B.pizz(G + 2, 0.4, 0.9), 0.5)), 0.6, 2),
    "dread": (dread, 0.9, 1),
    "beast": (beast, 1.2, 2),
}

# ================================================================= primal-hunt: bone, hide, sinew, wet leaves


def bone(f=900, d=0.16, t60=0.035):
    return mix([(wood(f * R(0.96, 1.04), d, t60, 0.45, 0.8), 1), (hit("tube", f * 1.7, d, t60 * 0.8, 0.6, 6, 0.3), 0.3)])


def hidedrum(f=78, d=0.9, v=1.0):
    return mix([(drum(f, d, 0.4, 2.2, 0.35, 0.12, 0.3), v), (thud(f * 0.7, 0.4, 1.7), 0.4)])


def leaves(d=0.35, n=60):
    return mix([(paper(d, n, 2600, 0.8), 0.7), (bp(noise(d), 1800, 8000) * curve(d, [(0, 0), (d * 0.3, 1), (d, 0)]), 0.22)])


def monster(d, f, size, wet=0.6):
    top = roar(d, f, size, 0.75, wet, ("o", "a"))
    sub = roar(d, tuple(x * 0.5 for x in f), size * 1.35, 0.6, 0.3, ("u", "o"))
    hiss = breath(d, (400, 1500), 0.4, size)
    return mix([(top, 1), (sub, 0.6), (hiss, 0.22)])


def footfall(size):
    out = [(thud(74 / size, 0.35 * size, 1.9), 1), (crunch(0.12 * size, 60, 1500, 0.8), 0.4), (leaves(0.2 * size, 40), 0.3, 0.03)]
    if size > 1.6:
        out += [(boom(38, 1.0, 1.6), 0.55), (grains(0.8, 24, stonebit(300, 1500), 0.25), 0.2, 0.08)]
    return room(mix(out), "canyon", 0.1 * size)


def birds():
    out = []
    for _ in range(9):
        f0 = R(2400, 4600)
        d = R(0.05, 0.12)
        t = np.linspace(0, 1, N(d))
        c = np.sin(2 * np.pi * np.cumsum(f0 * (1 + 0.35 * np.sin(np.pi * t * R(1, 2.4)))) / SR) * np.hanning(N(d))
        out.append((c, R(0.2, 0.6), R(0, 1.0), R(-0.9, 0.9)))
    for i in range(22):
        out.append((bp(noise(0.06), 500, 3000) * np.hanning(N(0.06)), 0.5 * (1 - i / 26), 0.06 * i + R(0, 0.03), R(-0.8, 0.8)))
    return room(mix(out), "canyon", 0.5)


def frogs():
    out = []
    for at in (0, 0.15, 0.31):
        f, d = R(170, 230), 0.09
        out.append((bp(np.sign(np.sin(2 * np.pi * f * T(d))) * 0.5 + 0.2 * noise(d), f * 2, f * 8) * np.hanning(N(d)), R(0.6, 1), at))
    return room(mix(out), "canyon", 0.35)


def owl():
    m = hz(5) / 2
    return room(mix([(pipe((m,), 0.26, 0.5, 0.05, 0.12), 0.8), (pipe((m * 0.98,), 0.62, 0.5, 0.06, 0.28), 1, 0.42)]), "canyon", 0.5)


def cocoon():
    out = [(whoosh(0.7, (140, 400, 160), 0.8, 1.3), 0.7), (roar(3.6, (30, 40, 46, 34), 3.4, 0.5, 0.4, ("u", "o")), 0.6)]
    for i, at in enumerate((0.35, 1.1, 1.8, 2.45, 3.0)):
        out += [(thud(44, 0.3, 1.5, 1.0, 0.0), 0.7, at), (thud(40, 0.3, 1.4, 1.0, 0.0), 0.55, at + 0.17), (cloth(0.35, 2, 160, 1.0), 0.35, at + 0.05), (water(0.3, 0.8), 0.2, at + 0.1)]
    return room(mix(out + run(B.voices, (-29, -17, -11), 0.0, 3.3, 0.5, 0.2, 0.22, vowel="u")), "canyon", 0.3)


def burst():
    return room(sat(mix([(monster(2.9, (62, 128, 110, 44), 2.8), 1, 0.08), (blast(1.4, 0.7, 0.9, 0.6), 0.7), (grains(1.2, 60, woodbit(200, 1400), 0.35), 0.6), (boom(34, 2.2, 2.2), 0.7), (water(0.5, 0.9), 0.3), (leaves(1.4, 120), 0.3, 0.2)]), 1.2), "canyon", 0.35)


PRIMAL = {
    "hover": (lambda: bone(1500, 0.06, 0.014), 0.16, 3),
    "tap": (lambda: mix([(bone(820), 1), (thud(140, 0.1), 0.5)]), 0.32, 3),
    "whoosh": (lambda: whoosh(0.4, (240, 1100, 380), 1.1, 1.0), 0.42, 3),
    "hide": (lambda: mix([(leaves(0.45, 90), 1), (thud(110, 0.15), 0.4, 0.05)]), 0.45, 3),
    "ready": (lambda: mix([(B.marimba(G + 14, 0.7, 0.8), 1), (B.marimba(G + 2, 0.7, 0.6), 0.6), (bone(1200), 0.3)]), 0.42, 1),
    "refuse": (lambda: mix([(thud(100, 0.16), 1), (reed((hz(-22),), 0.16, 0.01, 0.06, 900, 0.4), 0.4)]), 0.36, 2),
    "bigDrum": (lambda: room(mix([(B.taiko(36, 1.0, 1.6), 1), (boom(40, 1.2, 1.5), 0.45), (bone(420, 0.2, 0.05), 0.25)]), "canyon", 0.3), 0.95, 3),
    "horn": (lambda: rm("canyon", 0.42, (reed((hz(-17), hz(-16.93)), 1.6, 0.12, 0.35, 1700, 0.5), 0.9), (reed((hz(-10),), 1.3, 0.1, 0.4, 2000, 0.5), 0.8, 0.42), (whoosh(1.5, (300, 700, 400), 1, 0.6), 0.2)), 0.9, 1),
    "won": (lambda: rm("canyon", 0.34, (B.taiko(36, 1, 1.6), 1), (B.taiko(38, 1, 1.6), 0.9, 0.34), *run(B.voices, (-24, -12, -5, 2, 7), 0.05, 2.6, 0.8, 0.34, 0.34), *run(B.marimba, (2, 7, 14), 0.1, 0.8, 0.7, 0.5, 0.4)), 1.05, 1),
    "away": (lambda: rm("canyon", 0.42, (B.taiko(34, 0.8, 1.8), 0.9), *run(B.voices, (-22, -15, -10), 0.0, 2.4, 0.6, 0.1, 0.4, vowel="u"), (roar(1.6, (70, 90, 70, 50), 2.6, 0.5, 0.3), 0.16, 0.6)), 0.9, 1),
    "stamp": (lambda: rm("wood", 0.16, (thud(78, 0.3, 1.8), 1), (bone(520, 0.2, 0.05), 0.6), *run(B.marimba, (7, 12), 0.07, 0.6, 0.7, 0.06, 0.4)), 0.62, 2),
    "coin": (lambda: mix([(bone(1500, 0.1, 0.025), 0.8), (B.marimba(G + 19, 0.5, 0.7), 0.6, 0.01), (bone(1900, 0.08, 0.02), 0.5, 0.05)]), 0.34, 3),
    "shotSnarer": (lambda: mix([(pop(480, 0.07, 1.6), 0.8), (spring(260, 0.3, 5, 0.3, 0.12), 0.35), (whoosh(0.2, (900, 2600, 1300), 1.4, 0.6, 0.2), 0.6)]), 0.45, 4),
    "shotMender": (lambda: mix([(puff(0.12, 1500), 0.7), (B.marimba(G + 9, 0.4, 0.7), 0.6), (pop(700, 0.05, 1.4), 0.5)]), 0.4, 4),
    "shotWarden": (lambda: mix([(blast(0.25, 0.25, 0.9, 0.3), 1), (thud(120, 0.14), 0.6), (click(1300, 0.04, 0.01), 0.3, 0.05)]), 0.5, 5),
    "shotStriker": (lambda: rm("canyon", 0.14, (blast(0.4, 0.4, 1.0, 0.35), 1), (thud(78, 0.25, 2.0), 0.8), (whoosh(0.2, (700, 2400, 900), 1.1), 0.35, 0.02)), 0.6, 4),
    "thunk": (lambda: mix([(thud(130, 0.12, 1.6), 1), (crunch(0.08, 90, 1800, 0.6), 0.6), (bone(680, 0.1, 0.03), 0.4)]), 0.42, 5),
    "sore": (lambda: mix([(crunch(0.16, 80, 2400, 0.7), 1), (thud(84, 0.24, 1.9), 0.9), (bone(1300, 0.3, 0.09), 0.7), (B.marimba(G + 12, 0.5, 0.9), 0.35)]), 0.6, 4),
    "heavyHit": (lambda: rm("canyon", 0.12, (thud(54, 0.5, 2.2), 1), (crunch(0.22, 80, 1500, 0.8), 0.7), (bone(360, 0.25, 0.07), 0.5)), 0.8, 3),
    "harpoon": (lambda: rm("canyon", 0.15, (blast(0.3, 0.35, 0.8, 0.4), 0.7), (whoosh(0.35, (500, 2200, 800), 1.3, 0.7, 0.3), 0.7), (chain(0.4, 34, 2200), 0.4, 0.06), (thud(76, 0.3), 0.9, 0.1), (creak(0.45, (30, 60, 20), (260, 440, 800), 14, 0.4), 0.3, 0.14)), 0.7, 3),
    "jet": (lambda: mix([(steam(0.55, 2200, 0.02, 0.4, 0.3), 0.7), (whoosh(0.55, (220, 900, 400), 0.8, 1.4, 0.25), 1)]), 0.5, 3),
    "cage": (lambda: rm("canyon", 0.34, (blast(0.9, 0.4, 0.4, 0.8), 0.4), (clang(147, 2.2, 1.6, 0.8, 1.0), 0.9), (thud(46, 0.8, 2.2), 1), (chain(0.9, 40, 1500), 0.4, 0.05), *run(B.brass, (-17, -10, -5, 2), 0.05, 1.4, 3.0, 0.05, 0.26)), 1.0, 1),
    "heal": (lambda: rm("canyon", 0.25, *run(B.marimba, (-5, 2, 7, 14), 0.09, 0.9, 0.7, 0.0, 0.5), *run(B.flute, (2, 7), 0.0, 0.9, 0.5, 0.08, 0.3), (leaves(0.7, 50), 0.2)), 0.5, 1),
    "shield": (lambda: rm("canyon", 0.2, (hidedrum(92, 0.7), 1), *run(B.voices, (-14, -7), 0.0, 0.7, 0.7, 0.02, 0.35), (bone(480, 0.2, 0.06), 0.4)), 0.62, 2),
    "explosion": (lambda: room(sat(mix([(blast(2.4, 0.8, 0.9, 0.6), 1), (boom(34, 2.2, 2.4), 0.7), (grains(1.8, 50, woodbit(200, 1500), 0.5), 0.4, 0.12), (grains(1.6, 40, stonebit(300, 2000), 0.5), 0.3, 0.3)]), 1.3), "canyon", 0.34), 1.1, 2),
    "chomp": (lambda: mix([(crunch(0.2, 90, 1300, 0.8), 1), (thud(70, 0.3, 2.0), 0.9), (bone(420, 0.12, 0.04), 0.7, 0.05), (water(0.22, 0.6), 0.3, 0.05), (roar(0.5, (90, 130, 110, 70), 2.2, 0.8, 0.7), 0.4, 0.06)]), 0.75, 3),
    "claw": (lambda: mix([(whoosh(0.32, (400, 1900, 600), 1.0, 1.0, 0.3), 0.9), (cloth(0.22, 3, 700, 0.8), 0.6, 0.06), (thud(92, 0.2), 0.6, 0.07)]), 0.6, 4),
    "roar": (lambda: rm("canyon", 0.32, (monster(1.7, (78, 142, 118, 60), 2.3), 1)), 0.95, 3),
    "bigRoar": (lambda: rm("canyon", 0.4, (monster(2.7, (58, 118, 98, 40), 3.0), 1), (boom(32, 2.0, 1.6), 0.5), *run(B.voices, (-29, -24), 0.0, 2.2, 0.6, 0.1, 0.2)), 1.2, 2),
    "farRoar": (lambda: lp(rm("canyon", 0.75, (monster(1.9, (70, 128, 100, 52), 2.6), 1)), 1500, 2), 0.7, 2),
    "footfall1": (lambda: footfall(1.0), 0.45, 4),
    "footfall2": (lambda: footfall(1.6), 0.65, 4),
    "footfall3": (lambda: footfall(2.4), 0.95, 4),
    "stepSoft": (lambda: mix([(leaves(0.13, 40), 0.7), (thud(105, 0.1), 0.6)]), 0.2, 5),
    "cocoon": (cocoon, 0.9, 1),
    "heart": (lambda: mix([(thud(50, 0.28, 1.6, 1.0, 0.0), 1), (thud(43, 0.3, 1.5, 1.0, 0.0), 0.8, 0.19)]), 0.65, 1),
    "burst": (burst, 1.25, 1),
    "crack": (lambda: rm("canyon", 0.24, (bone(760, 0.3, 0.08), 1), (crunch(0.35, 60, 2600, 0.8), 0.7), (blast(0.5, 0.3, 1.0, 0.2), 0.4), *run(B.marimba, (24, 19), 0.05, 0.6, 0.9, 0.02, 0.4)), 0.8, 2),
    "breath": (lambda: mix([(breath(1.5, (260, 900), 0.5, 2.2), 1), (roar(1.4, (46, 60, 52, 40), 2.8, 0.7, 0.5), 0.5)]), 0.55, 3),
    "burrow": (lambda: rm("canyon", 0.14, (pour(1.2, 900, 0.8, 0.6), 0.9), (boom(40, 1.1, 1.6), 0.7), (grains(1.0, 60, stonebit(300, 1800), 0.4), 0.5)), 0.75, 2),
    "down": (lambda: rm("canyon", 0.3, (hidedrum(66, 0.8), 0.9), *run(B.voices, (-10, -17), 0.16, 0.9, 0.7, 0.0, 0.5, vowel="o")), 0.75, 1),
    "rally": (lambda: rm("canyon", 0.34, (hidedrum(80, 0.7), 0.7), (reed((hz(-12),), 0.2, 0.02, 0.08, 1900, 0.5), 0.7), (reed((hz(-5),), 0.2, 0.02, 0.08, 1900, 0.5), 0.7, 0.13), (reed((hz(0), hz(0.06)), 0.95, 0.03, 0.4, 2200, 0.5), 0.9, 0.26)), 0.75, 1),
    "dummy": (lambda: mix([(thud(108, 0.18), 1), (leaves(0.18, 60), 0.6), (bone(400, 0.12, 0.04), 0.5)]), 0.5, 4),
    "birds": (birds, 0.5, 2),
    "creak": (lambda: rm("canyon", 0.35, (creak(1.0, (12, 30, 14), (150, 250, 430, 760), 15, 0.4), 1), (bone(300, 0.2, 0.06), 0.3, 0.6)), 0.4, 3),
    "owl": (owl, 0.36, 2),
    "frogs": (frogs, 0.3, 3),
}

# ================================================================= prop-panic: felt, tin, china, a music box


def peg(f=700, d=0.1, t60=0.03):
    return mix([(wood(f * R(0.98, 1.02), d, t60, 0.6, 0.4), 1), (thud(f * 0.28, 0.06), 0.35)])


def china(f=2300, d=0.35, t60=0.12):
    return mix([(hit("glass", f * R(0.98, 1.02), d, t60, 0.45, 7, 0.25), 1), (click(f * 0.6, 0.02, 0.005), 0.3)])


def toy(d, f, v="a", to=None, size=0.5):
    """A small voice from inside a small body."""
    return bp(soft_(throat(d, f, v, to, size, 0.015, 0.08, 0, 0.15, 0.5, 7, (0, 1, 0.7, 0))), 350, 7500)


def soft_(x):
    return x if x.ndim == 1 else x.mean(1)


def floorboard(d=0.6):
    return creak(d, (16, 40, 18), (190, 330, 610, 1050), 15, 0.4)


def morph():
    out = [(peg(f, 0.09, 0.02), 0.6 + i * 0.08, at) for i, (f, at) in enumerate(((620, 0), (780, 0.05), (980, 0.095), (1240, 0.135)))]
    return rm("wood", 0.14, *out, (pop(330, 0.12, 2.1), 1, 0.18), (puff(0.25, 1200), 0.4, 0.18), (thud(120, 0.14), 0.5, 0.19), (B.musicbox(G + 19, 1.1, 0.8), 0.45, 0.2))


def bonk():
    return rm("wood", 0.16, (slam(82, 0.4, 210), 1), (wood(430, 0.3, 0.09, 0.5, 0.9), 0.8), (spring(190, 0.6, 7, 0.5, 0.3), 0.3, 0.03), *run(B.musicbox, (24, 29, 33), 0.08, 0.6, 0.7, 0.12, 0.3))


def develop():
    m = motor(1.2, (90, 130), 13, 0.5, (0.4, 1, 1, 0)) * (0.6 + 0.4 * np.sign(np.sin(2 * np.pi * 9 * T(1.2))))
    return rm("wood", 0.22, (m, 0.3), (paper(1.1, 30, 2400, 0.5), 0.35), *run(B.musicbox, (7, 11, 14, 19), 0.29, 1.8, 0.8, 0.5, 0.5), *run(B.voices, (-5, 2, 7), 0.04, 1.7, 0.6, 1.3, 0.3), (B.strings(G - 17, 1.9, 0.6), 0.3, 1.3))


def clock_chime():
    def one(s):
        return mix([(hit("bell", hz(-12 + s), 2.4, 2.2, 0.5, 11, 0.9), 1), (hit("bell", hz(-24 + s), 2.6, 2.4, 0.6, 9, 1.4), 0.5), (oak(120, 0.3, 0.08, 1.6), 0.5)])

    return rm("hall", 0.28, (ratchet(3, 0.05, 900), 0.12), (one(0), 1, 0.05), (one(0), 1, 1.1), (B.cello(G - 17, 2.6, 0.5), 0.3, 0.2))


def big_door():
    return rm("hall", 0.32, (creak(1.0, (22, 9, 34), (150, 270, 480, 900), 16, 0.5), 0.7), (slam(46, 1.0, 92), 1, 0.95), (boom(38, 1.4, 1.8), 0.5, 0.95), (chain(0.4, 20, 1800), 0.18, 1.0))


def relief():
    out = [(B.musicbox(G + s, 2.2, 0.8), 0.45, i * 0.03, 0.2 * (i % 3 - 1)) for i, s in enumerate((0, 4, 7, 12, 16, 19, 24))]
    return rm("wood", 0.25, *out, *run(B.strings, (-12, 0, 4, 7), 0.0, 1.5, 0.5, 0.02, 0.2), *[(peg(f), 0.35, at) for f, at in ((700, 0.55), (820, 0.67), (980, 0.77))])


PROP = {
    "press": (lambda: mix([(peg(760), 1), (B.musicbox(G + 19, 0.5, 0.5), 0.25, 0.01)]), 0.34, 3),
    "hover": (lambda: felt(R(520, 580)), 0.14, 3),
    "tap": (lambda: peg(820), 0.3, 3),
    "back": (lambda: mix([(peg(560), 1), (cloth(0.15, 1, 700, 0.3), 0.3)]), 0.28, 2),
    "dull": (lambda: felt(230), 0.26, 2),
    "page": (lambda: mix([(paper(0.36, 55, 2200, 0.8), 1), (felt(360), 0.4, 0.16)]), 0.36, 3),
    "letter": (lambda: mix([(thud(105, 0.18, 1.6), 1), (peg(300, 0.16, 0.05), 0.7)]), 0.42, 4),
    "pop": (lambda: pop(R(420, 500), 0.08, 1.9), 0.38, 3),
    "coin": (lambda: mix([(china(2600, 0.3, 0.1), 0.5), (B.musicbox(G + 24, 0.8, 0.7), 0.5), (B.musicbox(G + 31, 0.9, 0.7), 0.45, 0.06)]), 0.34, 2),
    "cooldown": (lambda: mix(run(B.musicbox, (12, 19), 0.08, 0.8, 0.6, 0, 0.6)), 0.28, 1),
    "heart": (lambda: mix([(thud(54, 0.26, 1.6, 1.0, 0.0), 1), (thud(47, 0.28, 1.5, 1.0, 0.0), 0.8, 0.17)]), 0.6, 1),
    "hop": (lambda: mix([(peg(480, 0.08, 0.02), 0.8), (thud(150, 0.08), 0.6)]), 0.22, 5),
    "clink": (lambda: mix([(china(R(2100, 2600)), 1), (china(R(2900, 3300), 0.2, 0.07), 0.4, 0.05)]), 0.34, 5),
    "morph": (morph, 0.62, 3),
    "ratchet": (lambda: mix([(click(2400, 0.03, 0.007), 1), (hit("bar", 1900, 0.08, 0.02, 0.6, 7), 0.4)]), 0.28, 4),
    "wound": (lambda: rm("wood", 0.2, (ratchet(3, 0.03, 2000), 0.5), *run(B.musicbox, (12, 16, 19, 24), 0.1, 1.4, 0.8, 0.03, 0.55), *run(B.strings, (0, 7), 0.0, 0.9, 0.4, 0.3, 0.2)), 0.55, 1),
    "sneeze": (lambda: mix([(toy(0.16, (300, 420), "i", "a", 0.55), 0.7), (puff(0.2, 2600), 0.9, 0.13), (toy(0.14, (640, 380), "u", "u", 0.5), 0.6, 0.13), (china(2800, 0.15, 0.04), 0.2, 0.16)]), 0.55, 3),
    "taunt": (lambda: mix([(toy(0.13, (520, 640), "a", "e"), 1), (toy(0.2, (700, 560), "a", "a"), 1, 0.15)]), 0.45, 3),
    "boot": (lambda: rm("wood", 0.22, (slam(58, 0.5, 115), 1), (floorboard(0.45), 0.35, 0.15), (coin(1700, 0.2), 0.05, 0.08)), 0.75, 4),
    "sniff": (lambda: mix([(bp(noise(0.13), 1300, 5200) * curve(0.13, [(0, 0), (0.1, 1), (0.13, 0)], 1.5), 0.7 + 0.1 * i, i * 0.23) for i in range(3)]), 0.42, 2),
    "hum": (lambda: rm("wood", 0.25, (throat(0.34, (98, 100), "m", "m", 1.35, 0.02, 0.1, 0.1, 0.1, 0.4), 1), (throat(0.36, (116, 112), "m", "m", 1.35, 0.02, 0.1, 0.1, 0.1, 0.4), 1, 0.36), (throat(0.6, (88, 80), "m", "u", 1.35, 0.02, 0.1, 0.1, 0.1, 0.4), 0.9, 0.74)), 0.5, 2),
    "swing": (lambda: whoosh(0.42, (150, 720, 220), 1.0, 1.2, 0.5, 0.1), 0.6, 3),
    "bonk": (bonk, 0.95, 3),
    "whiff": (lambda: mix([(whoosh(0.4, (180, 820, 260), 1.0, 1.0), 1), (throat(0.28, (130, 96), "o", "u", 1.3, 0.03, 0.15, 0.1, 0.3, 0.4), 0.45, 0.2)]), 0.55, 3),
    "boxed": (lambda: rm("wood", 0.26, (slam(66, 0.6, 140), 1), (click(1100, 0.06, 0.015), 0.5, 0.1), *run(B.musicbox, (7, 3, -5), 0.22, 1.2, 0.7, 0.22, 0.5), (B.cello(G - 17, 0.9, 0.6), 0.35, 0.66)), 0.85, 1),
    "rattle": (lambda: mix([(peg(R(560, 980), 0.09, 0.025), 0.8, i * 0.075) for i in range(3)]), 0.42, 3),
    "dash": (lambda: mix([(whoosh(0.28, (400, 1500, 600), 1.1), 1), (scrape(0.2, 1800, 60, 500, 30), 0.3)]), 0.42, 3),
    "boing": (lambda: spring(210, 0.5, 6, 0.7, 0.3), 0.42, 3),
    "shutter": (lambda: mix([(click(1900, 0.05, 0.012), 1), (motor(0.09, (300, 420), 7, 0.4), 0.3, 0.03), (click(1200, 0.06, 0.016), 0.9, 0.09), (thud(130, 0.1), 0.4, 0.09)]), 0.6, 2),
    "develop": (develop, 0.85, 1),
    "stamp": (lambda: rm("wood", 0.15, (thud(74, 0.3, 1.8), 1), (peg(240, 0.2, 0.06), 0.7), (B.musicbox(G + 24, 0.9, 0.7), 0.35, 0.08)), 0.62, 2),
    "freeze": (lambda: mix(run(B.musicbox, (19, 14), 0.07, 0.6, 0.7, 0, 0.6) + [(peg(900, 0.05, 0.015), 0.4)]), 0.32, 1),
    "letgo": (lambda: mix([(pop(520, 0.07, 1.6), 0.8), (B.musicbox(G + 14, 0.6, 0.6), 0.4, 0.03)]), 0.32, 2),
    "pinch": (lambda: mix([(toy(0.09, (760, 940), "i", "i", 0.45), 0.7), (click(2600, 0.03, 0.006), 0.6)]), 0.34, 3),
    "wind": (lambda: ratchet(4, 0.035, 2300), 0.32, 3),
    "ready": (lambda: rm("wood", 0.22, (ratchet(4, 0.055, 1800), 0.5), *run(B.musicbox, (7, 12, 16), 0.12, 1.3, 0.8, 0.18, 0.55), (B.strings(G, 0.9, 0.5), 0.25, 0.42)), 0.55, 1),
    "chime": (clock_chime, 0.9, 1),
    "door": (big_door, 1.0, 1),
    "lightsOut": (lambda: rm("hall", 0.3, (click(700, 0.1, 0.03), 1), (slam(50, 0.6, 105), 0.9, 0.03), (motor(0.7, (120, 40), 2, 0.1, (1, 0.5, 0.2, 0)), 0.3, 0.03), (B.musicbox(G + 19, 1.8, 0.6), 0.35, 0.95)), 0.8, 1),
    "lastMinute": (lambda: rm("hall", 0.24, *run(B.strings, (-17, -5), 0.0, 0.2, 0.9, 0.0, 0.5), *run(B.strings, (-11, -4), 0.0, 1.3, 0.9, 0.22, 0.45, trem=11.0), *[(slam(60, 0.4, 125), 0.7, t) for t in (0, 0.22)], (B.musicbox(G + 20, 1.0, 0.6), 0.25, 0.24)), 0.85, 1),
    "breath": (lambda: rm("hall", 0.2, (thud(42, 0.5, 1.4, 1, 0), 0.8), (breath(1.6, (300, 700), 0.4, 1.8), 0.8), (B.cello(G - 36, 1.6, 0.4), 0.3)), 0.6, 2),
    "unlockRun": (lambda: rm("hall", 0.26, *run(B.musicbox, (7, 11, 14, 19), 0.09, 1.6, 0.8, 0.0, 0.5), *run(B.strings, (-17, -5, 7), 0.0, 1.3, 0.6, 0.27, 0.3), (B.voices(G + 2, 1.2, 0.6), 0.3, 0.3), (B.cym(1.2, 0.8, 5000, 1.0, 0.2), 0.1, 0.27)), 0.7, 1),
    "sayCup": (lambda: mix([(china(2500, 0.5, 0.2), 1), (china(3300, 0.4, 0.16), 0.6, 0.07)]), 0.4, 2),
    "sayDrum": (lambda: mix([(drum(150, 0.5, 0.2, 0.8, 0.6, 0.1, 0.4), 1), (B.snare(0.4, 200, 0.2, 1.0), 0.4, 0.03), (B.snare(0.4, 200, 0.2, 1.0), 0.35, 0.09)]), 0.5, 2),
    "sayPlush": (lambda: mix([(toy(0.13, (560, 720), "u", "i", 0.45), 0.8), (toy(0.17, (760, 620), "i", "u", 0.45), 0.8, 0.15), (cloth(0.2, 1, 500, 0.4), 0.3)]), 0.4, 2),
    "sayWood": (lambda: mix([(peg(420, 0.2, 0.06), 1), (peg(330, 0.2, 0.06), 0.9, 0.11)]), 0.42, 3),
    "sayTin": (lambda: mix([(hit("plate", 820, 0.4, 0.14, 0.4, 16, 0.3), 1), (hit("plate", 940, 0.4, 0.14, 0.4, 16, 0.3), 0.7, 0.09)]), 0.4, 3),
    "sayClock": (lambda: mix([(peg(1100, 0.05, 0.014), 0.8), (peg(820, 0.05, 0.014), 0.8, 0.14), (hit("bell", hz(17), 0.9, 0.7, 0.4, 9, 0.3), 0.6, 0.28)]), 0.4, 1),
    "saySoft": (lambda: mix([(cloth(0.2, 1, 420, 0.5), 1), (cloth(0.2, 1, 520, 0.4), 0.7, 0.09), (felt(200), 0.6)]), 0.34, 3),
    "sayBall": (lambda: mix([(drum(170, 0.25, 0.09, 1.4, 0.2, 0.35, 0.2), 1), (drum(185, 0.22, 0.08, 1.4, 0.2, 0.35, 0.2), 0.6, 0.2), (drum(196, 0.2, 0.07, 1.4, 0.2, 0.35, 0.2), 0.35, 0.34)]), 0.42, 3),
    "shelfRattle": (lambda: mix([(china(R(1900, 3400), 0.2, 0.07), R(0.4, 1), 0.05 + i * 0.045 + R(0, 0.02), R(-0.6, 0.6)) for i in range(6)]), 0.3, 3),
    "breatheIn": (lambda: env(breath(1.1, (380, 1100), 0.15, 1.3), [(0, 0.3), (0.85, 1), (1.1, 0)]), 0.45, 2),
    "breatheOut": (lambda: breath(1.4, (900, 300), 0.25, 1.4), 0.45, 2),
    "freed": (lambda: rm("wood", 0.2, (pop(300, 0.12, 2.0), 0.9), *run(B.musicbox, (12, 16, 19), 0.07, 1.0, 0.8, 0.06, 0.5), (B.voices(G + 4, 0.8, 0.6), 0.25, 0.1)), 0.55, 1),
    "land": (lambda: mix([(thud(120, 0.16), 1), (peg(360, 0.1, 0.03), 0.5), (puff(0.2, 800), 0.25, 0.03)]), 0.36, 4),
    "relief": (relief, 0.7, 1),
    "clockTick": (lambda: rm("wood", 0.12, (peg(980, 0.07, 0.02), 1)), 0.26, 2),
    "clockTock": (lambda: rm("wood", 0.12, (peg(740, 0.08, 0.024), 1)), 0.26, 2),
    "chuff": (lambda: puff(0.16, 2100), 0.24, 4),
    "chuffHard": (lambda: mix([(puff(0.22, 1500), 1), (hit("bar", 900, 0.08, 0.02, 0.6, 7), 0.25)]), 0.34, 4),
    "crackle": (lambda: crackle(0.18, 40, 1800, 8000, 0.3), 0.24, 4),
    "tick": (lambda: click(2700, 0.03, 0.006), 0.18, 3),
    "tock": (lambda: click(1900, 0.035, 0.008), 0.18, 3),
}

GAMES = {"frostline-express": FROST, "primal-hunt": PRIMAL, "prop-panic": PROP}
