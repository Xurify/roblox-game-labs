"""Multiplayer smoke test on the hidden desktop.

python mp.py <place.rbxl> <outdir> [--players 2] [--seconds 45] [--driver client.luau]

Starts a test server and N clients, saves every process's log and a picture of each window.
--driver: a module returning function(Lab) that every client runs. It has Lab.player and Lab.log, and no keys.
A guard thread stays on the visible desktop and kills this run's own processes if one of their windows shows up there.
"""
import argparse, ctypes, ctypes.wintypes as w, glob, json, os, re, shutil, subprocess, threading, time, uuid
from contextlib import ExitStack
import psutil
import lab
from lab import u, k, SI, PI

ap = argparse.ArgumentParser()
ap.add_argument("place")
ap.add_argument("out")
ap.add_argument("--players", type=int, default=2)
ap.add_argument("--seconds", type=float, default=45)
ap.add_argument("--driver", default="-")
ap.add_argument("--captures", action="store_true", help="collect client CaptureService LAB_CMD shots instead of blank Studio windows")
ap.add_argument("--release-editor", action="store_true", help="release this run's launcher once the test server starts")
ap.add_argument("--stagger", action="store_true", help="the place adds the last player from the running server")
a = ap.parse_args()
if a.stagger and a.players < 2:
    ap.error("--stagger needs at least two players")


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
    initial = a.players - int(a.stagger)
    open(cfgp, "w").write(json.dumps({"seconds": a.seconds, "players": initial, "shots": []}))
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
    root = p.pid
    first, all_up, shot, tick = None, None, 0, 0
    clients = set()
    frames = {}
    pulse = threading.Event()
    try:
        # Bounded by seconds + 60; polls every 0.1 s so a new child is guarded as soon as it exists.
        for _ in range(int((a.seconds + 60) * 10)):
            pulse.wait(0.1)
            if leaked:
                break
            tick += 1
            # The test server and the players sign in too, so the gate stays shut until they are all up.
            if gate.f and a.stagger and not all_up and time.time() - t0 > 120:
                raise SystemExit("mp: timed out waiting for the late client")
            if gate.f and ((not a.stagger and time.time() - t0 > 60) or all_up and time.time() - all_up > 4):
                gate.release()
            if not all_up and tick % 20 == 0 and login_page(uid, t0):
                lab.mark_signed_out()
                print("mp: " + lab.NOT_RUN + "Roblox Studio is signed out. Only the owner can sign in. Do not retry in a loop.")
                raise SystemExit(3)
            studios = 0
            for q in tree(root):
                try:
                    if q.name().lower() == "robloxstudiobeta.exe":
                        studios += 1
                        if (a.release_editor and root == p.pid and q.ppid() == root
                                and "StudioServer" in q.cmdline() and uid in " ".join(q.cmdline())):
                            root = q.pid
                            kill({p.pid: ours[p.pid]})
                            studios -= 1
                            print("mp: released editor, following server", root)
                    if q.pid not in ours:
                        ours[q.pid] = q.create_time()
                        q.nice(psutil.BELOW_NORMAL_PRIORITY_CLASS)
                        if q.name().lower() == "robloxstudiobeta.exe":
                            print(f"{time.time() - t0:.1f}s child {q.pid} {q.name()}")
                            if "StartClient" in q.cmdline():
                                clients.add(q.pid)
                except psutil.Error:
                    pass
            if first is None and studios >= initial + 1 + int(root == p.pid):
                first = time.time()
            if all_up is None and studios >= a.players + 1 + int(root == p.pid):
                all_up = time.time()
            if a.captures and tick % 10 == 0:
                # Studio evicts its oldest captures after a few seconds, even during play.
                for pid in clients:
                    for path in glob.glob(os.path.join(lab.CAPS, f"wob-{pid}0?????")):
                        key = (pid, int(path[-6:]))
                        if key in frames:
                            continue
                        try:
                            if os.path.getmtime(path) < t0:
                                continue
                            with lab.Image.open(path) as im:
                                dest = os.path.join(work, os.path.basename(path) + ".jpg")
                                im.convert("RGB").save(dest, quality=90)
                                frames[key] = dest
                        except OSError:
                            continue  # capture still being written
            if not a.captures and first and shot < 2 and time.time() - first > a.seconds * (0.5 if shot == 0 else 0.92):
                shot += 1
                for h in lab.windows(desk):
                    pid = w.DWORD()
                    u.GetWindowThreadProcessId(h, ctypes.byref(pid))
                    if pid.value in ours and u.IsWindowVisible(h) and lab.rect(h)[2] > 400:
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
    captured = set()
    for f in glob.glob(os.path.join(lab.LOGS, "*_Studio_*_last.log")):
        if os.path.getmtime(f) >= t0 - 1:
            t = open(f, encoding="utf8", errors="ignore").read()
            if uid in t:
                if a.captures:
                    # Retain Creator logs only. Startup command lines can include test connection tokens.
                    with open(os.path.join(out, os.path.basename(f)), "w", encoding="utf8") as log:
                        log.writelines(line for line in t.splitlines(True) if "[FLog::Creator" in line)
                    proc = re.search(r"Constructing UIThreadNotifier for process '(\d+)'", t)
                    if proc and int(proc[1]) in ours:
                        pid = int(proc[1])
                        saved = []
                        # rbxtemp:// IDs include other content. The on-disk capture counter starts at zero.
                        requests = re.findall(r"\] LAB_CMD shot ([\w.-]+) (\S+)", t)
                        for i, (name, _) in enumerate(requests):
                            path = frames.get((pid, i))
                            if path:
                                shutil.copy(path, os.path.join(out, name + ".jpg"))
                                saved.append(name)
                        if saved:
                            captured.add(pid)
                            print("mp: saved", len(saved), "pictures from", pid)
                            for path in glob.glob(os.path.join(lab.CAPS, f"wob-{pid}0?????")):
                                if os.path.getmtime(path) >= t0:
                                    os.remove(path)
                else:
                    shutil.copy(f, out)
                game = re.findall(r"^\S+?,[\d.]+,\w+,\d+,?(\w*) \[FLog::Creator\w+\] (.*)", t, re.M)
                bad = [x for c, x in game if c in ("Error", "Warning") and "StyleRule" not in x and "[Roblox][" not in x]
                print("LOG", os.path.basename(f)[-18:], "errors/warnings:", len(bad))
                for x in [x for c, x in game if "ready" in x or "LAB_MP" in x][-8:] + bad[:12]:
                    print("   ", x[:260])
    shutil.rmtree(work, ignore_errors=True)
    if leaked:
        raise SystemExit("mp: unexpected visible window")
    if not first:
        raise SystemExit(3)
    if a.captures and len(captured) != a.players:
        raise SystemExit("mp: missing client pictures")


lab.check_signed_in()
with ExitStack() as slots:
    for _ in range(1 + a.players if a.release_editor else 1):
        slots.enter_context(lab.Slot())
    main()
