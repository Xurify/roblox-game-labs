"""rbxlab: run a Roblox place in Studio on a hidden Windows desktop and capture it.

Never shows a window on the user's screen: Studio is started on its own Win32 desktop.
Usage: python lab.py <place.rbxl> <outdir> [--driver driver.client.luau] [--server driver.server.luau]
                     [--seconds N] [--size WxH] [--shots 5,15,30]
"""
import argparse, ctypes, ctypes.wintypes as w, glob, os, re, shutil, subprocess, sys, threading, time, uuid
import sys as _s
_s.stdout.reconfigure(encoding="utf-8", errors="replace")
from PIL import Image

u = ctypes.WinDLL("user32", use_last_error=True)
k = ctypes.WinDLL("kernel32", use_last_error=True)
g = ctypes.WinDLL("gdi32", use_last_error=True)
u.CreateDesktopW.restype = w.HANDLE
u.CreateDesktopW.argtypes = [w.LPCWSTR, w.LPCWSTR, ctypes.c_void_p, w.DWORD, w.DWORD, ctypes.c_void_p]
u.SetThreadDesktop.argtypes = [w.HANDLE]
u.CloseDesktop.argtypes = [w.HANDLE]
u.GetWindowDC.restype = w.HDC
u.GetWindowDC.argtypes = [w.HWND]
u.ReleaseDC.argtypes = [w.HWND, w.HDC]
u.PrintWindow.argtypes = [w.HWND, w.HDC, w.UINT]
g.CreateCompatibleDC.restype = w.HDC
g.CreateCompatibleDC.argtypes = [w.HDC]
g.CreateCompatibleBitmap.restype = w.HBITMAP
g.CreateCompatibleBitmap.argtypes = [w.HDC, ctypes.c_int, ctypes.c_int]
g.SelectObject.argtypes = [w.HDC, w.HGDIOBJ]
g.SelectObject.restype = w.HGDIOBJ
g.DeleteObject.argtypes = [w.HGDIOBJ]
g.DeleteDC.argtypes = [w.HDC]
g.GetDIBits.argtypes = [w.HDC, w.HBITMAP, w.UINT, w.UINT, ctypes.c_void_p, ctypes.c_void_p, w.UINT]
WNDENUM = ctypes.WINFUNCTYPE(w.BOOL, w.HWND, w.LPARAM)
u.EnumDesktopWindows.argtypes = [w.HANDLE, WNDENUM, w.LPARAM]
u.EnumChildWindows.argtypes = [w.HWND, WNDENUM, w.LPARAM]
u.GetClipCursor.argtypes = [ctypes.POINTER(w.RECT)]
u.GetClipCursor.restype = w.BOOL
u.ClipCursor.argtypes = [ctypes.POINTER(w.RECT)]
u.ClipCursor.restype = w.BOOL


def clip_guard(stop, state):
    """Runs on the Default desktop: clears tiny ClipCursor boxes leaked by this hidden Studio."""
    clip_rect = w.RECT()

    def clear_if_locked():
        center = state.get("center")
        if not center or not u.GetClipCursor(ctypes.byref(clip_rect)):
            return
        width = clip_rect.right - clip_rect.left
        height = clip_rect.bottom - clip_rect.top
        if width <= 4 and height <= 4 and abs(clip_rect.left - center[0]) <= 12 and abs(clip_rect.top - center[1]) <= 12:
            u.ClipCursor(None)

    while not stop.wait(0.05):
        clear_if_locked()
    clear_if_locked()


class SI(ctypes.Structure):
    _fields_ = [("cb", w.DWORD), ("r1", w.LPWSTR), ("lpDesktop", w.LPWSTR), ("lpTitle", w.LPWSTR),
                ("a", w.DWORD * 7), ("dwFlags", w.DWORD), ("wShowWindow", w.WORD), ("cb2", w.WORD),
                ("r2", ctypes.c_void_p), ("h", w.HANDLE * 3)]


class PI(ctypes.Structure):
    _fields_ = [("hProcess", w.HANDLE), ("hThread", w.HANDLE), ("pid", w.DWORD), ("tid", w.DWORD)]


class BIH(ctypes.Structure):
    _fields_ = [("biSize", w.DWORD), ("biWidth", w.LONG), ("biHeight", w.LONG), ("biPlanes", w.WORD), ("biBitCount", w.WORD),
                ("biCompression", w.DWORD), ("biSizeImage", w.DWORD), ("x", w.LONG), ("y", w.LONG), ("c", w.DWORD), ("i", w.DWORD)]


def text(h):
    b = ctypes.create_unicode_buffer(256)
    u.GetWindowTextW(h, b, 256)
    return b.value


def cls(h):
    b = ctypes.create_unicode_buffer(256)
    u.GetClassNameW(h, b, 256)
    return b.value


def rect(h):
    r = w.RECT()
    u.GetWindowRect(h, ctypes.byref(r))
    return r.left, r.top, r.right - r.left, r.bottom - r.top


def windows(desk):
    out = []
    u.EnumDesktopWindows(desk, WNDENUM(lambda h, _: out.append(h) or True), 0)
    return out


def children(h):
    out = []
    u.EnumChildWindows(h, WNDENUM(lambda c, _: out.append(c) or True), 0)
    return out


def grab(h):
    _, _, W, H = rect(h)
    if W <= 0 or H <= 0:
        return None
    dc = u.GetWindowDC(h)
    m = g.CreateCompatibleDC(dc)
    bmp = g.CreateCompatibleBitmap(dc, W, H)
    old = g.SelectObject(m, bmp)
    u.PrintWindow(h, m, 2)
    bi = BIH(ctypes.sizeof(BIH), W, -H, 1, 32, 0, 0, 0, 0, 0, 0)
    buf = ctypes.create_string_buffer(W * H * 4)
    g.GetDIBits(m, bmp, 0, H, buf, ctypes.byref(bi), 0)
    g.SelectObject(m, old)
    g.DeleteObject(bmp)
    g.DeleteDC(m)
    u.ReleaseDC(h, dc)
    return Image.frombuffer("RGB", (W, H), buf, "raw", "BGRX", 0, 1)


def film(h, path, seconds, fps=30):
    """Grabs the window as fast as it can be read and writes it at a steady rate."""
    first = grab(h)
    if not first:
        return
    W, H = first.size[0] // 2 * 2, first.size[1] // 2 * 2
    part = path + ".part.mp4"
    ff = subprocess.Popen(["ffmpeg", "-y", "-loglevel", "error", "-f", "rawvideo", "-pix_fmt", "rgb24", "-s", f"{W}x{H}", "-r", str(fps),
                           "-i", "-", "-c:v", "libx264", "-preset", "veryfast", "-crf", "14", "-pix_fmt", "yuv420p", part], stdin=subprocess.PIPE)
    t0, n, got = time.time(), 0, 0
    while n < seconds * fps:
        im = grab(h).crop((0, 0, W, H)).tobytes()
        got += 1
        due = min(int((time.time() - t0) * fps) + 1, int(seconds * fps))
        while n < due:
            ff.stdin.write(im)
            n += 1
        time.sleep(max(0, t0 + n / fps - time.time()))
    ff.stdin.close()
    ff.wait()
    os.replace(part, path)
    print(f"film {os.path.basename(path)} {W}x{H}, {got / seconds:.1f} pictures a second")


# ---------------------------------------------------------------- runner
HERE = os.path.dirname(os.path.abspath(__file__))
STUDIO = sorted(glob.glob(os.path.expandvars(r"%LOCALAPPDATA%\Roblox\Versions\*\RobloxStudioBeta.exe")), key=os.path.getmtime)[-1]
LOGS = os.path.expandvars(r"%LOCALAPPDATA%\Roblox\logs")
LUNE = os.path.expanduser(r"~\.rokit\bin\lune.exe")
VK = {"Space": 0x20, "LeftShift": 0x10, "LeftControl": 0x11, "Return": 0x0D, "Tab": 0x09, "Escape": 0x1B, "F2": 0x71,
      "Up": 0x26, "Down": 0x28, "Left": 0x25, "Right": 0x27, "BackSlash": 0xDC}
MAX_PARALLEL = int(os.environ.get("LAB_STUDIOS", "8"))  # LAB_STUDIOS=3 keeps the PC usable when many builders work
QUEUE_TIMEOUT_SECONDS = int(os.environ.get("LAB_QUEUE_TIMEOUT", "540"))
RENDER_PREFLIGHT_SECONDS = 20
EXIT_SIGNED_OUT = 3
EXIT_QUEUE_TIMEOUT = 4
EXIT_NO_RENDER = 5


def clear_run_outputs(out_dir):
    """Remove only this run's prior pictures and output.log; never delete sibling runs or subdirs."""
    if not os.path.isdir(out_dir):
        return
    for name in os.listdir(out_dir):
        lower = name.lower()
        if lower == "output.log" or lower.endswith((".jpg", ".png")):
            path = os.path.join(out_dir, name)
            if os.path.isfile(path):
                try:
                    os.remove(path)
                except OSError:
                    pass


def count_slots_in_use(slots_dir, max_parallel):
    import msvcrt
    in_use = 0
    for i in range(max_parallel):
        path = os.path.join(slots_dir, f"slot{i}")
        if not os.path.exists(path):
            continue
        f = open(path, "a+")
        try:
            f.seek(0)
            msvcrt.locking(f.fileno(), msvcrt.LK_NBLCK, 1)
            msvcrt.locking(f.fileno(), msvcrt.LK_UNLCK, 1)
        except OSError:
            in_use += 1
        finally:
            f.close()
    return in_use


def vk(name):
    if name in VK:
        return VK[name]
    n = {"One": "1", "Two": "2", "Three": "3", "Four": "4", "Five": "5", "Six": "6"}.get(name, name)
    return ord(n.upper()[0])


class Slot:
    """Cross-process limit on simultaneous Studio instances."""

    def __enter__(self):
        import msvcrt
        d = SLOTS
        os.makedirs(d, exist_ok=True)
        t0 = time.time()
        last_notice = 0.0
        while True:
            for i in range(MAX_PARALLEL):
                f = open(os.path.join(d, f"slot{i}"), "a+")
                try:
                    f.seek(0)
                    msvcrt.locking(f.fileno(), msvcrt.LK_NBLCK, 1)
                    self.f = f
                    return self
                except OSError:
                    f.close()
            now = time.time()
            if now - last_notice >= 10:
                in_use = count_slots_in_use(d, MAX_PARALLEL)
                print(f"lab: QUEUED: {in_use}/{MAX_PARALLEL} slots in use", flush=True)
                last_notice = now
            if now - t0 > QUEUE_TIMEOUT_SECONDS:
                print(f"lab: {NOT_RUN}no free Studio slot after {QUEUE_TIMEOUT_SECONDS}s", flush=True)
                raise SystemExit(EXIT_QUEUE_TIMEOUT)
            time.sleep(2)

    def __exit__(self, *a):
        import msvcrt
        try:
            self.f.seek(0)
            msvcrt.locking(self.f.fileno(), msvcrt.LK_UNLCK, 1)
        finally:
            self.f.close()


def shared_slots():
    """The lock files of the main checkout. Every worktree uses the same ones, so that two builders on this PC
    never sign in at the same moment."""
    try:
        r = subprocess.run(["git", "-C", HERE, "rev-parse", "--path-format=absolute", "--git-common-dir"], capture_output=True, text=True, timeout=20)
        d = os.path.join(os.path.dirname(r.stdout.strip()), "lab", "slots")
        if r.returncode == 0 and os.path.isdir(d):
            return d
    except (OSError, subprocess.SubprocessError):
        pass
    return os.path.join(HERE, "slots")


SLOTS = shared_slots()
SIGNED_OUT = os.path.join(SLOTS, "signed_out")
NOT_RUN = "NOT RUN, this is not a pass: "
LOGIN_OK = ("login [end][success]", "enter LifecycleManager UserSession scope")
LOGIN_PAGE = "awaitQuickSignIn"


def signed_in_since(t):
    """True when any Studio on this PC logged a finished sign-in after time t (UTC seconds)."""
    import calendar
    for f in glob.glob(os.path.join(LOGS, "*_Studio_*_last.log")):
        try:
            if os.path.getmtime(f) < t:
                continue
            for ln in open(f, encoding="utf8", errors="ignore"):
                if any(m in ln for m in LOGIN_OK):
                    if calendar.timegm(time.strptime(ln[:19], "%Y-%m-%dT%H:%M:%S")) > t:
                        return True
        except (OSError, ValueError):
            pass
    return False


def check_signed_in():
    """Refuses to start while Studio is known to be signed out; clears itself after a sign-in."""
    if os.path.exists(SIGNED_OUT) and not os.environ.get("LAB_FORCE"):
        if not signed_in_since(os.path.getmtime(SIGNED_OUT)):
            print("lab: " + NOT_RUN + "Roblox Studio is signed out. Only the owner can sign in. Do not retry in a loop.")
            raise SystemExit(3)
        try:
            os.remove(SIGNED_OUT)
        except OSError:
            pass


def mark_signed_out():
    open(SIGNED_OUT, "w").write(time.strftime("%Y-%m-%d %H:%M:%S"))


class StartGate:
    """One Studio signs in at a time: parallel starts all renew the same saved login, and Roblox then revokes it."""

    def __init__(self):
        import msvcrt
        self.f = open(os.path.join(SLOTS, "start"), "a+")
        for _ in range(1080):
            try:
                self.f.seek(0)
                msvcrt.locking(self.f.fileno(), msvcrt.LK_NBLCK, 1)
                return
            except OSError:
                time.sleep(0.5)
        raise SystemExit("lab: " + NOT_RUN + "waited 9 minutes for another Studio to finish signing in")

    def release(self):
        import msvcrt
        if self.f:
            self.f.seek(0)
            msvcrt.locking(self.f.fileno(), msvcrt.LK_UNLCK, 1)
            self.f.close()
            self.f = None


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("place")
    ap.add_argument("out")
    ap.add_argument("--driver", default="-")
    ap.add_argument("--server", default="-")
    ap.add_argument("--seconds", type=float, default=30)
    ap.add_argument("--size", default="1600x900", help="target viewport size on desktop")
    ap.add_argument("--shots", default="4,12")
    ap.add_argument("--device", default=None, help="device simulator id, or 'list'")
    ap.add_argument("--portrait", action="store_true")
    a = ap.parse_args()
    check_signed_in()
    with Slot():
        run(a)


def run(a):
    import json
    out = os.path.abspath(a.out)
    os.makedirs(out, exist_ok=True)
    clear_run_outputs(out)
    uid = uuid.uuid4().hex[:8]
    work = os.path.join(HERE, "work", uid)
    os.makedirs(work)
    saved = []
    cfg = {"seconds": a.seconds, "device": a.device, "portrait": a.portrait, "shots": [float(x) for x in a.shots.split(",") if x]}
    cfgp = os.path.join(work, "cfg.json")
    open(cfgp, "w").write(json.dumps(cfg))
    place = os.path.join(work, "lab.rbxl")
    drv = os.path.abspath(a.driver) if a.driver != "-" else "-"
    sdrv = os.path.abspath(a.server) if a.server != "-" else "-"
    r = subprocess.run([LUNE, "run", os.path.join(HERE, "inject.luau"), os.path.abspath(a.place), place, HERE, cfgp, drv, sdrv], capture_output=True, text=True)
    if r.returncode:
        raise SystemExit("inject failed: " + r.stderr[-800:])

    name = "rbxlab-" + uid
    desk = u.CreateDesktopW(name, None, None, 0, 0x10000000, None)
    if not desk:
        raise SystemExit("could not create the hidden desktop; refusing to open Studio on the visible one")
    clip_stop = threading.Event()
    clip_state = {"center": None}
    clip_thread = threading.Thread(target=clip_guard, args=(clip_stop, clip_state), daemon=True)
    clip_thread.start()
    if not u.SetThreadDesktop(desk):
        clip_stop.set()
        clip_thread.join(timeout=0.5)
        raise SystemExit("could not switch to the hidden desktop; refusing to open Studio on the visible one")
    s = SI()
    s.cb = ctypes.sizeof(s)
    s.lpDesktop = "winsta0\\" + name
    p = PI()
    cmd = f'"{STUDIO}" --task RunScript --localPlaceFile "{place}" --runScriptFile "{os.path.join(HERE, "run_edit.luau")}"'
    gate = StartGate()
    try:
        check_signed_in()  # another run may have found out while this one waited
    except SystemExit:
        gate.release()
        clip_stop.set()
        shutil.rmtree(work, ignore_errors=True)
        raise
    signed_in, signed_out = 0, False
    t0 = time.time()
    if not k.CreateProcessW(None, ctypes.create_unicode_buffer(cmd), None, None, False, 0x4200, None, None, ctypes.byref(s), ctypes.byref(p)):
        raise ctypes.WinError(ctypes.get_last_error())
    log = None
    lf = None
    tail = ""
    sized = 0
    end = False
    W, HH = map(int, a.size.split("x"))
    main_w = None
    last_scan = 0
    window_seen_at = None
    render_ok = False
    films = []
    no_render = False
    last_dims = (0, 0)
    try:
        while time.time() - t0 < a.seconds + 75:
            if k.WaitForSingleObject(p.hProcess, 0) == 0:
                print("lab: Studio exited early")
                break
            # Let the renewed login reach disk before the next Studio reads it.
            if gate.f and (time.time() - t0 > 45 or signed_in and time.time() - signed_in > 1.5):
                gate.release()
            if not log:
                for f in glob.glob(os.path.join(LOGS, "*_Studio_*_last.log")):
                    try:
                        if os.path.getmtime(f) >= t0 - 1 and uid in open(f, encoding="utf8", errors="ignore").read(6000):
                            log = f
                            lf = open(f, encoding="utf8", errors="ignore")
                    except OSError:
                        pass
            if time.time() - last_scan > 0.5:
                last_scan = time.time()
                main_w = None
                for h in windows(desk):
                    if u.IsWindowVisible(h) and cls(h).startswith("Qt") and "Roblox Studio" in text(h):
                        main_w = h
                if main_w:
                    if window_seen_at is None:
                        window_seen_at = time.time()
                    _, _, mw, mh = rect(main_w)
                    last_dims = (mw, mh)
                    viewport_window = viewport(main_w)
                    if viewport_window:
                        vx, vy, vw, vh = rect(viewport_window)
                        clip_state["center"] = (vx + vw // 2, vy + vh // 2)
                        if vw > 1 and vh > 1:
                            render_ok = True
                    elif mw <= 1 or mh <= 1:
                        last_dims = (mw, mh)
                    if not render_ok and signed_in and (time.time() - max(window_seen_at, signed_in) >= RENDER_PREFLIGHT_SECONDS):
                        no_render = True
                        break
                if main_w and time.time() - t0 > 2 and sized < 3:
                    sized += 1
                    u.SetWindowPos(main_w, None, 0, 0, W + 480, HH + 226, 0x0014)
            if lf:
                tail += lf.read()
                *done, tail = tail.split("\n")
                for ln in done:
                    if not signed_in and any(m in ln for m in LOGIN_OK):
                        signed_in = time.time()
                    elif not signed_in and LOGIN_PAGE in ln:
                        signed_out = True
                    i = ln.find("] LAB_CMD ")
                    if i < 0:
                        continue
                    kind, *rest = ln[i + 10:].strip().split(" ")
                    if kind == "shot":
                        save_shot(p.pid, rest[0], rest[1], out, saved, [float(z) for z in rest[2:]])
                    elif kind == "end":
                        end = True
                    elif kind == "film" and main_w:  # film <name> <seconds>: what the viewport shows, as a silent mp4
                        films.append(threading.Thread(target=film, args=(viewport(main_w) or main_w, os.path.join(out, rest[0] + ".mp4"), float(rest[1]))))
                        films[-1].start()
                    elif kind == "grab" and main_w:  # debug: the whole Studio window, chrome included
                        im = grab(main_w)
                        if im:
                            im.save(os.path.join(out, rest[0] + "_window.jpg"))
                            print("window", rect(main_w), "viewport", rect(viewport(main_w) or main_w))
                    elif main_w:
                        do_input(main_w, kind, rest)
            if signed_out:
                mark_signed_out()
                break
            if end:
                break
            time.sleep(0.03)
        else:
            print("lab: timed out")
    finally:
        for f in films:
            f.join(timeout=20)
        k.TerminateProcess(p.hProcess, 0)  # only the Studio this run started
        k.WaitForSingleObject(p.hProcess, 8000)
        gate.release()
        clip_stop.set()
        clip_thread.join(timeout=0.5)
        for f in glob.glob(os.path.join(CAPS, f"wob-{p.pid}0*")):
            try:
                os.remove(f)
            except OSError:
                pass
    played = report(log, out, saved, time.time() - t0)
    shutil.rmtree(work, ignore_errors=True)
    if signed_out:
        print("lab: " + NOT_RUN + "Roblox Studio is signed out. Only the owner can sign in. Do not retry in a loop.")
        raise SystemExit(EXIT_SIGNED_OUT)
    if no_render:
        mw, mh = last_dims
        print(f"lab: NO RENDER: window {mw}x{mh}, 0 frames. The display is probably off. Wake it, then rerun; do not debug the game.", flush=True)
        raise SystemExit(EXIT_NO_RENDER)
    if not played:
        print("lab: " + NOT_RUN + "Studio opened but the game never reached play")
        raise SystemExit(EXIT_SIGNED_OUT)


CAPS = os.path.expandvars(r"%LOCALAPPDATA%\Roblox\tmp-capture-storage")


def mock_core(im, m):
    """Captures leave out Roblox's own buttons and player list, so draw stand-ins where they sit."""
    from PIL import ImageDraw
    vx, vy, tmin, th, plist, touch = m
    sc = im.height / vy
    ox = max(0, (im.width - vx * sc) / 2)
    o = Image.new("RGBA", im.size, (0, 0, 0, 0))
    d = ImageDraw.Draw(o)
    for i in range(2):
        x = ox + (12 + i * 52) * sc
        d.rounded_rectangle([x, 11 * sc, x + 44 * sc, 55 * sc], 22 * sc, fill=(18, 18, 21, 200), outline=(255, 255, 255, 60))
        d.ellipse([x + 15 * sc, 26 * sc, x + 29 * sc, 40 * sc], fill=(255, 255, 255, 190))
    if plist and not touch:
        x1 = ox + vx * sc
        d.rounded_rectangle([x1 - 176 * sc, 62 * sc, x1 - 6 * sc, 128 * sc], 8 * sc, fill=(18, 18, 21, 170))
        d.text((x1 - 166 * sc, 72 * sc), "ROBLOX PLAYER LIST", fill=(255, 255, 255, 220))
    return Image.alpha_composite(im.convert("RGBA"), o)


def save_shot(pid, name, cid, out, saved, meta=()):
    n = re.search(r"(\d+)$", cid)
    files = sorted(glob.glob(os.path.join(CAPS, f"wob-{pid}*")), key=os.path.getmtime)
    want = [f for f in files if n and f.endswith(f"{int(n.group(1)):06d}")] or files[-1:]
    for _ in range(20):
        try:
            im = Image.open(want[-1])
            im.load()
            break
        except Exception:
            time.sleep(0.05)
    else:
        print("lab: capture not found for", name, cid)
        return
    pth = os.path.join(out, re.sub(r"[^\w.-]", "_", name) + ".jpg")
    if len(meta) == 6:
        im = mock_core(im, meta)
    im.convert("RGB").save(pth, quality=90)
    saved.append(pth)


def viewport(main_w):
    """The render surface: the innermost of the largest nested child windows below the ribbon."""
    best, key = None, (0, 0)
    for i, c in enumerate(children(main_w)):
        if not u.IsWindowVisible(c):
            continue
        x, y, cw, ch = rect(c)
        depth, h = 0, c
        while h and h != main_w:
            h = u.GetParent(h)
            depth += 1
        if cw > 600 and ch > 400 and y >= 150 and depth >= key[0]:
            best, key = c, (depth, i)
    if DEBUG and best:
        print("viewport", best, cls(best), rect(best), "depth", key[0])
    return best


DEBUG = bool(os.environ.get("LAB_DEBUG"))
u.GetParent.restype = w.HWND
u.GetParent.argtypes = [w.HWND]
u.IsWindowVisible.argtypes = [w.HWND]
u.PostMessageW.argtypes = [w.HWND, w.UINT, w.WPARAM, w.LPARAM]


def post(h, msg, wp, lp):
    # PostMessage only: it targets this window handle, so nothing can reach the user's desktop.
    u.PostMessageW(h, msg, wp, lp)


def do_input(main_w, kind, q):
    v = viewport(main_w)
    if not v:
        print("lab: no viewport window for", kind, q)
        return
    if kind in ("key", "keydown", "keyup"):
        code = vk(q[0])
        sc = u.MapVirtualKeyW(code, 0)
        if kind != "keyup":
            post(v, 0x100, code, 1 | sc << 16)
        if kind == "key":
            time.sleep(float(q[1]))
        if kind != "keydown":
            post(v, 0x101, code, 1 | sc << 16 | 0xC0000000)
    elif kind in ("click", "move"):
        _, _, cw, ch = rect(v)
        # q: hold, x, y, viewport w, h. A simulated phone hides a safe-area strip on each side.
        px, py, vx, vy = map(float, q[1:5])
        full = max(vx, vy * cw / ch)
        x, y = int((px + (full - vx) / 2) / full * cw), int(py / vy * ch)
        lp = (y << 16) | (x & 0xFFFF)
        post(v, 0x200, 0, lp)
        if kind == "click":
            time.sleep(0.05)
            post(v, 0x201, 1, lp)
            time.sleep(float(q[0]))
            post(v, 0x202, 0, lp)


def report(log, out, saved, secs):
    lines = []
    if log:
        for ln in open(log, encoding="utf8", errors="ignore"):
            m = re.search(r"^\S+?,([\d.]+),\w+,\d+,?(\w*) \[FLog::Creator\w+\] (.*)", ln)
            if m and "Failed to apply StyleRule" not in ln and "[Roblox][" not in ln:
                lines.append(f"{m.group(1)[:6]:>6} {m.group(2):<7} {m.group(3).rstrip()}")
    with open(os.path.join(out, "output.log"), "w", encoding="utf8") as f:
        f.write("\n".join(lines))
    errs = [x for x in lines if (" Error " in x[:16] or "LAB_DRIVER_ERR" in x or "LAB_SERVER_DRIVER_ERR" in x)]
    warns = [x for x in lines if " Warning " in x[:18]]
    print(f"lab: {secs:.0f}s, {len(saved)} shots, {len(errs)} errors, {len(warns)} warnings -> {out}")
    for x in errs[:20]:
        print("ERR ", x[:260])
    for x in warns[:8]:
        print("WARN", x[:200])
    for x in lines:
        if "LAB_" in x:
            print(x[:260])
    for p in saved:
        print("shot", p)
    return any("LAB_" in x for x in lines)


if __name__ == "__main__":
    main()
