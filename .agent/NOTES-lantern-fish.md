# Lantern Fish: status (2026-12-24)

Rebuilt. Sculpt, paint and rig: `src/client/Dangers/LanternFishBody.luau`. Movement: `LanternFish.luau` (same interface, timing, sounds).
`Kit/Mesh.luau` has a new `bones` option and `b.w` (weights); the engine needs `Virtual = false` in `AddBone`.
A SurfaceAppearance made in code takes only live EditableImages, so `Body.kept` holds them.

- Pictures: `SHOW=fish bash scripts/demo.sh Water 100 [iphone_14]`. Sheet: `docs/pictures/dive/lantern-fish.jpg`.
- check.sh passed, 212 tests, on main 4b15b738. Trip 13 on desktop: finished, rc 0, the fish came and left.
- Open: the owner judges the look in the PR. Do NOT merge. The first trip 13 failed: the test player got stuck at "Fix bulb" outside, before the fish.
