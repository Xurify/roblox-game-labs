"""The cut. 1 beat = one sway of the game's dance (2 pi / 11 s = 0.571 s, 105 a minute): every cut and every doll is on the beat.

(shot in film/Shots, beats, first second of the film used, words [(text, from beat, to beat, x, y, size)], punch)
Words: Gemini 4 Neon, words.md. punch = the picture comes in 4 % too large and settles, for the fast cuts."""
import math
BEAT, FPS = 2 * math.pi / 11, 60
CUTS = [
    ("door",    8, 0, [("Get the kid out.", 2, 7.4, 110, 930, 96)], 0),
    ("find",    4, 0, [], 0),
    ("you",     4, 0, [], 0),
    ("doll",    8, 0, [("Your doll copies every step.", 3.6, 7.8, 110, 930, 96)], 0),
    ("many",    4, 0, [("Don't bump into yourself.", .5, 3.9, 110, 160, 96)], 0),
    ("behind",  4, 0, [], 0),
    ("doors",   8, 0, [("Only one door is real.", 3.5, 7.8, 110, 940, 96)], 0),
    ("mirrors", 3, 0, [], 1),
    ("sofias",  4, 0, [("One Sofia is real.", .3, 3.9, 110, 940, 96)], 1),
    ("train",   3, 0, [], 1),
    ("ceiling", 3, 0, [], 1),
    ("dark",    3, 0, [], 1),
    ("hand",    4, 0, [], 1),
    ("giant",   4, 0, [], 1),
    ("dance",   8, 0, [("They copy that too.", 4.2, 7.8, 110, 150, 96)], 0),
    ("title",  12, 0, [("The Way You Came", .5, 8, 130, 235, 190), ("10 nights, 1-4 players", 1.5, 7.9, 1010, 420, 66)], 0),
]
def starts():
    b, out = 0, {}
    for c in CUTS: out[c[0]] = b; b += c[1]
    return out, b
