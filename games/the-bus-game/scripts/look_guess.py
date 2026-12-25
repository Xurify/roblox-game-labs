"""What a softer light would make of a real picture of the game, before anybody can see it: python scripts/look_guess.py <picture> [out.jpg]
Takes the old contrast off, lifts what lies in the shadow as far as the light from everywhere was raised, puts the new contrast on.
A guess: a picture does not say which light a dot got. Look_measure measures it the same way"""
import sys
import numpy as np
from PIL import Image
OLD, NEW = 1.09 * 1.06, 1 + 0.09 * 0.5  # contrast of the landscape and of Moments/Mood, before and now
LIFT, LAMPS = np.array([1.34, 1.30, 1.0]), 0.86  # ambient light now / before on the hill; how strong lamps are now
a = np.asarray(Image.open(sys.argv[1]).convert("RGB").resize((960, 540))).astype(float) / 255
x = np.clip((a - 0.5) / OLD + 0.5, 0, 1) ** 2.2
L = (x @ [.2126, .7152, .0722])[..., None]
k = np.clip(1 - L / 0.22, 0, 1)  # 1 = in the shadow, 0 = lit
bright = np.clip((L - 0.22) / 0.4, 0, 1)
y = np.clip(x * (1 + (LIFT - 1) * k) * (1 - (1 - LAMPS) * bright), 0, 1) ** (1 / 2.2)
y = np.clip((y - 0.5) * NEW + 0.5, 0, 1)
def say(name, p):
    p = p * 255; l = p @ [.2126, .7152, .0722]
    print(f"{name:7} black {100 * (l < 25).mean():4.1f}%  blown {100 * (p.max(2) >= 250).mean():4.1f}%  mean {l.mean():3.0f}")
say("before", a); say("guess", y)
if len(sys.argv) > 2:
    Image.fromarray((y * 255).astype("uint8")).save(sys.argv[2], quality=90)
