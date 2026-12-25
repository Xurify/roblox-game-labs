# The small paintings of the trips
Our own models, lit and painted outside Studio. They need `dry.js`, `boat.js`, `sub.js`, `town.js` (see `../ideas`), `people.js` and `nap.js`
(figures, `../endless.luau` and `../figures.luau`) beside `paint.html`.

1. `node go.mjs pfox,pcat`, then `node go.mjs` (or only some: `node go.mjs storm,wind`): the scenes of `scenes.js` as `raw-<id>.png`
2. `python brush.py storm,wind`: brush, paper and rough edge, as `p-<id>.png`. `ways` is put together from four others, so it comes last
3. The finished ones lie in `docs/pictures/paintings/<id>.jpg`. `python scripts/start/pack.py trips` packs them into `src/shared/Pictures`

The kids have the eyes of 25 December. When the eyes change, paint again.
