# See the kids without Roblox Studio

`draw.luau` runs the game's own `Folk` under Lune: the real poses, springs and faces, not a copy of them. `shoot.mjs` photographs the result with three.js in a headless browser. Built after `scripts/cast` and `scripts/outside` on `docs/bus-checklist`; works on Linux.

    npm i three@0.160.0 --prefix <folder>; cp <folder>/node_modules/three/build/three.min.js <folder>
    lune run scripts/kids/draw "$PWD/src" scenes.json <folder>/kids.js
    node scripts/kids/shoot.mjs <folder> kids.js <pictures>
    python3 scripts/kids/sheet.py sheet.jpg 4 480 <pictures>/*.png

A scene: `[{ "name": "cats", "who": [{ "kid": "kid_17", "x": 1.2, "do": "asleep" }], "shots": [{ "yaw": 0 }, { "face": 0, "yaw": 90 }] }]`.
`do`: walkie (with `how`, `nika`), sit, asleep, belt, wave, card, blanket, cocoa, frozen, cold, led, held, hum, want (with `what`). Also `grown`, `costume`, `face`, `joy`, `shut`; a family house: `"house": "fam_03"`; things by themselves: `"things": [["walkie_nika", 0, 0, 20]]` (x, y, degrees); `"lean": 0.8`: the bus takes a curve. The number behind each figure is its triangles.

Missing: light and materials of Roblox, particles, the real belt (a row of small blocks stands for it). Whether it looks good in the bus is still decided in Studio.
