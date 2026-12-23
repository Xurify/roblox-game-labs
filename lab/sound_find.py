"""Finds recordings in Roblox's free audio library, one creator only. Read-only, no login.
python lab/sound_find.py [--creator 7462895450] [--max 8] [--longest 6] "metal whomp" "cannon fire" ...
7462895450 is ProSoundEffects, 1750... see --creator for others."""
import argparse, json, re, urllib.parse, urllib.request
from concurrent.futures import ThreadPoolExecutor

ap = argparse.ArgumentParser()
ap.add_argument("words", nargs="+")
ap.add_argument("--creator", default="7462895450")
ap.add_argument("--max", type=int, default=8)
ap.add_argument("--longest", type=float, default=9999)
ap.add_argument("--shortest", type=float, default=0)
a = ap.parse_args()
API = "https://apis.roblox.com/toolbox-service/v1/"


def get(url):
    return json.load(urllib.request.urlopen(url, timeout=20))


def find(words):
    q = urllib.parse.urlencode({"limit": 30, "keyword": words, "creatorTargetId": a.creator, "creatorType": 1})
    ids = [str(d["id"]) for d in get(API + "marketplace/3?" + q)["data"]]
    if not ids:
        return []
    return get(API + "items/details?assetIds=" + ",".join(ids))["data"]


with ThreadPoolExecutor(4) as pool:
    for words, rows in zip(a.words, pool.map(find, a.words)):
        print("##", words)
        n = 0
        for d in rows:
            s = d["asset"]
            m = re.search(r"Duration: ([\d.]+)", s.get("description") or "")
            long = float(m[1]) if m else s.get("duration") or 0
            if a.shortest <= long <= a.longest and n < a.max:
                n += 1
                text = (s.get("description") or "").split("\n")[0]
                print(s["id"], f"{long:g}s", s["name"].replace(" (SFX)", ""), "|", text[:110], "" if d["creator"]["id"] == 7462895450 else d["creator"]["name"])
