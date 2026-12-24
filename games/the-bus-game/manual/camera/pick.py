"""The pictures the page uses: from the cut-outs and scenes in lab/out to manual/img.

  python manual/camera/pick.py [names ...]
"""
import os, sys
import numpy as np
import cv2
from PIL import Image
HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(os.path.dirname(HERE), "img")
LAB = os.path.join(HERE, "..", "..", "..", "..", "lab", "out")
# picture: where it lies, longest side, only the biggest piece
CUT = {
    "bus": ("cutS/lit_a", 1900), "bus-road": ("cutS/lit_b", 1900), "bus-front": ("cutS/lit_front", 1300), "bus-back": ("cutC2/bus_back", 1700),
    "bus-side": ("cutR/bus_right", 1900), "boat": ("cutS/lit_boat", 1900),
    "bear": ("cut/crew_bear", 1200), "goose": ("cut/crew_goose", 1200), "toad": ("cut/crew_toad", 1200),
    "badger": ("cut/crew_badger", 1200), "goat": ("cut/crew_goat", 1200), "goat-point": ("cut/crew_goat_point", 1200),
    "goose-blanket": ("cut/crew_goose_job", 1200), "toad-ext": ("cut/crew_toad_job", 1200), "badger-mop": ("cut/crew_badger_job", 1200),
    "bear-cocoa": ("cut/crew_bear_job", 1200),
    "hare-cheer": ("cutB/kid_hare_cheer", 900), "duck-cheer": ("cutB/kid_duckling_cheer", 900), "fox-cheer": ("cutB/kid_fox_cheer", 900),
    "fox-cold": ("cutB/want_cold_fox", 1000), "hedgehog-thirsty": ("cutB/want_thirsty_hedgehog", 1000),
    "duck-scared": ("cutB/want_scared_duckling", 1000), "fight": ("cutB/want_fight_1", 1100), "hedgehog": ("cutB/kid_hedgehog", 900),
    "mum-hare": ("cutE/grown_hare1", 1300), "fake": ("cutE/fake_stand", 1500), "fake-wave": ("cutE/fake_wave", 1500), "fake-ext": ("cutE/fake_ext2", 900),
    "caught": ("cutN/caught_side", 1500), "box": ("cutW/in_box", 1100), "pullup": ("cutM/pullup_3", 1500, True),
    "tree": ("cutT2/tree2_bus", 2200), "mud": ("cutN/mud1_front", 1700), "tyre": ("cutP/tyre_b14", 1700), "boil": ("cutP/boil_b26", 1700),
    "petrol": ("cutQ/petrol_pump", 1700), "house": ("cutQ/house_hares", 2600), "carry": ("cutR/carry_1", 1500),
    "lou": ("cutE/big_tortoise", 1500), "marge": ("cutE/big_marge", 1500), "boss": ("cutE/big_heron", 1700), "nikita": ("cutE/nikita_2", 1300),
    **{"part-" + p: ("cutC2/part2_" + p, 700) for p in ("horns", "lamps", "rack5", "cocoa2", "seats", "winch")},
    **{"wish-" + w: ("cutV/wish_" + w, 420) for w in ("cold", "thirsty", "scared", "fight")},
}
SCENE = {"storm": "sh-L/wave_b__s.jpg", "land": "sh-L/hill_1__s.jpg", "water": "sh-G/river_b1__s.jpg", "shop": "sh-G/shop_1__s.jpg"}

only = sys.argv[1:]
for name, (src, most, *big) in CUT.items():
    if only and name not in only:
        continue
    path = os.path.join(LAB, src + ".png")
    if not os.path.exists(path):
        print("not there yet:", name, src)
        continue
    im = Image.open(path).convert("RGBA")
    if big:
        a = np.array(im)
        n, lab, st, _ = cv2.connectedComponentsWithStats((a[..., 3] > 60).astype(np.uint8), connectivity=8)
        first = 1 + int(np.argmax(st[1:, 4]))
        a[..., 3] = a[..., 3] * cv2.dilate((lab == first).astype(np.uint8), np.ones((5, 5), np.uint8))
        im = Image.fromarray(a)
        im = im.crop(im.getchannel("A").point(lambda v: 255 * (v > 12)).getbbox())
    if name == "mud":  # a beam and a heron hang in the air here, what holds them is not in the picture
        a = np.array(im)
        h, w = a.shape[:2]
        y, x = np.mgrid[:h, :w] / np.array([h, w])[:, None, None]
        a[..., 3][((x < 0.42) & (y < 0.365 - 0.23 * x)) | ((x > 0.41) & (x < 0.6) & (y < 0.37))] = 0
        im = Image.fromarray(a)
    if name.startswith("part-"):  # these were taken in the dark workshop
        a = np.array(im).astype(np.float32)
        a[..., :3] = 255 * (a[..., :3] / 255) ** 0.72
        im = Image.fromarray(a.astype(np.uint8))
    if name.startswith("wish-"):  # the picture in the middle, without the border
        a = np.array(im)
        h, w = a.shape[:2]
        r = w * 0.372
        y, x = np.ogrid[:h, :w]
        a[..., 3] = np.clip(r - np.hypot(x - w * 0.495, y - w * 0.485), 0, 1) * 255
        im = Image.fromarray(a)
        im = im.crop(im.getchannel("A").getbbox())
    im.thumbnail((most, most), Image.LANCZOS)
    im.save(os.path.join(OUT, name + ".webp"), quality=86, method=5)
for name, src in SCENE.items():
    if only and name not in only:
        continue
    im = Image.open(os.path.join(LAB, src)).convert("RGB")
    im.crop((0, 62, im.width, im.height)).save(os.path.join(OUT, name + ".webp"), quality=84, method=5)
if not only or "mirror" in only:
    # what the glass shows, straightened; the page draws the frame
    im = cv2.imread(os.path.join(LAB, "sh-C", "mirror_1__fk.jpg"))
    glass = np.float32([[596, 333], [1868, 327], [1870, 803], [596, 764]])
    w, h = 1500, 560
    im = cv2.warpPerspective(im, cv2.getPerspectiveTransform(glass, np.float32([[0, 0], [w, 0], [w, h], [0, h]])), (w, h), flags=cv2.INTER_CUBIC)
    cv2.imwrite(os.path.join(OUT, "mirror.webp"), im, [cv2.IMWRITE_WEBP_QUALITY, 88])
if not only or "bus-deep" in only:
    # what is not in the game yet: the bus as a shape in deep water, only its lamps are bright
    a = np.array(Image.open(os.path.join(OUT, "bus-front.webp")).convert("RGBA")).astype(np.float32)
    light = a[..., :3].mean(axis=2, keepdims=True) / 255
    h, w = a.shape[:2]
    y, x = np.mgrid[:h, :w] / np.array([h, w])[:, None, None]
    lamp = np.maximum(*(np.clip((0.085 - np.hypot(x - c, (y - 0.807) * h / w)) / 0.012, 0, 1) for c in (0.234, 0.757)))[..., None]
    deep = np.array([13, 44, 104]) + light * np.array([26, 74, 128])
    a[..., :3] = deep * (1 - lamp) + a[..., :3] * lamp
    Image.fromarray(a.astype(np.uint8)).save(os.path.join(OUT, "bus-deep.webp"), quality=86, method=5)
