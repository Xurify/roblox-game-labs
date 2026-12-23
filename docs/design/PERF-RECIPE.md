# Perf Recipe (tried on Catalyst Isles)

**Read this first. Sections 1, 2, 3 and 4 were undone by the lead: they made the game visibly worse** (lost shadows, half the column grooves, far towns
turned into blocks, trees with edges, a dull sea). They saved about 1 ms a frame. Do not copy them. Use sections 5, 6 and 7, but keep the 16x9 title
curtain, the 1/32 s flask redraw, the per-frame name plates and the 512 px sky. PERF.md has the rule.

Quiet-PC delta (80s route, median / p95): `drawScene` 294/380 -> 125/176 (-54%), `drawShadow` 155/180 -> 37/42 (-77%), `triScene` 482k/673k -> 129k/182k (-73%), `triShadow` 612k/715k -> 50k/55k (-92%), `renderCpu` 4.8/7.7 -> 3.40/6.06 ms, `gpu` 5.3/7.6 -> 4.11/5.57 ms, `heartbeat` 0.4/2.6 -> 0.17/0.66 ms, `mainWork` 0.62/1.40 ms.

## 1. Opt out of CastShadow in `Kit/Mesh.luau` (-92% shadow tris, -77% shadow draws)
Find: `rg "CastShadow|build\(" src/client/`. Only hero silhouettes (pillars, player, enemy bodies) need shadows; turn off on floors, cliffs, foliage, rails, far scenery, decals/contact-shadowed props, and Neon.
```lua
-- Kit/Mesh.luau: BuildOptions + build()
-- before: part.CastShadow = true
-- after:
part.CastShadow = if opt.shadow ~= nil then opt.shadow else opt.material ~= Enum.Material.Neon
```

## 2. Replace huge Smooth Terrain water with painted sea Parts (-55% scene tris, -41% scene draws)
Find: `rg "Terrain|FillBlock" src/`. A 1800x12x1800 water block costs ~120 draws and ~140k+ tris across voxel chunks. If gameplay never swims in it, remove `terrain:FillBlock(...)` and lay a 3x3 `2048x1x2048` `SmoothPlastic` grid (`CastShadow=false`, `Reflectance=0.18`) with a tileable procedural `Texture` on the center tile. Raise shore skirts above `SEA`.

## 3. Cut triangle density at build time & coarse far copies (-48% scene tris)
Find: `rg "lathe|blob|box|tube|cliff" src/client/`. Add `Mesh.plainBox` (12 tris vs 64 bevelled `Mesh.box`) in `Kit/Mesh.luau` for small/far trim. Halve `lathe` sides (12-16 -> 8-10) and `blob` subdivisions (2 -> 1) on small/repeated/far props; bake a coarse skyline directly into far island meshes instead of cloning hero town meshes at 700+ studs.

## 4. Batch opaque covers & cap translucent VFX (-33% scene draws at p95)
Find: `rg "Transparency|ParticleEmitter|BillboardGui" src/client/`.
- Remove `Transparency = 0.18` on floor puddles so clones GPU-instance into 1 opaque draw call.
- Cap active flame `BillboardGui`s (`TONGUES = 44 -> 18`), burning `ParticleEmitter`s (`-> 6`), and shared FX emitter pools (`32 -> 16`); skip emitters on distant arenas and small bot hands (Neon gems already bloom).
- Merge multi-ring shore skirts (`foam` + `wash` -> 1) and tint 1 shared white `MeshPart` template instead of baking 6 colored copies.

## 5. Trim UI draw peaks & off-screen instances (-411 game instances; ~60.7k is Studio CoreGui)
Find: `rg "SurfaceGui|ScreenGui|UIGrid|for .* = 0" src/client/`.
- Replace tiled `SurfaceGui` grids of `Frame`s (77+12 frames -> 1 `Paint.image` `ImageLabel`) and trim Title backdrop grid (`16x9 -> 10x6`).
- Lazy-build debug/menu drawers on first `toggle()` and cap `BillboardGui` sprite pools (`MAX_FREE = 48`).

## 6. Kill mid-play stalls & gate reveal on local ground
Find: `rg "task\.wait|task\.delay|Sky\.paint|CreateEditableMesh" src/client/`.
- Remove scheduled `+6s` mid-play `Sky.paint` (512px) repaints and eager menu-mesh loads (`Trinkets.load()` -> lazy on first `Panels.open()`).
- Add `Mesh.pace` time-slicing inside `Mesh.build` (`0.012s` behind Title, `0.003s` in play); gate `Title.open()` on local arena + nearby scenery ready (far islands build after).

## 7. Throttle per-frame client handlers (`heartbeat` p95 2.6 -> 0.66 ms)
Find: `rg "RenderStepped|Heartbeat|BindToRenderStep|PreSimulation" src/client/`.
```lua
-- HUD.luau: step only visible vial dock (was stepping hidden touchVials on desktop too)
local group = if touchDock.Visible then touchVials else vials
```
- Throttle `Flask` pixel-buffer redraws (`1/32 -> 1/20`), soft-lock ray/tag scans (`20 Hz`), nameplate sorting (`20 Hz`), shore foam (`20 Hz`, `<320` studs), and teleport/zone checks (`10 Hz`).
- Track `activeCovers` (only unsettled/burning tiles) instead of scanning all tiles each frame; cache `FindFirstChild` results; guard `CFrame = HIDE` and `cam.FieldOfView` writes so idle objects stop mutating.

## What did NOT help (do not copy)
- `RenderFidelity.Automatic` on runtime `EditableMesh`es (`CreateDataModelContentAsync`): 0% tri reduction (no pre-baked LOD mip chain). Reverted.
- Merging identical opaque `MeshPart` clones (`rail`, `cypress`, `blossom`) into giant island meshes: Roblox already GPU-instances identical opaque `MeshPart`s; giant merged meshes broke frustum culling (`triScene` +65k, `drawScene` barely moved). Reverted.
