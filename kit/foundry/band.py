"""Instruments and a small sequencer. All notes are midi numbers; every voice is modelled, none is sampled."""
import re

from dsp import *  # noqa: F403
from mat import *  # noqa: F403
from mat import _ratios
import dsp


def hz(m):
    return 440.0 * 2 ** ((m - 69) / 12)


# ---------------------------------------------------------------- oscillators


@njit(cache=True)
def _saw(f, ph):
    """Band-limited saw (polyBLEP) with a per-sample pitch."""
    n = len(f)
    y = np.empty(n)
    p = ph
    for i in range(n):
        dt = f[i] / 44100.0
        v = 2 * p - 1
        if p < dt:
            u = p / dt
            v -= u + u - u * u - 1
        elif p > 1 - dt:
            u = (p - 1) / dt
            v -= u * u + u + u + 1
        y[i] = v
        p += dt
        if p >= 1:
            p -= 1
    return y


def saw(f):
    return _saw(np.ascontiguousarray(f), float(R(0, 1)))


def square(f, width=0.5):
    p = float(R(0, 1))
    f = np.ascontiguousarray(f)
    return _saw(f, p) - _saw(f, (p + width) % 1.0)


def env(d, a, dec, sus, rel):
    """Length d + rel; note is held for d."""
    n, m = N(d), N(d + rel)
    t = np.arange(m) / SR
    e = np.where(t < a, np.sin(np.clip(t / a, 0, 1) * np.pi / 2), sus + (1 - sus) * np.exp(-(t - a) / max(dec, 1e-3) * 3))
    at = e[min(n, m - 1)]
    e[n:] = at * np.clip(1 - (t[n:] - d) / rel, 0, 1) ** 2
    return e


def vib(d, rate=5.4, depth=0.004, late=0.18):
    t = T(d)
    r = rate * (1 + 0.08 * (slow(d, 2) - 0.5))
    return 1 + depth * np.sin(2 * np.pi * np.cumsum(r) / SR + R(0, 6)) * np.clip((t - late) / 0.25, 0, 1)


# ---------------------------------------------------------------- plucked strings


@njit(cache=True)
def _string(exc, period, t60, bright, n):
    """Delay line with loss, tone and tuning filters (extended Karplus-Strong)."""
    g = 10 ** (-3.0 * period / 44100.0 / t60)
    s = 0.5 * (1 - bright)  # one-zero low pass
    # delays inside the loop: low pass = s samples, all-pass = the fraction
    total = period - s
    k = int(total - 0.3)
    fr = total - k
    c = (1 - fr) / (1 + fr)
    line = np.zeros(k)
    y = np.empty(n)
    z = 0.0
    ax = ay = 0.0
    j = 0
    m = len(exc)
    for i in range(n):
        o = line[j]
        w = (1 - s) * o + s * z
        z = o
        v = c * w + ax - c * ay
        ax, ay = w, v
        x = v * g + (exc[i] if i < m else 0.0)
        line[j] = x
        j += 1
        if j == k:
            j = 0
        y[i] = x
    return y


BODY = {
    "nylon": ((105, 7, 6), (210, 5, 5), (400, 3, 3), (2600, -5, 0.8)),
    "steel": ((100, 5, 5), (205, 4, 5), (2900, 5, 0.9), (480, -3, 1)),
    "bouzouki": ((230, 5, 4), (470, 4, 3), (2400, 7, 1.0)),
    "bass": ((62, 5, 3), (112, 4, 4), (700, -3, 0.8)),
    "electric": ((2800, 6, 1.0), (300, -2, 1)),
    "fiddle": ((280, 5, 6), (460, 6, 6), (1100, -2, 1.5), (2500, 6, 1.4), (4200, -5, 1)),
}


def body(x, kind):
    for f, g, q in BODY[kind]:
        x = peak(x, f, g, q)
    return x


def pluck(m, d=1.0, v=0.8, t60=2.6, pick=0.17, soft=0.35, bright=0.75, kind="nylon", noise_=0.25, damp=0.09):
    """One string. pick = place along the string, soft = flesh (1) or plectrum (0)."""
    f = hz(m)
    per = SR / f
    k = max(4, int(per))
    e = dsp.rng.uniform(-1, 1, k) * 0.45 + np.linspace(1, -1, k) * 0.7
    cut = (1400 + 9500 * (1 - soft)) * (0.45 + 0.75 * v)
    e = np.concatenate([e - e.mean(), np.zeros(N(0.004))])
    e = lp(e, cut, 2)
    p = max(1, int(per * pick))
    e = np.concatenate([e, np.zeros(p)]) - np.concatenate([np.zeros(p), e]) * 0.9
    n = N(d + 0.35)
    y = _string(e, per, t60 * (110 / f) ** 0.35, bright, n)
    t = np.arange(n) / SR
    y *= np.where(t < d, 1, np.exp(-(t - d) / damp * 3))
    if noise_:
        c = bp(noise(0.02), 1500, 7000) * ad(0.02, 0.0005, 0.012)
        y[: len(c)] += c * noise_ * v * 0.35
    y = body(y, kind)
    return unit(y) * v


def nylon(m, d=1.0, v=0.8):
    return pluck(m, d, v, 2.4, 0.2, 0.55, 0.72, "nylon")


def steel(m, d=1.0, v=0.8):
    return pluck(m, d, v, 3.6, 0.14, 0.12, 0.92, "steel")


def bouzouki(m, d=0.6, v=0.8):
    a = pluck(m, d, v, 2.2, 0.1, 0.02, 0.95, "bouzouki", noise_=0.45)
    b = pluck(m + (12 if m < 60 else 0) + R(0.03, 0.08), d, v * 0.7, 2.0, 0.12, 0.02, 0.95, "bouzouki", noise_=0.2)
    out = np.zeros(max(len(a), len(b)) + 300)
    out[: len(a)] += a
    s = int(R(60, 260))
    out[s : s + len(b)] += b
    return unit(out) * v


def tremolo(m, d, v=0.7, rate=11.5, voice=bouzouki):
    """Fast repeated picking, as mandolin and bouzouki players sustain notes."""
    k = max(1, int(d * rate))
    return mix([(voice(m, 1.1 / rate, v * R(0.7, 1) * (0.7 + 0.3 * np.sin(np.pi * i / k))), 1, i / rate + R(0, 0.006)) for i in range(k)])


def upright(m, d=0.5, v=0.9):
    """Double bass pizzicato: woody start, short bloom."""
    x = pluck(m, d, v, 1.7, 0.3, 0.8, 0.6, "bass", noise_=0.1, damp=0.06)
    k = lp(noise(0.03), 900) * ad(0.03, 0.001, 0.025)
    x[: len(k)] += unit(k) * 0.12 * v
    return unit(sat(x, 1.3)) * v


def slap(m, d=0.25, v=0.9, pop_=False):
    x = pluck(m, d, v, 2.2, 0.08 if pop_ else 0.24, 0.0 if pop_ else 0.12, 0.93, "electric", noise_=0.9, damp=0.03)
    k = bp(noise(0.012), 1800, 7500) * ad(0.012, 0.0003, 0.01)
    x[: len(k)] += unit(k) * (0.5 if pop_ else 0.35) * v
    return unit(sat(shelf(x, 180, 3, False), 1.8)) * v


def ebass(m, d=0.4, v=0.9):
    return unit(sat(lp(pluck(m, d, v, 3.0, 0.2, 0.35, 0.85, "bass", noise_=0.2, damp=0.03), 2600), 1.7)) * v


def pizz(m, d=0.35, v=0.8):
    return mix([(pluck(m + R(-0.06, 0.06), 0.3, v, 0.55, 0.22, 0.6, 0.6, "fiddle", noise_=0.12), 0.5, R(0, 0.014), R(-0.4, 0.4)) for _ in range(3)])


def surf(m, d=0.5, v=0.8, bend=0.0):
    """Clean twangy electric guitar near the bridge; send it to the spring."""
    x = pluck(m, d, v, 3.0, 0.07, 0.03, 0.94, "electric", noise_=0.4, damp=0.05)
    return unit(sat(x, 1.5)) * v


def drive_gtr(ms, d=0.5, v=0.8, mute=False, gain=14.0):
    """Distorted power chord through a speaker cabinet."""
    out = []
    for side in (-0.75, 0.75):
        x = np.zeros(N(d + 0.35))
        for m in ms:
            y = pluck(m + R(-0.04, 0.04), d, 0.9, 0.4 if mute else 5.0, 0.13, 0.06, 0.6 if mute else 0.93, "electric", noise_=0.5, damp=0.03)
            x += pad(y, len(x))
        x = hp(x / len(ms), 95, 1)
        x = np.tanh(peak(x, 780, 5, 0.8) * gain) * 0.6 + np.tanh(x * gain * 3 + 0.3) * 0.4
        x = hp(x, 80, 2)
        x = lp(peak(peak(peak(x, 120, 4, 1.4), 2600, 5, 1.2), 420, -4, 1), 4600, 4)
        k = N(0.02)
        x[-k:] *= np.linspace(1, 0, k)
        t = np.arange(len(x)) / SR
        x *= np.where(t < d, 1, np.exp(-(t - d) / 0.03 * 3))
        out.append((x, v * 0.6, R(0, 0.007), side))
    return mix(out)


def lead_gtr(m, d=0.5, v=0.8, frm=None):
    n = N(d + 0.12)
    f = hz(m) * vib(d + 0.12, 5.6, 0.006, 0.22)
    if frm is not None:
        f = f * 2 ** ((frm - m) / 12 * np.exp(-np.arange(n) / SR / 0.05))
    x = saw(f) * 0.7 + square(f, 0.3) * 0.3
    x = np.tanh(peak(hp(x, 200, 1), 900, 8, 0.8) * 5)
    x = lp(peak(x, 2400, 5, 1.2), 5200, 3)
    return unit(x * env(d, 0.006, 0.8, 0.8, 0.12)) * v


# ---------------------------------------------------------------- bowed strings, voices, winds


def _bow(m, d, v, a=0.09, rel=0.22, bright=0.5, vibd=0.0045, scoop=0.0, trem=0.0, swell=False):
    n = N(d + rel)
    dd = d + rel
    f = hz(m) * vib(dd, R(4.9, 5.9), vibd) * (1 + 0.0016 * (slow(dd, 6) - 0.5))
    if scoop:
        f = f * 2 ** (-scoop / 12 * np.exp(-np.arange(len(f)) / SR / 0.06))
    x = saw(f)
    e = env(d, a, 1.5, 0.85, rel)
    if swell:
        e = e * _arr((0.12, 0.4, 1.0, 1.0), len(e))
    if trem:
        e = e * (0.55 + 0.45 * np.abs(np.sin(np.pi * trem * np.arange(len(e)) / SR + R(0, 3))))
    x = svf(x, (900 + 5200 * bright * (0.35 + 0.65 * e)) * (hz(m) / 440) ** 0.25, 0.75, "low")
    x += bp(noise(dd), 2200, 7500) * 0.018 * (1 + 2 * np.exp(-np.arange(n) / SR / 0.04))
    return x * e * v


def strings(m, d, v=0.8, swell=False, trem=0.0, players=5, bright=0.5):
    """A section: several players, each with own tuning, vibrato and seat."""
    p = [(body(_bow(m + R(-0.09, 0.09), d, 1, R(0.07, 0.16), 0.3, bright, 0.004, 0, trem and trem * R(0.9, 1.1), swell), "fiddle"), 1, R(0, 0.03), (i / max(1, players - 1) - 0.5) * 1.3) for i in range(players)]
    x = mix(p)
    return unit(x) * v


def fiddle(m, d, v=0.8, scoop=0.6):
    """Folk fiddle: digs in, little vibrato, a hint of the open string beside it."""
    x = body(_bow(m, d, 1, 0.035, 0.09, 0.85, 0.0035, scoop), "fiddle")
    return unit(x) * v


def cello(m, d, v=0.8, swell=False):
    x = _bow(m, d, 1, 0.09, 0.3, 0.4, 0.006, 0.2, 0, swell)
    x = peak(peak(peak(x, 180, 4, 4), 420, 4, 4), 1500, 3, 1)
    return unit(x) * v


def voices(m, d, v=0.7, vowel="o", to=None, n=5, size=1.05, breath_=0.12, spread=0.13):
    """Small choir."""
    p = []
    for i in range(n):
        f = hz(m + R(-spread, spread)) * vib(d + 0.5, R(4.8, 5.8), 0.006, 0.3)
        k = np.linspace(0, len(f) - 1, 200).astype(int)
        s = throat(d + 0.5, f[k], vowel, to, size * R(0.94, 1.08), 0.006, 0.03, 0.0, breath_, 0.4, 6.0, (0, 0.75, 1, 1, 0.8, 0))
        p.append((s, 1, R(0, 0.05), (i / max(1, n - 1) - 0.5) * 1.5))
    return unit(mix(p)) * v


def brass(m, d, b=3.0, mute=False, wob=0.0, fall=0.0, v=1.0):
    """Lips brighten with pressure: the filter follows the blow. b = brightness, fall in semitones."""
    dd = d + 0.12
    n = N(dd)
    t = np.arange(n) / SR
    f = hz(m) * (1 - 0.03 * np.exp(-t / 0.025)) * vib(dd, 5.6, 0.004 + wob, 0.25)
    if fall:
        f = f * 2 ** (fall / 12 * np.clip((t - d * 0.45) / (d * 0.55), 0, 1) ** 1.6)
    e = env(d, 0.035, 0.18, 0.75, 0.12)
    out = []
    for c in (-0.055, 0.0, 0.06):
        x = saw(f * 2 ** (c / 12))
        x = svf(x, hz(m) * (0.8 + b * 1.7 * e**1.4) + 200, 0.9, "low")
        out.append((x * e, 1, R(0, 0.012), c * 6))
    x = mix(out)
    if mute:
        x = peak(bp(x, 500, 6500), 1500, 11, 1.6)
        w = 0.6 + 0.4 * np.sin(2 * np.pi * 5.2 * np.arange(len(x)) / SR - 1.2)
        x = x * w[:, None]
    else:
        x = peak(peak(x, 620, 4, 1), 1300, 3, 1)
    return unit(sat(unit(x), 1.2)) * v


def flute(m, d, v=0.7):
    return pipe([hz(m)], d + 0.12, 0.16, 0.05, 0.12, 0.006, 0.16, 0.02) * v


def accordion(m, d, v=0.7, musette=0.11):
    """Two free reeds a little apart, bellows swelling through the note."""
    dd = d + 0.07
    e = env(d, 0.03, 1, 1, 0.07) * _arr((0.8, 1, 0.95, 0.85), N(dd))
    out = []
    for c, p in ((0, -0.35), (musette, 0.35), (-12, 0)):
        f = np.full(N(dd), hz(m + c)) * (1 + 0.0008 * (slow(dd, 5) - 0.5))
        x = square(f, 0.28) * 0.7 + saw(f) * 0.35
        x = peak(peak(lp(x, 4200), 900, 4, 1.2), 2100, 4, 1.5)
        out.append((x * e, 0.35 if c == -12 else 0.7, 0, p))
    return unit(mix(out)) * v


def organ(ms, d, v=0.6, drive=1.6, fast=True, bars=(0.8, 0.9, 0.7, 0.35, 0.2)):
    """Drawbar organ through a turning speaker."""
    ms = ms if isinstance(ms, (list, tuple)) else [ms]
    dd = d + 0.05
    t = T(dd)
    x = np.zeros(len(t))
    for m in ms:
        for k, a in zip((0.5, 1, 1.5, 2, 3), bars):
            f = hz(m) * k
            x += np.sin(2 * np.pi * f * t + R(0, 6)) * a
    x += bp(noise(dd), 1500, 6000) * np.exp(-t / 0.004) * 0.7
    x = sat(x / (len(ms) * 1.6), drive) * env(d, 0.005, 1, 1, 0.05)
    r = 6.6 if fast else 0.9
    ph = R(0, 6)
    a = np.sin(2 * np.pi * r * t + ph)
    y = np.stack([np.interp(t - 0.0005 * (1 + a * s), t, x) * (1 + 0.28 * a * s) for s in (1, -1)], 1)
    return y * v


# ---------------------------------------------------------------- keys and mallets


def _mallet(m, d, parts, v, hard=0.5, noise_=0.0):
    t = T(d)
    x = np.zeros(len(t))
    for r, a, k in parts:
        f = hz(m) * r
        if f < 17000:
            x += np.sin(2 * np.pi * f * t + R(0, 0.4)) * a * np.exp(-6.9 * t / (k * (440 / hz(m)) ** 0.35)) * (hard if r > 3 else 1)
    x *= np.minimum(1, t / 0.0006)
    if noise_:
        x += bp(noise(d), 900, 6000) * np.exp(-t / 0.006) * noise_
    return fade(unit(x) * v, 0, min(0.12, d * 0.3))


def vibes(m, d=1.6, v=0.7):
    x = _mallet(m, d, ((1, 1, 3.2), (3.98, 0.28, 0.9), (10.2, 0.08, 0.25)), v, 0.8, 0.02)
    t = T(d)[: len(x)]
    w = 1 + 0.32 * np.sin(2 * np.pi * 5.1 * t + R(0, 6))
    return np.stack([x * w, x * (2 - w)], 1)


def celesta(m, d=1.4, v=0.7):
    return _mallet(m, d, ((1, 1, 1.9), (2.76, 0.12, 0.5), (4.1, 0.2, 0.7), (8.6, 0.05, 0.2)), v, 0.9, 0.015)


def musicbox(m, d=1.8, v=0.7):
    x = _mallet(m, d, ((1, 1, 1.6), (6.27, 0.24, 0.35), (2.0, 0.08, 1.2), (17.5, 0.05, 0.1)), v, 0.9, 0.03)
    k = click(R(2600, 3400), 0.03, 0.008) * 0.12 * v
    x[: len(k)] += k
    return x


def marimba(m, d=0.6, v=0.8):
    return _mallet(m, d, ((1, 1, 0.55), (3.93, 0.3, 0.16), (9.5, 0.1, 0.07)), v, 0.8, 0.05)


def piano(m, d=1.0, v=0.7, tack=False):
    """Three slightly mistuned stiff strings per note and a hammer."""
    f = hz(m)
    B = 0.00035 * 2 ** ((m - 60) / 14)
    dd = d + 0.25
    t = T(dd)
    x = np.zeros(len(t))
    top = min(28, int(9000 / f))
    k = np.arange(1, top + 1)
    amp = np.abs(np.sin(np.pi * k * 0.125)) / k**0.75 * np.exp(-k * f / (2200 + 4200 * v + (3000 if tack else 0)))
    for s in (-1, 0, 1):
        c = 1 + s * (0.0012 if tack else 0.0003)
        for i, a in zip(k, amp):
            fi = f * c * i * np.sqrt(1 + B * i * i)
            if fi > 15000:
                break
            t1 = 5.5 * (220 / f) ** 0.45 / (1 + 0.16 * i)
            x += np.sin(2 * np.pi * fi * t + R(0, 6)) * a * (0.75 * np.exp(-6.9 * t / (t1 * 0.45)) + 0.25 * np.exp(-6.9 * t / (t1 * 1.6)))
    x *= np.minimum(1, t / 0.0015)
    h = lp(noise(0.05), 2600 if tack else 900) * ad(0.05, 0.001, 0.035)
    x = unit(x)
    x[: len(h)] += unit(h) * (0.18 if tack else 0.09)
    x *= np.where(t < d, 1, np.exp(-(t - d) / 0.07 * 3))
    p = np.clip((m - 60) / 36, -0.5, 0.5)
    return mix([(peak(x, 160, 2, 1), v, 0, p)])


def synth_bass(m, d=0.2, v=0.9, cut=900, q=1.6, sub=0.5):
    dd = d + 0.04
    f = np.full(N(dd), hz(m))
    x = saw(f) * 0.7 + saw(f * 1.006) * 0.5 + square(f * 0.5, 0.5) * sub * 0.5
    e = env(d, 0.003, 0.12, 0.35, 0.04)
    x = svf(x, 90 + cut * e**1.5 * (0.6 + 0.4 * v), q, "low")
    return unit(sat(x * env(d, 0.003, 0.5, 0.8, 0.04), 2.2)) * v


def pad_syn(ms, d, v=0.5, cut=(500, 1800, 700)):
    out = []
    for m in ms:
        for p in (-0.7, 0.1, 0.8):
            dd = d + 0.5
            f = hz(m + R(-0.12, 0.12)) * vib(dd, R(0.3, 0.8), 0.002, 0)
            x = svf(saw(f), _arr(cut, N(dd)), 0.8, "low") * env(d, min(0.4, d * 0.3), 1, 1, 0.5)
            out.append((x, 1, 0, p))
    return unit(mix(out)) * v


# ---------------------------------------------------------------- drums


def kick(v=1.0, f=50, d=0.38, click_=0.35, drop=4.2):
    t = T(d)
    s = np.sin(2 * np.pi * np.cumsum(f * (1 + drop * np.exp(-t / 0.018) + 0.5 * np.exp(-t / 0.07))) / SR) * np.exp(-6.9 * t / d) ** 0.8
    c = bp(noise(0.012), 1200, 6000) * ad(0.012, 0.0003, 0.009)
    s[: len(c)] += unit(c) * click_
    return fade(unit(sat(s, 1.8)), 0, 0.04) * v


def snare(vel=1.0, f=188, d=0.32, wires=1.0, dead=False):
    t = T(d)
    h = sum(np.sin(2 * np.pi * np.cumsum(f * r * (1 + 0.35 * np.exp(-t / 0.012))) / SR) * a * np.exp(-6.9 * t / k) for r, a, k in ((1, 1, 0.16), (1.59, 0.7, 0.1), (2.3, 0.35, 0.07)))
    w = bp(noise(d), 1400, 11500) * np.exp(-6.9 * t / (0.13 if dead else 0.24)) * np.minimum(1, t / 0.0015)
    c = bp(noise(d), 2500, 9000) * np.exp(-t / 0.0035)
    x = h * 0.55 + w * 0.42 * wires + c * 0.5 * vel
    return fade(unit(sat(x, 1.6)), 0, 0.05) * (0.25 + 0.75 * vel) * (vel if vel < 1 else 1)


def rim(v=0.7):
    return unit(hit("tube", 820, 0.12, 0.06, 0.4, 7, 0.25, 0.4) + 0.6 * hit("bar", 1750, 0.12, 0.05, 0.4, 5, 0.2)) * v


def cym(d, t60, lo=3500, size=1.0, wash=0.3):
    """Cymbal: hundreds of plate modes plus wash."""
    x = hit("plate", 210 / size, d, t60 * 3.5, 0.45, 260, 0.12, 0.05, 0.004)
    x = unit(hp(x, lo, 2))
    w = hp(noise(d), lo * 1.4, 2) * np.exp(-6.9 * T(d) / t60)
    x = x * np.exp(-6.9 * T(d) / (t60 * 1.6)) + unit(w) * wash
    return fade(unit(x), 0, min(0.2, d * 0.3))


def hat(v=0.6, open_=False):
    return cym(0.42 if open_ else 0.09, 0.4 if open_ else 0.055, 6500, 0.8, 0.5) * v


def ride(v=0.5, bell_=False):
    a = cym(1.1, 1.3, 3800, 1.1, 0.12)
    s = unit(hit("bar", 3400 if not bell_ else 1150, 0.5, 0.35, 0.3, 5, 0.12))
    a[: len(s)] += s * (0.35 if not bell_ else 0.9)
    return unit(a) * v


def crash(d=1.8, v=0.8):
    a = cym(d, d * 0.9, 1800, 1.3, 0.55)
    b = cym(d, d * 0.8, 2100, 1.2, 0.55)
    return np.stack([a, b], 1) * v


def swell_cym(d=2.0, v=0.6):
    a, b = cym(d, d * 3, 2200, 1.3, 0.8), cym(d, d * 3, 2400, 1.2, 0.8)
    e = np.linspace(0, 1, len(a)) ** 2.6
    return fade(np.stack([a, b], 1) * e[:, None], 0, 0.02) * v


def brush(d=0.22, v=0.5, tap_=False):
    e = _arr((0, 1, 0.55, 0), N(d)) if not tap_ else ad(d, 0.002, d * 0.7)
    return unit(bp(noise(d), 1800, 8500) * e * (0.8 + 0.2 * slow(d, 40))) * v


def taiko(m=36, v=1.0, d=1.6):
    f = hz(m)
    x = drum(f, d, 0.9, 5, 0.16, 0.3, 0.3)
    w = unit(hit("tube", f * 4.2, d, 0.09, 0.4, 8, 2.5, 0.5)) * 0.22
    b = lp(noise(d, -3), 260) * ad(d, 0.003, 0.25) * 0.25
    return unit(sat(x + w + b, 1.6)) * v


def frame(v=0.8, kind="dum", f=78):
    """Hand drum: dum (centre), tek (rim), ka (light rim), slap."""
    if kind == "dum":
        return drum(f, 0.7, 0.42, 5, 0.1, 0.12, 0.15) * v
    if kind == "slap":
        return unit(drum(f * 2.4, 0.25, 0.09, 1.2, 0.7, 0.1, 0.5)) * v
    x = unit(hit("skin", f * 5.1, 0.25, 0.12 if kind == "tek" else 0.07, 0.35, 16, 0.4, 0.25)) + bp(noise(0.25), 2500, 9000) * ad(0.25, 0.0004, 0.03) * 0.25
    return unit(x) * v * (1 if kind == "tek" else 0.6)


def timp(m, v=1.0, d=1.8):
    f = hz(m)
    t = T(d)
    x = sum(np.sin(2 * np.pi * f * r * t + R(0, 0.5)) * a * np.exp(-6.9 * t / k) for r, a, k in ((1, 1, 1.8), (1.504, 0.8, 1.4), (1.98, 0.5, 1.0), (2.44, 0.35, 0.8), (0.85, 0.3, 0.2)))
    n = lp(noise(d), 700) * ad(d, 0.002, 0.05)
    return fade(unit(sat(unit(x * np.minimum(1, t / 0.003)) + unit(n) * 0.35, 1.2)), 0, 0.2) * v


def tambourine(v=0.5, d=0.18):
    return unit(grains(d, 160, lambda: hit("plate", R(4200, 7500), 0.1, 0.07, 0.2, 5, 0.1), d * 0.35, 0.05)) * v


def shaker(v=0.4, d=0.09):
    return unit(bp(noise(d), 4200, 12000) * _arr((0, 0.6, 1, 0.3, 0), N(d))) * v


def snap(v=0.6):
    x = bp(noise(0.09), 1400, 4200) * ad(0.09, 0.0006, 0.035) + unit(hit("tube", 1650, 0.09, 0.035, 0.4, 4, 0.2)) * 0.5
    return unit(x) * v


def clap(v=0.7, people=5):
    return unit(mix([(bp(noise(0.14), R(700, 1000), R(4500, 7500)) * ad(0.14, 0.0008, R(0.05, 0.09)), R(0.6, 1), R(0, 0.022), R(-0.6, 0.6)) for _ in range(people)])) * v


def stomp(v=0.9):
    return unit(mix([(thud(R(62, 80), 0.3, 1.8), 1, R(0, 0.02), R(-0.5, 0.5)) for _ in range(4)] + [(unit(wood(R(150, 210), 0.2)), 0.3)])) * v


def cowbell(v=0.5):
    return unit(hit("plate", 562, 0.35, 0.22, 0.4, 12, 0.3, 0.3) + hit("bar", 845, 0.35, 0.2, 0.4, 5, 0.3) * 0.8) * v


def block(m=76, v=0.6):
    return unit(hit("tube", hz(m), 0.16, 0.07, 0.4, 5, 0.5, 0.6)) * v


def anvil(m=74, v=0.8):
    return clang(hz(m), 0.9, 0.55, 0.3) * v


# ---------------------------------------------------------------- effects


def spring_verb(x, wet=0.35, d=2.2):
    """Spring tank: dispersive echoes that chirp."""
    x = st(x)
    g = np.random.default_rng(7)
    n = N(d)
    ir = np.zeros((n, 2))
    for c in range(2):
        for k, t0 in enumerate(np.array([0.033, 0.041]) * (1 + 0.07 * c)):
            for r in range(1, 26):
                a = 0.8**r * (-1) ** r
                w = N(0.012 + 0.004 * r)
                s = int(t0 * r * SR)
                if s + w >= n:
                    break
                tt = np.linspace(0, 1, w)
                ir[s : s + w, c] += np.sin(2 * np.pi * np.cumsum(180 + 4200 * tt**1.8) / SR) * np.sin(np.pi * tt) ** 0.7 * a
        ir[:, c] += lp(g.standard_normal(n), 3000) * np.exp(-6.9 * np.arange(n) / SR / d) * 0.05
        ir[:, c] /= np.sqrt((ir[:, c] ** 2).sum())
    w = np.stack([sg.fftconvolve(x[:, c], ir[:, c]) for c in range(2)], 1)
    return pad(x, len(w)) + hp(w, 180) * wet


def chorus(x, depth=0.0022, rate=0.7, wet=0.5):
    x = st(x)
    t = np.arange(len(x)) / SR
    y = np.stack([np.interp(t - 0.012 - depth * np.sin(2 * np.pi * rate * t + p), t, x[:, c]) for c, p in ((0, 0), (1, 1.9))], 1)
    return x * (1 - wet * 0.4) + y * wet


# ---------------------------------------------------------------- the sequencer


NOTE = {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}


def midi(s):
    k = NOTE[s[0].upper()]
    i = 1
    while i < len(s) and s[i] in "#b":
        k += 1 if s[i] == "#" else -1
        i += 1
    return 12 * (int(s[i:]) + 1) + k


def notes(text):
    """'D4:1 F4:.5 -:1 [D3 A3]:2 G4!:1' -> [(midi list, start beat, beats, accent)]. A bar line is ignored."""
    out = []
    at = 0.0
    last = 1.0
    for tok in re.findall(r"\[[^\]]+\]!?(?::[\d./]+)?|[^\s|]+", text):
        name, _, ln = tok.partition(":")
        if ln:
            last = float(ln.split("/")[0]) / float(ln.split("/")[1]) if "/" in ln else float(ln)
        acc = name.endswith("!")
        name = name.rstrip("!").strip("[]")
        if name not in ("-", "."):
            out.append(([midi(q) for q in name.split()], at, last, acc))
        at += last
    return out


class Song:
    """Beats in, stereo loop out. Tracks are separate buffers so each gets its own tone and room."""

    def __init__(self, bpm, beats, swing=0.0, tail=6.0):
        self.spb = 60.0 / bpm
        self.beats = beats
        self.swing = swing
        self.len = beats * self.spb
        self.n = N(self.len + tail)
        self.tr = {}
        self.fx = {}
        self.memo = {}

    def track(self, name, gain=1.0, pan=0.0, room_=None, wet=0.0, fx=None, hot=False):
        """hot tracks go in a second layer that the game fades in when things heat up."""
        self.tr[name] = np.zeros((self.n, 2))
        self.fx[name] = (gain, pan, room_, wet, fx, hot)

    def when(self, beat):
        b = int(beat)
        f = beat - b
        if self.swing:  # the off-beat eighth arrives late
            f = f * (1 + self.swing) if f <= 0.5 else 0.5 * (1 + self.swing) + (f - 0.5) * (1 - self.swing)
        return (b + f) * self.spb

    def put(self, tr, beat, x, g=1.0, pan=0.0, loose=0.004):
        t = self.when(beat % self.beats) + float(R(-loose, loose)) + 0.004
        s = max(0, N(t)) if t > 0 else 0
        buf = self.tr[tr]
        m = min(len(x), self.n - s)
        if m <= 0:
            return
        if x.ndim == 1:
            a = (pan + 1) * np.pi / 4
            buf[s : s + m, 0] += x[:m] * np.cos(a) * 1.414 * g
            buf[s : s + m, 1] += x[:m] * np.sin(a) * 1.414 * g
        else:
            buf[s : s + m] += x[:m] * g

    def hit(self, tr, key, make, beat, g=1.0, pan=0.0, takes=3, loose=0.004):
        """Drums: a few takes of each sound, reused so long songs stay cheap."""
        lst = self.memo.setdefault(key, [make() for _ in range(takes)])
        self.put(tr, beat, lst[int(dsp.rng.integers(len(lst)))], g * R(0.9, 1.05), pan, loose)

    def pattern(self, tr, key, make, text, start=0, bars=1, step=0.25, g=1.0, pan=0.0, loose=0.004):
        """'x..o x..o' : x loud, o medium, . rest, - ghost; one character per step."""
        s = text.replace(" ", "").replace("|", "")
        lev = {"x": 1.0, "o": 0.65, "-": 0.3}
        for b in range(bars):
            for i, c in enumerate(s):
                if c in lev:
                    self.hit(tr, key, make, start + (b * len(s) + i) * step, g * lev[c], pan, 3, loose)

    def play(self, tr, text, voice, start=0, up=0, g=1.0, legato=0.95, pan=0.0, strum=0.0, loose=0.006, vel=0.8):
        """voice(m, seconds, velocity) for every note."""
        for ms, at, ln, acc in notes(text):
            a = start + at
            sec = self.when(a + ln) - self.when(a)
            for i, m in enumerate(ms):
                self.put(tr, a, pad0(voice(m + up, sec * legato, min(1.0, (vel + 0.18 * acc) * R(0.88, 1.05))), i * strum), g, pan, loose)

    def render(self, glue=(-16, 2.2), tone=None, lufs=-16):
        """-> (calm layer, hot layer or None), both seamless and the same length; together they are the full mix."""
        lay = [np.zeros((self.n + N(3), 2)) for _ in range(2)]
        for name, buf in self.tr.items():
            gain, pan, rm, wet, fx, hot = self.fx[name]
            if not np.any(buf):
                print("empty track", name)
                continue
            x = fx(buf) if fx else buf
            if rm:
                x = room(x, rm, wet, lowcut=160)
            if pan:
                x = x * np.array([min(1, 1 - pan), min(1, 1 + pan)])
            m = min(len(x), len(lay[0]))
            lay[int(hot)][:m] += x[:m] * gain
        two = []
        for x in lay:
            x = wrap(x, self.len)
            x = hp(np.concatenate([x, x]), 30, 2)  # two passes, so the start hears the end ring over
            two.append(tone(x) if tone else x)
        top = np.abs(two[0] + two[1]).max() + 1e-9
        two = [x / top for x in two]
        full = two[0] + two[1]
        g = level_gain(full, glue[0], glue[1], 0.012, 0.18)
        full = full * g
        g = g * min(10 ** ((lufs - loud(full)) / 20), 2.2 * 0.89 / np.abs(full).max())
        n = self.n_loop = len(full) // 2
        s = n // 2
        res = []
        for x in two:
            x = limit(x * g, 0.89)
            a = x[s : s + n]
            res.append(np.concatenate([a[n - s :], a[: n - s]]))
        return res[0], (res[1] if any(f[5] for f in self.fx.values()) else None)


def level_gain(x, thr, ratio, att, rel):
    m = np.abs(x).max(1)
    return dsp._gain(20 * np.log10(m + 1e-7), thr, ratio, 1 - np.exp(-1 / (att * SR)), 1 - np.exp(-1 / (rel * SR)))[:, None]


def pad0(x, sec):
    k = N(sec) if sec > 0 else 0
    return np.concatenate([np.zeros((k,) + x.shape[1:]), x]) if k else x
