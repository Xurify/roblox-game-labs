"""Draws nights from above: lune run scripts/map out.json 1 2 3 && python scripts/map.py out.json out.png"""
import json, sys
from PIL import Image, ImageDraw, ImageFont
nights = json.load(open(sys.argv[1], encoding="utf8"))
K = 5
font = ImageFont.truetype("arial.ttf", 13)
tiles = []
for h in nights:
    xs = [r["x"] for r in h["rooms"]] + [r["x"] + r["w"] for r in h["rooms"]]
    zs = [r["z"] + r["d"] for r in h["rooms"]]
    x0, x1, z1 = min(xs) * 10 - 8, max(xs) * 10 + 8, max(zs) * 10 + 8
    W, H = int((x1 - x0) * K), int((z1 + 16) * K) + 24
    im = Image.new("RGB", (W, H), "#20283c")
    g = ImageDraw.Draw(im)
    P = lambda x, z: ((x - x0) * K, (z1 - z) * K + 24)
    def box(cx, cz, w, d, **k):
        a, b = P(cx - w / 2, cz + d / 2), P(cx + w / 2, cz - d / 2)
        g.rectangle([a, b], **k)
    for r in h["rooms"]:
        fill = {"court": "#3f6b4a", "hall": "#6b5a4c", "entry": "#8a7a5a"}.get(r["kind"], "#7d6f88")
        if r["id"] == h["person"]["room"]: fill = "#4f8f86"
        box((r["x"] + r["w"] / 2) * 10, (r["z"] + r["d"] / 2) * 10, r["w"] * 10, r["d"] * 10, fill=fill, outline="#f0e8d8", width=3)
        g.text((P(r["x"] * 10 + 1, (r["z"] + r["d"]) * 10 - 0.5)), r["kind"], fill="#cfc6b8", font=font)
        for it in r["items"] or []:
            s = h["items"][it["what"]]
            w, d = (s["w"], s["d"]) if it["face"] % 2 == 0 else (s["d"], s["w"])
            box(it["x"], it["z"], w, d, fill="#a08a70" if s["h"] < 5 else "#5a4636")
    for b in h["blocks"] or []:
        box(b["x"], b["z"], b["w"], b["d"], fill="#3a2a20", outline="#8a6a4a")
    for d in h["doors"]:
        wd = 9 if d["style"] == "open" else 6
        box(d["x"], d["z"], 1.2 if d["nx"] else wd, 1.2 if d["nz"] else wd, fill="#6b5a4c")
    for w in h["windows"] or []:
        box(w["x"], w["z"], 6 if w["face"] % 2 == 0 else 1, 1 if w["face"] % 2 == 0 else 6, fill="#9fdcff" if w["court"] else "#4a7a9a")
    for l in h["lamps"] or []:
        box(l["x"], l["z"], 1, 1, fill="#ffe08a")
    pts = [P(p["x"], p["z"]) for p in h["route"]]
    g.line(pts, fill=h["colour"], width=4)
    for b in h["buttons"] or []: box(b["x"], b["z"], 1, 1, fill="#f0c040")
    for b in h["treasures"] or []: box(b["x"], b["z"], 2.4, 2.4, fill="#ffd700", outline="#000000")
    for b in h["traps"] or []: box(b["x"], b["z"], 2.4, 2.4, fill="#ff5fd0", outline="#000000")
    if h.get("lever"): box(h["lever"]["x"], h["lever"]["z"], 3, 3, fill="#ffa000", outline="#000000")
    if h.get("gate"):
        a = h["gate"]; box(a["x"], a["z"], 1.6 if a["nx"] else 8, 1.6 if a["nz"] else 8, fill="#ff9000")
    for m in h["meets"] or []:
        x, y = P(m["x"], m["z"]); g.ellipse([x - 9, y - 9, x + 9, y + 9], outline="#ff4040", width=3); g.text((x + 10, y - 7), str(m["k"]), fill="#ff8080", font=font)
    p = P(h["person"]["x"], h["person"]["z"]); g.ellipse([p[0] - 7, p[1] - 7, p[0] + 7, p[1] + 7], fill=h["colour"], outline="#000000")
    p = P(h["start"]["x"], h["start"]["z"]); g.ellipse([p[0] - 6, p[1] - 6, p[0] + 6, p[1] + 6], fill="#ffffff")
    g.text((6, 4), f'night {h["night"]} {h["name"]} seed {h["seed"]} length {h["length"]:.0f} most {h["most"]} goal {h["goal"]} dark {h["dark"]}', fill="#ffffff", font=font)
    tiles.append(im)
cols = 1 if len(tiles) == 1 else 2 if len(tiles) < 5 else 3
rows = [tiles[i:i + cols] for i in range(0, len(tiles), cols)]
W = max(sum(t.width + 10 for t in r) for r in rows); H = sum(max(t.height for t in r) + 10 for r in rows)
sheet = Image.new("RGB", (W, H), "#101010"); y = 0
for r in rows:
    x = 0
    for t in r: sheet.paste(t, (x, y)); x += t.width + 10
    y += max(t.height for t in r) + 10
k = min(1, 1900 / sheet.width)
sheet.resize((int(sheet.width * k), int(sheet.height * k))).save(sys.argv[2])
