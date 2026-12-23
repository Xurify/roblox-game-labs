"""Multiplayer smoke test on the hidden desktop.

python mp.py <place.rbxl> <outdir> [--players 2] [--seconds 45] [--driver client.luau]

Starts a test server and N clients, saves every process's log and a picture of each window.
--driver: a module returning function(Lab) that every client runs. It has Lab.player and Lab.log, and no keys.
A guard thread stays on the visible desktop and kills this run's own processes if one of their windows shows up there.
"""
import argparse, ctypes, ctypes.wintypes as w, glob, json, os, re, shutil, subprocess, threading, time, uuid
import psutil
import lab
from lab import u, k, SI, PI

ap = argparse.ArgumentParser()
ap.add_argument("place")
ap.add_argument("out")
ap.add_argument("--players", type=int, default=2)
ap.add_argument("--seconds", type=float, default=45)
ap.add_argument("--driver", default="-")
a = ap.parse_args()


def tree(pid):
    try:
        p = psutil.Process(pid)
        return [p] + p.children(recursive=True)
    except psutil.Error:
        return []


def kill(ours):
    for pid, born in list(ours.items()):
        try:
            p = psutil.Process(pid)
            if p.create_time() == born and p.name().lower().startswith("roblox"):
                p.kill()
        except psutil.Error:
            pass


def guard(ours, stop, leaked):
    def check(h, _):
        pid = w.DWORD()
        u.GetWindowThreadProcessId(h, ctypes.byref(pid))
        if pid.value in ours and u.IsWindowVisible(h):
            u.ShowWindow(h, 0)
            leaked.append(lab.text(h))
            kill(ours)
        return True

    cb = lab.WNDENUM(check)
    while not stop.wait(0.02):
        u.EnumWindows(cb, 0)


def login_page(uid, t0):
    for f in glob.glob(os.path.join(lab.LOGS, "*_Studio_*_last.log")):
        try:
            if os.path.getmtime(f) >= t0 - 1:
                t = open(f, encoding="utf8", errors="ignore").read()
                if uid in t and lab.LOGIN_PAGE in t and not any(m in t for m in lab.LOGIN_OK):
                    return True
        except OSError:
            pass
    return False


def main():
    out = os.path.abspath(a.out)
    os.makedirs(out, exist_ok=True)
    uid = uuid.uuid4().hex[:8]
    work = os.path.join(lab.HERE, "work", uid)
    os.makedirs(work)
    cfgp = os.path.join(work, "cfg.json")
    open(cfgp, "w").write(json.dumps({"seconds": a.seconds, "players": a.players, "shots": []}))
    place = os.path.join(work, "lab.rbxl")
    r = subprocess.run([lab.LUNE, "run", os.path.join(lab.HERE, "inject.luau"), os.path.abspath(a.place), place, lab.HERE, cfgp, os.path.abspath(a.driver) if a.driver != "-" else "-", "-"], capture_output=True, text=True)
    if r.returncode:
        raise SystemExit(r.stderr[-800:])

    ours, stop, leaked = {}, threading.Event(), []
    threading.Thread(target=guard, args=(ours, stop, leaked), daemon=True).start()
    name = "rbxmp-" + uid
    desk = u.CreateDesktopW(name, None, None, 0, 0x10000000, None)
    if not desk or not u.SetThreadDesktop(desk):
        raise SystemExit("could not create the hidden desktop; refusing to open Studio on the visible one")
    s = SI()
    s.cb = ctypes.sizeof(s)
    s.lpDesktop = "winsta0\\" + name
    p = PI()
    cmd = f'"{lab.STUDIO}" --task RunScript --localPlaceFile "{place}" --runScriptFile "{os.path.join(lab.HERE, "mp_edit.luau")}"'
    gate = lab.StartGate()
    try:
        lab.check_signed_in()
    except SystemExit:
        gate.release()
        stop.set()
        shutil.rmtree(work, ignore_errors=True)
        raise
    t0 = time.time()
    if not k.CreateProcessW(None, ctypes.create_unicode_buffer(cmd), None, None, False, 0x4200, None, None, ctypes.byref(s), ctypes.byref(p)):
        raise ctypes.WinError(ctypes.get_last_error())
    ours[p.pid] = psutil.Process(p.pid).create_time()
    first, shot, tick = None, 0, 0
    pulse = threading.Event()
    try:
        # Bounded by seconds + 60; polls every 0.1 s so a new child is guarded as soon as it exists.
        for _ in range(int((a.seconds + 60) * 10)):
            pulse.wait(0.1)
            if leaked:
                break
            tick += 1
            # The test server and the players sign in too, so the gate stays shut until they are all up.
            if gate.f and (time.time() - t0 > 60 or first and time.time() - first > 4):
                gate.release()
            if not first and tick % 20 == 0 and login_page(uid, t0):
                lab.mark_signed_out()
                print("mp: " + lab.NOT_RUN + "Roblox Studio is signed out. Only the owner can sign in. Do not retry in a loop.")
                raise SystemExit(3)
            for q in tree(p.pid):
                try:
                    if q.pid not in ours:
                        ours[q.pid] = q.create_time()
                        q.nice(psutil.BELOW_NORMAL_PRIORITY_CLASS)
                        print(f"{time.time() - t0:.1f}s child {q.pid} {q.name()} {' '.join(q.cmdline())[-260:]}")
                except psutil.Error:
                    pass
            studios = sum(1 for q in tree(p.pid) if "studio" in q.name().lower())
            if first is None and studios > a.players:
                first = time.time()
            if first and shot < 2 and time.time() - first > a.seconds * (0.5 if shot == 0 else 0.92):
                shot += 1
                for h in lab.windows(desk):
                    pid = w.DWORD()
                    u.GetWindowThreadProcessId(h, ctypes.byref(pid))
                    if u.IsWindowVisible(h) and lab.rect(h)[2] > 400:
                        im = lab.grab(h)
                        if im:
                            im.save(os.path.join(out, f"s{shot}-{pid.value}.jpg"), quality=88)
                            print("window", pid.value, lab.text(h)[:80], im.size)
            if first and time.time() - first > a.seconds:
                break
    finally:
        kill(ours)
        stop.set()
        gate.release()
    if not first:
        print("mp: " + lab.NOT_RUN + "the test server and players never started")
    print("windows that reached the visible desktop:", leaked)
    pulse.wait(1)
    for f in glob.glob(os.path.join(lab.LOGS, "*_Studio_*_last.log")):
        if os.path.getmtime(f) >= t0 - 1:
            t = open(f, encoding="utf8", errors="ignore").read()
            if uid in t:
                shutil.copy(f, out)
                game = re.findall(r"^\S+?,[\d.]+,\w+,\d+,?(\w*) \[FLog::Creator\w+\] (.*)", t, re.M)
                bad = [x for c, x in game if c in ("Error", "Warning") and "StyleRule" not in x and "[Roblox][" not in x]
                print("LOG", os.path.basename(f)[-18:], "errors/warnings:", len(bad))
                for x in [x for c, x in game if "ready" in x or "LAB_MP" in x][-8:] + bad[:12]:
                    print("   ", x[:260])
    shutil.rmtree(work, ignore_errors=True)
    if not first:
        raise SystemExit(3)


lab.check_signed_in()
with lab.Slot():
    main()
