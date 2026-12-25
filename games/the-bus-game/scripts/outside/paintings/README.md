# The small paintings of the trips
Our own models, lit and painted outside Studio. They need `dry.js`, `boat.js`, `sub.js`, `town.js` (see `../ideas`), `people.js` and `nap.js`
(figures, `../endless.luau` and `../figures.luau`) beside `paint.html`.

1. `node go.mjs pfox,pcat`, then `node go.mjs` (or only some: `node go.mjs storm,wind`): the scenes of `scenes.js` as `raw-<id>.png`
2. `python brush.py storm,wind`: brush, paper and rough edge, as `p-<id>.png`. `ways` is put together from four others, so it comes last
3. The finished ones lie in `docs/pictures/paintings/<id>.jpg`. `python scripts/start/pack.py trips` packs them into `src/shared/Pictures`

The figures: `lune run scripts/outside/endless "$PWD/src" people.js posters` and `lune run scripts/outside/figures "$PWD/src" nap.js
hare:10:fam_01::nap cat:3:fam_11 fox:17:fam_02 duckling:1:fam_03 hare:10:fam_01 cow:2:fam_05 hedgehog:31:fam_04`.
They have the bead eyes the owner chose on 25 December. When the eyes change, paint again.
