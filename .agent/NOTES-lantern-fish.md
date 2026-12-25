# Lantern Fish: resume here (2026-12-24)

Branch `feat/bus-lantern-fish`, worktree `E:\t3-worktrees\roblox-game-labs\tbg-water`, game `games/the-bus-game`. No PR yet.

## The task now
The owner saw the first new model and rejected it: "These look way too smooth and shit. Make a much better looking model that
doesn't look cheap." REBUILD the model, do not polish it. What `LanternFish.luau` holds now is the REJECTED model.

1. One continuous sculpted body, no visible join: big round head into a tapering body and tail stem, a sagging belly, a cheek and jaw line, a lip. A real silhouette from every angle, not a pill.
2. Matte and painted, like a felt toy or a storybook picture: no blown highlights, dark top to pale belly, painted spots of different sizes, a few soft freckles.
3. Painted eyes with an iris, one soft catchlight, a thick soft lid over it. Cute and sleepy, never scary.
4. A real mouth: lip and inner colour. The yawn opens a sculpted mouth, not a disc on the face. No sharp teeth.
5. Fins with thickness, ridged rays, a tint that fades to see-through at the edge, a slow flutter.
6. Lure: tapered, slightly segmented stalk, a bulb with an inner glow and a soft halo. Keep the light.
7. Side lights stay, but smaller, uneven in size and spacing, set into the skin.

Look at how the bus inside is shaded: warm, textured, matte. Owner's rule: soft and cute, nothing scaly or human in faces.
Same camera spots (inside, front, quarter, side, back, yawn), desktop AND phone. Look at every close-up yourself: eyes, mouth, shine, seams.
Send the lead (thread ff29427b-6368-467b-a501-438837ff7a8a) a before/after contact sheet BEFORE opening the PR. check.sh green. Do NOT merge. At most 1 Studio at a time.
Retake manual field-guide pictures that show the fish: a search of `manual/copy.json`, `manual/index.html` and picture names found none (only "Lantern House"). The pictures themselves were not looked at.

## Done
- `README.md`: half-fish kids marked "planned, not built yet".
- `Water/Demo.luau`: `SHOW=fish` picture scene, fixed angles measured from the fish. "-lit" shots have a photo lamp.
- check.sh passed (188 tests) with the rejected model. The phone playtest was stopped on purpose, so there is NO playtest result.
- Not written yet: rows in `docs/decisions-water.md` (line 53 has the old face row), the picture in `docs/pictures/dive/`.

## Tools, in `lab/out/lantern-fish` (not in git)
- `original/` = "before" pictures of the fish on main. `rejected-1/` and `rejected-1.jpg` = the rejected model.
- `bash lab/out/lantern-fish/run.sh <name>`: runs the scene (about 50 s, desktop size), pictures to `<name>/`, sheet to `<name>.jpg`. A phone run needs the third argument of `demo.sh` (`iphone_14`), and "before" pictures for phone do not exist yet.
- `python before_after.py <folder> <out.jpg> <after-name> f1-inside f2-front ...` ; `types.sh` = type check.
- `demo.sh` ends with rc=1 because of harmless "Remotes.Drive" errors; good when the log says "DEMO done".
- A school of small fish or kelp sometimes swims in front of f2 or f8: run again.

## What I learned
- Shine: the parts are SmoothPlastic. Ways to matte already in the repo: `Road/Skins.luau` `make()` builds a SurfaceAppearance with colour, normal and roughness maps from code; `Water/init.luau:104` sets RoughnessMapContent directly; the coat in `Crew/Coat.luau:635` uses Material.Fabric. Not tried on the fish yet. A roughness near 1 plus a felt relief is the first thing to try.
- Lids and stalk are separate parts: they need the same matte skin, or they will look like plastic next to the body.
- The seam came from cutting the body in two for the tail sway. A single mesh has no such cut. Not checked: Bones in an EditableMesh, or a few prebuilt tail poses. Safe fallback: one rigid body that yaws gently, with only the tail FIN moving, its root sunk in the stem.
- `Mesh.blob` detail 4 is too coarse for painted detail; put a texture on a custom grid with `b.u[vertex] = Vector2` (see `skin()` and `paint()` now). `Paint.image` 512 x 512 was fine. The texture streaks towards the nose tip: put the pole of the grid inside the mouth.
- `Mesh.shade` measures from the height of each mesh, so pieces that touch get different shades. Shade by absolute height.
- Neon plus bloom blows out: white lights in the eyes, and amber turns lemon yellow. c(255,150,78) reads as amber. Do not use Neon for the catchlight.
- Lids that slope down to the outside look kind, the other way round cross. `eyeAt()` has the turn.
- The lamp was good: PointLight c(255,214,184), brightness 1.25 at the bulb, 1.15 in front of the face, soft halo from `Pictures.soft()`. The old white 1.5/2.2 light bleached everything.
- The fish stands at (-46, 6.5, -5), yaw -1.4, its face 25 studs from the windows. From inside you mostly see eyes and brow, so the eyes matter most.
- Keep the interface (`load, new, sign, here, right, wrong, step, destroy`), the timing and the sounds.
