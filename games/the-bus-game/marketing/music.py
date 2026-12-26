"""The tune, made here with numpy: music box, soft upright bass, a warm pad after the lift."""
import subprocess, sys, json, re, wave
from pathlib import Path
import numpy as np
from scipy.signal import fftconvolve, butter, sosfilt
SR, B = 48000, 0.625
HERE = Path(__file__).resolve().parent
hz = lambda m: 440 * 2 ** ((m - 69) / 12)

def build(seconds=33.75):
    n = int(seconds * SR); L = np.zeros((n + SR * 4, 2)); rng = np.random.default_rng(7)
    def put(sig, beat, gain, pan=0.0):
        i = int(beat * B * SR); a = (pan + 1) * np.pi / 4
        sig = sig[:max(0, len(L) - i)]
        L[i:i + len(sig), 0] += sig * gain * np.cos(a); L[i:i + len(sig), 1] += sig * gain * np.sin(a)
    def box(m, long=1.0):
        t = np.arange(int(2.6 * SR)) / SR; f = hz(m)
        s = np.sin(2*np.pi*f*t)*np.exp(-t*2.3/long) + .22*np.sin(2*np.pi*2*f*t)*np.exp(-t*4.5) + .10*np.sin(2*np.pi*3.01*f*t)*np.exp(-t*9) + .05*np.sin(2*np.pi*5.4*f*t)*np.exp(-t*22)
        return s * np.minimum(1, t / .004) * np.minimum(1, (2.6 - t) / .1)
    def bass(m, d=1.1):
        t = np.arange(int((d + .4) * SR)) / SR; f = hz(m); ph = 2*np.pi*f*(t - .0015*np.exp(-t*30))
        s = np.sin(ph) + .55*np.sin(2*ph)*np.exp(-t*3.5) + .25*np.sin(3*ph)*np.exp(-t*6) + .1*np.sin(4*ph)*np.exp(-t*10)
        return s * np.minimum(1, t / .012) * np.exp(-t * 1.5) * np.clip((d + .4 - t) / .3, 0, 1)
    def pad(ms, beats):
        t = np.arange(int((beats * B + .6) * SR)) / SR; end = t[-1]
        s = sum(np.sin(2*np.pi*hz(m)*1.002*t) + np.sin(2*np.pi*hz(m)*.998*t) + .3*np.sin(4*np.pi*hz(m)*t) for m in ms)
        return s * np.clip(t / .5, 0, 1) * np.clip((end - t) / .6, 0, 1)
    Eb = (39,[63,67,70])
    F, Dm, Bb, C, Gm, D, G, Em, C2 = (41,[65,69,72]),(38,[62,65,69]),(34,[62,65,70]),(36,[64,67,72]),(43,[62,67,70]),(38,[62,66,69]),(43,[62,67,71]),(40,[64,67,71]),(36,[64,67,72])
    chords = [(0,4,F),(4,4,Dm),(8,4,Bb),(12,4,C),(16,4,Dm),(20,4,Gm),(24,2,Eb),(26,2,D),(28,4,G),(32,4,Em),(36,4,C2),(40,6,D),(46,8,G)]
    for at, ln, (r, ch) in chords:
        lift = 28 <= at < 46
        if at == 46:
            put(bass(r, 3), 46, .55); put(pad(ch, 5), 46, .035)
            for k, m in enumerate(ch + [74, 79]): put(box(m, 1.6), 46 + k * .5, .13, -.3 + k * .15)
            continue
        put(pad(ch, ln), at, .042 if lift else .05 if at == 24 else .02)
        for b in range(ln):
            if lift: put(bass([r, r+7, r+12, r+7][b % 4], .6), at + b, .40)
            elif b % 2 == 0: put(bass([r, r+7][b // 2 % 2], 1.2), at + b, .40)
            for h, m in ((0, ch[b % 3]), (.5, ch[(b + 1) % 3])):
                if not (20 <= at < 28 and h): put(box(m), at + b + h, .10 if lift else .08, .35 if h else -.35)
            if lift:                                   # a soft brush, only after the bus sets off again
                t = np.arange(int(.09 * SR)) / SR; z = rng.standard_normal(len(t)) * np.exp(-t * 55) * np.minimum(1, t / .008)
                z = sosfilt(butter(2, [1500, 5000], "band", fs=SR, output="sos"), z); put(z, at + b + .5, .05, .2)
    tune = [(0,72),(1,77),(1.5,79),(2,81),(3,77),(4,81),(5,77),(5.5,76),(6,74),(8,74),(9,77),(9.5,79),(10,82),(11,81),(12,79),(13,76),(13.5,77),(14,79),
            (16,74),(17.5,77),(19,81),(20,82),(21.5,79),(23,74),(24,75),(25,79),(26,78),(27,74),(28,74),(29,79),(29.5,81),(30,83),(31,86),(32,88),(33,86),(33.5,83),(34,79),(35,83),(36,84),(37,88),(37.5,86),(38,84),(39,79),(40,81),(41,78),(41.5,81),(42,86),(43,84),(44,81),(45,78),(46,79),(47,83),(48,86),(49.5,83),(51,79)]
    for b, m in tune: put(box(m, 1.25), b, .34, .08)
    t = np.arange(int(1.5 * SR)) / SR
    ir = rng.standard_normal((len(t), 2)) * np.exp(-t * 4.2)[:, None]
    ir = sosfilt(butter(2, [250, 3800], "band", fs=SR, output="sos"), ir, axis=0); ir /= np.sqrt((ir ** 2).sum(0))
    wet = np.stack([fftconvolve(L[:, c], ir[:, c])[:len(L)] for c in (0, 1)], 1)
    x = (L + .22 * wet)[:n]
    x *= np.clip((n - np.arange(n)) / (1.6 * SR), 0, 1)[:, None] ** 1.3
    return x / abs(x).max() * .5

def save(x, path):
    with wave.open(str(path), "wb") as w:
        w.setnchannels(2); w.setsampwidth(2); w.setframerate(SR); w.writeframes((np.clip(x, -1, 1) * 32767).astype("<i2").tobytes())

def loud(path):
    e = subprocess.run(["ffmpeg", "-hide_banner", "-nostats", "-i", str(path), "-af", "loudnorm=print_format=json", "-f", "null", "-"], capture_output=True, text=True).stderr
    j = json.loads(re.search(r"\{[^{}]*\}\s*$", e[:e.rfind("}") + 1]).group()); return float(j["input_i"]), float(j["input_tp"])

def main(path=HERE / "music.wav"):
    x = build(); save(x, path)
    for _ in range(3):
        i, tp = loud(path); x = x * 10 ** ((-16 - i) / 20)
        k = .72; a = abs(x); x = np.where(a > k * .8, np.sign(x) * (k * .8 + k * .2 * np.tanh((a - k * .8) / (k * .2))), x)   # soft knee, peak under -2.8 dB
        save(x, path)
    print("music LUFS / true peak dB:", loud(path)); return path
if __name__ == "__main__": main()
