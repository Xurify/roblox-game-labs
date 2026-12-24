"""The pictures the page uses: from the cut-outs and scenes in lab/out to manual/img.

  python manual/camera/pick.py [names ...]
"""
import os, sys
import numpy as np
import cv2
from PIL import Image
HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(os.path.dirname(HERE), "img")
GAME = os.path.dirname(os.path.dirname(HERE))
LAB = os.path.join(HERE, "..", "..", "..", "..", "lab", "out")
DOCS = os.path.join(GAME, "docs", "pictures")

# picture: where it lies (relative to LAB), longest side, optional only-biggest-piece flag
CUT = {
    "bus": ("cutS/lit_a", 1900), "bus-road": ("cutS/lit_b", 1900), "bus-front": ("cutS/lit_front", 1300), "bus-back": ("cutC2/bus_back", 1700),
    "bus-side": ("cutR/bus_right", 1900), "boat": ("cutS/lit_boat", 1900),
    "bear": ("cutArms/crew_bear", 1200), "goose": ("cutArms/crew_goose", 1200), "toad": ("cutArms/crew_toad", 1200),
    "badger": ("cutArms/crew_badger", 1200), "goat-point": ("cutArms/crew_goat_point", 1200),
    "goose-blanket": ("cutArms/crew_goose_job", 1200), "toad-ext": ("cutArms/crew_toad_job", 1200),
    "badger-mop": ("cutArms/crew_badger_job", 900), "bear-cocoa": ("cutArms/crew_bear_job", 900),
    "hare-cheer": ("cutArms/kid_hare_cheer", 900), "duck-cheer": ("cutArms/kid_duckling_cheer", 900), "fox-cheer": ("cutArms/kid_fox_cheer", 900),
    "kid-hare": ("cutArms/kid_hare", 800), "kid-fox": ("cutArms/kid_fox", 800), "kid-hedgehog": ("cutArms/kid_hedgehog", 800), "kid-duckling": ("cutArms/kid_duckling", 800),
    "kid-asleep": ("cutArms/want_asleep_fox", 800), "kid-frozen": ("cutArms/frozen", 800), "kid-packed": ("cutArms/packed", 800), "kid-ghost": ("cut/ghost_lamp", 800),
    "fox-cold": ("cutArms/want_cold_fox", 1000), "hedgehog-thirsty": ("cutArms/want_thirsty_hedgehog", 1000),
    "duck-scared": ("cutArms/want_scared_duckling", 1000), "fight": ("cutArms/want_fight_1", 1100), "hedgehog": ("cutArms/kid_hedgehog", 900),
    "mum-hare": ("cutArms/grown_hare1", 1300), "fake": ("cutE/fake_stand", 1500), "fake-ext": ("cutE/fake_ext2", 900),
    "caught": ("cutN/caught_side", 1500), "box": ("cutW/in_box", 1100), "pullup": ("cutM/pullup_3", 1500, True), "ball": ("cutM/ball_bear", 900),
    "cocoa-station": ("cutW/in_cocoa", 900), "rack": ("cutW/in_rack", 900), "jar": ("cutNew/in_jar", 800),
    "tree": ("cutT2/tree2_bus", 2200), "mud": ("cutMud2/mud2B", 1700), "tyre": ("cutP/tyre_b14", 1700), "boil": ("cutP/boil_b26", 1700),
    "fix-door": ("cutNew/fix_door", 1000), "fix-lamps": ("cutNew/fix_lamps", 1000),
    "petrol": ("cutQ/petrol_pump", 1700), "house": ("cutQ/house_hares", 2600),
    "house-shelter": ("cutQ/house_shelter", 1200), "house-school": ("cutQ/house_school", 1200), "house-lantern": ("cutQ/house_lantern", 1200),
    "carry": ("cutArms/carry_left_1", 1500),
    "lou": ("cutArms/big_tortoise", 1500), "marge": ("cutArms/big_marge", 1500), "boss": ("cutArms/big_heron", 1700),
    "nikita": ("cutArms/nikita_2", 1300), "mole": ("cutArms/big_mole", 1000), "teacher": ("cutArms/big_teacher", 1000),
    **{"part-" + p: ("cutC2/part2_" + p, 700) for p in ("bell", "thermos", "paint", "rack5", "curtains", "horns", "rackfan", "lamps", "rackup", "cocoa2", "seats", "winch", "door")},
    **{"wish-" + w: ("cutV/wish_" + w, 420) for w in ("cold", "thirsty", "scared", "fight")},
}
# full pictures from LAB: where they lie, and normalized or pixel crop (left, top, right, bottom)
SCENE = {
    "storm": ("sh-X/wave_e__s.jpg", (320, 0, 2230, 832)),
    "storm-tall": ("sh-X/wave_g__st.jpg", (0, 440, 832, 1850)),
    "dng-fire": ("sh-new/dng_fire__s.jpg", (0.08, 0.08, 0.96, 0.98)),
    "dng-tapper": ("sh-new/dng_tapper__s.jpg", (0.06, 0.08, 0.94, 0.98)),
    "dng-hitch": ("show/the-bus-game/hitch-face.jpg", (0.20, 0.05, 0.84, 0.96)),
}
# real in-game captures from docs/pictures (normalized crops)
DOC_SCENE = {
    "card-check": ("words/02-after-desktop-stop-card.jpg", (0.14, 0.14, 0.90, 0.96)),
    "shift-review": ("words/09-after-desktop-ticket.jpg", (0.01, 0.115, 0.96, 0.94)),
    "workshop": ("solid/workshop_arrival.jpg", (0.55, 0.09, 1.00, 0.98)),
    "river": ("solid/river_road.jpg", (0.55, 0.09, 1.00, 0.98)),
}

def crop_box(im, box):
    w, h = im.size
    if all(isinstance(v, float) and v <= 1.0 for v in box):
        return (int(box[0] * w), int(box[1] * h), int(box[2] * w), int(box[3] * h))
    return box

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
    if name == "jar":  # isolate the candy jar from the cactus on the left and toy bus on the right
        w, h = im.size
        im = im.crop((int(w * 0.30), 0, int(w * 0.69), h))
        bbox = im.getchannel("A").point(lambda v: 255 * (v > 12)).getbbox()
        if bbox:
            im = im.crop(bbox)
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
for name, (src, box) in SCENE.items():
    if only and name not in only:
        continue
    path = os.path.join(LAB, src)
    if not os.path.exists(path):
        print("not there yet:", name, src)
        continue
    im = Image.open(path).convert("RGB")
    if src.endswith("__st.jpg"):
        im = im.rotate(90, expand=True)
    im = im.crop(crop_box(im, box))
    im.thumbnail((1400, 1400), Image.LANCZOS)
    im.save(os.path.join(OUT, name + ".webp"), quality=86, method=5)
for name, (src, box) in DOC_SCENE.items():
    if only and name not in only:
        continue
    path = os.path.join(DOCS, src)
    if not os.path.exists(path):
        print("not there yet:", name, src)
        continue
    im = Image.open(path).convert("RGB")
    im = im.crop(crop_box(im, box))
    im.thumbnail((1400, 1400), Image.LANCZOS)
    im.save(os.path.join(OUT, name + ".webp"), quality=86, method=5)
if not only or "mirror" in only:
    # what the glass shows, straightened; the page draws the frame
    im = cv2.imread(os.path.join(LAB, "sh-C", "mirror_1__fk.jpg"))
    glass = np.float32([[596, 333], [1868, 327], [1870, 803], [596, 764]])
    w, h = 1500, 560
    im = cv2.warpPerspective(im, cv2.getPerspectiveTransform(glass, np.float32([[0, 0], [w, 0], [w, h], [0, h]])), (w, h), flags=cv2.INTER_CUBIC)
    cv2.imwrite(os.path.join(OUT, "mirror.webp"), im, [cv2.IMWRITE_WEBP_QUALITY, 88])
