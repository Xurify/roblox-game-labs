"""Pictures of the two test players. mp.py cannot photograph them, so every client takes its own
(CaptureService) and this script fetches them while the players still run.
  python -u lab/mp.py ... | python -u games/smaller/lab/pictures.py <out>
"""
import glob
import os
import re
import sys
import threading

from PIL import Image

out = sys.argv[1]
caps = os.path.expandvars(r"%LOCALAPPDATA%\Roblox\tmp-capture-storage")
players, done, stop = {}, {}, threading.Event()


def fetch():
    while not stop.wait(0.5):
        for pid, n in list(players.items()):
            for f in glob.glob(os.path.join(caps, f"wob-{pid}*")):
                try:
                    size = os.path.getsize(f)
                    if done.get(f) == size:
                        continue
                    im = Image.open(f)
                    im.convert("RGB").save(os.path.join(out, f"player{n}-{int(f[-6:]):03d}.jpg"), quality=90)
                    done[f] = size
                except OSError:
                    pass  # still being written, the next round gets it


threading.Thread(target=fetch, daemon=True).start()
for line in sys.stdin:
    m = re.search(r"child (\d+) RobloxStudioBeta.*StudioPlayer_(\d)", line)
    if m:
        players[m[1]] = int(m[2]) + 1
    print(line, end="", flush=True)
stop.set()
print(len(done), "pictures")
