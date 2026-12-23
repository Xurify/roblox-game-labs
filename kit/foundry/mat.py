"""Sound sources modelled on what physically happens: struck bodies, stick-slip, air, throats, grains."""
import numpy as np
import scipy.signal as sg
from numba import njit

import dsp
from dsp import N, R, SR, T, _arr, ad, bp, curve, fade, hp, lp, mix, noise, pad, peak, sat, slow, st, svf, unit

# ---------------------------------------------------------------- struck bodies


@njit(cache=True, fastmath=True)
def _modes(exc, f, a, t60, n):
    out = np.zeros(n)
    m = len(exc)
    for k in range(len(f)):
        r = np.exp(-6.9 / (t60[k] * 44100.0))
        w = 2 * np.pi * f[k] / 44100.0
        c1, c2 = 2 * r * np.cos(w), -r * r
        g = a[k] * np.sin(w)
        y1 = y2 = 0.0
        stop = min(n, int(t60[k] * 1.5 * 44100) + m)
        for i in range(stop):
            y = c1 * y1 + c2 * y2 + (g * exc[i] if i < m else 0.0)
            out[i] += y
            y2 = y1
            y1 = y
    return out


def tap(ms, grit=0.15):
    """The contact itself: a short push. Long = soft mallet, short = steel on steel."""
    n = max(3, int(ms * SR / 1000))
    p = np.sin(np.linspace(0, np.pi, n)) ** 2
    p = p * (1 + grit * dsp.rng.standard_normal(n))
    return p / p.sum()


def _ratios(kind, n):
    g = dsp.rng
    if kind == "bar":
        k = np.arange(1, n + 1)
        r = ((2 * k + 1) / 3.0112) ** 2
    elif kind == "bell":
        base = [0.5, 1, 1.19, 1.5, 2, 2.51, 2.66, 3.01, 4.1, 5.4, 6.8, 8.3, 9.9, 11.7]
        r = np.array(base[:n])
    elif kind == "skin":
        r = np.array([1, 1.594, 2.136, 2.296, 2.653, 2.918, 3.156, 3.501, 3.6, 3.652, 4.06, 4.154, 4.61, 5.13, 5.55][:n])
    elif kind == "glass":
        r = np.array([1, 2.32, 4.25, 6.63, 9.38, 12.2, 15.6][:n])
    elif kind == "tube":
        k = np.arange(1, n + 1)
        r = ((2 * k + 1) / 3.0112) ** 2
        r = r / (1 + 0.012 * k * k)
    else:  # plate
        a = R(1.2, 1.7)
        m = np.array([(i * i) + (j * j) * a * a for i in range(0, 16) for j in range(0, 16) if i + j > 1])
        m = np.sort(m)
        r = m[:n] / m[0]
    return r * (1 + g.normal(0, 0.006, len(r)))


def hit(kind, f0, d, t60=1.0, damp=0.5, n=24, ms=0.8, tilt=0.6, spread=0.0, bright=16000, vel=1.0):
    """Struck body. t60 at f0; higher modes fade faster by (f/f0)^-damp; tilt lowers their level."""
    r = _ratios(kind, n)
    f = f0 * r
    ok = f < bright
    f, r = f[ok], r[ok]
    a = r ** (-tilt) * R(0.45, 1.0, len(f)) * dsp.rng.choice([-1, 1], len(f))
    a[0] = abs(a[0])
    t = t60 * (f / f0) ** (-damp) * R(0.75, 1.2, len(f))
    if spread > 0:  # paired modes beat slowly, as in real castings
        f = np.concatenate([f, f * (1 + R(0.3, 1.0, len(f)) * spread)])
        a = np.concatenate([a, a * R(0.4, 0.9, len(a))])
        t = np.concatenate([t, t * R(0.8, 1.1, len(t))])
    e = tap(ms / (0.6 + 0.4 * vel))
    x = _modes(e, f, a / np.sqrt(len(a)), t, N(d))
    return fade(x, 0, min(0.6, d * 0.25))


def clang(f0, d=1.6, ring=1.2, dirty=0.4, ms=0.35):
    """Heavy steel: bar modes, plate shimmer and a short non-linear splash at contact."""
    body = unit(hit("bar", f0, d, ring, 0.35, 12, ms, 0.35, 0.004))
    sheet = unit(hit("plate", f0 * 0.93, d, ring * 0.55, 0.45, 70, ms * 0.7, 0.35, 0.003))
    chip = bp(noise(0.05), 2200, 14000) * ad(0.05, 0.0003, 0.03)
    x = body * 0.8 + sheet * dirty
    x[: len(chip)] += unit(chip) * 0.55
    return unit(x)


def thud(f0=60, d=0.5, drop=1.6, body=0.5, dirt=0.35):
    """Mass meeting ground: falling low tone, body knock and a dull burst."""
    t = T(d)
    f = f0 * (1 + (drop - 1) * np.exp(-t * 28))
    s = np.sin(2 * np.pi * np.cumsum(f) / SR) * ad(d, 0.003, d * 0.85)
    k = unit(hit("skin", f0 * 2.1, d, 0.16, 0.7, 9, 4, 0.7)) * body
    n = lp(noise(d, -3), 520) * ad(d, 0.002, 0.13) * dirt * 0.5
    return unit(sat(s + k + n, 1.4))


def boom(f0=42, d=2.2, drive=2.2, drop=3.0):
    t = T(d)
    f = f0 * (1 + (drop - 1) * np.exp(-t * 14))
    s = np.sin(2 * np.pi * np.cumsum(f) / SR) * ad(d, 0.004, d * 0.8)
    r = lp(noise(d, -6), 140) * ad(d, 0.01, d * 0.9) * 0.45
    return unit(sat(s + r, drive))


def blast(d=2.4, size=1.0, crack=0.8, dark=1.0):
    """Explosion: shock front, fire noise that closes from bright to dull, sub and turbulence."""
    n = noise(d, -2)
    f = 9000 * np.exp(-T(d) * (9 / size)) + 160 + 900 * np.exp(-T(d) * 1.6)
    body = svf(n, f * dark, 0.75, "low") * ad(d, 0.002, d * 0.75, 0.8)
    turb = 1 + 0.55 * (slow(d, 22) - 0.5) * 2
    front = hp(noise(0.06), 900) * ad(0.06, 0.0002, 0.035)
    x = unit(body * turb) * 0.9 + boom(38 / size**0.3, d, 2.4) * 0.85
    x[: len(front)] += unit(front) * crack
    return unit(sat(x, 1.8))


def grains(d, rate, make, fall=0.5, lo=0.05, spread=0.8, start=0.0):
    """Many small impacts. rate per second at the start, fading over `fall` seconds."""
    parts = []
    t = start
    while t < d:
        k = np.exp(-(t - start) / fall) if fall else 1
        if rate * k < 0.8:
            break
        t += dsp.rng.exponential(1 / (rate * k))
        g = lo + (1 - lo) * dsp.rng.power(0.45) * (0.35 + 0.65 * k)
        parts.append((make(), g, t, R(-spread, spread)))
    if not parts:
        parts = [(np.zeros(8), 0, 0, 0)]
    return mix(parts, d + 0.4)


def bounce(make, t0, n=6, first=0.16, k=0.68, soft=0.6, pan=0.0):
    """One object bouncing to rest."""
    out, t, g, gap = [], t0, 1.0, first * R(0.8, 1.2)
    for _ in range(n):
        out.append((make(), g, t, pan))
        t += gap
        gap *= k * R(0.9, 1.1)
        g *= soft * R(0.8, 1.15)
    return out


def scrapbit(lo=700, hi=4200):
    return lambda: unit(hit(dsp.rng.choice(["plate", "bar"]), R(lo, hi), 0.35, R(0.08, 0.3), 0.4, 14, 0.25, 0.4))


def stonebit(lo=300, hi=2400):
    return lambda: unit(hit("plate", R(lo, hi), 0.09, R(0.012, 0.05), 0.5, 12, 0.5, 0.4) + 0)


def woodbit(lo=260, hi=1500):
    return lambda: unit(hit("bar", R(lo, hi), 0.14, R(0.03, 0.09), 0.5, 8, 0.6, 0.5))


def glassbit(lo=2200, hi=7000):
    return lambda: unit(hit("glass", R(lo, hi), 0.4, R(0.08, 0.35), 0.4, 6, 0.12, 0.3))


def coin(f=None, d=0.7):
    f = f or R(3300, 4300)
    return unit(hit("plate", f, d, R(0.3, 0.55), 0.35, 16, 0.12, 0.25, 0.004, 17000))


def wood(f0=220, d=0.4, t60=0.12, ms=1.2, hollow=0.5):
    x = unit(hit("bar", f0, d, t60, 0.45, 9, ms, 0.5))
    if hollow:
        x = x + unit(hit("tube", f0 * 0.62, d, t60 * 1.6, 0.6, 4, ms * 2, 0.9)) * hollow
    c = bp(noise(0.02), 900, 6000) * ad(0.02, 0.0003, 0.012)
    x[: len(c)] += unit(c) * 0.25
    return unit(x)


def bell(f0=220, d=5.0, t60=5.0, ms=1.0, bright=0.45, damp=0.6):
    x = hit("bell", f0, d, t60, damp, 14, ms, bright, 0.0035)
    c = unit(hit("plate", f0 * 5.3, d, 0.25, 0.4, 30, 0.3, 0.3)) * 0.25
    return unit(unit(x) + c * ad(d, 0.0005, 0.3))


def drum(f0=90, d=1.2, t60=0.6, ms=3.0, slap=0.3, bend=0.25, shell=0.25):
    """Skin over a shell; the pitch sags as the skin relaxes."""
    t = T(d)
    r = _ratios("skin", 13)
    x = np.zeros(len(t))
    for k, q in enumerate(r):
        f = f0 * q * (1 + bend * np.exp(-t * 24) * (0.5 if k else 1))
        x += np.sin(2 * np.pi * np.cumsum(f) / SR + R(0, 0.6)) * np.exp(-6.9 * t / (t60 * q**-0.9)) * R(0.5, 1) * q**-0.85
    e = np.minimum(1, t / (ms / 1000 * 0.5)) ** 0.8
    x = unit(x * e)
    s = bp(noise(d), 700, 5200) * ad(d, 0.0008, 0.05)
    b = unit(hit("tube", f0 * 3.1, d, 0.1, 0.5, 6, ms, 0.6))
    return unit(sat(x + unit(s) * slap + b * shell, 1.25))


# ---------------------------------------------------------------- stick-slip: creaks, ropes, squeaks, scrapes


def creak(d, rate=(14, 38, 20), body=(210, 340, 560, 910, 1500), q=14, rough=0.35, amp=None):
    """Something gives way again and again; each slip rings the body."""
    n = N(d)
    r = _arr(rate, n) * (1 + rough * (slow(d, 9) - 0.5) * 2)
    ph = np.cumsum(r) / SR
    idx = np.flatnonzero(np.diff(np.floor(ph)) > 0)
    e = np.zeros(n)
    for i in idx:
        i = min(n - 1, max(0, i + int(dsp.rng.normal(0, rough * 60))))
        e[i] += R(0.4, 1)
    e = lp(e, 5200, 1) + 0
    out = np.zeros(n)
    for f in body:
        ff = f * (1 + 0.05 * (slow(d, 5) - 0.5))
        out += svf(e, ff, q) * (body[0] / f) ** 0.35
    out += bp(e, 1200, 6000) * 0.4
    a = _arr(amp or (0, 1, 0.8, 0), n)
    return unit(out) * a


def squeal(d, f=(1100, 1400), q=9, rough=0.05, breath=0.12, amp=(0, 1, 0.7, 0)):
    """Rubber or steel sliding: a harsh, wavering harmonic tone."""
    n = N(d)
    ff = _arr(f, n) * (1 + rough * (slow(d, 40) - 0.5) * 2) * (1 + rough * 0.4 * (slow(d, 160) - 0.5))
    ph = 2 * np.pi * np.cumsum(ff) / SR
    s = np.zeros(n)
    for k in range(1, 7):
        s += np.sin(k * ph + R(0, 6)) * (0.9 if k % 2 else 0.6) / k**0.85
    s += noise(d) * breath * 4
    s = svf(s, ff * 2.1, 2) + svf(s, ff, q) * 0.8
    return unit(s) * _arr(amp, n)


def scrape(d, f=(900, 2200), grain=140, body="plate", f0=520, amp=(0, 1, 0.9, 0)):
    """Rough edge dragged over a surface that rings."""
    n = N(d)
    e = np.zeros(n)
    k = dsp.rng.poisson(grain * d)
    e[dsp.rng.integers(0, n, k)] = R(-1, 1, k) ** 3
    e = e * 6 + noise(d) * 0.12
    e *= 0.4 + slow(d, 14)
    ring = np.zeros(n)
    r = _ratios(body, 18) * f0
    for f1 in r[r < 9000]:
        ring += svf(e, f1, 30) * R(0.3, 1)
    x = unit(ring) + unit(svf(e, _arr(f, n), 1.6)) * 0.6
    return unit(x) * _arr(amp, n)


# ---------------------------------------------------------------- air


def whoosh(d=0.35, f=(260, 1500, 420), q=1.4, body=0.6, peak_at=0.5, tone=0.0):
    """Something passes the ear. Loudness and colour peak together."""
    n = N(d)
    t = np.linspace(0, 1, n)
    a = np.where(t < peak_at, (t / peak_at) ** 2.2, ((1 - t) / (1 - peak_at)) ** 1.7)
    ff = _arr(f, n)
    x = svf(noise(d), ff, q) + svf(noise(d), ff * 2.3, q) * 0.35 + svf(noise(d, -3), ff * 0.45, 0.9, "low") * body
    x *= 1 + 0.35 * (slow(d, 60) - 0.5)
    if tone:
        x = unit(x) + np.sin(2 * np.pi * np.cumsum(ff * 0.5) / SR) * tone
    return unit(x * a)


def wind(d, f=(320, 620), gust=0.35, q=2.2, low=0.5, hiss=0.12):
    a = slow(d, 0.55, f[0], f[1])
    x = svf(noise(d, -2), a, q) + svf(noise(d, -2), a * 1.92 * slow(d, 0.4, 0.92, 1.08), q * 1.6) * 0.42
    x = unit(x) + unit(lp(noise(d, -5), 180)) * low + unit(hp(noise(d), 3000)) * hiss * slow(d, 0.8, 0.3, 1)
    return unit(x * slow(d, 0.7, 1 - gust * 1.6 if gust < 0.6 else 0.05, 1))


def steam(d=0.6, f=3200, a=0.01, dec=0.5, spit=0.25):
    x = bp(noise(d), f * 0.35, 15000) + svf(noise(d), _arr((f * 1.5, f * 0.8), N(d)), 2.5) * 0.6
    x *= 1 + spit * (slow(d, 90) - 0.5) * 2
    return unit(x * ad(d, a, dec, 0.8))


def puff(d=0.25, f=700):
    return unit(svf(noise(d, -2), _arr((f * 2.2, f * 0.7), N(d)), 0.9, "low") * ad(d, 0.006, d * 0.8))


def pipe(freqs, d, breath=0.25, a=0.09, rel=0.25, wob=0.004, odd=0.35, scoop=0.05):
    """Blown pipes: whistle, horn, flute. The breath is noise tuned to the pipe."""
    n = N(d)
    t = T(d)
    env = np.clip(t / a, 0, 1) ** 1.4 * np.clip((d - t) / rel, 0, 1) ** 1.3
    out = np.zeros((n, 2))
    for i, f in enumerate(freqs):
        ff = f * (1 - scoop * np.exp(-t / 0.05) - scoop * 0.7 * np.clip((t - (d - rel)) / rel, 0, 1)) * (
            1 + wob * (slow(d, 7) - 0.5) * 2 + wob * 0.5 * (slow(d, 40) - 0.5)
        )
        ph = 2 * np.pi * np.cumsum(ff) / SR
        s = np.sin(ph) + odd * np.sin(2 * ph + 1) + odd * 0.7 * np.sin(3 * ph) + odd * 0.25 * np.sin(4 * ph + 2)
        s += 0.13 * odd * np.sin(5 * ph)
        b = svf(noise(d), ff, 12) + svf(noise(d), ff * 2, 9) * 0.5 + bp(noise(d), 1500, 9000) * 0.1
        s = s * (1 + 0.2 * (slow(d, 25) - 0.5)) + unit(b) * breath * 2.4
        pan = 0 if len(freqs) == 1 else (i / (len(freqs) - 1) - 0.5) * 0.7
        out += mix([(s, 1 / len(freqs), 0, pan)], d)
    return unit(out * env[:, None])


def reed(freqs, d, a=0.05, rel=0.15, bright=2600, growl=0.0):
    """Horns with a diaphragm or lips: truck, war horn, buzzer."""
    n = N(d)
    t = T(d)
    env = np.clip(t / a, 0, 1) * np.clip((d - t) / rel, 0, 1)
    out = np.zeros((n, 2))
    for i, f in enumerate(freqs):
        ff = f * (1 - 0.05 * np.exp(-t / (a * 0.8))) * (1 + 0.005 * (slow(d, 12) - 0.5))
        ph = np.cumsum(ff) / SR
        s = 2 * (ph % 1) - 1
        s = np.tanh(4 * np.sin(2 * np.pi * ph) + 1.4 * s)
        if growl:
            s *= 1 + growl * np.sin(2 * np.pi * np.cumsum(f * 0.25 * slow(d, 9, 0.9, 1.1)) / SR)
        s = svf(s, 300 + bright * env**1.5, 0.8, "low")
        s = peak(peak(s, 620, 6, 1.5), 1500, 5, 1.5)
        out += mix([(s, 1 / len(freqs), 0, R(-0.3, 0.3))], d)
    return unit(hp(out, 70) * env[:, None])


# ---------------------------------------------------------------- throats


@njit(cache=True)
def _glottis(f, jit, shim, sub, tense, seed_):
    np.random.seed(seed_)
    n = len(f)
    y = np.zeros(n)
    ph = 1.0
    amp = 1.0
    per = 100.0
    flip = 0
    k = 0.0
    for i in range(n):
        if ph >= 1.0:
            ph -= 1.0
            flip = 1 - flip
            per = 44100.0 / max(8.0, f[i]) * (1 + jit[i] * np.random.randn())
            per = max(per, 20.0)
            amp = (1 + shim[i] * np.random.randn()) * (1 - sub[i] * flip)
        o = tense[i]
        if ph < o:
            k = 0.5 * (1 - np.cos(np.pi * ph / o))
        elif ph < o + 0.16:
            k = np.cos(np.pi / 2 * (ph - o) / 0.16)
        else:
            k = 0.0
        y[i] = k * amp
        ph += 1.0 / per
    return y


VOWELS = {
    "a": (730, 1090, 2440, 3400),
    "o": (520, 860, 2400, 3300),
    "u": (320, 800, 2240, 3200),
    "e": (530, 1840, 2480, 3500),
    "i": (290, 2250, 3000, 3700),
    "m": (260, 950, 2100, 3000),
}


def throat(d, f0, vowel="a", to=None, size=1.0, jit=0.012, shim=0.08, sub=0.0, breath=0.08, tense=0.5, q=7.0, amp=(0, 1, 0.8, 0)):
    """Voice: vocal folds feeding a tract. size > 1 makes a larger creature."""
    n = N(d)
    f = _arr(f0, n)
    src = _glottis(f, _arr(jit, n), _arr(shim, n), _arr(sub, n), _arr(tense, n), int(R(0, 1e9)))
    src = np.diff(src, prepend=0) * 30
    a = _arr(amp, n)
    src = src + noise(d) * breath * (0.4 + 0.6 * np.clip(src * 3, 0, 1)) * 0.9
    fa = np.array(VOWELS[vowel]) / size
    fb = np.array(VOWELS[to or vowel]) / size
    out = np.zeros(n)
    k = np.linspace(0, 1, n) ** 0.8
    for i, g in enumerate((1.0, 0.62, 0.34, 0.2)):
        ff = fa[i] * (1 - k) + fb[i] * k
        out += svf(src, ff, q * (1 + 0.25 * i)) * g
    out += lp(src, 300 / size**0.5) * 0.25
    return unit(out * a)


def roar(d=2.2, f0=(70, 118, 96, 52), size=2.4, rough=0.6, wet_growl=0.5, open_=("o", "a")):
    """Large animal: folds driven far past clean pitch, chest below, air tearing on top."""
    n = N(d)
    amp = curve(d, [(0, 0), (0.06, 0.55), (d * 0.22, 1), (d * 0.6, 0.85), (d, 0)], 1.2)
    main = throat(d, f0, open_[0], open_[1], size, 0.09 * rough + 0.02, 0.35 * rough, 0.55 * rough, 0.45, 0.42, 4.0, (1, 1))
    low = throat(d, [f * 0.5 for f in f0], "o", "a", size * 1.35, 0.12 * rough, 0.4 * rough, 0.3, 0.2, 0.5, 5.0, (1, 1))
    high = throat(d, [f * 2.02 for f in f0], "a", "e", size * 0.8, 0.13 * rough, 0.5, 0.5, 0.9, 0.35, 5.0, (0.2, 1, 0.7, 0.1))
    tear = svf(noise(d), _arr((700, 1900, 1500, 600), n) / size**0.25, 1.6)
    flut = 0.5 + 0.5 * np.sin(2 * np.pi * np.cumsum(_arr([26, 34, 28, 17], n) * (0.8 + 0.4 * slow(d, 8))) / SR)
    x = main + low * 0.8 + high * 0.32 + unit(tear) * 0.4 * (1 - wet_growl + wet_growl * flut)
    x = sat(x * (1 - 0.35 * wet_growl * flut), 2.4)
    sub = lp(sat(low, 3), 95, 4)
    return unit(unit(x) + unit(sub) * 0.55) * amp


def breath(d=1.6, f=620, voice=0.0, size=1.6):
    n = N(d)
    a = curve(d, [(0, 0), (d * 0.3, 1), (d * 0.55, 0.7), (d, 0)], 1.4)
    x = svf(noise(d, -1), _arr((f * 0.8, f * 1.25, f * 0.6), n), 2.6) + svf(noise(d), _arr((f * 3, f * 3.6, f * 2.4), n), 3.5) * 0.3
    if voice:
        x = unit(x) + throat(d, (62, 58, 44), "m", "o", size, 0.05, 0.3, 0.3, 0.3) * voice
    return unit(x * a)


def crowd(d, n=60, vowel="a", to=None, f=(150, 330), glide=(1.0, 1.12, 0.9), spread_t=0.35, breath_=0.2, hold=1.0):
    """Many separate people; nobody starts together or agrees on the note."""
    parts = []
    for i in range(n):
        at = abs(dsp.rng.normal(0, spread_t)) if spread_t else 0
        dd = max(0.4, (d - at) * R(0.7, 1.0) * hold)
        f0 = np.exp(R(np.log(f[0]), np.log(f[1])))
        g = [f0 * k * R(0.94, 1.06) for k in glide]
        v = throat(dd, g, vowel, to, R(0.86, 1.14), 0.02, 0.12, 0, breath_, R(0.4, 0.6), 6, (0, 1, 0.8, 0.5, 0))
        far = R(0.25, 1)
        parts.append((lp(v, 1800 + 5200 * far, 1), 0.2 + 0.8 * far, at, R(-1, 1)))
    return mix(parts, d) / np.sqrt(n)


def claps(d, people=40, rate=4.0, fall=None, sync=0.0):
    parts = []
    for _ in range(people):
        f1, f2 = R(700, 1500), R(1700, 3200)
        pan, g, r = R(-1, 1), R(0.25, 1), rate * R(0.82, 1.18)
        t = R(0, 1 / r) * (1 - sync) + abs(dsp.rng.normal(0, 0.012)) * sync
        stop = d * (R(0.45, 1) if fall else 1)
        while t < stop:
            k = 0.05
            c = svf(noise(k), f1, 2.2) + svf(noise(k), f2, 2.6) * 0.8
            c *= ad(k, 0.0004, R(0.018, 0.034))
            parts.append((unit(c), g * R(0.6, 1), t, pan))
            t += (1 / rate if sync > 0.5 else 1 / r) + dsp.rng.normal(0, 0.014)
    return mix(parts, d + 0.06) / np.sqrt(people)


# ---------------------------------------------------------------- textures


def crackle(d, rate=30, lo=900, hi=7000, size=0.5):
    n = N(d)
    k = dsp.rng.poisson(rate * d)
    parts = [(np.zeros(n), 0, 0, 0)]
    for _ in range(k):
        dd = R(0.002, 0.02) * (1 + size)
        f = np.exp(R(np.log(lo), np.log(hi)))
        c = svf(noise(dd + 0.004), f, R(1.2, 5)) * ad(dd + 0.004, 0.0002, dd)
        parts.append((unit(c), dsp.rng.power(0.35), R(0, d), R(-0.7, 0.7)))
    return mix(parts, d)


def fire(d, roar_=0.5, rate=22):
    low = lp(noise(d, -5), 260) * slow(d, 5, 0.5, 1)
    mid = bp(noise(d, -2), 250, 1700) * slow(d, 9, 0.3, 1)
    return mix([(unit(low), roar_ * 0.7), (unit(mid), roar_ * 0.35), (crackle(d, rate), 0.75)], d)


def paper(d=0.35, rate=260, f=(1800, 6500), amp=(0, 1, 0.6, 0.8, 0), body=0.25):
    """Fibres buckling: tiny snaps of very uneven size over a soft rub."""
    n = N(d)
    e = np.zeros(n)
    k = max(6, dsp.rng.poisson(rate * d))
    e[dsp.rng.integers(0, n, k)] = dsp.rng.choice([-1, 1], k) * dsp.rng.power(0.3, k)
    x = svf(e, R(*f), 1.2) + svf(e, R(*f) * 0.5, 2) + bp(noise(d), 1500, 9000) * 0.006 * (1 + 2 * slow(d, 30))
    x = unit(x) + unit(bp(noise(d), 300, 1600)) * body * 0.4 * slow(d, 25)
    return unit(x * _arr(amp, n))


def cloth(d=0.5, snaps=3, f=320, heavy=0.6):
    """Sailcloth or banner: soft air with sharp slaps as folds go tight."""
    parts = [(whoosh(d, (f, f * 2.4, f), 0.9, heavy), 0.6)]
    for i in range(snaps):
        dd = 0.13
        s = svf(noise(dd, -1), _arr((f * 7, f * 2), N(dd)), 1.0, "low") * ad(dd, 0.0008, 0.07)
        parts.append((unit(s), R(0.6, 1) * 0.8**i, d * (0.32 + 0.6 * i / max(1, snaps)) * R(0.85, 1.1), R(-0.3, 0.3)))
        parts.append((thud(f * 0.35, 0.2, 1.4, 0.3, 0.3), heavy * 0.6 * 0.8**i, d * 0.32 + 0.08 * i))
    return unit(mix(parts))


def pour(d=0.6, f=4200, low=0.2, grain=900):
    """Sand or gravel running."""
    n = N(d)
    e = np.zeros(n)
    k = dsp.rng.poisson(grain * d)
    e[dsp.rng.integers(0, n, k)] = R(-1, 1, k)
    x = svf(e, f, 0.8) + bp(noise(d), f * 0.4, 13000) * 0.12
    return unit(unit(x) + unit(bp(noise(d, -2), 150, 700)) * low)


def crunch(d=0.2, rate=220, f=(700, 3600), pack=0.5):
    """Snow or gravel under a boot."""
    n = N(d)
    e = np.zeros(n)
    k = dsp.rng.poisson(rate * d) + 8
    e[(dsp.rng.beta(1.4, 2.6, k) * (n - 1)).astype(int)] = R(-1, 1, k) ** 3
    x = svf(e, R(f[0], f[0] * 1.6), 2) + svf(e, R(f[1] * 0.7, f[1]), 1.4) * 0.8 + unit(noise(d)) * 0.02
    x = unit(x) + unit(lp(noise(d, -3), 330) * ad(d, 0.01, d * 0.7)) * pack
    return unit(x * curve(d, [(0, 0), (d * 0.12, 1), (d * 0.5, 0.6), (d, 0)]))


def water(d=1.0, plunge=1.0):
    """Splash: a slap, then bubbles that ring as they close."""
    parts = [
        (unit(svf(noise(d, -1), _arr((5200, 1600, 700), N(d)), 0.8, "low") * ad(d, 0.004, d * 0.6)), 0.8),
        (thud(74, 0.3, 1.8, 0.2, 0.5), 0.6 * plunge),
    ]
    for _ in range(int(46 * d * plunge)):
        f = np.exp(R(np.log(350), np.log(2600)))
        dd = R(0.02, 0.07)
        t = T(dd)
        b = np.sin(2 * np.pi * np.cumsum(f * (1 + t / dd * R(0.1, 0.7))) / SR) * ad(dd, 0.002, dd)
        parts.append((b, 0.18 * R(0.2, 1), 0.03 + dsp.rng.beta(1.2, 3) * d * 0.9, R(-0.8, 0.8)))
    return unit(mix(parts, d + 0.1))


def arc(d=0.6, hz=100, amp=(1, 0.8, 0.9, 0)):
    """High voltage: irregular tears of the air, buzzing at mains rate."""
    n = N(d)
    ph = np.cumsum(hz * (1 + 0.25 * (slow(d, 30) - 0.5))) / SR
    gate = (ph % 0.5 < R(0.12, 0.2)) * (0.3 + 0.7 * (slow(d, 45) > 0.35))
    x = hp(noise(d), 1200) * gate + np.tanh(6 * np.sin(2 * np.pi * ph)) * 0.18
    pops = crackle(d, 90, 1500, 12000, 0.1).mean(1)
    return unit(sat(unit(x) + unit(pad(pops, n)) * 0.8, 2) * _arr(amp, n))


def motor(d, f=(60, 190), gear=11, whine=0.35, amp=(0, 1, 1, 0)):
    n = N(d)
    ff = _arr(f, n) * (1 + 0.02 * (slow(d, 18) - 0.5))
    ph = 2 * np.pi * np.cumsum(ff) / SR
    x = np.tanh(2.5 * np.sin(ph)) + 0.5 * np.sin(2 * ph + 1) + 0.3 * np.sin(3 * ph)
    x = svf(x + noise(d) * 0.25, ff * 7 + 400, 0.9, "low")
    w = np.sin(gear * ph) * (1 + 0.5 * np.sin(ph)) + 0.4 * np.sin(gear * 2 * ph)
    return unit((unit(x) + w * whine) * _arr(amp, n))


def spring(f0=180, d=0.7, n=9, chirp=0.45, t60=0.4):
    """Coil: high modes travel faster, so the twang bends."""
    t = T(d)
    x = np.zeros(len(t))
    for k in range(1, n + 1):
        f = f0 * k**1.35 * (1 + chirp * np.exp(-t * (9 + 2 * k)) + 0.03 * np.sin(2 * np.pi * 11 * t) * np.exp(-t * 4))
        x += np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-6.9 * t / (t60 * k**-0.35)) / k**0.7
    return unit(x * np.minimum(1, t / 0.001))


def pop(f=520, d=0.09, up=1.9):
    t = T(d)
    s = np.sin(2 * np.pi * np.cumsum(f * (1 + (up - 1) * (t / d) ** 0.7)) / SR) * ad(d, 0.0015, d * 0.75)
    c = bp(noise(d), 1200, 7000) * ad(d, 0.0003, 0.012)
    return unit(s + unit(c) * 0.3)


def ratchet(n=8, gap=0.045, f=1900, slowdown=1.0):
    parts, t = [], 0.0
    for i in range(n):
        c = unit(hit("bar", f * R(0.94, 1.06), 0.07, 0.03, 0.4, 8, 0.2, 0.3)) + 0.5 * pad(unit(wood(f * 0.32, 0.06, 0.03)), N(0.07))
        parts.append((c, R(0.6, 1), t, R(-0.1, 0.1)))
        t += gap * slowdown**i * R(0.92, 1.08)
    return unit(mix(parts))


def click(f=2400, d=0.05, t60=0.02):
    return unit(hit("bar", f, d, t60, 0.3, 7, 0.15, 0.3) + 0)


def chain(d=0.6, rate=26, f=(1500, 4200)):
    return grains(d, rate, scrapbit(*f), None, 0.2, 0.4)


# ---------------------------------------------------------------- composites used by many games


def metal_rain(d=1.4, rate=40, lo=500, hi=4500, fall=0.35, at=0.0):
    return grains(d, rate, scrapbit(lo, hi), fall, 0.04, 0.9, at)


def step(kind, heavy=0.4):
    """Heel, then toe."""
    if kind == "snow":
        return mix([(crunch(0.17), 1), (crunch(0.13), 0.55, 0.1)])
    if kind == "sand":
        a = unit(bp(noise(0.16), 900, 9000) * ad(0.16, 0.012, 0.12)) + unit(lp(noise(0.16, -3), 300) * ad(0.16, 0.01, 0.1)) * 0.9
        return mix([(a, 1), (unit(bp(noise(0.12), 1400, 10000) * ad(0.12, 0.02, 0.09)), 0.35, 0.09)])
    if kind == "wood":
        return mix([(wood(R(105, 130), 0.3, 0.09, 3, 0.8), 1), (wood(R(150, 190), 0.2, 0.05, 2, 0.4), 0.45, R(0.07, 0.09)), (thud(80, 0.2), heavy)])
    return mix([(wood(R(180, 240), 0.12, 0.03, 1.4, 0.2), 0.8), (thud(95, 0.14), heavy), (unit(bp(noise(0.08), 500, 5000) * ad(0.08, 0.002, 0.05)), 0.3, 0.05)])


def soft(x):
    return shelf(x, 3500, -5)


__all__ = [k for k in dir() if not k.startswith("__")]
_ = (sg, fade, hp, st, peak)
