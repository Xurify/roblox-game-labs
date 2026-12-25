# See our models without Roblox Studio

`export.luau` runs the game's own model code under Lune with stand-ins for the Roblox services and writes the meshes to a JSON file. It takes about 4 s and works on Linux, so a cloud session can look at a model with three.js in a headless browser.

    lune run scripts/outside/export "$PWD/src" kids.json   # the kids, points in thousandths of a stud
    python3 scripts/outside/pack.py                        # kids.json -> models.js, small enough for a web page

Missing: cloth textures (the knit), light, materials, animation. It shows shape, size, place and colour. Whether something looks good is still decided in Studio. "paint failed" in the output is harmless.
Other models (benches, places) need their own few lines at the bottom of `export.luau`: call the module, then `put` what it built.
