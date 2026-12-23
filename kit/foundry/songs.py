"""The music. Every piece is written here note by note and played by the instruments in band.py.
Each piece has a calm layer and (mostly) a hot layer that the game fades in. Key and tempo match the
built-in version in the game's own sound file, so stings and chords stay in tune with it."""
import re

from band import *  # noqa: F403
from band import Song, midi, pad0
import dsp

Q = {
    "": (0, 4, 7), "m": (0, 3, 7), "5": (0, 7), "7": (0, 4, 7, 10), "m7": (0, 3, 7, 10), "maj7": (0, 4, 7, 11), "6": (0, 4, 7, 9), "m6": (0, 3, 7, 9),
    "9": (4, 7, 10, 14), "m9": (3, 7, 10, 14), "maj9": (4, 7, 11, 14), "13": (4, 10, 14, 21), "sus": (0, 5, 7), "add9": (0, 4, 7, 14), "madd9": (0, 3, 7, 14),
    "m7b5": (0, 3, 6, 10), "dim": (0, 3, 6, 9), "7b9": (4, 7, 10, 13), "7#9": (4, 10, 15), "aug": (0, 4, 8),
}


def parse(name):
    """'Bb7/F' -> root class, bass class, intervals"""
    a, _, low = name.partition("/")
    m = re.match(r"([A-G][#b]?)(.*)", a)
    root = midi(m[1] + "0") % 12
    return root, (midi(low + "0") % 12 if low else root), Q[m[2]]


def seq(text, bar):
    """'Dm C,Bb F' -> [(name, start, beats)]; a comma splits the bar evenly; 'x4' repeats the last bar"""
    out, at, last = [], 0.0, None
    for tok in text.split():
        if tok == "|":
            continue
        reps = 1
        if re.fullmatch(r"x\d+", tok):
            reps, tok = int(tok[1:]) - 1, last
        for _ in range(reps):
            cs = tok.split(",")
            for c in cs:
                out.append((c, at, bar / len(cs)))
                at += bar / len(cs)
        last = tok
    return out


def near(pcs, center):
    """Close voicing: every note sits in the octave around center."""
    return sorted(center - 6 + (p - (center - 6)) % 12 for p in pcs)


def cached(s, voice, m, sec, v):
    """Repeated chord notes reuse two takes, so long songs stay cheap."""
    key = (getattr(voice, "__name__", str(id(voice))), id(voice), str(m), round(sec, 2), round(v * 6))
    lst = s.memo.setdefault(key, [])
    if len(lst) < 2:
        lst.append(voice(m, sec, v))
        return lst[-1]
    return lst[int(dsp.rng.integers(2))]


def comp_(s, tr, chords, text, voice, center=60, step=0.5, start=0, g=1.0, hold=None, strum=0.0, pan=0.0, whole=False, vel=0.75, loose=0.006):
    """Chords in a rhythm. text covers one or more bars: x loud, o medium, - ghost, . rest. whole: voice takes the full chord."""
    t = text.replace(" ", "").replace("|", "")
    lev = {"x": 1.0, "o": 0.72, "-": 0.4}
    end = chords[-1][1] + chords[-1][2]
    i, at = 0, 0.0
    while at < end - 1e-6:
        c = t[i % len(t)]
        if c in lev:
            name = next(n for n, a, b in reversed(chords) if a <= at + 1e-6)
            if name != "-":
                _, _, iv = parse(name)
                root = parse(name)[0]
                ms = near([(root + k) % 12 for k in iv], center)
                j = 1
                while t[(i + j) % len(t)] == "." and j < 64:
                    j += 1
                cend = next(a + b for n, a, b in reversed(chords) if a <= at + 1e-6)
                beats = min(j * step, max(step, cend - at)) if hold is None else hold
                sec = s.when(start + at + beats) - s.when(start + at)
                if whole:
                    s.put(tr, start + at, cached(s, voice, ms, sec * 0.95, vel * lev[c]), g, pan, loose)
                else:
                    for k, m in enumerate(ms):
                        s.put(tr, start + at, pad0(cached(s, voice, m, sec * 0.95, vel * lev[c]), k * strum), g / len(ms) ** 0.5, pan, loose)
        i += 1
        at += step


def arp(s, tr, chords, text, voice, center=60, step=0.5, start=0, g=1.0, ring=1.0, pan=0.0, vel=0.65):
    """Broken chords. text is chord-note numbers, '.' rests: '0 2 1 2 3 2'. 3 and up go into the next octave."""
    t = text.split()
    end = chords[-1][1] + chords[-1][2]
    i, at = 0, 0.0
    while at < end - 1e-6:
        c = t[i % len(t)]
        if c != ".":
            name = next(n for n, a, b in reversed(chords) if a <= at + 1e-6)
            root, _, iv = parse(name)
            ms = near([(root + k) % 12 for k in iv], center)
            k = int(c)
            m = ms[k % len(ms)] + 12 * (k // len(ms))
            sec = (s.when(start + at + step) - s.when(start + at)) * ring
            s.put(tr, start + at, cached(s, voice, m, sec, vel * (1.0 if i % len(t) == 0 else 0.8)), g, pan)
        i += 1
        at += step


def bass(s, tr, chords, text, voice, low=36, start=0, g=1.0, legato=0.85, vel=0.85):
    """Per chord: 'R:1.5 5:.5 8:1 n:1'. R root, 3 5 7 8 chord steps, n a half step below the next root, - rest. Cut to the chord's length."""
    toks = [(p.partition(":")[0], float(p.partition(":")[2] or 1)) for p in text.split()]
    for j, (name, a, b) in enumerate(chords):
        if name == "-":
            continue
        _, lowpc, iv = parse(name)
        root = low + (lowpc - low) % 12
        nxt = low + (parse(chords[(j + 1) % len(chords)][0])[1] - low) % 12 if chords[(j + 1) % len(chords)][0] != "-" else root
        minor = 3 in iv and 4 not in iv
        deg = {"R": root, "3": root + (3 if minor else 4), "5": root + 7, "7": root + (11 if 11 in iv else 10), "8": root + 12, "6": root + 9, "4": root + 5, "n": nxt - 1 if nxt > low else nxt + 1, "5-": root - 5}
        at = 0.0
        for d, ln in toks:
            if at >= b - 1e-6:
                break
            if d != "-":
                sec = s.when(start + a + at + ln) - s.when(start + a + at)
                m = deg[d]
                s.put(tr, start + a + at, cached(s, voice, m if m >= 26 else m + 12, sec * legato, vel * (1 if at == 0 else 0.88)), g, 0, 0.005)
            at += ln


def warm(db=-2.5, f=7500):
    return lambda x: shelf(x, f, db)


# ---------------------------------------------------------------- anvil-brawl: a blacksmiths' work song, 12/8, D minor


def anvil_main():
    s = Song(224, 12 * 16, tail=5)  # one beat is an eighth note; the hammers fall every three
    s.track("drone", 0.34, 0, "stone", 0.25)
    s.track("stomp", 0.9, 0, "stone", 0.22)
    s.track("iron", 0.26, 0.25, "stone", 0.4)
    s.track("men", 0.95, 0, "stone", 0.3)
    s.track("cello", 0.6, -0.2, "stone", 0.25)
    s.track("pluck", 0.34, 0.35, "stone", 0.2)
    s.track("taiko", 0.95, 0, "hall", 0.25, None, True)
    s.track("frame", 0.5, -0.25, "stone", 0.2, None, True)
    s.track("brass", 0.6, 0.1, "hall", 0.3, None, True)
    s.track("fiddle", 0.42, 0.25, "stone", 0.25, None, True)
    s.track("riff", 0.4, -0.35, "stone", 0.18, None, True)
    s.track("gang", 0.7, 0, "stone", 0.3, None, True)
    A = "D3:3 F3:3 G3:2 A3:4 | C4:3 A3:3 G3:2 F3:1 G3:3 | A3:3 C4:3 D4:3 C4:3 | A3:6 -:6"
    A2 = "D4:3 C4:3 A3:2 G3:4 | F3:3 G3:3 A3:2 G3:1 F3:3 | G3:3 F3:3 D3:3 C3:3 | D3:6 -:6"
    B = "A4:3 A4:1 G4:1 F4:1 G4:3 E4:3 | F4:3 F4:1 E4:1 D4:1 E4:3 C4:3 | D4:2 E4:1 F4:2 G4:1 A4:3 D5:3 | C5:6 A4:6"
    B2 = "D5:3 C5:2 A4:1 C5:3 A4:3 | G4:2 A4:1 G4:2 F4:1 D4:6 | F4:3 G4:3 A4:2 G4:1 E4:3 | D4:9 -:3"
    ch = seq("Dm C Dm,C Dm Bb F Gm,C Dm F,C Dm,Am Bb F Bb,F Gm,Dm F,C Dm", 12)
    man = lambda m, d, v: voices(m, d, v, "o", None, 6, 1.22, 0.1, 0.2)
    s.play("men", A, man, 0, 0, 1.0, 0.98)
    s.play("men", A2, man, 48, 0, 1.0, 0.98)
    s.play("men", B, lambda m, d, v: voices(m, d, v, "a", "o", 6, 1.2, 0.1, 0.2), 96, -12, 0.85, 0.98)
    s.play("men", B2, lambda m, d, v: voices(m, d, v, "a", "o", 6, 1.2, 0.1, 0.2), 144, -12, 0.9, 0.98)
    for b in range(0, 192, 24):
        s.put("drone", b, cello(38, s.when(24) * 1.02, 0.7), 1)
        s.put("drone", b, cello(45, s.when(24) * 1.02, 0.5), 0.7)
    s.pattern("stomp", "st", lambda: stomp(1.0), "x.....x.....", 0, 16, 1)
    s.pattern("iron", "a1", lambda: anvil(74, 0.8), "...x.....x..", 0, 16, 1)
    s.pattern("iron", "a2", lambda: anvil(81, 0.55), "...........o", 0, 16, 1, 0.6)
    arp(s, "pluck", ch, "0 . 1 2 . 1 3 . 2 1 . 2", bouzouki, 57, 1, 0, 1, 1.4)
    s.play("cello", B, cello, 96, -12, 0.8)
    s.play("cello", B2, cello, 144, -12, 0.8)
    s.play("cello", "-:6 G2:2 F2:2 D2:2", cello, 36, 0, 1.0)
    # the fight
    s.pattern("taiko", "t1", lambda: taiko(34, 1.0), "x.....x..o..", 0, 16, 1)
    s.pattern("taiko", "t2", lambda: taiko(43, 0.8, 0.9), "...o.o...o.o", 0, 16, 1, 0.55, 0.25)
    s.pattern("frame", "f1", lambda: frame(0.8, "tek"), "-o--o-x-o-oo", 0, 16, 1, 0.7)
    s.pattern("frame", "f2", lambda: frame(0.9, "dum"), "x..o..x..o..", 0, 16, 1, 0.7)
    comp_(s, "brass", ch, "x.....o..o..", lambda m, d, v: brass(m, min(d, 0.55), 3.4, v=v), 50, 1, 0, 1.0)
    bass(s, "brass", ch, "R:3 R:3 R:3 5:3", lambda m, d, v: brass(m, d * 0.8, 2.6, v=v), 33, 0, 1.0)
    arp(s, "riff", ch, "0 1 2 1 2 3 2 1 2 0 1 2", bouzouki, 62, 1, 0, 1, 1.1, 0, 0.8)
    s.play("fiddle", A, fiddle, 0, 24, 0.55)
    s.play("fiddle", B, fiddle, 96, 12, 0.9)
    s.play("fiddle", B2, fiddle, 144, 12, 0.9)
    s.play("fiddle", "D5:1 C5:1 A4:1 C5:1 A4:1 G4:1 A4:1 G4:1 F4:1 G4:1 E4:1 C4:1 | D4:1 F4:1 A4:1 D5:3 C5:3 A4:3", fiddle, 48, 0, 0.8, 0.8)
    s.play("fiddle", "D5:1 C5:1 A4:1 G4:1 F4:1 G4:1 E4:1 F4:1 G4:1 C4:1 D4:1 E4:1 | D4:3 A4:3 D5:6", fiddle, 72, 0, 0.8, 0.8)
    for b in (42, 90, 138, 186):
        s.play("gang", "[G3 D4]:2 [F3 C4]:2 [D3 A3]:2", lambda m, d, v: voices(m, d, v, "e", "o", 7, 1.15, 0.2, 0.05), b, 0, 1.0, 0.7)
        s.hit("iron", "a3", lambda: anvil(69, 1.0), b, 1.3)
    return s.render((-15, 2.4), warm(-2))


# ---------------------------------------------------------------- catalyst-isles: harbour waltz, G lydian, 126


def catalyst_main():
    s = Song(126, 3 * 40, tail=5)
    s.track("gtr", 0.62, -0.25, "wood", 0.25)
    s.track("bass", 0.75, 0, "wood", 0.12)
    s.track("flute", 0.62, 0.12, "hall", 0.3)
    s.track("cel", 0.3, 0.35, "hall", 0.35)
    s.track("acc", 0.32, -0.3, "wood", 0.25)
    s.track("vio", 0.34, 0.1, "hall", 0.35)
    s.track("tamb", 0.3, 0.3, "wood", 0.2)
    s.track("bouz", 0.42, 0.3, "wood", 0.25, None, True)
    s.track("str", 0.42, -0.1, "hall", 0.35, None, True)
    s.track("drum", 0.75, 0, "wood", 0.22, None, True)
    s.track("clap", 0.5, 0, "wood", 0.3, None, True)
    s.track("low", 0.5, 0, "hall", 0.2, None, True)
    A = "G5:1 B5:.5 D6:.5 B5:1 | A5:1.5 C#6:.5 A5:1 | G5:1 B5:1 E6:1 | D6:1 B5:.5 A5:1.5 | G5:1 B5:.5 D6:.5 B5:1 | A5:1.5 C#6:.5 A5:1 | G5:1 F#5:.5 E5:.5 D5:1 | D5:3"
    A2 = "G5:1 B5:.5 D6:.5 B5:1 | A5:1.5 C#6:.5 A5:1 | G5:1 B5:1 E6:1 | F#6:1 E6:.5 D6:1.5 | E6:1 D6:.5 B5:1.5 | C#6:1 B5:.5 A5:1.5 | G5:1 A5:.5 B5:.5 A5:1 | G5:3"
    B = "B4:2 D5:1 | C#5:2 E5:1 | D5:1 F#5:1 A5:1 | G5:3 | E5:2 G5:1 | F#5:2 A5:1 | B5:1 A5:1 F#5:1 | A5:3"
    cA, cA2, cB = "G A Em D G A Bm D", "G A Em D Em A D G", "G A D G Em D Bm A"
    ch = seq(" ".join([cA, cA2, cB, cB, cA2]), 3)
    s.play("flute", A, flute, 0)
    s.play("flute", A2, flute, 24)
    s.play("vio", B, fiddle, 48, 0, 1.0)
    s.play("acc", B, accordion, 72, 0, 1.1)
    s.play("vio", B, fiddle, 72, 0, 0.8)
    s.play("flute", A2, flute, 96)
    s.play("acc", A2, accordion, 96, -12, 0.8)
    arp(s, "gtr", ch, "0 2 1 3 2 1", nylon, 57, 0.5, 0, 1, 2.2)
    bass(s, "bass", ch, "R:1.5 5:.5 8:1", upright, 33, 0, 1.0, 1.0, 0.7)
    s.play("cel", "D6:3 | E6:3 | -:3 | A5:1 B5:1 D6:1 | D6:3 | E6:3 | -:3 | A5:1 D6:1 F#6:1", celesta, 0, 0, 0.9)
    s.play("cel", "D6:3 | E6:3 | -:3 | A5:1 B5:1 D6:1 | G6:3 | E6:3 | F#6:3 | G6:3", celesta, 96, 0, 0.9)
    s.pattern("tamb", "tb", lambda: tambourine(0.5), "..-.o.", 24, 32, 0.5)
    # hot: the whole harbour joins in
    s.pattern("drum", "d1", lambda: frame(1.0, "dum"), "x..-..", 0, 40, 0.5)
    s.pattern("drum", "d2", lambda: frame(0.8, "tek"), "..o-o-", 0, 40, 0.5, 0.8, 0.2)
    s.pattern("clap", "cl", lambda: clap(0.7, 7), "..o.x.", 0, 40, 0.5, 0.8)
    s.pattern("clap", "tb2", lambda: tambourine(0.6), "o-oo-o", 0, 40, 0.5, 0.7, 0.3)
    bass(s, "low", ch, "R:.75 R:.75 5:.75 R:.75", ebass, 33, 0, 1.0, 0.8)
    trm = lambda m, d, v: tremolo(m, d, v)
    s.play("bouz", A, trm, 0, -12, 0.9)
    s.play("bouz", A2, trm, 24, -12, 0.9)
    s.play("bouz", B, trm, 48, 0, 0.9)
    arp(s, "bouz", seq(cB, 3), "0 1 2 3 4 3 2 3 1 2 0 1", bouzouki, 64, 0.25, 72, 0.7, 1.3)
    s.play("bouz", A2, trm, 96, 0, 0.9)
    L = "D5:3 | E5:3 | G5:3 | F#5:3 | B4:3 | C#5:3 | D5:3 | D5:3"
    L2 = "D5:3 | E5:3 | G5:3 | F#5:3 | G5:3 | E5:3 | F#5:3 | G5:3"
    for at, t in ((0, L), (24, L2), (48, L), (72, L2), (96, L2)):
        s.play("str", t, lambda m, d, v: strings(m, d, v), at, 0, 1.0, 1.02)
        s.play("str", t, lambda m, d, v: strings(m, d, v), at, -12, 0.8, 1.02)
    return s.render((-16, 2.0))


# ---------------------------------------------------------------- chaos-channel: game-show funk, D dorian, 104


def chaos_main():
    s = Song(104, 4 * 24, 0.25, tail=4)
    s.track("bass", 0.95)
    s.track("kit", 0.75, 0, "wood", 0.12)
    s.track("org", 0.3, -0.25, "wood", 0.15)
    s.track("gtr", 0.3, 0.4, "close", 0.2)
    s.track("vib", 0.35, 0.2, "wood", 0.25)
    s.track("big", 0.8, 0, "wood", 0.18, None, True)
    s.track("brs", 0.72, 0, "wood", 0.25, None, True)
    s.track("perc", 0.45, 0.25, "wood", 0.2, None, True)
    s.track("yeah", 0.5, 0, "hall", 0.3, None, True)
    g1 = "D2!:.75 D2:.75 A2:.5 D2:.5 C3:.5 A2:.5 G2:.5"
    g2 = "G2!:.75 G2:.75 D3:.5 G2:.5 F3:.5 D3:.5 C3:.5"
    gb = "Bb1!:.75 Bb2:.75 F2:.5 Bb1:.5 Ab2:.5 F2:.5 Bb2:.5"
    gc = "C2!:.75 C3:.75 G2:.5 C2:.5 Bb2:.5 G2:.5 C3:.5"
    ga = "A1!:.75 A2:.75 E2:.5 A1:.5 G2:.5 E2:.5 C#2:.5"
    line = [g1, g1, g2, g2, g1, g1, gb, ga, g1, g1, g2, g2, g1, g1, gb, ga, gb, gb, gc, gc, g2, g2, ga, ga]
    slp = lambda m, d, v: slap(m, d * 0.8, v, m > 45)
    for i, t in enumerate(line):
        s.play("bass", t, slp, i * 4, 0, 1.0, 0.8)
    ch = seq("Dm9 Dm9 G13 G13 Dm9 Dm9 Bb7 A7#9 Dm9 Dm9 G13 G13 Dm9 Dm9 Bb7 A7#9 Bbmaj7 Bbmaj7 C9 C9 Gm9 Gm9 A7 A7#9", 4)
    comp_(s, "org", ch, "..x...o. ...o..-.", lambda ms, d, v: organ(ms, min(d, 0.35), v), 62, 0.5, 0, 1.0, None, 0, 0, True)
    comp_(s, "gtr", ch, "..o-..x-..o-.-x-", lambda m, d, v: pluck(m, 0.09, v, 0.5, 0.12, 0.2, 0.9, "steel", 0.4, 0.03), 69, 0.25, 0, 1.0, 0.1, 0.006)
    s.pattern("kit", "k", lambda: kick(0.95), "x..-..x...x.....|x..-..x..x......", 0, 12)
    s.pattern("kit", "s", lambda: snare(0.8), "....x..-.-..x..-", 0, 24, 0.25, 0.75)
    s.pattern("kit", "h", lambda: hat(0.5), "o-x-o-x-o-x-o-x-", 0, 24, 0.25, 0.5, 0.2)
    s.play("vib", "-:3.5 A5:.5 | F5:.5 D5:.5 -:3 | -:3 G5:.5 A5:.5 | B5:.5 G5:1 -:2.5 | -:3.5 A5:.5 | C6:.5 A5:.5 -:3 | -:4 | -:4", vibes, 0, 0, 1.0)
    s.play("vib", "[F5 A5]:4 | -:4 | [E5 G5]:4 | -:4 | [D5 F5]:4 | -:4 | [C#5 G5]:4 | -:4", vibes, 64, 0, 0.8)
    tune = "F5!:1 D5:.5 E5:.5 D5:1 A4:1 | -:1 D5:.5 E5:.5 A5!:.5 F5:1.5 | F5!:1 D5:.5 E5:.5 F5:.5 G5:.5 A5:1 | B5!:.5 A5:.5 G5:.5 F5:.5 D5:2"
    tune2 = "F5!:1 D5:.5 E5:.5 D5:1 A4:1 | -:1 D5:.5 E5:.5 A5!:.5 C6:1.5 | Bb5!:.5 -:.5 Ab5:.5 F5:.5 D5:.5 F5:.5 Bb4:1 | A4!:.5 C#5:.5 E5:.5 G5:.5 C6!:2"
    horn = lambda m, d, v: brass(m, d * 0.9, 3.6, v=v)
    for at in (0, 32):
        s.play("brs", tune, horn, at, 0, 0.9)
        s.play("brs", tune, horn, at, -12, 0.7)
        s.play("brs", tune2, horn, at + 16, 0, 0.9)
        s.play("brs", tune2, horn, at + 16, -12, 0.7)
    comp_(s, "brs", seq("Bbmaj7 Bbmaj7 C9 C9 Gm9 Gm9 A7 A7#9", 4), "x.....x. ......xx", lambda m, d, v: brass(m, min(d, 0.3), 4.0, v=v), 64, 0.5, 64, 1.4)
    s.pattern("big", "k2", lambda: kick(1.0, 46, 0.42), "x.....x...x.....", 0, 24, 0.25, 0.7)
    s.pattern("big", "s2", lambda: clap(0.9, 8), "....x.......x...", 0, 24, 0.25, 0.9)
    s.pattern("perc", "cb", lambda: cowbell(0.5), "x...o...x.o.o...", 0, 24, 0.25, 0.55)
    s.pattern("perc", "tb", lambda: tambourine(0.5), "-.o.-.o.-.o.-.oo", 0, 24, 0.25, 0.8, -0.3)
    for b in (0, 32, 64):
        s.put("big", b, crash(1.8, 0.7), 0.6)
    s.put("big", 88, swell_cym(s.when(8), 0.6), 0.6)
    for b in (30, 62, 94):
        s.play("yeah", "[A4 D5]:.5 [A4 E5]:1", lambda m, d, v: voices(m, d, v, "e", "a", 8, 0.95, 0.25, 0.04), b, 0, 1.0)
    return s.render((-14, 2.6))


# ---------------------------------------------------------------- cloudwright: a sea song for the sky, 6/8, G major


def cloud_main():
    s = Song(148, 6 * 24, tail=6)  # beat = eighth
    s.track("harp", 0.5, -0.2, "hall", 0.35)
    s.track("cello", 0.6, 0.12, "hall", 0.35)
    s.track("flute", 0.55, -0.1, "hall", 0.4)
    s.track("pad", 0.42, 0, "hall", 0.4)
    s.track("bass", 0.55, 0, "hall", 0.2)
    s.track("acc", 0.3, 0.3, "wood", 0.25)
    s.track("fid", 0.4, 0.2, "hall", 0.35, None, True)
    s.track("hi", 0.42, -0.15, "hall", 0.35, None, True)
    s.track("brs", 0.55, 0, "hall", 0.35, None, True)
    s.track("drum", 0.9, 0, "hall", 0.25, None, True)
    s.track("cym", 0.4, 0, "hall", 0.2, None, True)
    s.track("crew", 0.5, 0, "hall", 0.35, None, True)
    A = "D4:2 G4:1 B4:2 A4:1 | G4:3 D5:3 | E5:2 D5:1 B4:2 G4:1 | A4:6 | D4:2 G4:1 B4:2 A4:1 | G4:3 D5:3 | E5:2 F#5:1 G5:2 E5:1 | D5:6"
    B = "G5:3 F#5:2 E5:1 | D5:3 B4:3 | C5:2 D5:1 E5:2 C5:1 | D5:6 | G5:3 F#5:2 E5:1 | D5:2 E5:1 D5:2 B4:1 | A4:2 B4:1 C5:2 A4:1 | G4:6"
    A2 = "D4:2 G4:1 B4:2 A4:1 | G4:3 D5:3 | E5:2 D5:1 B4:2 G4:1 | A4:6 | B4:2 C5:1 D5:2 G5:1 | F#5:2 E5:1 D5:2 B4:1 | A4:2 B4:1 C5:2 A4:1 | G4:6"
    cA, cB, cA2 = "G,D Em,G C,G D G,D Em,Bm C D", "Em,Bm C,G C,Am D Em,Bm C,G Am,D G", "G,D Em,Bm C,G D Em,G D,Bm Am,D G"
    ch = seq(" ".join([cA, cB, cA2]), 6)
    arp(s, "harp", ch, "0 1 2 3 2 1", nylon, 59, 1, 0, 1, 2.6)
    s.play("cello", A, cello, 0, -12, 1.0)
    s.play("flute", B, flute, 48)
    s.play("cello", "E3:3 F#3:3 | G3:3 D3:3 | E3:3 C3:3 | D3:6 | E3:3 F#3:3 | G3:3 D3:3 | C3:3 D3:3 | G2:6", cello, 48, 0, 0.8)
    s.play("flute", A2, flute, 96, 12, 0.9)
    s.play("cello", A2, cello, 96, 0, 0.9)
    s.play("acc", B, accordion, 48, -12, 0.8)
    comp_(s, "pad", ch, "x.....", lambda m, d, v: strings(m, d, v, True), 60, 1, 0, 1.0, 6)
    bass(s, "bass", ch, "R:3 5:3", lambda m, d, v: cello(m, d, v), 36, 0, 1.0, 0.98)
    # speed, height, storm
    s.pattern("drum", "t1", lambda: taiko(36, 1.0), "x..o.-x.-o..", 0, 12, 1)
    s.pattern("drum", "t2", lambda: frame(0.8, "tek"), "-o--oo-o-ooo", 0, 12, 1, 0.45, 0.3)
    s.pattern("drum", "sn", lambda: snare(0.6, 200, 0.24, 1.0, True), "..-o.-..-o--", 0, 12, 1, 0.5, -0.2)
    for i, c in enumerate(("G", "D", "E", "D", "G", "E", "C", "D") * 3):
        s.put("drum", i * 6, timp(midi(c + "2"), 0.8), 0.6)
    arp(s, "hi", ch, "0 2 1 2 3 2 4 2 3 2 1 2", lambda m, d, v: strings(m, d, v, False, 0, 3, 0.8), 71, 0.5, 0, 0.9, 1.05)
    s.play("fid", A, fiddle, 0, 12, 0.9)
    s.play("fid", B, fiddle, 48, 0, 1.0)
    s.play("fid", A2, fiddle, 96, 12, 1.0)
    comp_(s, "brs", ch, "x..", lambda m, d, v: brass(m, d * 0.96, 2.8, v=v), 55, 1, 0, 1.0, 3)
    s.play("brs", B, lambda m, d, v: brass(m, d, 3.2, v=v), 48, -12, 1.0)
    s.play("crew", B, lambda m, d, v: voices(m, d, v, "o", "a", 8, 1.05, 0.12, 0.12), 48, -12, 1.0)
    s.play("crew", A2, lambda m, d, v: voices(m, d, v, "o", "a", 8, 1.05, 0.12, 0.12), 96, 0, 0.9)
    for b in (0, 48, 96):
        s.put("cym", b, crash(3.0, 0.8), 0.8)
        s.put("cym", (b + 42) % 144, swell_cym(s.when(6), 0.7), 0.8)
    return s.render((-16, 2.0), warm(-1.5, 9000))


# ---------------------------------------------------------------- dodgeblitz-arena: gym boom-bap, E minor, 92


def dodge_main():
    s = Song(92, 4 * 24, 0.22, tail=4)
    s.track("keys", 0.6, -0.2, "wood", 0.2)
    s.track("riff", 0.5, 0.2, "wood", 0.25)
    s.track("flt", 0.4, 0, "hall", 0.3)
    s.track("tick", 0.4, 0.15, "close", 0.2)
    s.track("sub", 0.55)
    s.track("kit", 1.0, 0, "wood", 0.12, None, True)
    s.track("bass", 0.85, 0, None, 0, None, True)
    s.track("brs", 0.6, 0, "wood", 0.25, None, True)
    s.track("hey", 0.55, 0, "hall", 0.3, None, True)
    s.track("perc", 0.4, -0.3, "wood", 0.2, None, True)
    ch = seq("Em9 x4 Em9 Em9 Cmaj7 Bm7 Em9 Em9 Cmaj7 Bm7 Am9 Bm7 Cmaj7 Cmaj7 Am9 Bm7 Cmaj7 B7#9 Em9 Em9 Cmaj7 B7#9", 4)
    r1 = "E4:.75 A4:.75 B4:1 A4:.5 D5:1 | E4:.75 A4:.75 B4:1 E5:.5 D5:.5 B4:.5"
    r2 = "E4:.75 A4:.75 B4:1 G4:.5 A4:1 | F#4:.75 A4:.75 B4:1 D5:.5 B4:.5 A4:.5"
    for i, r in enumerate((r1, r1, r1, r2, r1, r2)):
        s.play("riff", r, marimba, i * 8, 0, 1.0)
        s.play("riff", r, pizz, i * 8, 12, 0.35)
    s.play("riff", r1, marimba, 80)
    s.play("riff", r2, marimba, 88)
    comp_(s, "keys", ch, "x.....-. ..o.....", lambda m, d, v: vibes(m, d, v), 62, 0.5, 0, 1.0)
    bass(s, "sub", ch, "R:4", lambda m, d, v: upright(m, d, v), 28, 0, 0.9, 1.0, 0.7)
    s.pattern("tick", "h0", lambda: hat(0.4), "o.-.o.-.o.-.o.--", 0, 24, 0.25, 0.7)
    s.pattern("tick", "rm", lambda: rim(0.5), "....x.......x...", 0, 24, 0.25, 0.8)
    s.play("flt", "-:2 B4:.5 D5:.5 E5:1 | G5:1.5 E5:.5 D5:2 | -:1 E5:.5 G5:.5 F#5:1 D5:1 | B4:4 | -:2 A4:.5 C5:.5 E5:1 | D5:1.5 B4:.5 A4:2 | -:1 E5:.5 G5:.5 B5:1 A5:1 | F#5:2 D#5:2", flute, 48, 0, 1.0)
    # hot
    s.pattern("kit", "k", lambda: kick(1.0, 47, 0.46, 0.4), "x......x..x.....|x......x.xx.....", 0, 12)
    s.pattern("kit", "s", lambda: mix([(snare(1.0, 176, 0.36), 1), (clap(0.8, 5), 0.5)]), "....x.......x...|....x.......x..o", 0, 12, 0.25, 0.95)
    s.pattern("kit", "h", lambda: hat(0.6), "x-o-x-o-x-ooo-o-", 0, 24, 0.25, 0.45, 0.2)
    s.pattern("kit", "ho", lambda: hat(0.6, True), "..............x.", 0, 24, 0.25, 0.4, 0.2)
    bass(s, "bass", ch, "R:.75 R:1 5:.5 8:.75 R:.5 n:.5", ebass, 28, 0, 1.0, 0.85)
    comp_(s, "brs", ch, "x..x.... ....o.x.", lambda m, d, v: brass(m, min(d, 0.28), 4.0, v=v), 60, 0.5, 0, 1.2)
    top = "E5!:1.5 G5:.5 A5:.5 B5:1.5 | -:1 D6!:.5 B5:.5 A5:.5 G5:.5 E5:1 | E5!:1.5 G5:.5 A5:.5 B5:1.5 | D6!:.5 E6:1.5 D6:.5 B5:1.5"
    for at in (0, 32, 80):
        s.play("brs", top, lambda m, d, v: brass(m, d * 0.92, 3.4, v=v), at, 0, 0.8)
    s.pattern("perc", "sh", lambda: shaker(0.5), "-o-o-o-o-o-o-o-o", 0, 24, 0.25)
    for b in range(6, 96, 8):
        s.hit("hey", "hey", lambda: mix([(voices(k, 0.28, 1.0, "e", None, 6, 1.0, 0.3, 0.03), 0.6) for k in (52, 59, 64)]), b, 0.8)
        s.hit("hey", "stp", lambda: stomp(1.0), b + 1, 0.7)
    s.put("kit", 0, crash(2.0, 0.8), 0.6)
    s.put("kit", 48, crash(2.0, 0.8), 0.6)
    return s.render((-13, 2.8), warm(-2, 9000))


# ---------------------------------------------------------------- doppel-agents: night office, D dorian swing


def doppel_main():
    s = Song(104, 4 * 24, 0.3, tail=5)
    s.track("bass", 1.1, 0, "wood", 0.12)
    s.track("kick", 0.4, 0, "wood", 0.12)
    s.track("low", 0.4, 0, "hall", 0.3)
    # the band that stops playing when you are watched
    s.track("vib", 0.55, 0.25, "wood", 0.3, None, True)
    s.track("snap", 0.5, -0.15, "wood", 0.35, None, True)
    s.track("brush", 0.5, 0.1, "wood", 0.15, None, True)
    s.track("pno", 0.4, -0.3, "wood", 0.2, None, True)
    s.track("tpt", 0.42, 0.05, "wood", 0.3, None, True)
    walk = """D2 F2 A2 B2 | C3 B2 A2 E2 | D2 F2 A2 B2 | C3 A2 F#2 D2 | G2 Bb2 D3 C3 | Bb2 A2 G2 E2 | D2 F2 A2 B2 | C3 B2 A2 F2 |
      Bb2 F2 D2 F2 | A2 C#3 E3 G2 | D2 F2 A2 F2 | A2 G2 E2 C#2 | D2 E2 F2 A2 | C3 A2 G2 E2 | D2 A2 C3 B2 | A2 C3 F#2 A2 |
      G2 A2 Bb2 D3 | F3 D3 Bb2 G2 | D2 F2 E2 F2 | A2 D3 C3 A2 | Bb2 A2 Ab2 F2 | A2 G2 E2 C#2 | D2 A2 D3 A2 | A2 Bb2 A2 E2"""
    s.play("bass", " ".join(t if t == "|" else t + ":1" for t in walk.split()), upright, 0, 0, 1.0, 1.02, 0, 0, 0.008, 0.85)
    for b in range(3, 96, 8):
        s.play("bass", "A2:.33", upright, b + 0.5, 0, 0.35, 0.6)
    s.pattern("kick", "k", lambda: kick(0.5, 55, 0.25, 0.1), "o---", 0, 24, 1, 0.6)
    ch = seq("Dm9 Dm9 Dm9 D7 Gm9 Gm9 Dm9 Dm9 Bb7 A7b9 Dm9 A7#9 Dm9 Dm9 Dm9 D7 Gm9 Gm9 Dm9 Dm9 Bb7 A7b9 Dm6 A7#9", 4)
    s.play("low", "D3:8 | D3:8 | Bb2:8 | A2:8 | Bb2:4 | A2:4 | D3:4 | C#3:4", lambda m, d, v: brass(m, d, 1.4, True, 0, 0, v * 0.6), 48, 0, 0.8)
    v1 = """-:2 D5:.5 F5:1.5 | A5:1 F5:.5 D5:2.5 | -:2 D5:.5 F5:1.5 | A5:.5 C6:.5 A5:3 | -:1.5 Bb5:.5 A5:.5 G5:1.5 | F5:.5 G5:.5 D5:3 | -:2 D5:.5 F5:1.5 | A5:1 F5:.5 D5:2.5 |
      -:.5 D5:.5 F5:.5 Ab5:1 F5:1.5 | G5:.5 E5:.5 C#5:3 | D5:4 | -:4"""
    s.play("vib", v1, vibes, 0, 0, 1.0, 1.4)
    comp_(s, "vib", ch[12:] and [(n, a - 48, b) for n, a, b in ch[12:]], "...o..x...o.....", vibes, 65, 0.5, 48, 0.8)
    comp_(s, "pno", ch, "...x....-..o..-.", piano, 60, 0.5, 0, 1.0, 0.4, 0.004)
    t1 = """-:4 | -:1 A4:.5 C5:.5 D5:1.5 F5:.5 | E5:.5 D5:.5 C5:.5 A4:2.5 | -:4 | -:.5 G4:.5 Bb4:.5 D5:.5 F5:1.5 D5:.5 | E5:.5 D5:.5 Bb4:.5 G4:2.5 | A4:1.5 F4:.5 D4:2 | -:4 |
      -:.5 D5:.5 F5:.5 Ab5:.5 F5:1 D5:1 | C#5:.5 E5:.5 G5:.5 Bb5:.5 A5:2 | -:2 A4:.5 C5:.5 D5:1 | D5:4"""
    s.play("tpt", t1, lambda m, d, v: brass(m, d * 0.95, 2.6, True, 0.25, 0, v), 48, 0, 1.0)
    s.pattern("snap", "sn", lambda: snap(0.7), ".x.x", 0, 24, 1)
    s.pattern("brush", "b1", lambda: brush(0.34, 0.5), "x.x.x.x.", 0, 24, 0.5, 0.6)
    s.pattern("brush", "b2", lambda: brush(0.12, 0.6, True), "..xo..xo", 0, 24, 0.5, 0.6)
    s.pattern("brush", "rd", lambda: ride(0.35), "x.xox.xo", 48, 12, 0.5, 0.5, 0.25)
    return s.render((-17, 1.9), warm(-3, 7000))


def doppel_alt():
    s = Song(156, 4 * 32, 0.2, tail=4)
    s.track("bass", 1.0, 0, "wood", 0.1)
    s.track("kit", 0.7, 0.05, "wood", 0.18)
    s.track("brs", 0.7, 0, "wood", 0.28)
    s.track("low", 0.6, -0.1, "wood", 0.2)
    s.track("pno", 0.5, -0.3, "wood", 0.18)
    s.track("str", 0.36, 0.2, "hall", 0.3)
    s.track("bng", 0.45, 0.35, "wood", 0.2)
    b1 = "D2 F2 G2 A2 | G2 F2 C3 A2 |"
    b2 = "G2 Bb2 C3 D3 | C3 Bb2 F2 G2 |"
    b3 = "Bb2 D3 F3 D3 | A2 C#3 E3 G3 |"
    walk = b1 * 4 + b2 * 2 + b1 * 2 + b3 * 2 + b1 * 2 + b2 * 1 + b3 * 1 + b1 * 2
    s.play("bass", " ".join(t if t == "|" else t + ":1" for t in walk.split()), upright, 0, 0, 1.0, 0.95, 0, 0, 0.006, 0.95)
    ch = seq("Dm9 Dm9 x7 Gm9 x4 Dm9 x4 Bb7 A7#9 Bb7 A7#9 Dm9 x4 Gm9 Gm9 Bb7 A7#9 Dm9 x4", 4)
    ch = [c for c in ch if c[1] < 128]
    s.pattern("kit", "rd", lambda: ride(0.5), "x.xox.xo", 0, 32, 0.5, 0.6, 0.25)
    s.pattern("kit", "k", lambda: kick(0.8, 52, 0.28), "x..-..x.|x...-.x.", 0, 16, 0.5, 0.8)
    s.pattern("kit", "sn", lambda: snare(0.7, 200, 0.24), "..x-.-x-|..x..-xo", 0, 16, 0.5, 0.6)
    s.pattern("bng", "bo", lambda: frame(0.8, "tek", 210), "x-oxo-xo", 0, 32, 0.5, 0.8)
    s.pattern("bng", "bd", lambda: frame(0.8, "dum", 150), "..x...x-", 0, 32, 0.5, 0.8)
    st_ = lambda m, d, v: brass(m, min(d, 0.22), 4.4, False, 0, 0, v)
    comp_(s, "brs", ch, "x..x.... ....x..x x..x.... ........", st_, 64, 0.5, 0, 1.3)
    s.play("low", "D3!:.5 F3:.5 A3:.5 D4:.5 C4:1 A3:1 | -:4 | D3!:.5 F3:.5 A3:.5 D4:.5 F4:1 E4:1 | -:4 | " * 2, lambda m, d, v: brass(m, d * 0.85, 3.6, False, 0, 0, v), 16, -12, 0.9)
    lead = "D5:3 F5:1 | E5:1.5 C5:.5 A4:2 | D5:3 A5:1 | G5:1.5 F5:.5 D5:2"
    lead2 = "G5:3 Bb5:1 | A5:1.5 F5:.5 D5:2 | G5:1 A5:1 Bb5:1 D6:1 | C6:1.5 Bb5:.5 G5:2"
    tp = lambda m, d, v: brass(m, d * 0.95, 3.4, True, 0.3, 0, v)
    s.play("brs", lead, tp, 0, 0, 0.9)
    s.play("brs", lead2, tp, 32, 0, 0.9)
    s.play("brs", lead, tp, 48, 0, 0.9)
    s.play("brs", "D6!:1 Bb5:1 F5:1 D5:1 | C#6!:1 A5:1 G5:1 E5:1 | D6!:1 F6:1 D6:1 Bb5:1 | A5!:4", horn_fall, 64, 0, 0.9)
    s.play("brs", lead, tp, 80, 0, 0.9)
    s.play("brs", lead, tp, 112, 0, 0.9)
    comp_(s, "pno", ch, "-.x...o. .-..x.-.", lambda m, d, v: piano(m, min(d, 0.4), v), 57, 0.5, 0, 1.0)
    for at, t in ((0, "D5:16"), (16, "D5:8 E5:8"), (32, "D5:16"), (48, "F5:16"), (64, "F5:4 E5:4 F5:4 G5:4"), (80, "A5:16"), (96, "Bb5:8 Ab5:4 G5:4"), (112, "D6:16")):
        s.play("str", t, lambda m, d, v: strings(m, d, v, False, 13, 5, 0.7), at, 0, 1.0, 1.0)
        s.play("str", t, lambda m, d, v: strings(m, d, v, False, 13, 5, 0.6), at, -12, 0.8, 1.0)
    return s.render((-14, 2.4), warm(-2, 8000))


def horn_fall(m, d, v):
    return brass(m, d * 0.9, 4.0, False, 0, 0, v)


# ---------------------------------------------------------------- frostline-express: night-train waltz, D minor, 92


def _train(s, tr, bars, g=1.0):
    """Wheels over rail joints: two pairs per bar, never quite even."""
    joint = lambda: mix([(thud(R(105, 118), 0.12, 1.5), 1), (hit("bar", R(420, 470), 0.12, 0.05, 0.5, 8), 0.2)])
    s.pattern(tr, "joint", joint, "o-....o-....", 0, bars, 0.25, g, 0, 0.012)
    s.pattern(tr, "br", lambda: brush(0.16, 0.4), "o.-.o.-.o.-.", 0, bars, 0.25, g * 0.5)


FA = "A4:2 D5:1 | F5:2 E5:1 | D5:1.5 C5:.5 Bb4:1 | A4:3 | G4:2 Bb4:1 | D5:2 C5:1 | Bb4:1 A4:1 G4:1 | A4:3"
FA2 = "A4:2 D5:1 | F5:2 E5:1 | D5:1 E5:1 F5:1 | G5:3 | F5:1.5 E5:.5 D5:1 | E5:1 D5:1 C#5:1 | D5:3 | D5:2 -:1"
FB = "C4:2 F4:1 | A4:2 G4:1 | F4:1 E4:1 D4:1 | C4:3 | Bb3:2 D4:1 | F4:2 E4:1 | D4:1 C#4:1 E4:1 | A4:3"


def frost_main():
    s = Song(92, 3 * 32, tail=6)
    s.track("pno", 0.55, -0.15, "wood", 0.25)
    s.track("cel", 0.36, 0.3, "hall", 0.4)
    s.track("vio", 0.42, 0.1, "wood", 0.3)
    s.track("cel2", 0.55, -0.1, "wood", 0.3)
    s.track("str", 0.36, 0, "hall", 0.35)
    s.track("bass", 0.7, 0, "wood", 0.15)
    s.track("rail", 0.42, 0, "wood", 0.2)
    s.track("acc", 0.26, 0.3, "wood", 0.25)
    # the dark: what is left when the lamps go out
    s.track("dread", 0.7, 0, "hall", 0.45, None, True)
    s.track("knock", 0.7, 0, "hall", 0.4, None, True)
    s.track("ice", 0.3, 0.2, "hall", 0.5, None, True)
    c1, c2, c3 = "Dm Dm Gm Dm Gm Bb Gm A7", "Dm Dm Bb C Bb A7 Dm Dm", "F F Bb F Gm Bb Gm A7"
    ch = seq(" ".join([c1, c2, c3, c2]), 3)
    comp_(s, "pno", ch, "..o.-.", lambda m, d, v: piano(m, 0.45, v), 60, 0.5, 0, 1.0, 0.6, 0.008)
    bass(s, "bass", ch, "R:3", upright, 33, 0, 0.9, 1.0, 0.7)
    bass(s, "pno", ch, "R:3", lambda m, d, v: piano(m, d, v), 38, 0, 0.8, 1.0, 0.55)
    s.play("cel", FA, celesta, 0, 12, 0.9, 1.3)
    s.play("vio", FA2, fiddle, 24, 0, 1.0)
    s.play("cel2", FB, cello, 48, 0, 1.0)
    s.play("acc", "A4:3 | C5:3 | D5:3 | C5:3 | D5:3 | F5:3 | D5:3 | E5:3", accordion, 48, 0, 0.8)
    s.play("vio", FA2, fiddle, 72, 0, 1.0)
    s.play("cel", FA2, celesta, 72, 12, 0.7, 1.3)
    s.play("cel2", "D3:3 | F3:3 | Bb3:3 | C4:3 | D4:3 | C#4:3 | D4:3 | A3:3", cello, 72, 0, 0.7)
    comp_(s, "str", ch, "x.....", lambda m, d, v: strings(m, d, v, True), 57, 0.5, 0, 0.8, 3)
    _train(s, "rail", 32)
    for b in range(0, 96, 12):
        ln = s.when(12) * 1.05
        s.put("dread", b, cello(26 + 12, ln, 0.6), 0.8)
        s.put("dread", b, mix([(strings(50 + k, ln, 0.5, True, 7, 3, 0.25), 0.35) for k in (0, 1, 6)]), 0.9)
        s.put("knock", b + 4.3, mix([(thud(64, 0.5, 1.5), 1), (thud(60, 0.5, 1.5), 0.8, 0.31)]), 0.8)
        s.put("ice", b + R(5, 9), mix([(bell(R(1500, 2600), 2.0, 2.0, 0.4, 0.5), 0.6), (bell(R(1500, 2600), 2.0, 1.6, 0.4, 0.5), 0.4, 0.4)]), 0.5)
    return s.render((-18, 1.8), warm(-3, 7000))


def frost_alt():
    s = Song(92, 3 * 24, tail=6)
    s.track("acc", 0.4, -0.2, "wood", 0.25)
    s.track("vio", 0.44, 0.15, "hall", 0.3)
    s.track("str", 0.45, 0, "hall", 0.35)
    s.track("pno", 0.5, -0.1, "wood", 0.25)
    s.track("bass", 0.75, 0, "wood", 0.15)
    s.track("brs", 0.36, 0, "hall", 0.35)
    s.track("jing", 0.3, 0.25, "hall", 0.3)
    s.track("cel", 0.36, 0.3, "hall", 0.4)
    s.track("rail", 0.3, 0, "wood", 0.2)
    A = "A4:2 D5:1 | F#5:2 E5:1 | D5:1 E5:1 F#5:1 | G5:3 | F#5:1.5 E5:.5 D5:1 | E5:1 D5:1 C#5:1 | D5:3 | A4:3"
    B = "B5:2 A5:1 | F#5:3 | G5:2 F#5:1 | E5:3 | A5:1.5 G5:.5 F#5:1 | G5:1 F#5:1 E5:1 | F#5:1 E5:1 C#5:1 | E5:3"
    A2 = "A5:2 D6:1 | F#6:2 E6:1 | D6:1 E6:1 F#6:1 | G6:3 | F#6:1.5 E6:.5 D6:1 | E6:1 D6:1 C#6:1 | D6:3 | D6:2 -:1"
    cA, cB = "D D Bm G D A7 D A7", "G D Em A7 D Em A7 A7"
    ch = seq(f"{cA} {cB} D D Bm G D A7 D D", 3)
    s.play("acc", A, accordion, 0, 0, 1.0)
    s.play("vio", B, fiddle, 24, 0, 1.0)
    s.play("cel", B, celesta, 24, 12, 0.6)
    s.play("vio", A2, fiddle, 48, 0, 1.0)
    s.play("acc", A2, accordion, 48, -12, 0.9)
    s.play("brs", A, lambda m, d, v: brass(m, d * 0.96, 2.4, v=v), 48, -12, 1.0)
    comp_(s, "str", ch, "x.....", lambda m, d, v: strings(m, d, v, True), 62, 0.5, 0, 1.0, 3)
    comp_(s, "pno", ch, "..x.o.", lambda m, d, v: piano(m, 0.4, v), 62, 0.5, 0, 1.0, 0.5)
    bass(s, "bass", ch, "R:1 -:1 5:1", upright, 33, 0, 1.0, 1.0)
    s.pattern("jing", "jb", lambda: tambourine(0.5, 0.3), "o.-.-.", 0, 24, 0.5)
    _train(s, "rail", 24)
    s.put("jing", 48, crash(2.4, 0.6), 0.9)
    return s.render((-17, 1.9), warm(-2, 8000))


# ---------------------------------------------------------------- primal-hunt: low drums under a jungle night


def primal_main():
    s = Song(92, 4 * 20, 0.12, tail=6)
    s.track("drone", 0.5, 0, "canyon", 0.3)
    s.track("heart", 0.8, 0, "canyon", 0.2)
    s.track("flute", 0.5, 0.2, "canyon", 0.45)
    s.track("wood", 0.35, -0.3, "outdoor", 0.3)
    s.track("hum", 0.6, 0, "canyon", 0.35)
    s.track("taiko", 1.0, 0, "canyon", 0.25, None, True)
    s.track("hand", 0.6, 0.2, "outdoor", 0.25, None, True)
    s.track("ost", 0.6, -0.15, "hall", 0.25, None, True)
    s.track("chant", 0.9, 0, "canyon", 0.35, None, True)
    s.track("brs", 0.6, 0, "canyon", 0.35, None, True)
    ln = s.when(16) * 1.03
    for i, m in enumerate((33, 33, 36, 31, 33)):
        s.put("drone", i * 16, cello(m, ln, 0.6), 1)
        s.put("drone", i * 16, voices(m + 12, ln, 0.4, "u", None, 6, 1.3, 0.2, 0.3), 0.7)
    s.pattern("heart", "hb", lambda: taiko(31, 0.7), "x..o....x.......", 0, 20, 0.25, 0.8)
    call = "-:1.5 A4:1 F#4:1.5 | -:1 E4:1 C4:2 | -:4 | -:1 E4:.5 G4:.5 A4:2 | -:1.5 C5:1 B4:.5 A4:1 | F#4:1 E4:3 | -:4 | -:4"
    fl = lambda m, d, v: flute(m, d, v)
    s.play("flute", call, fl, 0, 12, 1.0)
    s.play("flute", call, fl, 40, 12, 1.0)
    s.pattern("wood", "wb", lambda: block(int(R(64, 74)), 0.5), "..-.....-..o....|......-...-.....", 0, 10, 0.25, 0.8)
    s.pattern("wood", "sh", lambda: shaker(0.4), "-...-...-...-.--", 0, 20, 0.25, 0.8)
    s.play("hum", "-:8 | A2:3 C3:1 | D3:2 C3:2 | A2:3 G2:1 | A2:4 | -:8 | A2:3 C3:1 | E3:2 D3:2 | C3:3 D3:1 | A2:4", lambda m, d, v: voices(m, d, v, "o", None, 6, 1.3, 0.15, 0.2), 0, 0, 1.0)
    # the fight
    s.pattern("taiko", "t1", lambda: taiko(33, 1.0), "x.....x...x.....|x.....x...x...oo", 0, 10)
    s.pattern("taiko", "t2", lambda: taiko(40, 0.85, 1.0), "...o....o..o..o.|...o..o.o..o.ooo", 0, 10, 0.25, 0.7, 0.3)
    s.pattern("hand", "h1", lambda: frame(0.8, "tek", 120), "-.oo-.o.-.oo-.oo", 0, 20, 0.25, 0.9)
    s.pattern("hand", "h2", lambda: frame(0.9, "dum", 92), "x..-..x..-..x.-.", 0, 20, 0.25, 0.9)
    s.pattern("hand", "cl", lambda: clap(0.7, 9), "....x.......x...", 32, 12, 0.25, 0.6)
    ost = {"Am": "A2!:.5 A2:.25 A2:.25 C3:.5 A2:.5 A2!:.5 G2:.5 A2:.25 A2:.25 E3:.5", "C": "C3!:.5 C3:.25 C3:.25 E3:.5 C3:.5 C3!:.5 B2:.5 C3:.25 C3:.25 G3:.5", "G": "G2!:.5 G2:.25 G2:.25 B2:.5 G2:.5 G2!:.5 F#2:.5 G2:.25 G2:.25 D3:.5"}
    for i in range(20):
        s.play("ost", ost["C" if i in (8, 9) else "G" if i in (10, 11, 14, 15) else "Am"], cello, i * 4, 0, 1.0, 0.75)
    man = lambda m, d, v: voices(m, d, v, "a", "o", 8, 1.25, 0.25, 0.04)
    for b in (0, 16, 48, 64):
        s.play("chant", "[A2 E3]!:.5 -:1 [A2 E3]:.5 [C3 G3]!:1 [A2 E3]:1 | -:4 | [A2 E3]!:.5 -:1 [A2 E3]:.5 [D3 A3]!:1 [C3 G3]:.5 [A2 E3]:.5 | -:4", man, b, 0, 1.0, 0.8)
    s.play("chant", "[C3 G3]:2 [D3 A3]:2 | [E3 B3]:4 | [D3 A3]:2 [C3 G3]:2 | [B2 G3]:4", man, 32, 0, 1.0)
    s.play("brs", "-:4 | A2:3 G2:1 | -:4 | A2:2 C3:1 D3:1", lambda m, d, v: brass(m, d, 3.6, False, 0, 0, v), 0, 0, 1.0)
    s.play("brs", "-:4 | A2:3 G2:1 | -:4 | A2:2 C3:1 D3:1", lambda m, d, v: brass(m, d, 3.6, False, 0, 0, v), 48, 0, 1.0)
    s.play("brs", "C3:4 | E3:4 | D3:4 | G2:4", lambda m, d, v: brass(m, d, 3.0, False, 0, 0, v), 32, 0, 0.9)
    return s.render((-15, 2.3), warm(-3, 7000))


def primal_alt():
    """Blood Moon: F, with the flat second leaning on it."""
    s = Song(46, 4 * 12, tail=7)
    s.track("choir", 0.8, 0, "canyon", 0.5)
    s.track("low", 0.7, 0, "canyon", 0.35)
    s.track("drum", 1.0, 0, "canyon", 0.35)
    s.track("trem", 0.4, 0.15, "hall", 0.4)
    s.track("bell", 0.4, -0.2, "canyon", 0.5)
    s.track("solo", 0.45, 0.1, "canyon", 0.6)
    men = lambda m, d, v: voices(m, d, v, "o", None, 9, 1.28, 0.12, 0.22)
    s.play("choir", "[F2 C3]:4 | [Gb2 Db3]:4 | [F2 C3]:4 | [Eb2 Bb2]:2 [F2 C3]:2 | " * 3, men, 0, 0, 1.0, 1.03)
    s.play("choir", "[F3 Ab3]:4 | [Gb3 Bb3]:4 | [A3 C4]:4 | [Bb3 Db4]:2 [A3 C4]:2 | [C4 F4]:4 | [Bb3 Db4]:4 | [A3 C4]:4 | [Gb3 Bb3]:2 [F3 A3]:2", lambda m, d, v: voices(m, d, v, "a", "o", 7, 0.95, 0.12, 0.25), 16, 0, 0.7, 1.03)
    s.play("low", "F1:4 | Gb1:4 | F1:4 | Eb1:2 F1:2 | " * 3, lambda m, d, v: brass(m + 12, d, 2.2, False, 0, 0, v), 0, 0, 0.9, 1.0)
    s.play("low", "F1:8 | F1:8 | " * 3, lambda m, d, v: cello(m + 12, d, v), 0, 0, 0.8, 1.0)
    s.pattern("drum", "t", lambda: taiko(29, 1.0, 2.4), "x.o.....x.......", 0, 12, 0.25)
    s.pattern("drum", "t2", lambda: taiko(41, 0.7, 1.0), ".............-oo", 0, 12, 0.25, 0.6, 0.3)
    for i in range(6):
        s.put("trem", i * 8, mix([(strings(k, s.when(8), 0.6, True, 9, 4, 0.5), 0.4) for k in (65, 66, 72)]), 1.0)
        s.put("bell", i * 8 + 4, bell(hz(41) * 2, 6.0, 6.0, 1.5, 0.35), 0.7)
    s.play("solo", "-:2 C5:2 | Db5:3 Bb4:1 | A4:4 | -:4", lambda m, d, v: voices(m, d, v, "a", None, 2, 0.9, 0.2, 0.2), 32, 0, 1.0)
    return s.render((-16, 2.2), warm(-4, 6000))


# ---------------------------------------------------------------- prop-panic: the toy shop after closing, G minor


def prop_main():
    s = Song(92, 4 * 24, tail=5)
    s.track("box", 0.62, 0.15, "wood", 0.3)
    s.track("box2", 0.4, -0.25, "hall", 0.4)
    s.track("pizz", 0.42, -0.1, "wood", 0.25)
    s.track("pad", 0.3, 0, "hall", 0.4)
    s.track("tick", 0.25, 0.3, "wood", 0.3)
    s.track("vio", 0.3, 0.1, "hall", 0.4)
    # someone is looking for you
    s.track("heart", 0.95, 0, "wood", 0.12, None, True)
    s.track("trem", 0.4, 0, "hall", 0.35, None, True)
    s.track("low", 0.6, 0, "wood", 0.2, None, True)
    s.track("bsn", 0.5, -0.2, "wood", 0.25, None, True)
    s.track("clk", 0.4, 0.2, "wood", 0.25, None, True)
    A = "D5:1 G5:1 Bb5:1 A5:.5 G5:.5 | G5:1.5 Eb5:.5 Bb4:2 | C5:1 Eb5:1 G5:1 F5:.5 Eb5:.5 | D5:3 -:1 | D5:1 G5:1 Bb5:1 C6:.5 Bb5:.5 | A5:.5 Bb5:.5 G5:1 Eb5:2 | C5:.5 D5:.5 Eb5:.5 G5:.5 F#5:1 A5:1 | G5:3 -:1"
    B = "Bb5:1 F5:1 D5:1 F5:1 | C6:1.5 Bb5:.5 A5:2 | G5:1 Eb5:1 C5:1 Eb5:1 | D5:1 F#5:1 A5:2 | Bb5:1 F5:1 D5:1 F5:1 | C6:1 D6:.5 C6:.5 A5:2 | G5:.5 Eb5:.5 C5:1 F#5:.5 A5:.5 C6:1 | Bb5:3 -:1"
    cA, cB = "Gm Eb Cm D Gm Eb Cm,D Gm", "Bb F Cm D Bb F Cm,D7 Gm"
    ch = seq(f"{cA} {cB} {cA}", 4)
    s.play("box", A, musicbox, 0, 12, 1.0, 1.4, 0, 0, 0.012)
    s.play("box", B, musicbox, 32, 12, 1.0, 1.4, 0, 0, 0.012)
    s.play("box", A, musicbox, 64, 12, 1.0, 1.4, 0, 0, 0.012)
    arp(s, "box2", ch, "0 2 1 2 3 2 1 2", musicbox, 74, 0.5, 0, 0.8, 1.6)
    arp(s, "pizz", ch, "0 . 2 . 1 . 2 .", pizz, 55, 0.5, 0, 1.0, 1.0)
    bass(s, "pizz", ch, "R:2 5:2", pizz, 38, 0, 1.2, 0.6)
    comp_(s, "pad", ch, "x.......", lambda m, d, v: strings(m, d, v, True, 0, 4, 0.3), 58, 0.5, 0, 0.8, 4)
    s.play("vio", "D5:4 | F5:3 E5:1 | Eb5:4 | D5:4 | D5:4 | F5:4 | Eb5:2 F#5:2 | G5:4", lambda m, d, v: flute(m, d, v * 0.8), 32, 0, 1.0)
    s.pattern("tick", "tk", lambda: click(R(2500, 2700)), "x...", 0, 48, 0.25)
    s.pattern("tick", "tc", lambda: click(R(1900, 2050)), "..x.", 0, 48, 0.25, 0.7)
    s.pattern("heart", "hb", lambda: thud(52, 0.4, 1.5, 0.3, 0.1), "x.o.....x.o.....", 0, 24, 0.25)
    for i, c in enumerate(ch):
        root = parse(c[0])[0]
        for j in range(int(c[2] * 2)):
            s.hit("low", f"lo{root}", lambda r=root: piano(36 + (r - 36) % 12, 0.3, 0.7), c[1] + j * 0.5, 1.0 if j % 4 == 0 else 0.6)
    comp_(s, "trem", ch, "x.......", lambda m, d, v: strings(m, d, v, True, 11, 4, 0.6), 74, 0.5, 0, 1.0, 4)
    s.play("bsn", "G2:.5 -:.5 Bb2:.5 -:.5 A2:.5 G2:.5 F#2:1 | G2:.5 -:.5 Eb3:.5 -:.5 D3:.5 C3:.5 Bb2:1 | C3:.5 -:.5 Eb3:.5 -:.5 D3:.5 C3:.5 B2:1 | D3:.5 -:.5 C3:.5 -:.5 Bb2:.5 A2:.5 F#2:1", lambda m, d, v: brass(m, d * 0.7, 2.2, True, 0, 0, v), 0, 0, 1.0)
    s.play("bsn", "G2:.5 -:.5 Bb2:.5 -:.5 A2:.5 G2:.5 F#2:1 | G2:.5 -:.5 Eb3:.5 -:.5 D3:.5 C3:.5 Bb2:1 | C3:.5 -:.5 Eb3:.5 -:.5 D3:.5 C3:.5 B2:1 | D3:.5 -:.5 C3:.5 -:.5 Bb2:.5 A2:.5 F#2:1", lambda m, d, v: brass(m, d * 0.7, 2.2, True, 0, 0, v), 64, 0, 1.0)
    s.pattern("clk", "wb", lambda: block(79, 0.6), "o.-.o.-.o.-.o.--", 0, 24, 0.25, 0.9)
    return s.render((-18, 1.8), warm(-2, 9000))


# ---------------------------------------------------------------- sandsail-corsairs: desert surf, E phrygian dominant, 104


def sand_main():
    s = Song(104, 4 * 24, tail=5)
    s.track("gtr", 0.62, 0.15, None, 0, lambda x: spring_verb(x, 0.35))
    s.track("bass", 0.85)
    s.track("frame", 0.6, -0.2, "canyon", 0.15)
    s.track("drone", 0.34, 0, "canyon", 0.3)
    s.track("tamb", 0.3, 0.3, "canyon", 0.2)
    s.track("oud", 0.4, -0.3, "canyon", 0.2)
    s.track("fast", 0.5, -0.25, None, 0, lambda x: spring_verb(x, 0.3), True)
    s.track("kit", 0.9, 0, "canyon", 0.14, None, True)
    s.track("brs", 0.66, 0.1, "canyon", 0.3, None, True)
    s.track("crew", 0.6, 0, "canyon", 0.35, None, True)
    s.track("clap", 0.45, 0, "canyon", 0.25, None, True)
    A = "-:4 | B4:.5 C5:.5 B4:.5 G#4:.5 F4:1 E4:1 | -:1 G#4:.5 B4:.5 C5:1 B4:.5 G#4:.5 | F4:.5 G#4:.5 F4:1 E4:2"
    A2 = "-:2 E4:.5 G#4:.5 B4:1 | D5:.5 C5:.5 B4:.5 C5:.5 B4:1 G#4:1 | A4:1 G#4:.5 F4:.5 G#4:1 F4:1 | E4:4"
    B = "E5!:1.5 F5:.5 E5:1 D5:1 | C5:.5 D5:.5 C5:.5 B4:.5 A4:2 | D5!:1.5 E5:.5 D5:1 C5:1 | B4:.5 C5:.5 B4:.5 A4:.5 G#4:2 | A4!:1.5 B4:.5 C5:1 D5:1 | E5:1 D5:.5 C5:.5 B4:1 A4:1 | G#4:.5 A4:.5 B4:.5 C5:.5 D5:.5 C5:.5 B4:.5 G#4:.5 | E4:4"
    cA, cB = "E E F E E F Dm E", "Am Am G G F Am E E"
    ch = seq(f"{cA} {cB} {cA}", 4)
    sg = lambda m, d, v: surf(m, max(d, 0.35), v)
    for at in (0, 64):
        s.play("gtr", A, sg, at, 0, 1.0, 1.1)
        s.play("gtr", A2, sg, at + 16, 0, 1.0, 1.1)
    s.play("gtr", B, sg, 32, 0, 1.0, 1.1)
    bass(s, "bass", ch, "R:.75 R:.25 R:.5 5:.5 R:.75 R:.25 8:.5 5:.5", ebass, 28, 0, 1.0, 0.8)
    s.pattern("frame", "d", lambda: frame(1.0, "dum", 74), "x.....x.x.......", 0, 24)
    s.pattern("frame", "t", lambda: frame(0.8, "tek", 90), "..o.x..-..o.x.oo", 0, 24, 0.25, 0.8)
    s.pattern("tamb", "tb", lambda: tambourine(0.5), "o.-.x.-.o.-.x.--", 0, 24)
    for i in range(6):
        s.put("drone", i * 16, strings(40, s.when(16) * 1.02, 0.5, True, 0, 4, 0.3), 1.0)
        s.put("drone", i * 16, strings(47, s.when(16) * 1.02, 0.4, True, 0, 4, 0.3), 0.8)
    arp(s, "oud", ch, "0 1 2 1 3 2 1 2", bouzouki, 57, 0.5, 0, 0.9, 1.4)
    # broadside
    dbl = lambda m, d, v: surf(m, 0.16, v)
    r1 = " ".join(f"{n}:.25" for n in ("E4 E4 E4 E4 F4 F4 F4 F4 B4 B4 B4 B4 G#4 G#4 G#4 G#4").split())
    r2 = " ".join(f"{n}:.25" for n in ("C5 C5 C5 C5 B4 B4 B4 B4 G#4 G#4 F4 F4 G#4 F4 E4 E4").split())
    r3 = " ".join(f"{n}:.25" for n in ("A3 A3 C4 C4 E4 E4 A4 A4 C5 C5 B4 B4 A4 A4 E4 E4").split())
    r4 = " ".join(f"{n}:.25" for n in ("G3 G3 B3 B3 D4 D4 G4 G4 B4 B4 A4 A4 G4 G4 D4 D4").split())
    for at in (0, 64):
        for k in range(4):
            s.play("fast", r1, dbl, at + k * 8, 0, 0.9, 1.0)
            s.play("fast", r2, dbl, at + k * 8 + 4, 0, 0.9, 1.0)
    for k, r in enumerate((r3, r3, r4, r4, r3, r3, r1, r2)):
        s.play("fast", r, dbl, 32 + k * 4, 0, 0.9, 1.0)
    s.pattern("kit", "k", lambda: kick(1.0, 52, 0.36), "x...x.x.x...x...", 0, 24, 0.25, 0.9)
    s.pattern("kit", "s", lambda: snare(0.95, 190, 0.3), "....x..x....x...|....x..x....x.xx", 0, 12, 0.25, 0.85)
    s.pattern("kit", "r", lambda: ride(0.6, True), "x.o.x.o.x.o.x.o.", 0, 24, 0.25, 0.4, 0.25)
    for b in (0, 32, 64):
        s.put("kit", b, crash(2.4, 0.9), 0.7)
    horn = lambda m, d, v: brass(m, d * 0.95, 3.6, False, 0, 0, v)
    s.play("brs", B, horn, 32, 0, 0.9)
    s.play("brs", B, horn, 32, -12, 0.7)
    s.play("brs", "E4!:3 F4:1 | E4:4 | -:4 | -:4 | [E4 B4]!:3 [F4 C5]:1 | [E4 B4]:4 | [D4 A4]:4 | [E4 G#4 B4]:4", horn, 64, 0, 0.8)
    for b in (12, 28, 76, 92):
        s.play("crew", "[E3 B3]!:.5 -:.5 [E3 B3]!:.5 -:.5 [F3 C4]!:.5 [E3 B3]:1", lambda m, d, v: voices(m, d, v, "e", "a", 8, 1.1, 0.25, 0.04), b, 0, 1.0)
    s.pattern("clap", "cl", lambda: clap(0.8, 7), "....x..o....x...", 0, 24, 0.25, 0.8)
    return s.render((-14, 2.4), warm(-1.5, 9000))


# ---------------------------------------------------------------- scrap-titans: arena rock, D minor, 132


def scrap_main():
    s = Song(132, 4 * 32, tail=4)
    s.track("pulse", 0.6)
    s.track("pad", 0.34, 0, "arena", 0.25)
    s.track("hall", 0.5, 0, "arena", 0.3)
    s.track("clean", 0.34, 0.3, "arena", 0.3)
    s.track("kick", 0.62, 0, "arena", 0.12)
    s.track("kit", 0.95, 0, "arena", 0.16, None, True)
    s.track("gl", 0.36, -0.75, "arena", 0.12, None, True)
    s.track("gr", 0.36, 0.75, "arena", 0.12, None, True)
    s.track("bass", 0.7, 0, None, 0, None, True)
    s.track("lead", 0.42, 0.1, "arena", 0.3, None, True)
    s.track("mob", 0.6, 0, "arena", 0.35, None, True)
    s.track("metal", 0.4, 0.2, "arena", 0.25, None, True)
    ch = seq("Dm Dm Bb C Dm Dm Bb A7 Dm Dm Bb C Gm Bb C A7 F C Dm Bb F C Gm A7 Dm Dm Bb C Dm Bb C Dm", 4)
    roots = [parse(c[0])[0] for c in ch]
    for i, r in enumerate(roots):
        m = 38 + (r - 38) % 12
        m = m - 12 if m > 45 else m
        for j in range(16):
            s.hit("pulse", f"p{m}{j % 4 == 0}", lambda m=m, j=j: synth_bass(m, 0.1, 0.8 if j % 4 == 0 else 0.55, 500 if j % 4 else 900), i * 4 + j * 0.25, 1.0, 0, 2, 0.002)
        s.put("bass", i * 4, synth_bass(m - 12 if m > 40 else m, s.spb * 0.7, 1.0, 700), 1.0)
        for b, g in ((0.75, 0.8), (1.5, 0.8), (2.0, 1.0), (2.75, 0.8), (3.5, 0.9)):
            s.hit("bass", f"b{m}", lambda m=m: synth_bass(m - 12 if m > 40 else m, 0.2, 1.0, 1100), i * 4 + b, g, 0, 2, 0.002)
    comp_(s, "pad", ch, "x.......", lambda ms, d, v: pad_syn(ms, d, v), 62, 0.5, 0, 1.0, 4, 0, 0, True)
    arp(s, "clean", ch, "0 1 2 3 2 1 2 3", lambda m, d, v: steel(m, d, v), 65, 0.5, 0, 1.0, 1.6)
    s.pattern("kick", "k0", lambda: kick(0.8, 48, 0.36, 0.2), "x...x...x...x...", 0, 32, 0.25, 0.7)
    s.play("hall", "A4:8 | F4:4 G4:4 | A4:8 | F4:4 E4:4", lambda m, d, v: voices(m, d, v, "o", None, 8, 1.0, 0.12, 0.2), 0, 0, 0.8)
    s.play("hall", "A4:4 G4:4 | F4:4 D4:4 | A4:4 G4:4 | Bb4:4 C#5:4", lambda m, d, v: voices(m, d, v, "a", "o", 8, 1.0, 0.12, 0.2), 64, 0, 0.9)
    # the fight
    s.pattern("kit", "k", lambda: kick(1.0, 50, 0.4, 0.5), "x..x..x.x..x....|x..x..x.x.x.x...", 0, 16)
    s.pattern("kit", "s", lambda: mix([(snare(1.0, 182, 0.4), 1), (clap(0.8, 6), 0.35)]), "....x.......x...|....x.......x..o", 0, 16, 0.25, 0.95)
    s.pattern("kit", "h", lambda: hat(0.6), "x.x.x.x.x.x.x.x.", 0, 32, 0.25, 0.4, 0.2)
    for b in (0, 32, 64, 96):
        s.put("kit", b, crash(2.4, 1.0), 0.7)
        for j in range(8):
            s.hit("kit", "tm", lambda: drum(R(105, 120), 0.5, 0.3, 2, 0.5), (b + 30 + j * 0.25) % 128, 0.5 + 0.06 * j, 0.3 - j * 0.08)
    for tr in ("gl", "gr"):
        for i, r in enumerate(roots):
            m = 38 + (r - 38) % 12
            m = m - 12 if m > 46 else m
            m = m + 12 if m < 36 else m
            if 16 <= i < 24:
                s.put(tr, i * 4, drive_gtr([m, m + 7, m + 12], s.spb * 3.8, 0.9), 0.9)
            else:
                s.put(tr, i * 4, drive_gtr([m, m + 7, m + 12], s.spb * 0.9, 0.95), 0.9)
                for b in (1.0, 1.25, 1.5, 2.25, 2.5):
                    s.hit(tr, f"{tr}m{m}", lambda m=m: drive_gtr([m, m + 7], 0.14, 0.8, True), i * 4 + b, 0.9, 0, 2, 0.003)
                s.hit(tr, f"{tr}o{m}", lambda m=m: drive_gtr([m, m + 7, m + 12], s.spb * 0.45, 0.9), i * 4 + 1.75, 0.9, 0, 2, 0.003)
                s.hit(tr, f"{tr}q{m}", lambda m=m: drive_gtr([m, m + 7, m + 12], s.spb * 0.95, 0.9), i * 4 + 3, 0.9, 0, 2, 0.003)
    hook = "D5!:1.5 C5:.5 A4:2 | D5:1.5 E5:.5 F5:1 E5:1 | D5!:1 F5:1 D5:.5 C5:.5 Bb4:1 | C5:3 A4:1"
    hook2 = "D5!:1.5 C5:.5 A4:2 | D5:1.5 E5:.5 F5:1 G5:1 | F5!:1 Bb5:1 A5:.5 G5:.5 F5:1 | E5:2 C#5:2"
    ld = lambda m, d, v: lead_gtr(m, d, v)
    s.play("lead", hook, ld, 32)
    s.play("lead", "G5!:1.5 F5:.5 D5:2 | F5:1.5 G5:.5 Bb5:1 A5:1 | G5:1 E5:1 C5:1 E5:1 | C#5:2 E5:1 A5:1", ld, 48)
    s.play("lead", "A5!:2 F5:1 A5:1 | G5:2 E5:1 G5:1 | F5:1.5 E5:.5 D5:2 | Bb5:2 A5:1 F5:1 | A5!:2 C6:1 A5:1 | G5:2 E5:1 G5:1 | Bb5:1 A5:1 G5:1 F5:1 | E5:2 C#5:2", ld, 64)
    s.play("lead", hook2, ld, 96)
    s.play("lead", "D5!:1 F5:1 A5:1 D6:1 | D6:1 Bb5:1 F5:1 D5:1 | E5:1 G5:1 C6:1 E6:1 | D6:4", ld, 112)
    for b in range(6, 128, 16):
        s.play("mob", "[D4 A4]!:.5 -:.5 [D4 A4]!:.5", lambda m, d, v: voices(m, d, v, "e", None, 10, 1.05, 0.3, 0.05), b, 0, 1.0)
    s.pattern("metal", "an", lambda: hit("plate", R(300, 330), 0.5, 0.3, 0.5, 20), "....x.......x...", 0, 32, 0.25, 0.8)
    return s.render((-12, 2.8), None, -15)


PIECES = {
    "anvil-brawl": {"main": anvil_main},
    "catalyst-isles": {"main": catalyst_main},
    "chaos-channel": {"main": chaos_main},
    "cloudwright": {"main": cloud_main},
    "dodgeblitz-arena": {"main": dodge_main},
    "doppel-agents": {"main": doppel_main, "alt": doppel_alt},
    "frostline-express": {"main": frost_main, "alt": frost_alt},
    "primal-hunt": {"main": primal_main, "alt": primal_alt},
    "prop-panic": {"main": prop_main},
    "sandsail-corsairs": {"main": sand_main},
    "scrap-titans": {"main": scrap_main},
}
SONGS = {k: list(v) for k, v in PIECES.items()}


def make(slug, name):
    return PIECES[slug][name]()
