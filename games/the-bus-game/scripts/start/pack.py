"""pack.py: packs the finished pictures of the start so that they can travel in our own files (src/shared/Sim/Photo.luau unpacks them).
  pip install pillow numpy zstandard
  python scripts/start/pack.py            all of them: src/shared/Pictures/*.txt and src/first/Evening*.txt
Roblox allows 200,000 characters in one StringValue, so every picture has to stay below that."""
import base64, struct, sys
from pathlib import Path
import numpy as np, zstandard
from PIL import Image

root = Path(__file__).resolve().parent.parent.parent
panels = root / "docs/pictures/start/panels"
LIMIT = 200_000
# the tables of the JPEG standard (ITU T.81, annex K)
LIGHT = np.array([16,11,10,16,24,40,51,61,12,12,14,19,26,58,60,55,14,13,16,24,40,57,69,56,14,17,22,29,51,87,80,62,18,22,37,56,68,109,103,77,24,35,55,64,81,104,113,92,49,64,78,87,103,121,120,101,72,92,95,98,112,100,103,99]).reshape(8, 8)
COLOUR = np.array([17,18,24,47,99,99,99,99,18,21,26,66,99,99,99,99,24,26,56,99,99,99,99,99,47,66,99,99,99,99,99,99] + [99] * 32).reshape(8, 8)
WAVE = np.array([[(np.sqrt(1 / 8) if u == 0 else 0.5) * np.cos((2 * x + 1) * u * np.pi / 16) for x in range(8)] for u in range(8)])
ZIGZAG = sorted(range(64), key=lambda i: (i // 8 + i % 8, i % 8 if (i // 8 + i % 8) % 2 == 0 else i // 8))


def scaled(table, quality):
    k = 5000 / quality if quality < 50 else 200 - 2 * quality
    return np.clip((table * k + 50) // 100, 1, 255).astype(int)


def plane(p, table):
    h, w = p.shape
    b = p.reshape(h // 8, 8, w // 8, 8).transpose(0, 2, 1, 3) - 128.0
    c = np.rint(np.einsum("ux,abxy,vy->abuv", WAVE, b, WAVE) / table).astype(int).reshape(-1, 64)[:, ZIGZAG]
    mean = np.diff(c[:, 0], prepend=0)
    low = mean & 255
    high = (mean - low) >> 8
    rest = np.clip(c[:, 1:], -127, 127).astype(np.int8).T
    return low.astype(np.uint8).tobytes() + high.astype(np.int8).tobytes() + rest.tobytes()


def pack(image, w, h, quality):
    assert w % 16 == 0 and h % 16 == 0
    a = np.asarray(image.convert("RGB").resize((w, h), Image.LANCZOS)).astype(float)
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    y = 0.299 * r + 0.587 * g + 0.114 * b
    half = lambda p: p.reshape(h // 2, 2, w // 2, 2).mean((1, 3))
    ql, qc = scaled(LIGHT, quality), scaled(COLOUR, quality)
    raw = struct.pack("<BBHHH", 1, 3, w, h, 0)
    raw += bytes(ql.reshape(64)[ZIGZAG].astype(np.uint8)) + bytes(qc.reshape(64)[ZIGZAG].astype(np.uint8))
    raw += plane(y, ql) + plane(half((b - y) / 1.772 + 128), qc) + plane(half((r - y) / 1.402 + 128), qc)
    return base64.b64encode(zstandard.ZstdCompressor(level=22).compress(raw)).decode()


def write(path, text):
    assert len(text) < LIMIT, f"{path.name}: {len(text)} characters"
    path.write_text(text, encoding="ascii", newline="\n")
    print(f"{path.name}: {len(text)} characters")
    return len(text)


# size of each kind: wide and phone fill the open panel, slim a narrow one
KINDS = {"wide": (624, 768, 85), "slim": (208, 864, 85), "phone": (544, 512, 80)}
def trips():
    """the small paintings of the trips (scripts/outside/paintings): python scripts/start/pack.py trips"""
    for f in sorted((root / "docs/pictures/paintings").glob("*.jpg")):
        if f.stem == "sheet":
            continue
        write(root / "src/shared/Pictures" / f"trip_{f.stem}.txt", pack(Image.open(f), 384, 384, 82))


if __name__ == "__main__" and sys.argv[1:] == ["trips"]:
    trips()
elif __name__ == "__main__":
    out, total = root / "src/shared/Pictures", 0
    out.mkdir(exist_ok=True)
    for stage in range(5):
        for kind, (w, h, quality) in KINDS.items():
            total += write(out / f"stage{stage + 1}_{kind}.txt", pack(Image.open(panels / f"{stage}-{kind}.jpg"), w, h, quality))
    # the evening behind the title, in two halves: one picture may be 1024 wide at most, one StringValue 200,000 long
    evening = Image.open(root / "docs/pictures/start/evening.jpg").resize((1280, 720), Image.LANCZOS)
    for i in range(2):
        write(root / f"src/first/Evening{i + 1}.txt", pack(evening.crop((i * 640, 0, i * 640 + 640, 720)), 640, 720, 86))
    print(f"together: {total} characters")
