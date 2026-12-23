"""Render, master and pack the game sounds.

  python build.py render [slug ...] [--only a,b]   sounds -> out/<slug>/<name>.<take>.wav
  python build.py loops  [slug ...]                ambience loops
  python build.py songs  [slug ...]                music
  python build.py pack   [slug ...]                ogg sheets + SoundSheet.luau in each game
"""
import json
import os
import subprocess
import sys
import time
import traceback
import wave
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path

for _k in ("OMP_NUM_THREADS", "OPENBLAS_NUM_THREADS", "NUMBA_NUM_THREADS"):
    os.environ.setdefault(_k, "1")

import numpy as np

import dsp

HERE = Path(__file__).resolve().parent
ROOT = HERE.parent.parent / "games"
OUT = HERE / "out"


def tables():
    import games_a
    import games_b
    import games_c

    out = {k: dict(v) for k, v in {**games_a.GAMES, **games_b.GAMES}.items()}
    for slug, more in games_c.GAMES.items():
        # games_a wins on a name both have: its version was made for that one spot
        out[slug] = {**more, **out.get(slug, {})}
    return out


def save(path, x):
    path.parent.mkdir(parents=True, exist_ok=True)
    x = np.clip(dsp.st(x), -1, 1)
    with wave.open(str(path), "wb") as w:
        w.setnchannels(2)
        w.setsampwidth(2)
        w.setframerate(dsp.SR)
        w.writeframes((x * 32767).astype("<i2").tobytes())


def load(path):
    with wave.open(str(path), "rb") as w:
        return np.frombuffer(w.readframes(w.getnframes()), "<i2").reshape(-1, 2) / 32768


def job(a):
    kind, slug, name, take = a
    t = time.time()
    try:
        dsp.seed(f"{slug}/{name}", take)
        if kind == "render":
            x = dsp.finish(tables()[slug][name][0]())
        elif kind == "loops":
            import loops

            x = loops.make(slug, name)
        else:
            import songs

            x, hot = songs.make(slug, name)
            if hot is not None:
                save(OUT / slug / f"_songs.{name}+.wav", hot)
        if not np.isfinite(x).all():
            raise ValueError("not finite")
        save(OUT / slug / f"{name}.{take}.wav" if kind == "render" else OUT / slug / f"_{kind}.{name}.wav", x)
        return a, len(x) / dsp.SR, time.time() - t, None
    except Exception:
        return a, 0, time.time() - t, traceback.format_exc(limit=-3)


def run(jobs, workers):
    bad = 0
    with ProcessPoolExecutor(workers) as ex:
        for a, d, t, err in ex.map(job, jobs):
            if err:
                bad += 1
                print("FAIL", a[1:], err.strip().splitlines()[-3:])
            elif t > 8 or a[0] != "render":
                print(f"{a[1]} {a[2]}.{a[3]}: {d:.1f}s sound in {t:.1f}s")
    print(f"{len(jobs) - bad}/{len(jobs)} ok")


HEAD = """--!strict
-- Written by kit/foundry/build.py. The recordings are in assets/audio.
-- To hear them in game: run kit/foundry/upload.py, or upload assets/audio/sounds.ogg and music.ogg at
-- create.roblox.com > Creations > Audio and put the two asset numbers in id and musicId.
-- While they are 0 the game plays its built-in sounds instead.
export type Slice = { number }

"""


def ogg(x, path, q):
    path.parent.mkdir(parents=True, exist_ok=True)
    pcm = (np.clip(x, -1, 1) * 32767).astype("<i2").tobytes()
    subprocess.run(
        ["ffmpeg", "-v", "error", "-y", "-f", "s16le", "-ar", str(dsp.SR), "-ac", "2", "-i", "-", "-map_metadata", "-1", "-fflags", "+bitexact", "-c:a", "libvorbis", "-q:a", str(q), str(path)],
        input=pcm,
        check=True,
        timeout=110,
    )


def pack(slug):
    table = tables()[slug]
    d = OUT / slug
    gap = np.zeros((dsp.N(0.1), 2))
    rows, parts, at = [], [gap], len(gap)
    for name, (_, vol, takes) in sorted(table.items()):
        xs = [load(p) for p in (d / f"{name}.{k}.wav" for k in range(takes)) if p.exists()]
        if not xs:
            continue
        n = max(len(x) for x in xs)
        rows.append((name, at / dsp.SR, n / dsp.SR, vol, len(xs)))
        for x in xs:
            parts += [dsp.pad(x, n), gap]
            at += n + len(gap)
    for p in sorted(d.glob("_loops.*.wav")):
        x = load(p)
        # the loop region is padded with its own neighbours, so the codec has no edge to smear
        k = dsp.N(0.1)
        rows.append((p.name.split(".")[1], (at + k) / dsp.SR, len(x) / dsp.SR, 1.0, 1))
        parts += [x[-k:], x, x[:k], gap]
        at += len(x) + 2 * k + len(gap)
    sheet = np.concatenate(parts)
    ogg(sheet, ROOT / slug / "assets/audio/sounds.ogg", 5)
    tr, parts, at = [], [], 0
    for p in sorted(d.glob("_songs.*.wav")):
        x = load(p)
        k = dsp.N(0.25)
        tr.append((p.name.split(".")[1], (at + k) / dsp.SR, len(x) / dsp.SR))
        parts += [x[-k:], x, x[:k], gap]
        at += len(x) + 2 * k + len(gap)
    if parts:
        ogg(np.concatenate(parts), ROOT / slug / "assets/audio/music.ogg", 6)
    s = HEAD + "-- start, length, volume, takes (takes lie one after another, 0.1 s apart)\nlocal slices: { [string]: Slice } = {\n"
    words = {"end", "repeat", "return", "break", "then", "do", "function", "local", "nil", "until", "if", "in", "or", "and", "not", "for", "while", "else", "elseif", "true", "false"}
    key = lambda n: n if n.isidentifier() and n not in words else f'["{n}"]'
    for n, a, b, v, k in rows:
        s += f"\t{key(n)} = {{ {a:.4f}, {b:.4f}, {v:g}, {k} }},\n"
    s += "}\n\nlocal tracks: { [string]: Slice } = {\n" + "".join(f"\t{key(n)} = {{ {a:.4f}, {b:.4f} }},\n" for n, a, b in tr) + "}\n\nreturn { id = 0, musicId = 0, slices = slices, tracks = tracks }\n"
    (ROOT / slug / "src/client/Kit/SoundSheet.luau").write_text(s, encoding="utf-8", newline="\n")
    size = sum(f.stat().st_size for f in (ROOT / slug / "assets/audio").glob("*.ogg")) / 1e6
    return dict(slug=slug, sounds=len(rows), sheet=round(len(sheet) / dsp.SR, 1), music=round(at / dsp.SR, 1), mb=round(size, 2))


def main():
    what, *rest = sys.argv[1:]
    only = None
    if "--only" in rest:
        i = rest.index("--only")
        only = set(rest[i + 1].split(","))
        rest = rest[:i] + rest[i + 2 :]
    if what == "pack":
        for s in rest or tables():
            print(json.dumps(pack(s)))
        return
    if what == "render":
        t = tables()
        jobs = [("render", s, n, k) for s in rest or t for n, e in t[s].items() if not only or n in only for k in range(e[2])]
    elif what == "loops":
        import loops

        jobs = [("loops", s, n, 0) for s in rest or loops.LOOPS for n in loops.LOOPS[s]]
    else:
        import songs

        jobs = [("songs", s, n, 0) for s in rest or songs.SONGS for n in songs.SONGS[s]]
    run(jobs, min(8, len(jobs)))


if __name__ == "__main__":
    main()
