"""python make_pictures.py -> thumb-1..5.png, icon.png, wide.png, check-pictures.jpg. Each from one real game picture."""
from PIL import Image
import words
S = "games/the-bus-game/docs/pictures/scenes/"
# name, size, picture, centre x, centre y, zoom, words, x, y, letter size
PICS = [
    ("thumb-1", (1920, 1080), "lab/out/film-town/town-still-first-run.jpg", 0, .55, 1.6, "Bring the kids home.", 90, 970, 165),
    ("thumb-2", (1920, 1080), S + "cards.jpg", .5, .5, 1.0, "Some are\nfake.", 90, 800, 170),
    ("thumb-3", (1920, 1080), "lab/out/dive/divestop1-a.jpg", .5, .5, 1.0, "Sail flooded streets.", 90, 975, 170),
    ("thumb-4", (1920, 1080), "games/the-bus-game/marketing/source/fly-frame.png", .45, .45, 1.08, "Fly.", 1400, 890, 220),
    ("thumb-5", (1920, 1080), "games/the-bus-game/marketing/source/bear-frame.png", .5, .5, 1.0, "Outrun the storm.", 90, 975, 165),
    ("wide", (1500, 500), "lab/out/dock/school-a.jpg", .5, .55, 1.0, "TITLE", 70, 150, 170),
    ("icon", (512, 512), "lab/out/dock/school-a.jpg", .785, .58, 1.6, "", 0, 0, 0),
]
def cover(path, size, cx, cy, z):
    im = Image.open(words.source(path)).convert("RGB"); w, h = im.size; W, H = size
    s = max(W / w, H / h) * z; cw, ch = W / s, H / s
    x = min(max(cx * w - cw / 2, 0), w - cw); y = min(max(cy * h - ch / 2, 0), h - ch)
    return im.resize(size, Image.LANCZOS, box=(x, y, x + cw, y + ch))
def main():
    out = {}
    for name, size, path, cx, cy, z, text, x, y, fs in PICS:
        if not words.source(path).exists():
            if not (words.HERE / f"{name}.png").exists(): print(name, "waits for", path); continue
            print(name, "kept: its picture is gone,", path); out[name] = Image.open(words.HERE / f"{name}.png").convert("RGB"); continue
        im = cover(path, size, cx, cy, z)
        if text == "TITLE": words.title(im, x, y, fs)
        elif text:
            for i, line in enumerate(text.split("\n")): words.draw(im, line, x, y + int(i * fs * 1.02), fs)
        im.save(words.HERE / f"{name}.png"); out[name] = im
    s = Image.new("RGB", (2400, 1300), words.CREAM)
    for i in range(4): s.paste(out[f"thumb-{i+1}"].resize((780, 439)), (10 + i % 2 * 800, 10 + i // 2 * 450))
    if "thumb-5" in out: s.paste(out["thumb-5"].resize((780, 439)), (1610, 10))
    s.paste(out["wide"].resize((1050, 350)), (10, 920)); s.paste(out["icon"].resize((340, 340)), (1080, 920)); s.paste(out["icon"].resize((64, 64), Image.LANCZOS), (1450, 920))
    s.save(words.HERE / "check-pictures.jpg", quality=90)
main()
