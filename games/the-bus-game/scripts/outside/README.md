# See our models without Roblox Studio

`export.luau` runs the game's own model code under Lune with stand-ins for the Roblox services and writes the meshes to a JSON file. It takes about 4 s and works on Linux, so a cloud session can look at a model with three.js in a headless browser.

    lune run scripts/outside/export "$PWD/src" kids.json   # the kids, points in thousandths of a stud
    python3 scripts/outside/pack.py                        # kids.json -> models.js, small enough for a web page

Missing: cloth textures (the knit), light, materials, animation. It shows shape, size, place and colour. Whether something looks good is still decided in Studio. "paint failed" in the output is harmless.
Other models (benches, places) need their own few lines at the bottom of `export.luau`: call the module, then `put` what it built.

## The whole bus, inside, with kids on the seats

    lune run scripts/outside/bus "$PWD/src" bus.js    # shell, everything inside, seats from BusPlan: 258,000 triangles in some seconds

A third word shows one thing more: `cloth`, `dry`, `boat`, `dive` (the lever), `rope`, `tub`, `open`, `lock`, `swim` (the round door at the back).

Copy `bus.html` beside `bus.js`, replace the word DATA in it with `bus.js`, open it in a headless browser, wait for `window.ready`, call `shot([x, y, z], [look at x, y, z], angle)` and take a screenshot. Carpet, floor and curtain colours are copied by hand from `Inside/Art.luau`, because pictures cannot be painted outside Roblox. New things on the bus appear by themselves if `Inside.new` or `Shell.build` builds them.

Or all views of `docs/pictures/look-target` at once, about 10 s:

    node scripts/outside/bus.mjs bus.js <folder with three.min.js> <folder for the pictures> [corner aisle bus ...]

## A whole landscape, a stop, the workshop

    lune run scripts/outside/world hill.js HILL 480 School    # HILL LOW RIVER SKY or NONE; the stop is optional
    node scripts/outside/world.mjs hill.js <folder with three.min.js> <folder for the pictures> hill- '{"seat":[[-3,7,-16],[0,6,-90],70]}'

The real `Road` lays the landscape 480 studs into a leg, the real `Places` carve the stop: a file of `Places/Spots`, a family (`fam_03`), `Workshop`, `Station`, `Hall`, `Yard`, `Trees` (every kind in a row) or `Street` (the twelve houses). `LIGHT=evening` or `LIGHT=storm` before the command draws in the light of the real `Road/Look` instead of that of the mock-ups. `NONE 0 bus:boat`, `trouble:tree`, `danger:otherbus:6` draw our bus and what happens to it. It prints the triangles of the largest shape: the engine refused 17,000.

## Every kid, painted and real

    lune run scripts/outside/faces "$PWD" faces.json who.js [kid_56 ...]    # about 3 s a kid
    python3 scripts/outside/faces.py faces.json <folder>                    # the portraits with their caps

## The bus under its balloon

    lune run scripts/outside/blimp "$PWD/src" blimp.js 1 1 1 0 0 8 0 0
    node scripts/outside/blimp.mjs blimp.js <folder with three.min.js> <folder for the pictures> full x '{"front":[[-46,16,-52],[0,17,2],50]}'

The numbers: how far it is filled, room (0 ducks, 1 upright), fire, a hole (1), sacks still to throw, sacks left, patches sewn, steering. Instead of `x`: `clear` draws the space every road keeps free, `inside` leaves the clouds out.

## What trips without an end added

    lune run scripts/outside/endless "$PWD/src" signs.js signs    # hall, signs, gifts, people, handed, stays, aboard, nine
    node scripts/outside/endless.mjs signs.js shots.json <folder with three.min.js> <folder for the pictures>

`shots.json` names the cameras: `{ "all": { "from": [0, 0, 15], "at": [0, 0, 0], "fov": 40 } }`.

- `badges.luau`: the four cloth badges and the sleeves that wear them.
- `figures.luau`: Benno in his five disguises, and the boss with the three false ones.

## The pictures of the stage screen

    lune run scripts/outside/ideas/ships "$PWD/src" <folder>/dry.js        # also: boat.js boat, sub.js sub
    lune run scripts/outside/blimp "$PWD/src" <folder>/air.js 1 1 1 0 0 8 0 0
    lune run scripts/outside/stages/town "$PWD/src" <folder>/town.js
    node scripts/outside/stages/stages.mjs <folder with these and three.min.js> <out> 0,1,2,3,4 wide,slim,phone 1

About 25 s. Then copy them to `docs/pictures/start/panels` and pack them: `python scripts/start/pack.py`. The cameras are in `views.json`.

- `paws.luau` + `paws.mjs`: my own two paws before the real wheel, with every thing, gesture and job. The real `Crew/Paws` runs.

## The copycat, the last switches, the sunny trip, the roof

    lune run scripts/outside/later "$PWD/src" later.js roof    # copycat, panel, sunny, roof: scripts/outside/later/
    node scripts/outside/later.mjs later.js <folder with three.min.js> <folder for the pictures>
