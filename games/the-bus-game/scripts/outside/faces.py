"""python3 scripts/outside/faces.py <faces.json> <folder>: each portrait with its cap as <folder>/<kid>.png, as Ui/Set.kid lays them."""
import base64, json, os, sys
from PIL import Image, ImageChops

data, out = json.load(open(sys.argv[1])), sys.argv[2]
os.makedirs(out, exist_ok=True)
K = 1.6


def image(q):
    raw = base64.b64decode(q["px"] + "==")[: q["w"] * q["h"] * 4]
    return Image.frombytes("RGBA", (q["w"], q["h"]), raw)


def tint(i, colour):
    c = tuple(int(colour[k : k + 2], 16) for k in (0, 2, 4)) + (255,)
    return ImageChops.multiply(i, Image.new("RGBA", i.size, c))


cap, band = image(data["cap"]), image(data["band"])
for q in data["faces"]:
    card = Image.new("RGBA", (int(120 * K), int(120 * K)), "#a9b8bd")
    card.alpha_composite(image(q["face"]))
    if q["cap"]:
        x, y, turn = q["cap"][:3]
        k = (q["cap"] + [1])[3] if len(q["cap"]) > 3 else 1
        whole = Image.alpha_composite(tint(cap, q["colour"]), tint(band, "FFF3DA"))
        whole = whole.resize((int(60 * k * K), int(40 * k * K)), Image.LANCZOS).rotate(-turn, expand=True, resample=Image.BICUBIC)
        card.alpha_composite(whole, (int(x * K - whole.width / 2), max(0, int((y - 4) * K - whole.height / 2))))
    card.convert("RGB").save(os.path.join(out, q["id"] + ".png"))
