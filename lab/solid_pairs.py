"""Runs lab/solid_looks.luau on a before .rbxl and an after .rbxl and writes side-by-side JPEG pairs (<300 KB each).

Usage:
  python lab/solid_pairs.py --before BASE.rbxl --after AFTER.rbxl --out DIR [--pic-dir DIR]
"""
import argparse, os, subprocess, sys
from PIL import Image, ImageDraw

HERE = os.path.dirname(os.path.abspath(__file__))
SHOTS = ["workshop_arrival", "workshop_hall", "workshop_office", "hill_road", "hill_side", "hill_cat", "low_road", "river_road"]


def shoot(place, out):
    os.makedirs(out, exist_ok=True)
    for f in os.listdir(out):
        if f.endswith(".jpg") or f == "output.log":
            os.remove(os.path.join(out, f))
    cmd = [sys.executable, os.path.join(HERE, "lab.py"), os.path.abspath(place), os.path.abspath(out), "--driver", os.path.join(HERE, "solid_looks.luau"), "--seconds", "140"]
    subprocess.run(cmd, text=True, encoding="utf8", errors="replace", timeout=400)


def save_under_limit(im, path, limit=290000):
    for q in (84, 76, 68, 60, 52, 44):
        im.save(path, format="JPEG", quality=q, optimize=True)
        if os.path.getsize(path) <= limit:
            return os.path.getsize(path)
    return os.path.getsize(path)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--before", required=True)
    ap.add_argument("--after", required=True)
    ap.add_argument("--out", required=True)
    ap.add_argument("--pic-dir", default="")
    ap.add_argument("--skip-before", action="store_true")
    ap.add_argument("--skip-after", action="store_true")
    a = ap.parse_args()
    b_dir = os.path.join(a.out, "before")
    a_dir = os.path.join(a.out, "after")
    if not a.skip_before:
        shoot(a.before, b_dir)
    if not a.skip_after:
        shoot(a.after, a_dir)
    out_pics = a.pic_dir or os.path.join(a.out, "pairs")
    os.makedirs(out_pics, exist_ok=True)
    W, H = 640, 360
    for name in SHOTS:
        bp, apth = os.path.join(b_dir, name + ".jpg"), os.path.join(a_dir, name + ".jpg")
        if os.path.exists(bp) and os.path.exists(apth):
            canvas = Image.new("RGB", (W * 2 + 6, H + 22), (24, 24, 28))
            d = ImageDraw.Draw(canvas)
            d.text((6, 4), f"{name}  |  left: before  |  right: after", fill=(240, 240, 240))
            canvas.paste(Image.open(bp).convert("RGB").resize((W, H), Image.LANCZOS), (0, 22))
            canvas.paste(Image.open(apth).convert("RGB").resize((W, H), Image.LANCZOS), (W + 6, 22))
            dst = os.path.join(out_pics, f"{name}.jpg")
            sz = save_under_limit(canvas, dst)
            print(f"pair {name}.jpg -> {sz // 1024} KB")
        else:
            print(f"missing {name}: before={os.path.exists(bp)} after={os.path.exists(apth)}")


if __name__ == "__main__":
    main()
