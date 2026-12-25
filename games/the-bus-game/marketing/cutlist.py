"""The cut list. One line per shot; 1 beat = 0.625 s (96 bpm), every cut lands on a beat.

(beats, film, film start s, still, still move, words, where the words stand)
film: name under lab/out, without .mp4. Used when it exists and can be read, else the still moves slowly.
still move: centre x, centre y, zoom at the start -> the same at the end (0..1 of the picture, zoom 1 = whole).
where: x, y of the middle left edge of the words, in 1920x1080 pixels. A ninth value (x, y, zoom) crops a film: 0, 0 is its top left corner.
Beats must add up to 54.
"""
SCENES = "games/the-bus-game/docs/pictures/scenes/"
MINE = "games/the-bus-game/marketing/source/"
CUTS = [
    (4, "film-town/town-front", 0.8, "lab/out/dock/school-a.jpg", (.45, .50, 1.08, .56, .50, 1.16), "Bring the kids home.", (110, 170)),
    (4, "film-town/school2-inside", 2.4, MINE + "inside-fox.png", (.50, .50, 1.0, .66, .60, 1.25), "Before the storm.", (110, 950)),
    (4, "", 0, SCENES + "cards.jpg", (.52, .50, 1.05, .55, .56, 1.2), "Check every bus card.", (110, 130)),
    (4, "", 0, SCENES + "fake.jpg", (.45, .50, 1.15, .40, .52, 1.05), "Some are fake.", (110, 130)),
    (4, "film-bear/bear-wakes2", 2.6, MINE + "bear-awake.png", (.50, .50, 1.0, .47, .42, 1.12), "", (0, 0)),
    (8, "film-bear/bear-near1", 0, MINE + "bear-awake.png", (.50, .50, 1.0, .47, .42, 1.12), "The storm is awake.", (110, 960)),
    (3, "", 0, "lab/out/dive/dive2-a.jpg", (.42, .52, 1.05, .50, .52, 1.15), "Road gone? Sail.", (110, 940)),
    (3, "", 0, SCENES + "boat-lantern.jpg", (.50, .50, 1.03, .58, .54, 1.14), "", (0, 0)),
    (3, "film-dive/dive-front2", 2.3, "lab/out/dive/divestop2-a.jpg", (.60, .50, 1.05, .62, .55, 1.15), "Dive.", (110, 930)),
    (3, "film-dive/dive-seat1", 0.8, "lab/out/dive/divestop2-b.jpg", (.50, .50, 1.12, .54, .50, 1.03), "", (0, 0)),
    (3, "film-sky/sky-front1", 0.1, "lab/out/blimp/blimp2-b.jpg", (.50, .55, 1.15, .50, .46, 1.05), "Fly.", (110, 930)),
    (3, "film-sky/sky-back2", 0.8, "lab/out/blimp/blimp2-c.jpg", (.50, .50, 1.12, .54, .48, 1.04), "", (0, 0)),
    (8, "film-town/town-back", 0, "lab/out/dive/dive2-c.jpg", (.50, .50, 1.0, .50, .50, 1.05), "END", (120, 170)),
]
