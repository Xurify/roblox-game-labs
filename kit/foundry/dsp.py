"""Signal tools for the sound foundry. Everything is computed; no samples, no services."""
import zlib

import numpy as np
import scipy.fft as sfft
import scipy.signal as sg
from numba import njit
from scipy.ndimage import minimum_filter1d, uniform_filter1d

SR = 44100
rng = np.random.default_rng(1)


def seed(name, take=0):
    global rng
    rng = np.random.default_rng(zlib.crc32(f"{name}/{take}".encode()))


def R(lo, hi, n=None):
    return rng.uniform(lo, hi, n)


def N(d):
    return max(1, int(round(d * SR)))


def T(d):
    return np.arange(N(d)) / SR


def pad(x, n):
    if len(x) >= n:
        return x[:n]
    return np.concatenate([x, np.zeros((n - len(x),) + x.shape[1:])])


def noise(d, tilt=0.0):
    """tilt in dB per octave: 0 white, -3 pink, -6 brown."""
    n = N(d)
    w = rng.standard_normal(n)
    if tilt == 0:
        return w
    m = sfft.next_fast_len(n)
    f = np.fft.rfftfreq(m, 1 / SR)
    f[0] = f[1]
    g = (np.maximum(f, 25) / 1000) ** (tilt / 6.02)
    g[f < 18] *= 0.1
    x = np.fft.irfft(np.fft.rfft(w, m) * g, m)[:n]
    return x / (x.std() + 1e-9)


def lp(x, f, order=2):
    return sg.sosfilt(sg.butter(order, min(f, SR * 0.49), "low", fs=SR, output="sos"), x, axis=0)


def hp(x, f, order=2):
    return sg.sosfilt(sg.butter(order, f, "high", fs=SR, output="sos"), x, axis=0)


def bp(x, lo, hi, order=2):
    return lp(hp(x, lo, order), hi, order)


def peak(x, f, db, q=1.0):
    a = 10 ** (db / 40)
    w = 2 * np.pi * f / SR
    al = np.sin(w) / (2 * q)
    b = np.array([1 + al * a, -2 * np.cos(w), 1 - al * a])
    c = np.array([1 + al / a, -2 * np.cos(w), 1 - al / a])
    return sg.lfilter(b / c[0], c / c[0], x, axis=0)


def shelf(x, f, db, high=True):
    low = lp(x, f, 1)
    k = 10 ** (db / 20)
    return low + (x - low) * k if high else low * k + (x - low)


@njit(cache=True)
def _svf(x, f, q, mode):
    """Zero-delay state variable filter with a per-sample cutoff."""
    n = len(x)
    y = np.empty(n)
    a = b = 0.0
    for i in range(n):
        g = np.tan(np.pi * min(max(f[i], 10.0), 20000.0) / 44100.0)
        k = 1.0 / q[i]
        h = 1.0 / (1.0 + g * (g + k))
        v3 = x[i] - b
        v1 = h * a + g * h * v3
        v2 = b + g * h * a + g * g * h * v3
        a = 2 * v1 - a
        b = 2 * v2 - b
        y[i] = v2 if mode == 0 else (v1 * k if mode == 1 else x[i] - k * v1 - v2)
    return y


def _arr(v, n):
    return np.full(n, float(v)) if np.isscalar(v) else np.interp(np.linspace(0, 1, n), np.linspace(0, 1, len(v)), v)


def svf(x, f, q=1.0, mode="band"):
    n = len(x)
    f = f if (not np.isscalar(f) and len(f) == n) else _arr(f, n)
    return _svf(np.ascontiguousarray(x), np.ascontiguousarray(f), _arr(q, n), {"low": 0, "band": 1, "high": 2}[mode])


def curve(d, pts, power=1.0):
    """Envelope from (time, value) points, linear or bent."""
    t = T(d)
    p = np.array(pts, float)
    y = np.interp(t, p[:, 0], p[:, 1])
    return y**power if power != 1 else y


def ad(d, a=0.002, dec=0.2, shape=1.0):
    """Fast attack, exponential decay (dec = time to fall 60 dB)."""
    t = T(d)
    e = np.exp(-6.9 * (np.maximum(t - a, 0) / dec) ** shape)
    k = N(a)
    e[:k] *= np.sin(np.linspace(0, np.pi / 2, k)) if k > 1 else 1
    return e


def fade(x, i=0.001, o=0.02):
    x = x.copy()
    a, b = min(N(i), len(x)), min(N(o), len(x))
    w = np.linspace(0, 1, a) ** 2
    v = np.cos(np.linspace(0, np.pi / 2, b)) ** 2
    if x.ndim == 2:
        w, v = w[:, None], v[:, None]
    x[:a] *= w
    x[-b:] *= v
    return x


def slow(d, rate, lo=0.0, hi=1.0):
    """Smooth random movement: rate = changes per second."""
    n = N(d)
    k = max(4, int(d * rate) + 4)
    p = rng.uniform(0, 1, k)
    x = np.interp(np.linspace(0, k - 1, max(k * 8, 32)), np.arange(k), p)
    x = np.convolve(np.pad(x, 6, mode="edge"), np.hanning(13) / np.hanning(13).sum(), "valid")
    return lo + (hi - lo) * np.interp(np.linspace(0, 1, n), np.linspace(0, 1, len(x)), x)


def sat(x, drive=1.0):
    return np.tanh(x * drive) / np.tanh(drive) if drive > 0 else x


def unit(x):
    return x / (np.abs(x).max() + 1e-9)


def mix(parts, d=None):
    """parts: (signal, gain, at seconds, pan -1..1). Returns stereo."""
    rows = []
    end = 0
    for p in parts:
        x, g, at, pan = (tuple(p) + (1.0, 0.0, 0.0)[len(p) - 1 :])[:4]
        rows.append((x, g, N(at) if at > 0 else 0, pan))
        end = max(end, rows[-1][2] + len(x))
    n = N(d) if d else end
    out = np.zeros((n, 2))
    for x, g, s, pan in rows:
        if s >= n:
            continue
        x = x[: n - s]
        if x.ndim == 1:
            a = (pan + 1) * np.pi / 4
            x = np.stack([x * np.cos(a) * 1.414, x * np.sin(a) * 1.414], 1)
        out[s : s + len(x)] += x * g
    return out


def st(x):
    return x if x.ndim == 2 else np.stack([x, x], 1)


# rooms: (seconds at low, mid, high; first reflection ms; density of early echoes)
ROOMS = {
    "close": (0.25, 0.2, 0.12, 3, 14),
    "wood": (0.55, 0.45, 0.28, 6, 18),
    "stone": (1.5, 1.3, 0.7, 11, 22),
    "hall": (2.0, 1.8, 0.9, 18, 26),
    "arena": (2.6, 2.0, 0.8, 32, 24),
    "outdoor": (1.6, 0.9, 0.3, 45, 9),
    "canyon": (3.6, 2.6, 0.9, 90, 12),
    "metal": (0.9, 1.1, 0.9, 5, 30),
    "plate": (2.2, 2.4, 1.6, 1, 0),
}
_irs = {}


def room_ir(kind):
    if kind in _irs:
        return _irs[kind]
    g = np.random.default_rng(zlib.crc32(kind.encode()))
    lo, mid, hi, first, count = ROOMS[kind]
    d = max(lo, mid) * 1.05
    n = N(d)
    t = np.arange(n) / SR
    ir = np.zeros((n, 2))
    bands = [(20, 250, lo), (250, 2200, mid), (2200, 9000, hi), (9000, 18000, hi * 0.6)]
    for c in range(2):
        w = g.standard_normal(n)
        for a, b, rt in bands:
            ir[:, c] += bp(w, a, b, 2) * np.exp(-6.9 * t / rt)
    build = np.clip(t / (first / 1000 * 2.5 + 0.004), 0, 1) ** 1.5
    ir *= build[:, None] * 0.25
    for _ in range(count):
        at = first / 1000 * (1 + g.exponential(2.2))
        i = int(at * SR)
        if i + 40 < n:
            amp = g.uniform(0.25, 1) * (first / 1000 / at) ** 0.8
            pan = g.uniform(0.15, 0.85)
            k = np.hanning(g.integers(4, 22))
            k /= k.sum()
            ir[i : i + len(k), 0] += k * amp * (1 - pan) * 3 * g.choice([-1, 1])
            ir[i : i + len(k), 1] += k * amp * pan * 3 * g.choice([-1, 1])
    ir /= np.sqrt((ir**2).sum() / 2)
    _irs[kind] = ir
    return ir


def room(x, kind="close", wet=0.25, tail=True, lowcut=60):
    x = st(x)
    ir = room_ir(kind)
    s = hp(x, lowcut, 1)
    w = np.stack([sg.fftconvolve(s[:, c], ir[:, c]) for c in range(2)], 1)
    out = pad(x, len(w)) + w * wet
    return out if tail else out[: len(x)]


def echo(x, time, fb=0.35, wet=0.3, dark=3000, times=6):
    x = st(x)
    k = N(time)
    out = np.zeros((len(x) + k * times, 2))
    out[: len(x)] += x
    e = x
    for i in range(1, times + 1):
        e = lp(e, dark, 1) * (fb if i > 1 else 1)
        e = e[:, ::-1]
        out[k * i : k * i + len(e)] += e * wet
    return out


@njit(cache=True)
def _gain(level, thr, ratio, att, rel):
    n = len(level)
    g = np.empty(n)
    e = 0.0
    for i in range(n):
        over = level[i] - thr
        want = over * (1 - 1 / ratio) if over > 0 else 0.0
        e += (want - e) * (att if want > e else rel)
        g[i] = 10 ** (-e / 20)
    return g


def comp(x, thr=-18, ratio=3, att=0.005, rel=0.12, up=0.0):
    m = np.abs(x).max(1) if x.ndim == 2 else np.abs(x)
    g = _gain(20 * np.log10(m + 1e-7), thr, ratio, 1 - np.exp(-1 / (att * SR)), 1 - np.exp(-1 / (rel * SR)))
    g = g * 10 ** (up / 20)
    return x * (g[:, None] if x.ndim == 2 else g)


def limit(x, ceil=0.89):
    x = st(x)
    m = np.abs(x).max(1)
    k = N(0.003)
    g = np.minimum(1, ceil / np.maximum(m, 1e-9))
    g = uniform_filter1d(minimum_filter1d(g, 2 * k + 1), k)
    return np.clip(x * g[:, None], -ceil, ceil)


def loud(x):
    """Loudest 400 ms window, K-weighted, in LUFS-like dB."""
    m = st(x)
    y = shelf(hp(m, 60, 2), 1700, 4)
    p = (y**2).sum(1)
    k = min(N(0.4), len(p))
    c = np.cumsum(np.concatenate([[0.0], p]))
    return -0.691 + 10 * np.log10((c[k:] - c[:-k]).max() / N(0.4) + 1e-12)


def finish(x, lufs=-14, ceil=0.89, tail_db=-62):
    """Trim silence, bring to loudness, limit."""
    x = st(x)
    x = hp(x, 28, 2)
    x = x - x.mean(0)
    m = np.abs(x).max(1)
    on = np.flatnonzero(m > m.max() * 0.004)
    x = x[max(0, on[0] - 20) :]
    m = np.abs(x).max(1)
    k = N(0.02)
    e = np.sqrt(np.maximum(uniform_filter1d(m**2, k, mode="constant"), 0))
    keep = np.flatnonzero(e > e.max() * 10 ** (tail_db / 20))
    x = x[: min(len(x), keep[-1] + N(0.03))]
    x = fade(x, 0.0004, min(0.25, len(x) / SR * 0.2))
    # short sounds cannot reach the target without being crushed: at most 4 dB of limiting
    g = min(10 ** ((lufs - loud(x)) / 20), 1.6 * ceil / (np.abs(x).max() + 1e-9))
    return limit(x * g, ceil)


def loop(x, d, over=1.0):
    """Seamless loop: the part after d is cross-faded into the start."""
    x = st(x)
    n, k = N(d), N(over)
    a = x[:n].copy()
    t = np.linspace(0, np.pi / 2, k)[:, None]
    a[:k] = a[:k] * np.sin(t) + x[n : n + k] * np.cos(t)
    return a


def wrap(x, d):
    """Loop where ringing after the end is added to the start (music)."""
    n = N(d)
    x = st(x)
    out = x[:n].copy()
    rest = x[n:]
    while len(rest):
        k = min(n, len(rest))
        out[:k] += rest[:k]
        rest = rest[k:]
    return out
