"""Sounds of anvil-brawl, catalyst-isles, chaos-channel, cloudwright, dodgeblitz-arena, doppel-agents.
Each entry: name = (recipe, volume, takes)."""
from dsp import *  # noqa: F403
from mat import *  # noqa: F403

# ================================================================= anvil-brawl: iron, coal, leather


def strike():
    f = R(505, 540)
    return room(mix([(clang(f, 1.6, 1.4, 0.5), 1), (thud(96, 0.3, 1.7), 0.4), (metal_rain(0.3, 22, 2500, 7000, 0.08), 0.2)]), "stone", 0.16)


def strike_big():
    a = mix([(clang(262, 2.6, 2.2, 0.55, 0.6), 1), (clang(393, 2.2, 1.6, 0.4), 0.45, 0.004), (thud(62, 0.6, 2.2), 0.6), (boom(48, 1.2), 0.3), (metal_rain(0.7, 40, 1500, 6000, 0.16), 0.4, 0.02)])
    return room(sat(a, 1.3), "hall", 0.3)


def great_slam():
    a = mix([(blast(1.6, 0.7, 0.7, 0.55), 0.6), (boom(42, 2.0, 2.6), 0.7), (clang(196, 2.6, 2.4, 0.9, 0.7), 1.0), (metal_rain(1.6, 46, 500, 4200, 0.5, 0.08), 0.8), (grains(1.3, 70, stonebit(), 0.35, 0.05, 0.8, 0.06), 0.45)])
    return room(sat(a, 1.4), "hall", 0.32)


def bellows():
    b = whoosh(0.75, (240, 720, 300), 1.0, 1.1, 0.4)
    return room(mix([(b, 1), (creak(0.6, (18, 34, 12), (320, 520, 900), 9, 0.5), 0.22), (fire(0.9, 1.0, 40) * curve(0.9, [(0, 0), (0.35, 1), (0.9, 0)])[:, None], 0.6, 0.12)]), "stone", 0.14)


def snuff():
    return room(mix([(steam(1.0, 4200, 0.004, 0.9, 0.5), 1), (water(0.35, 0.7), 0.4), (clang(700, 0.4, 0.2, 0.3), 0.15)]), "stone", 0.15)


def scrap_():
    return room(mix([(metal_rain(0.55, 34, 900, 4200, 0.18), 1)] + [(unit(hit("plate", R(600, 1300), 0.4, 0.2, 0.4, 20)), 0.5, 0.02)]), "stone", 0.12)


def stamp_iron():
    return room(mix([(thud(70, 0.35, 1.7), 1), (clang(310, 0.5, 0.22, 0.6, 1.6), 0.45), (puff(0.12, 900), 0.2)]), "stone", 0.16)


def golem_pop():
    return room(mix([(thud(64, 0.5, 2.2), 1), (grains(0.9, 60, stonebit(250, 1600), 0.22, 0.08), 0.7, 0.01), (metal_rain(0.9, 24, 600, 2600, 0.25, 0.04), 0.45), (puff(0.3, 420), 0.4)]), "stone", 0.2)


def imp_pop():
    v = throat(0.16, (620, 1150, 780), "e", "i", 0.62, 0.02, 0.1, 0, 0.15, 0.45, 7, (0, 1, 0.3, 0))
    return mix([(pop(390, 0.09, 2.0), 0.9), (v, 0.5, 0.02), (puff(0.22, 1300), 0.55, 0.03), (crackle(0.25, 40, 2500, 9000, 0.1), 0.25, 0.04)])


def launch():
    return mix([(spring(98, 0.8, 9, 0.5, 0.5), 0.55), (whoosh(0.7, (300, 1700, 900), 1.1, 0.8, 0.28), 0.9), (thud(70, 0.3), 0.7)])


def charge_forge():
    d = 1.5
    t = T(d)
    hum = np.sin(2 * np.pi * np.cumsum(110 * 2 ** (t / d * 0.6)) / SR)
    hum = sat(hum + 0.5 * np.sin(2 * np.pi * np.cumsum(220.6 * 2 ** (t / d * 0.6)) / SR), 2.0)
    glow = svf(noise(d), 300 + 3300 * (t / d) ** 2, 4)
    e = (0.12 + 0.88 * (t / d) ** 1.8) * np.minimum(1, (d - t) / 0.06)
    return mix([(unit(hum) * e, 0.55), (unit(glow) * e, 0.5), (crackle(d, 46), 0.35)])


def tap_iron(f=880, t60=0.12):
    return lambda: mix([(unit(hit("bar", f * R(0.99, 1.01), 0.3, t60, 0.4, 7, 0.5, 0.7)), 1), (thud(150, 0.08), 0.35)])


def ouch(f=(190, 240, 150), size=1.0, v="a"):
    def make():
        k = R(0.94, 1.06)
        return throat(0.26, [q * k for q in f], v, "o", size, 0.03, 0.15, 0.1, 0.25, 0.45, 5, (0, 1, 0.5, 0))

    return make


ANVIL = {
    "strike": (strike, 0.8, 4),
    "strikeBig": (strike_big, 1.05, 2),
    "swingAir": (lambda: whoosh(0.34, (170, 760, 240), 1.1, 1.0, 0.55), 0.5, 3),
    "greatSlam": (great_slam, 1.2, 2),
    "bellows": (bellows, 0.7, 2),
    "snuff": (snuff, 0.55, 2),
    "scrap": (scrap_, 0.5, 3),
    "stamp": (stamp_iron, 0.75, 2),
    "golemPop": (golem_pop, 0.85, 2),
    "impPop": (imp_pop, 0.6, 3),
    "launch": (launch, 0.75, 2),
    "bigBell": (lambda: room(mix([(bell(196, 7, 8.5, 1.3, 0.12, 0.5), 1), (bell(98, 7, 8.5, 2.2, 0.5, 0.6), 0.4), (clang(392, 1.0, 0.6, 0.4, 0.8), 0.25), (boom(55, 1.2, 1.4), 0.2)]), "hall", 0.3), 1.1, 1),
    "warn": (lambda: mix([(bell(740, 0.9, 0.9, 0.5), 1), (bell(740, 0.9, 0.9, 0.5), 1, 0.16)]), 0.45, 1),
    "charge": (charge_forge, 0.5, 1),
    "clangUi": (tap_iron(1175, 0.35), 0.4, 3),
    "tapUi": (tap_iron(740, 0.07), 0.3, 3),
    "ouch": (ouch((150, 190, 110), 1.2), 0.5, 3),
}

# ================================================================= catalyst-isles: ceramic, elements, sea air


def clay(f0=1300, d=0.4, t60=0.14):
    return unit(hit("glass", f0, d, t60, 0.5, 6, 0.35, 0.6) + 0.5 * hit("plate", f0 * 0.71, d, t60 * 0.5, 0.5, 14, 0.4, 0.6))


def el_fire():
    return room(mix([(whoosh(0.8, (240, 1300, 380), 0.8, 1.4, 0.18), 1), (fire(0.9, 1.0, 60) * ad(0.9, 0.01, 1.0)[:, None], 0.8), (boom(62, 0.6, 1.6), 0.6)]), "outdoor", 0.12)


def el_frost():
    p = [(unit(hit("glass", f, 1.1, R(0.5, 1.0), 0.4, 5, 0.12, 0.5)), R(0.3, 0.7), 0.015 * i + R(0, 0.02), R(-0.6, 0.6)) for i, f in enumerate((1568, 2093, 2637, 3136, 4186))]
    return room(mix(p + [(grains(0.7, 60, glassbit(3000, 8000), 0.2, 0.05), 0.4), (crunch(0.35, 300, (1800, 6000), 0.1), 0.6), (whoosh(0.7, (2600, 5200, 1800), 1.2, 0.1, 0.2), 0.4)]), "hall", 0.18)


def el_storm():
    return room(mix([(arc(0.42, 90, (1, 0.7, 0.4, 0)), 0.8), (hp(blast(1.0, 0.45, 1.2), 90), 0.75, 0.0), (lp(noise(1.4, -5), 200) * ad(1.4, 0.05, 1.4) / 3, 0.5, 0.05)]), "canyon", 0.16)


def el_stone():
    return room(mix([(thud(58, 0.6, 1.9), 1), (grains(1.0, 80, stonebit(200, 1500), 0.28, 0.08), 0.8), (unit(hit("plate", 180, 0.25, 0.06, 0.5, 20, 2)), 0.6)]), "outdoor", 0.14)


def el_toxic():
    n = 9
    b = [(pop(R(150, 420), R(0.06, 0.16), R(1.5, 2.6)), R(0.3, 1), 0.03 + i * R(0.045, 0.08), R(-0.5, 0.5)) for i in range(n)]
    return mix(b + [(steam(0.9, 1800, 0.05, 0.8, 0.4), 0.35), (svf(noise(0.8, -3), _arr((260, 520, 300), N(0.8)), 4) / 6 * ad(0.8, 0.05, 0.8), 0.6)])


def el_wind():
    return room(mix([(whoosh(0.9, (380, 1500, 520), 2.0, 0.6, 0.35), 1), (whoosh(0.7, (900, 2600, 700), 3.0, 0.1, 0.4), 0.35, 0.1, 0.5)]), "outdoor", 0.12)


def chord_up(notes, f, gap=0.07, amp=0.6):
    return [(f(q), amp * (0.8 + 0.2 * i / len(notes)), i * gap, (i / max(1, len(notes) - 1) - 0.5) * 0.8) for i, q in enumerate(notes)]


def hz(m):
    return 440 * 2 ** ((m - 69) / 12)


def discover():
    c = chord_up([hz(m) for m in (67, 71, 74, 79, 83)], lambda f: bell(f, 2.4, 2.0, 0.6, 0.9), 0.085)
    return room(mix(c + [(whoosh(1.0, (900, 4200, 2600), 1.0, 0.1, 0.5), 0.2)]), "hall", 0.3)


def shatter():
    return room(mix([(unit(hit("plate", 900, 0.5, 0.14, 0.4, 40, 0.3, 0.25)), 1), (grains(1.1, 90, lambda: clay(R(1200, 5200), 0.3, R(0.05, 0.2)), 0.24, 0.05), 1.0), (thud(120, 0.2), 0.4)]), "outdoor", 0.12)


def bank_():
    b = []
    for i in range(7):
        b.append((clay(hz((67, 71, 74, 79, 83, 86, 91)[i]) * 1.0, 0.6, 0.35), 0.6, i * 0.055, R(-0.4, 0.4)))
        b.append((coin(None, 0.4), 0.16, i * 0.055 + 0.02, R(-0.5, 0.5)))
    return room(mix(b + [(thud(98, 0.3), 0.5, 0.36)]), "hall", 0.2)


def unlock():
    c = chord_up([hz(m) for m in (55, 62, 67, 71, 74, 79)], lambda f: clay(f * 2, 1.4, 1.1), 0.06)
    return room(mix([(ratchet(3, 0.05, 1500), 0.4)] + [(x, g, t + 0.16, p) for x, g, t, p in c] + [(boom(49, 0.8, 1.2), 0.4, 0.5)]), "hall", 0.28)


CATALYST = {
    "Fire": (el_fire, 0.75, 2),
    "Frost": (el_frost, 0.7, 2),
    "Storm": (el_storm, 0.8, 2),
    "Stone": (el_stone, 0.8, 2),
    "Toxic": (el_toxic, 0.65, 2),
    "Wind": (el_wind, 0.65, 2),
    "blast": (lambda: room(blast(2.4, 1.0, 0.8), "canyon", 0.25), 1.1, 2),
    "press": (lambda: mix([(clay(1480), 0.8), (clay(2217, 0.3, 0.09), 0.3, 0.012)]), 0.35, 3),
    "knock": (lambda: mix([(clay(820, 0.25, 0.08), 1), (thud(140, 0.1), 0.4)]), 0.35, 3),
    "shatter": (shatter, 0.85, 2),
    "discover": (discover, 0.75, 1),
    "splash": (lambda: room(water(1.2), "outdoor", 0.1), 0.7, 2),
    "dash": (lambda: whoosh(0.32, (500, 2300, 700), 1.0, 0.5, 0.3), 0.45, 3),
    "bank": (bank_, 0.7, 1),
    "unlock": (unlock, 0.75, 1),
    "brush": (lambda: paper(0.3, 500, (2600, 5200), (0, 1, 0.8, 0), 0.6), 0.3, 3),
    "crackle": (lambda: crackle(0.6, 70), 0.4, 2),
    "dull": (lambda: thud(105, 0.18, 1.3, 0.8), 0.4, 3),
    "mix": (lambda: mix([(clay(1100, 0.3, 0.12), 0.6), (clay(1650, 0.3, 0.12), 0.6, 0.08), (water(0.4, 0.6), 0.35, 0.05)]), 0.45, 2),
    "ouch": (ouch((230, 300, 190), 0.92), 0.45, 3),
    "page": (lambda: paper(0.32, 220), 0.35, 3),
    "shut": (lambda: mix([(wood(170, 0.3, 0.08), 0.8), (clay(640, 0.2, 0.06), 0.4)]), 0.4, 2),
    "thunder": (lambda: room(mix([(blast(3.2, 1.6, 0.35, 0.35), 1), (lp(noise(3.6, -6), 160) * slow(3.6, 6) / 3 * ad(3.6, 0.1, 3.4), 1.0, 0.1)]), "canyon", 0.4), 0.9, 2),
    "tick": (lambda: clay(1900, 0.08, 0.03), 0.22, 3),
    "warn": (lambda: mix([(clay(988, 0.5, 0.3), 1), (clay(740, 0.5, 0.3), 1, 0.15)]), 0.45, 1),
}

# ================================================================= chaos-channel: studio, people, slapstick


def brass(m, d=0.5, b=5.0):
    import band

    return band.brass(m, d, b)


def sting():
    p = []
    for i, ch in enumerate(((52, 59, 64, 68, 71), (57, 64, 69, 73, 76))):
        for m in ch:
            p.append((brass(m, 0.16 if i == 0 else 0.7), 0.34, i * 0.17, R(-0.6, 0.6)))
    import band

    p += [(band.kick(), 0.7), (band.snare(), 0.6, 0.17), (band.crash(1.6), 0.4, 0.17)]
    return room(mix(p), "hall", 0.18)


def drumroll():
    import band

    p, t = [], 0.0
    while t < 1.7:
        p.append((band.snare(0.5), 0.2 + 0.5 * (t / 1.7) ** 1.5, t, R(-0.15, 0.15)))
        t += R(0.036, 0.046)
    return room(mix(p + [(band.snare(), 1, 1.72), (band.crash(1.4), 0.55, 1.72), (band.kick(), 0.8, 1.72)]), "wood", 0.2)


def sad_trombone():
    import band

    return room(mix([(band.brass(58, 0.36, 3.0, mute=True), 0.7), (band.brass(57, 0.36, 3.0, mute=True), 0.7, 0.4), (band.brass(56, 0.36, 3.0, mute=True), 0.7, 0.8), (band.brass(55, 1.3, 3.0, mute=True, wob=0.045, fall=-2.0), 0.8, 1.2)]), "wood", 0.15)


def laugh(d=1.8, n=26):
    p = []
    for _ in range(n):
        f0, s = np.exp(R(np.log(130), np.log(330))), R(0.86, 1.12)
        t, gap, pan, g = R(0, 0.35), R(0.15, 0.2), R(-1, 1), R(0.3, 1)
        for k in range(int(dsp.rng.integers(5, 9))):
            v = throat(0.13, (f0 * 1.15 * 0.97**k, f0 * 0.97**k * 0.9), "a", "e", s, 0.02, 0.1, 0, 0.5, 0.5, 5, (0, 1, 0.5, 0))
            p.append((v, g * 0.93**k, t, pan))
            t += gap * R(0.95, 1.05)
            if t > d - 0.15:
                break
    return room(mix(p, d) / 4, "arena", 0.1)


def static():
    x = noise(0.45) * (0.5 + 0.5 * (slow(0.45, 60) > 0.4))
    b = np.tanh(5 * np.sin(2 * np.pi * 59.94 * T(0.45)))
    return unit(bp(x, 500, 11000) + b * 0.25) * curve(0.45, [(0, 1), (0.36, 0.9), (0.45, 0)])


def slap_():
    return room(mix([(unit(bp(noise(0.09), 700, 7500) * ad(0.09, 0.0003, 0.05)), 1), (thud(130, 0.16), 0.7)]), "wood", 0.12)


CHAOS = {
    "clap": (lambda: room(claps(2.2, 60, 4.4, True), "arena", 0.12), 0.7, 2),
    "gasp": (lambda: room(mix([(crowd(0.8, 40, "a", "e", (170, 330), (0.85, 1.25), 0.05, 1.6, 0.6), 1), (unit(svf(noise(0.7), _arr((900, 2600), N(0.7)), 1.3) * curve(0.7, [(0, 0), (0.25, 1), (0.7, 0)])), 0.12)]), "arena", 0.12), 0.7, 2),
    "laugh": (laugh, 0.65, 2),
    "drumroll": (drumroll, 0.7, 1),
    "sting": (sting, 0.8, 1),
    "sadTrombone": (sad_trombone, 0.65, 1),
    "bonk": (lambda: mix([(wood(R(300, 340), 0.35, 0.13, 1.2, 0.9), 1), (thud(110, 0.18), 0.5)]), 0.75, 3),
    "launch": (lambda: mix([(boom(70, 0.5, 2.0), 0.9), (spring(150, 0.6), 0.35), (whoosh(0.8, (400, 2400, 700), 1.0, 0.6, 0.25), 0.8), (puff(0.3, 700), 0.4)]), 0.85, 2),
    "plop": (lambda: mix([(pop(210, 0.14, 2.4), 1), (water(0.4, 0.6), 0.45, 0.02)]), 0.55, 3),
    "whistle": (lambda: room(pipe((2790, 2870), 0.55, 0.35, 0.02, 0.05, 0.05, 0.12), "arena", 0.12), 0.45, 2),
    "static": (static, 0.3, 2),
    "thump": (lambda: thud(72, 0.35, 1.8), 0.65, 3),
    "clunk": (lambda: room(mix([(thud(82, 0.25), 0.8), (unit(hit("plate", 420, 0.5, 0.2, 0.5, 30, 1.2)), 0.7), (click(2100), 0.5, 0.03)]), "arena", 0.2), 0.7, 2),
    "ding": (lambda: bell(1318, 1.6, 1.6, 0.4, 0.8), 0.45, 1),
    "swing": (lambda: whoosh(0.3, (300, 1300, 420), 1.0, 0.7), 0.45, 3),
    "ko": (lambda: room(mix([(thud(56, 0.6, 2.4), 1), (unit(bp(noise(0.1), 600, 7000) * ad(0.1, 0.0003, 0.05)), 0.8), (blast(1.0, 0.5, 0.6, 0.6), 0.45), (boom(45, 1.2), 0.5)]), "arena", 0.25), 0.95, 2),
    "deny": (lambda: reed((116, 123), 0.3, 0.01, 0.05, 1500), 0.35, 1),
    "flutter": (lambda: cloth(0.4, 3, 420, 0.3), 0.35, 2),
    "hover": (lambda: click(1500, 0.05, 0.014), 0.18, 3),
    "press": (lambda: mix([(click(900, 0.08, 0.03), 0.8), (thud(170, 0.07), 0.5)]), 0.32, 3),
    "impact": (lambda: mix([(thud(74, 0.35, 2.0), 1), (slap_(), 0.6)]), 0.75, 3),
    "knock": (lambda: wood(240, 0.2, 0.06, 1.4), 0.5, 3),
    "ouch": (ouch((260, 380, 210), 0.9), 0.5, 3),
    "poof": (lambda: mix([(puff(0.45, 800), 1), (pop(180, 0.1), 0.3)]), 0.5, 2),
    "roll": (lambda: mix([(motor(0.7, (30, 34), 5, 0.1, (0, 1, 1, 0)), 0.5), (lp(noise(0.7, -3), 500) / 3 * curve(0.7, [(0, 0), (0.1, 1), (0.6, 1), (0.7, 0)]), 0.7)]), 0.4, 1),
    "slab": (lambda: mix([(thud(60, 0.45), 1), (unit(hit("plate", 210, 0.4, 0.1, 0.5, 30, 2)), 0.6)]), 0.75, 2),
    "ticket": (lambda: mix([(ratchet(7, 0.03, 2300), 0.6), (paper(0.25, 300), 0.5, 0.05)]), 0.4, 2),
    "trunk": (lambda: room(mix([(wood(92, 0.5, 0.16, 3, 1), 1), (chain(0.3, 24), 0.25, 0.02)]), "wood", 0.2), 0.65, 2),
    "vote": (lambda: mix([(click(1100, 0.08, 0.04), 0.8), (bell(880, 0.5, 0.4, 0.4, 1.0), 0.4, 0.02)]), 0.4, 2),
    "tap": (lambda: mix([(click(R(1150, 1250), 0.06, 0.02), 0.8), (click(620, 0.07, 0.025), 0.5, 0.012), (thud(190, 0.05), 0.4)]), 0.3, 3),
    "back": (lambda: mix([(click(760, 0.08, 0.03), 0.8), (thud(140, 0.09), 0.6, 0.01), (paper(0.14, 70), 0.25, 0.02)]), 0.3, 2),
    "open": (lambda: room(mix([(whoosh(0.22, (500, 1500, 900), 1.2, 0.5, 0.4), 0.45), (click(900, 0.08, 0.03), 0.7, 0.12), (bell(880, 0.9, 0.7, 0.35, 0.6), 0.3, 0.13), (bell(1318, 0.9, 0.7, 0.35, 0.6), 0.25, 0.2)]), "wood", 0.15), 0.4, 1),
    "coin": (lambda: mix([(bell(1760, 0.6, 0.4, 0.3, 0.7), 0.6), (bell(2637, 0.8, 0.5, 0.3, 0.7), 0.6, 0.07), (click(2600, 0.04, 0.01), 0.3)]), 0.36, 2),
    "go": (lambda: room(mix([(thud(74, 0.35, 1.8), 0.9), (unit(hit("plate", 420, 0.5, 0.2, 0.5, 30, 1.2)), 0.35)] + [(brass(m, 0.9), 0.32, 0.12, (k - 1.5) * 0.35) for k, m in enumerate((57, 64, 69, 73))]), "hall", 0.18), 0.75, 1),
}

# ================================================================= cloudwright: oak, rope, brass, storm


def cannon(rm="canyon", wet=0.32):
    return room(sat(mix([(blast(2.2, 0.85, 1.1, 0.7), 1), (boom(46, 1.8, 2.6, 4), 0.9), (unit(hit("tube", 118, 0.8, 0.4, 0.5, 8, 2)), 0.3), (metal_rain(0.4, 14, 800, 2500, 0.15, 0.12), 0.12)]), 1.3), rm, wet)


def breach():
    return room(mix([(thud(62, 0.6, 2.2), 1), (unit(hit("bar", 170, 0.5, 0.14, 0.4, 14, 1.0, 0.25)), 0.9), (grains(1.3, 90, woodbit(), 0.3, 0.06), 1.0, 0.01), (creak(0.5, (60, 90, 30), (260, 480, 1100, 2400), 8, 0.9), 0.5, 0.02)]), "outdoor", 0.16)


def creak_hull(d=1.3):
    return room(mix([(creak(d, (R(9, 14), R(24, 40), R(12, 20)), (R(120, 160), R(220, 300), 520, 930), 18, 0.4), 1), (creak(d, (7, 18, 10), (90, 170), 14, 0.5), 0.5)]), "wood", 0.2)


def cast_off():
    return room(mix([(creak(0.7, (20, 60, 90), (380, 700, 1300), 8, 0.6), 0.5), (thud(90, 0.3), 0.7, 0.62), (cloth(1.1, 3, 240, 0.9), 1, 0.7), (chain(0.8, 22, (900, 2600)), 0.25, 0.1), (bell(622, 2.2, 2.2, 0.6), 0.3, 0.9)]), "outdoor", 0.18)


def whale():
    d = 4.2
    n = N(d)
    f = _arr((58, 82, 118, 96, 70, 64), n)
    a = throat(d, f, "u", "o", 3.2, 0.006, 0.05, 0.12, 0.05, 0.6, 9, (0, 0.6, 1, 0.9, 0.5, 0))
    b = np.sin(2 * np.pi * np.cumsum(f * 3.01) / SR) * _arr((0, 0.3, 1, 0.6, 0.2, 0), n)
    c = np.sin(2 * np.pi * np.cumsum(f * 0.5) / SR) * _arr((0, 1, 1, 0.8, 0), n)
    return room(mix([(a, 0.9), (b, 0.2, 0, 0.3), (c, 0.5)]), "canyon", 0.7)


def fanfare(notes=(62, 66, 69, 74), last=78):
    import band

    p = []
    for i, m in enumerate(notes):
        for o in (0, -12):
            p.append((band.brass(m + o, 0.2, 4.0), 0.4, i * 0.14, R(-0.5, 0.5)))
    for m in (last, last - 4, last - 9, last - 12, last - 24):
        p.append((band.brass(m, 1.3, 4.5), 0.36, len(notes) * 0.14, R(-0.6, 0.6)))
    p += [(band.timp(38), 0.7, len(notes) * 0.14), (band.crash(2.2), 0.3, len(notes) * 0.14)]
    return room(mix(p), "hall", 0.25)


def bell_brass(f, d=3.0):
    return lambda: room(bell(f, d, d, 0.7, 0.45), "outdoor", 0.15)


def coins(n=5):
    p = []
    for i in range(n):
        f = R(3000, 4600)
        p += bounce(lambda f=f: coin(f * R(0.99, 1.01), 0.4), i * R(0.02, 0.05), 4, R(0.07, 0.13), 0.62, 0.55, R(-0.5, 0.5))
    return mix(p + [(wood(260, 0.15, 0.05), 0.4)])


CLOUD = {
    "cannon": (cannon, 1.15, 3),
    "breach": (breach, 0.95, 2),
    "creak": (creak_hull, 0.35, 3),
    "castOff": (cast_off, 0.8, 1),
    "sail": (lambda: cloth(1.0, 3, 230, 1.0), 0.6, 2),
    "bell": (bell_brass(587), 0.55, 1),
    "hammer": (lambda: room(mix([(wood(230, 0.3, 0.08, 0.8), 1), (unit(hit("bar", 1900, 0.3, 0.12, 0.4, 6, 0.2)), 0.3)]), "wood", 0.15), 0.5, 3),
    "coin": (coins, 0.4, 2),
    "clink": (lambda: unit(hit("glass", R(1900, 2100), 0.6, 0.4, 0.4, 5, 0.2)), 0.35, 3),
    "thunder": (CATALYST["thunder"][0], 0.95, 2),
    "grapple": (lambda: mix([(spring(70, 0.3, 6), 0.4), (puff(0.12, 900), 0.6), (whoosh(0.5, (700, 2200, 1500), 1.6, 0.2, 0.3), 0.6), (chain(0.5, 60, (1800, 5000)), 0.3, 0.04), (mix([(clang(610, 0.5, 0.25, 0.4), 0.6), (wood(150, 0.3), 0.8)]), 0.8, 0.46)]), 0.7, 2),
    "lanternFlame": (lambda: mix([(whoosh(0.5, (400, 1500, 600), 0.9, 0.8, 0.2), 0.8), (bell(1174, 1.6, 1.4, 0.4, 0.9), 0.35, 0.08), (crackle(0.6, 26), 0.2)]), 0.5, 2),
    "lanternHome": (lambda: room(mix(chord_up([hz(m) for m in (74, 78, 81, 86)], lambda f: bell(f, 2.2, 2.0, 0.6, 0.9), 0.13)), "hall", 0.25), 0.55, 1),
    "lanternLeft": (lambda: room(mix(chord_up([hz(m) for m in (81, 78)], lambda f: bell(f, 1.8, 1.6, 0.6, 0.9), 0.16) + [(whoosh(0.5, (500, 1200, 500)), 0.3)]), "hall", 0.2), 0.45, 1),
    "whale": (whale, 1.0, 1),
    "roar": (whale, 1.0, 1),
    "cheer": (lambda: room(crowd(1.8, 26, "e", "a", (150, 300), (0.9, 1.35, 1.1), 0.12), "outdoor", 0.12), 0.7, 1),
    "rare": (lambda: room(mix(chord_up([hz(m) for m in (62, 69, 74, 78, 81, 86)], lambda f: bell(f, 3.0, 2.6, 0.6, 0.8), 0.09)), "hall", 0.35), 0.7, 1),
    "crack": (lambda: room(mix([(unit(hit("bar", 420, 0.25, 0.06, 0.3, 14, 0.2, 0.1)), 1), (grains(0.4, 60, woodbit(400, 2400), 0.12), 0.7)]), "outdoor", 0.12), 0.65, 3),
    "shut": (lambda: room(mix([(wood(110, 0.4, 0.12, 2.5, 0.9), 1), (click(1300, 0.08, 0.04), 0.35, 0.05)]), "wood", 0.18), 0.45, 2),
    "buy": (lambda: mix([(coins(4), 0.7), (wood(200, 0.2, 0.06), 0.5, 0.18)]), 0.45, 1),
    "deny": (lambda: mix([(wood(130, 0.25, 0.07, 2.5), 1), (wood(116, 0.25, 0.07, 2.5), 1, 0.12)]), 0.4, 1),
    "fanfare": (fanfare, 0.85, 1),
    "page": (lambda: paper(0.4, 200, (1400, 4800)), 0.35, 3),
    "splat": (lambda: water(0.5, 0.8), 0.45, 2),
    "stow": (lambda: mix([(thud(92, 0.25), 0.8), (wood(140, 0.3, 0.09, 2), 0.8), (cloth(0.3, 1, 260, 0.3), 0.25)]), 0.5, 3),
    "swing": (lambda: whoosh(0.3, (300, 1500, 420), 1.2, 0.6), 0.42, 3),
    "warn": (lambda: mix([(bell(784, 0.9, 0.8, 0.5), 1), (bell(784, 0.9, 0.8, 0.5), 1, 0.17), (bell(784, 1.2, 1.0, 0.5), 1, 0.34)]), 0.5, 1),
    "back": (lambda: mix([(wood(300, 0.16, 0.05), 0.9), (paper(0.18, 90), 0.4, 0.03), (thud(130, 0.07), 0.4)]), 0.32, 2),
}

# ================================================================= dodgeblitz-arena: rubber, hardwood, crowd


def rubber(f=150, d=0.4, zing=0.4):
    b = drum(f, d, 0.16, 2.2, 0.9, 0.5, 0.1)
    return mix([(b, 1), (unit(hit("skin", f * 4.2, d, 0.16, 0.3, 12, 0.6, 0.2)), zing)])


def ball_hit():
    return room(mix([(rubber(R(120, 140), 0.45), 1), (unit(bp(noise(0.05), 900, 9000) * ad(0.05, 0.0002, 0.03)), 0.9), (thud(66, 0.3, 2.0), 0.7)]), "arena", 0.16)


def arena_crowd(d, v, to, g, n=70, f=(130, 310)):
    return room(crowd(d, n, v, to, f, g, 0.18, 0.25), "arena", 0.22)


def horn_buzz(d=1.1):
    return room(reed((233, 311, 466), d, 0.015, 0.06, 3400), "arena", 0.3)


def squeak():
    k = R(0.85, 1.25)
    return squeal(R(0.09, 0.16), (1250 * k, 1650 * k, 1400 * k), 7, 0.05, 0.1, (0, 1, 0.6, 0))


DODGE = {
    "hit": (ball_hit, 0.95, 4),
    "ko": (lambda: room(mix([(ball_hit(), 1), (boom(44, 1.5, 2.4, 3.5), 0.8), (blast(1.0, 0.5, 0.7, 0.5), 0.35)]), "arena", 0.25), 1.1, 2),
    "whiz": (lambda: whoosh(0.34, (900, 2100, 480), 2.4, 0.3, 0.45, 0.12), 0.5, 3),
    "throw": (lambda: mix([(whoosh(0.26, (420, 1700, 900), 1.1, 0.7, 0.4), 1), (rubber(170, 0.1), 0.25)]), 0.55, 3),
    "throwHot": (lambda: mix([(whoosh(0.42, (380, 2600, 1000), 1.0, 1.0, 0.3), 1), (fire(0.45, 1, 50) * ad(0.45, 0.01, 0.4)[:, None], 0.6), (boom(70, 0.4, 2), 0.6)]), 0.75, 2),
    "catch": (lambda: room(mix([(unit(bp(noise(0.05), 600, 4200) * ad(0.05, 0.0005, 0.035)), 0.9), (rubber(180, 0.2, 0.2), 0.7), (thud(110, 0.16), 0.6)]), "arena", 0.12), 0.75, 3),
    "perfect": (lambda: room(mix([(unit(bp(noise(0.05), 600, 5200) * ad(0.05, 0.0004, 0.04)), 1), (thud(80, 0.3, 2), 0.8)] + chord_up([hz(m) for m in (72, 79, 84)], lambda f: bell(f, 1.4, 1.1, 0.4, 0.8), 0.04, 0.4)), "arena", 0.22), 0.85, 1),
    "bounce": (lambda: room(rubber(R(140, 165), 0.32, 0.55), "arena", 0.18), 0.45, 4),
    "squeak": (squeak, 0.25, 4),
    "buzzer": (horn_buzz, 0.75, 1),
    "roar": (lambda: room(mix([(crowd(2.8, 90, "e", "a", (130, 330), (0.95, 1.4, 1.2, 1.1), 0.2, 0.3), 1), (claps(2.8, 40, 4.6, True), 0.4)]), "arena", 0.2), 0.85, 2),
    "ooh": (lambda: arena_crowd(1.5, "o", "u", (0.95, 1.2, 0.85)), 0.7, 2),
    "crowd": (lambda: arena_crowd(2.2, "a", "o", (1.0, 1.1, 0.95)), 0.6, 2),
    "clap": (lambda: room(claps(2.2, 60, 4.4, True), "arena", 0.18), 0.6, 2),
    "stompClap": (lambda: room(mix([(thud(58, 0.4), 1), (thud(58, 0.4), 0.9, 0.33), (claps(0.3, 44, 4, None, 0.9), 1.1, 0.66)]), "arena", 0.3), 0.85, 1),
    "whistle": (lambda: room(pipe((2850, 2935), 0.7, 0.35, 0.015, 0.05, 0.06, 0.12), "arena", 0.2), 0.42, 1),
    "cage": (lambda: room(mix([(metal_rain(0.8, 60, 500, 2600, 0.22), 0.9), (unit(hit("plate", 160, 1.0, 0.6, 0.4, 50, 1.2, 0.3)), 0.8), (thud(74, 0.3), 0.6)]), "arena", 0.25), 0.8, 2),
    "charge": (lambda: unit(charge_forge()[: N(1.1)]) * curve(1.1, [(0, 0.3), (1.0, 1), (1.1, 0)])[:, None], 0.4, 1),
    "charged": (lambda: mix([(bell(1568, 0.7, 0.5, 0.3, 0.9), 0.7), (whoosh(0.3, (1200, 3600, 2000), 1.2, 0.2), 0.5)]), 0.4, 1),
    "explode": (lambda: room(blast(1.9, 0.9, 0.9), "arena", 0.25), 1.05, 2),
    "dash": (lambda: mix([(whoosh(0.3, (420, 1700, 520), 1.0, 0.7, 0.3), 1), (squeak(), 0.25)]), 0.45, 3),
    "parry": (lambda: room(mix([(rubber(190, 0.3, 0.6), 0.8), (unit(hit("bar", 980, 0.7, 0.4, 0.4, 8, 0.3)), 0.5), (thud(90, 0.2), 0.7)]), "arena", 0.18), 0.8, 2),
    "confetti": (lambda: mix([(blast(0.5, 0.3, 1.2, 1.2), 0.7), (paper(1.4, 140, (2500, 6500), (0.6, 1, 0.5, 0.2, 0), 0.1), 0.35, 0.05)]), 0.5, 2),
    "step": (lambda: step("wood", 0.4), 0.22, 4),
    "pickup": (lambda: mix([(rubber(230, 0.14, 0.3), 1), (whoosh(0.16, (600, 1500, 700)), 0.3)]), 0.4, 3),
    "special": (lambda: room(mix([(boom(55, 0.9, 2.0), 0.9), (whoosh(0.9, (300, 3200, 900), 1.0, 0.8, 0.5), 0.7)] + chord_up([hz(m) for m in (60, 67, 72)], lambda f: reed((f,), 0.5, 0.02, 0.2, 2600), 0.05, 0.3)), "arena", 0.25), 0.85, 1),
    "block": (lambda: room(rubber(105, 0.35, 0.3), "arena", 0.15), 0.65, 3),
    "well": (lambda: mix([(motor(0.9, (40, 90, 60), 6, 0.15), 0.6), (whoosh(0.9, (200, 700, 260), 2.0, 1.0), 0.7)]), 0.5, 1),
    "bonk": (lambda: mix([(rubber(200, 0.3, 0.7), 1), (wood(320, 0.2, 0.08), 0.5)]), 0.7, 3),
    "uiHover": (lambda: click(1300, 0.05, 0.014), 0.17, 3),
    "uiClick": (lambda: mix([(rubber(260, 0.12, 0.3), 0.8), (click(1500), 0.4)]), 0.35, 3),
    "uiNo": (lambda: mix([(rubber(140, 0.16, 0.1), 1), (rubber(118, 0.18, 0.1), 1, 0.11)]), 0.4, 1),
    "page": (lambda: ratchet(9, 0.024, 1500), 0.35, 2),
    "stamp": (lambda: room(mix([(thud(80, 0.3), 1), (wood(210, 0.2, 0.06), 0.6)]), "arena", 0.15), 0.65, 2),
    "coin": (lambda: coins(3), 0.35, 2),
    "tick": (lambda: wood(620, 0.08, 0.025, 0.5, 0.2), 0.25, 3),
    "rally": (lambda: mix([(rubber(200, 0.2, 0.5), 0.9), (bell(988, 0.8, 0.6, 0.4, 0.9), 0.4)]), 0.5, 1),
}

# ================================================================= doppel-agents: paper, felt, vibraphone, brass


def vibes(m, d=2.6, v=0.8):
    import band

    return band.vibes(m, d, v)


def snap():
    c = unit(bp(noise(0.03), 1300, 5200) * ad(0.03, 0.0002, 0.016))
    k = unit(hit("bar", R(1500, 1750), 0.09, 0.025, 0.3, 5, 0.3, 0.4))
    return room(mix([(c, 1), (k, 0.6), (thud(210, 0.05), 0.3)]), "hall", 0.12)


def shutter(big=False):
    a = mix([(click(2600, 0.05, 0.015), 0.8), (thud(190, 0.06), 0.4), (click(1900, 0.06, 0.02), 0.9, 0.055), (ratchet(3, 0.02, 3000), 0.2, 0.09)])
    if not big:
        return a
    return mix([(a, 0.7), (puff(0.3, 1700), 0.8), (unit(bp(noise(0.05), 2000, 12000) * ad(0.05, 0.0003, 0.04)), 0.8), (pipe((5200,), 0.6, 0.02, 0.05, 0.5), 0.03, 0.1)])


def unmask():
    p = [(vibes(m, 4.0), 0.5, i * 0.03, (i - 2) * 0.25) for i, m in enumerate((48, 55, 63, 70, 74))]
    p += [(brass(m, 1.6, 2.2), 0.26, 0.02, R(-0.5, 0.5)) for m in (36, 43, 51, 56)]
    return room(mix(p + [(boom(41, 1.4, 1.4), 0.5)]), "hall", 0.35)


def suspense():
    d = 3.0
    import band

    s = [(band.strings(m, d, swell=True, trem=11), 0.4, 0, p) for m, p in ((60, -0.5), (61, 0.5), (67, 0.2), (48, -0.2))]
    return room(mix(s), "hall", 0.3)


DOPPEL = {
    "heavyHit": (lambda: room(mix([(thud(56, 0.5, 2.2), 1), (wood(120, 0.3, 0.08, 1.6), 0.6), (cloth(0.3, 1, 340, 0.5), 0.5, 0.02), (brass(36, 0.35, 3.0), 0.25)]), "hall", 0.16), 0.8, 2),
    "snap": (snap, 0.5, 3),
    "typed": (lambda: mix([(click(R(1700, 2100), 0.06, 0.016), 0.8), (thud(170, 0.05), 0.6), (unit(hit("plate", 900, 0.06, 0.02, 0.4, 12, 0.3)), 0.4)]), 0.28, 5),
    "tick": (lambda: click(1400, 0.05, 0.014), 0.2, 3),
    "carriage": (lambda: mix([(ratchet(12, 0.021, 2400), 0.7), (bell(2090, 0.9, 0.8, 0.3, 0.8), 0.45), (mix([(thud(140, 0.1), 0.8), (click(800, 0.08, 0.03), 0.6)]), 1, 0.27)]), 0.4, 1),
    "stamp": (lambda: room(mix([(thud(88, 0.28, 1.6), 1), (wood(190, 0.2, 0.05, 2), 0.7), (paper(0.1, 200), 0.2)]), "wood", 0.14), 0.7, 2),
    "paper": (lambda: paper(0.36, 260), 0.35, 4),
    "paperHover": (lambda: paper(0.14, 160, (2500, 6000)), 0.16, 3),
    "paperAway": (lambda: mix([(paper(0.3, 200), 0.7), (whoosh(0.3, (800, 2400, 900), 0.9, 0.2), 0.5)]), 0.32, 3),
    "shutter": (shutter, 0.4, 2),
    "spotlight": (lambda: room(mix([(thud(70, 0.3), 0.8), (unit(hit("plate", 380, 0.6, 0.25, 0.5, 34, 1.2)), 0.7), (click(1700, 0.07, 0.03), 0.6, 0.02), (np.tanh(3 * np.sin(2 * np.pi * 100 * T(0.9))) * curve(0.9, [(0, 0), (0.08, 1), (0.9, 0)]), 0.05, 0.05)]), "hall", 0.35), 0.7, 2),
    "maskOff": (lambda: mix([(paper(0.24, 340, (900, 4200), (0, 1, 1, 0), 0.7), 0.7), (whoosh(0.5, (500, 2200, 600), 1.0, 0.5, 0.35), 0.8, 0.12)]), 0.55, 2),
    "unmaskChord": (unmask, 0.85, 1),
    "tackle": (lambda: mix([(thud(62, 0.45, 1.8), 1), (cloth(0.4, 2, 300, 0.6), 0.6), (wood(130, 0.3), 0.4, 0.09)]), 0.8, 2),
    "suspense": (suspense, 0.6, 1),
    "alarm": (lambda: room(mix([(bell(1250, 0.12, 0.8, 0.2, 0.4), R(0.7, 1), i * 0.052) for i in range(26)]), "hall", 0.2), 0.55, 1),
    "steps": (lambda: room(mix([(step("wood", 0.4), 1, i * 0.27 + R(-0.01, 0.01), 0.1 * (-1) ** i) for i in range(4)]), "hall", 0.2), 0.4, 2),
    "iris": (lambda: mix([(scrape(0.5, (1800, 4200), 200, "plate", 900, (0, 0.6, 1, 0)), 0.35), (ratchet(10, 0.032, 2600), 0.4), (click(1300, 0.1, 0.05), 0.8, 0.42)]), 0.4, 1),
    "intel": (lambda: room(mix([(vibes(m, 2.4), 0.6, i * 0.09, (i - 1) * 0.4) for i, m in enumerate((67, 70, 74, 79))]), "hall", 0.25), 0.6, 1),
    "bad": (lambda: room(mix([(vibes(m, 1.8), 0.6, i * 0.11) for i, m in enumerate((54, 53))] + [(brass(41, 0.8, 2.0), 0.3, 0.1)]), "hall", 0.25), 0.55, 1),
    "deny": (lambda: mix([(wood(170, 0.14, 0.04, 2), 1), (wood(150, 0.16, 0.04, 2), 1, 0.1)]), 0.4, 1),
    "ghosted": (lambda: room(mix([(whoosh(1.1, (300, 900, 260), 2.4, 0.5, 0.45), 0.7), (vibes(75, 2.6), 0.4), (vibes(81, 2.6), 0.3, 0.12)]), "hall", 0.5), 0.55, 1),
    "noticed": (lambda: room(mix([(brass(m, 0.5, 5.0), 0.4, 0, R(-0.4, 0.4)) for m in (55, 61, 66)] + [(thud(80, 0.2), 0.6)]), "hall", 0.2), 0.65, 1),
}

GAMES = {
    "anvil-brawl": ANVIL,
    "catalyst-isles": CATALYST,
    "chaos-channel": CHAOS,
    "cloudwright": CLOUD,
    "dodgeblitz-arena": DODGE,
    "doppel-agents": DOPPEL,
}
