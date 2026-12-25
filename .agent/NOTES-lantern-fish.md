# Lantern Fish: status (2026-12-24)

Rebuilt. Sculpt, paint and rig: `src/client/Dangers/LanternFishBody.luau`. Movement: `LanternFish.luau` (same interface, timing, sounds).
`Kit/Mesh.luau` has a new `bones` option and `b.w` (weights); the engine needs `Virtual = false` in `AddBone`.
A SurfaceAppearance made in code takes only live EditableImages, so `Body.kept` holds them.

- Pictures: `SHOW=fish bash scripts/demo.sh Water 100 [iphone_14]`. Sheet: `docs/pictures/dive/lantern-fish.jpg`.
- check.sh passed, 200 tests.
- Open: the lead looks at the sheet, then the PR. Do NOT merge.
