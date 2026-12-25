"""python make_trailer.py  -> trailer.mp4 and check.jpg (12 frames). Change shots in cutlist.py."""
import subprocess, sys, tempfile, time, hashlib, os
from multiprocessing import Pool
from pathlib import Path
import numpy as np, cv2
from PIL import Image
sys.path.insert(0, str(Path(__file__).resolve().parent))
import words, music
from cutlist import CUTS
W, H, FPS, BEAT = 1920, 1080, 30, 0.625

def ease(t): return t * t * (3 - 2 * t)

def readable(p):
    if not p.exists(): return False
    r = subprocess.run(["ffprobe", "-v", "error", "-select_streams", "v:0", "-show_entries", "stream=width", "-of", "csv=p=0", str(p)], capture_output=True, text=True)
    return r.returncode == 0 and r.stdout.strip() != ""

def smooth(job):
    """Cuts the needed part out first, then draws the steps between the pictures up to 30 a second. Kept in source/smooth."""
    film, start, n = job; p = words.source(f"lab/out/{film}.mp4")
    if not readable(p): return None
    out = words.HERE / "source" / "smooth" / f"{p.stem}-{start}-{n}-{int(p.stat().st_mtime)}.mp4"
    if not out.exists():
        out.parent.mkdir(exist_ok=True); part = out.with_suffix(".part.mp4")
        k = 5 if n > 100 else 3 if n > 60 else 1; size = -(-n // k); bits = []           # long clips are drawn in three parts at once
        for j in range(k):
            bit = out.with_suffix(f".part{j}.mkv"); bits.append((bit, subprocess.Popen(["ffmpeg", "-v", "error", "-y", "-ss", str(start + j * size / FPS), "-t", str(size / FPS + 0.4), "-i", str(p), "-vf",
                f"scale={W}:{H}:force_original_aspect_ratio=increase:flags=lanczos,crop={W}:{H},minterpolate=fps={FPS}:mi_mode=mci:mc_mode=aobmc:me_mode=bidir:vsbmc=1:scd=none",
                "-an", "-frames:v", str(size), "-c:v", "libx264", "-preset", "veryfast", "-crf", "12", "-pix_fmt", "yuv420p", str(bit)])))
        if any([q.wait() for _, q in bits]): raise RuntimeError(f"smoothing failed: {p.name}")
        lst = out.with_suffix(".txt"); lst.write_text("".join(f"file '{x.name}'\n" for x, _ in bits))
        subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "concat", "-safe", "0", "-i", str(lst), "-c", "copy", str(part)], check=True)
        lst.unlink(); [x.unlink() for x, _ in bits]
        os.replace(part, out); print("  smoothed", out.name, flush=True)
    return out

def film_frames(p, n):
    c = subprocess.Popen(["ffmpeg", "-v", "error", "-i", str(p), "-f", "rawvideo", "-pix_fmt", "bgr24", "-"], stdout=subprocess.PIPE)
    last = None; short = 0
    for _ in range(n):
        b = c.stdout.read(W * H * 3)
        if len(b) == W * H * 3: last = np.frombuffer(b, np.uint8).reshape(H, W, 3)
        else: short += 1
        if last is None: raise RuntimeError(f"no picture in {p}")
        yield last.copy()
    c.kill()
    if short: print(f"  WARNING {p.name}: {short} frames missing at the end, last frame held")

def still_frames(p, mv, n):
    im = cv2.imread(str(p)); h, w = im.shape[:2]; base = max(W / w, H / h)
    for i in range(n):
        t = ease(i / max(1, n - 1)); x, y, z = (mv[k] + (mv[k + 3] - mv[k]) * t for k in range(3)); s = base * z
        cx = min(max(x * w, W / 2 / s), w - W / 2 / s); cy = min(max(y * h, H / 2 / s), h - H / 2 / s)
        yield cv2.warpAffine(im, np.float32([[s, 0, W / 2 - cx * s], [0, s, H / 2 - cy * s]]), (W, H), flags=cv2.INTER_CUBIC, borderMode=cv2.BORDER_REPLICATE)

def layer(text, at):
    im = Image.new("RGBA", (W, H), (42, 35, 80, 0))
    if text == "END":
        words.title(im, *at, 210); words.draw(im, "1 to 4 players", at[0], at[1] + 385, 74, fill=words.MUSTARD)
    else: words.draw(im, text, *at, 118)
    x0, y0, x1, y1 = im.getbbox(); assert x0 > 40 and y0 > 40 and x1 < W - 40 and y1 < H - 40, f"words out of frame: {text}"
    a = np.asarray(im.crop((x0, y0, x1, y1))).astype(np.float32)
    return x0, y0, a[:, :, 2::-1], a[:, :, 3:] / 255

def key(cut, n, src):
    """A shot is rendered again only when its line, its picture or the drawing code changed."""
    code = b"".join((words.HERE / f).read_bytes() for f in ("make_trailer.py", "words.py"))
    return hashlib.sha1(repr((cut, n, str(src), src.stat().st_mtime_ns, src.stat().st_size)).encode() + code).hexdigest()[:16]

def shot(job):
    cv2.setNumThreads(2)
    i, (beats, film, start, still, mv, text, at, *crop), n, tmp = job
    p = smooth((film, start, n)) if film else None; real = p is not None; src = p if real else words.source(still)
    out = f"{tmp}/{key(job[1], n, src)}.mkv"; what = "film  " + film if real else "still " + still
    if os.path.exists(out): return i, what + "  (kept)", n, out
    frames = film_frames(p, n) if real else still_frames(src, mv, n)
    part = out[:-4] + ".part.mkv"
    e = subprocess.Popen(["ffmpeg", "-v", "error", "-y", "-f", "rawvideo", "-pix_fmt", "bgr24", "-s", f"{W}x{H}", "-r", str(FPS), "-i", "-", "-c:v", "libx264", "-threads", "3", "-preset", "ultrafast", "-crf", "10", "-pix_fmt", "yuv420p", part], stdin=subprocess.PIPE)
    lay = layer(text, at) if text else None
    for k, f in enumerate(frames):
        if real and crop:
            cx, cy, z = crop[0]; cw, ch = round(W / z), round(H / z); x0 = round((W - cw) * cx); y0 = round((H - ch) * cy)
            f = cv2.resize(f[y0:y0 + ch, x0:x0 + cw], (W, H), interpolation=cv2.INTER_CUBIC)
        if lay:
            x, y, rgb, al = lay; t = min(1, k / 10); t = 1 - (1 - t) ** 3; yy = y + round((1 - t) * 18)
            h, w = al.shape[:2]; h = min(h, H - yy); r = f[yy:yy + h, x:x + w]; a = al[:h] * t
            f[yy:yy + h, x:x + w] = (r * (1 - a) + rgb[:h] * a).astype(np.uint8)
        if text == "END" and n - k <= 24:
            q = (n - k - 1) / 24; f = (f * q + np.array([80, 35, 42]) * (1 - q)).astype(np.uint8)
        e.stdin.write(f.tobytes())
    e.stdin.close()
    if e.wait(): raise RuntimeError(f"ffmpeg failed on shot {i+1}")
    os.replace(part, out)
    return i, what, n, out

def main():
    if os.name == "nt":                                  # low priority, so a running Studio stays smooth
        import ctypes; k = ctypes.windll.kernel32; k.GetCurrentProcess.restype = ctypes.c_void_p; k.SetPriorityClass(ctypes.c_void_p(k.GetCurrentProcess()), 0x4000)
    t0 = time.time(); assert sum(c[0] for c in CUTS) == 54, "beats must add up to 54"
    tmp = Path(tempfile.gettempdir(), "bus-game-trailer").as_posix(); os.makedirs(tmp, exist_ok=True); done = []; jobs = []; b = 0
    for i, c in enumerate(CUTS):
        n = round((b + c[0]) * BEAT * FPS) - round(b * BEAT * FPS); jobs.append((i, c, n, tmp)); b += c[0]
    wav = words.HERE / "music.wav"
    if not wav.exists() or wav.stat().st_mtime < (words.HERE / "music.py").stat().st_mtime: music.main()
    if "smooth" in sys.argv:                             # only prepare the films that are there
        with Pool(4) as pool: pool.map(smooth, [(c[1], c[2], n) for _, c, n, _ in jobs if c[1]], 1)
        return
    with Pool(4) as pool:
        for i, what, n, f in pool.imap(shot, jobs): done.append(f); print(f"{i+1:2} {n/FPS:.2f}s {what}")
    Path(tmp, "l.txt").write_text("".join(f"file '{f}'\n" for f in done))
    out = words.HERE / "trailer.mp4"
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "concat", "-safe", "0", "-i", f"{tmp}/l.txt", "-i", str(wav), "-c:v", "libx264", "-preset", "veryfast", "-crf", "17", "-pix_fmt", "yuv420p", "-r", "30", "-c:a", "aac", "-b:a", "192k", "-movflags", "+faststart", "-shortest", str(out)], check=True)
    dur = b * BEAT
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", str(out), "-vf", f"fps=12/{dur}:start_time=0,scale=640:-1,tile=3x4", "-frames:v", "1", str(words.HERE / "check.jpg")], check=True)
    print("trailer LUFS / true peak dB:", music.loud(out)); print(f"done in {time.time()-t0:.0f} s")
if __name__ == "__main__": main()
