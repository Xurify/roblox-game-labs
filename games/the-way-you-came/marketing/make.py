"""python make.py [--draft]  -> trailer.mp4 (1920x1080, 60 pictures a second) and lab/out/trailer/check.jpg.

Takes the newest film of every shot in lab/out/trailer, cuts them on the beat (cutlist.py), sews the words on (cards.py) and
lays score.wav under it. Films: python film/build.py "<shots>". Sound: python score.py."""
import os, subprocess, sys, tempfile, time
from multiprocessing import Pool
from pathlib import Path
import cv2, numpy as np
import cards
from cutlist import BEAT, CUTS, FPS
HERE = Path(__file__).resolve().parent; FILMS = HERE.parents[2] / "lab/out/trailer"
W, H = 1920, 1080

def film(name): return max((f for f in FILMS.glob(f"*/{name}.mp4")), key=lambda f: f.stat().st_mtime, default=None)

def shot(job):
    cv2.setNumThreads(2); i, (name, beats, first, words, punch), n, tmp, draft = job; src = film(name)
    if not src: raise SystemExit(f"no film of {name}: python film/build.py {name}")
    dec = subprocess.Popen(["ffmpeg", "-v", "error", "-threads", "2", "-ss", str(first), "-i", str(src), "-vf", f"crop={W}:{H}", "-f", "rawvideo", "-pix_fmt", "bgr24", "-"], stdout=subprocess.PIPE)
    out = f"{tmp}/{i:02}.mkv"
    enc = subprocess.Popen(["ffmpeg", "-v", "error", "-y", "-f", "rawvideo", "-pix_fmt", "bgr24", "-s", f"{W}x{H}", "-r", str(FPS), "-i", "-", "-c:v", "libx264", "-threads", "3", "-preset", "ultrafast", "-crf", "8", "-pix_fmt", "yuv420p", out], stdin=subprocess.PIPE)
    last, held = None, 0
    for k in range(n):
        b = dec.stdout.read(W * H * 3)
        if len(b) == W * H * 3: last = np.frombuffer(b, np.uint8).reshape(H, W, 3)
        else: held += 1
        f = last.copy(); t = k / FPS
        if punch and k < 16:
            z = 1 + .045 * (1 - k / 16) ** 3; f = cv2.warpAffine(f, np.float32([[z, 0, W / 2 * (1 - z)], [0, z, H / 2 * (1 - z)]]), (W, H), flags=cv2.INTER_LINEAR, borderMode=cv2.BORDER_REPLICATE)
        rgb = f[:, :, ::-1].copy()
        for text, a, z, x, y, size in words:
            gold = text[0].isdigit(); cards.lay(rgb, text, x, y, size, t - a * BEAT, z * BEAT - t, 1.2 if gold else -1.4, cards.GOLD if gold else cards.CREAM)
        if i == 0 and k < 24: rgb = (rgb * (k / 24)).astype(np.uint8)
        if i == len(CUTS) - 1 and n - k <= 18: rgb = (rgb * ((n - k - 1) / 18)).astype(np.uint8)
        enc.stdin.write(rgb[:, :, ::-1].tobytes())
    enc.stdin.close(); dec.kill()
    if enc.wait(): raise SystemExit(f"ffmpeg failed on {name}")
    return f"{name:8} {n:4} pictures{f', the last one held {held} times' if held else ''}", out

def main():
    if os.name == "nt":
        import ctypes; k = ctypes.windll.kernel32; k.GetCurrentProcess.restype = ctypes.c_void_p; k.SetPriorityClass(ctypes.c_void_p(k.GetCurrentProcess()), 0x4000)
    t0, draft = time.time(), "--draft" in sys.argv; b, jobs = 0, []; tmp = Path(tempfile.mkdtemp(prefix="twyc-trailer-")).as_posix()
    for i, c in enumerate(CUTS): n = round((b + c[1]) * BEAT * FPS) - round(b * BEAT * FPS); jobs.append((i, c, n, tmp, draft)); b += c[1]
    with Pool(4) as p: done = p.map(shot, jobs, chunksize=1)
    for say, _ in done: print(say)
    Path(tmp, "l.txt").write_text("".join(f"file '{f}'\n" for _, f in done)); out = HERE / "trailer.mp4"
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "concat", "-safe", "0", "-i", f"{tmp}/l.txt", "-i", str(HERE / "score.wav"), "-c:v", "libx264", "-preset", "veryfast" if draft else "slow", "-crf", "20" if draft else "17", "-pix_fmt", "yuv420p", "-r", str(FPS), "-colorspace", "bt709", "-color_primaries", "bt709", "-color_trc", "bt709", "-c:a", "aac", "-b:a", "256k", "-movflags", "+faststart", str(out)], check=True)
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", str(out), "-vf", f"fps=30/{b * BEAT},scale=480:-1,tile=6x5", "-frames:v", "1", str(FILMS / "check.jpg")], check=True)
    print(f"{out} {out.stat().st_size / 1e6:.0f} MB, {b * BEAT:.1f} s, made in {time.time() - t0:.0f} s")
if __name__ == "__main__": main()
