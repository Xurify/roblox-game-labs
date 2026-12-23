# anvil-brawl: slow code the repair helper saw (22:50, commit 4c988a3)
Not measured. Line numbers may have moved.

- src/client/Art/Creatures.luau:1101: every frame it poses every fighter and builds two new tables (parts, cfs) plus a closure per fighter.
- src/client/Art/Creatures.luau:873: adopt() clones a full set of body parts for each foe as it spawns, during play; swarm foes arrive 0.12 s apart.
- src/client/Art/Creatures.luau:774: shatter() turns every part of a dead foe into a moving chunk, updated and resized every frame.
- src/client/Art/Crater.luau:628: the whole crowd is moved every frame with new tables, also when it is far away or off screen.
- src/client/Art/Crater.luau:641: every furnace light's Brightness is written every frame.
- src/client/Art/Crater.luau:793: distance check over all tall props every frame; five times a second would do, as clearLens() in the same file now does.
- src/client/Fx.luau:366: every damage number builds a BillboardGui, label, stroke, scale and four tweens; no pool.
- src/client/Fx.luau:451: every ground ring or warning builds a new Part with its own gui; no pool.
- src/client/Fx.luau:600 and 615: each slam builds a PointLight and 6 to 14 loose parts.
- src/server/Fighters.luau:206: each flying foe runs its own loop over all fighters every server frame for up to 0.6 s (from the leftover edits).
