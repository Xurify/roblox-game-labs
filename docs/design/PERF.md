# Performance card: a stable 240 FPS

**Looks come first.** The owner, 2026-12-22: "I still want the graphics to look really really good. We shouldn't ruin all our work because of
performance improvements that might not be 100% needed for all users (or at all)." So:
- Never take away anything a player can see: shape, detail, texture, shadow, water, flames, particles, light, sky, smooth motion. Not even a little.
- Allowed: work nobody sees. Idle handlers, hidden interface, things built twice, scans of the whole world, menus built before they are opened,
  building during play that belongs behind the loading screen, pools instead of new parts, shadows of birds and of things beyond 500 studs.
- The owner later added (23:08): go on with the performance work, they will play the games, "we can always revert". So a saving that nobody notices
  in normal play is fine, if a same-spot picture shows it is hard to find. Give each one its own commit starting with `perf(look):`, so it can be reverted alone.
  Still never: shadows of things that stand near the player, water, sky, the shape of anything close, the skyline, fewer flames or particles.
- Roblox already lowers shadows and detail by itself on weak devices. Do not do that by hand for everybody.
- Proof for every visual file you touch: `python lab/looks.py <slug> --before OLD.rbxl --after NEW.rbxl` photographs both builds from the same spots.
  Look at every pair at full size. If you can tell which side is new, undo it.
- If a game cannot reach the number without a visible loss, stop and say so. That is a good result.

The owner plays on a 240 Hz screen (Radeon RX 6800, Ryzen 9 7900X, 1080p) and wants a stable 240 FPS in every game.
240 FPS leaves **4.17 ms** per frame for each of three things that run side by side: main thread (scripts, animation, physics),
render thread (`renderCpu`) and graphics card (`gpu`). The goal is p95 under 4.17 ms for all three, and no frame over 25 ms during play.
If looks and the number conflict, looks win.

## Measure
- `python lab/perf.py <slug> --out lab/out/perf --seconds 80` plays a fixed route and prints milliseconds and counts. Read `lab/out/perf/<slug>/perf.txt`.
  - It runs alone: a busy PC ruins times. `--wait 1200` waits for other test Studios to end.
  - Times are measured without pictures, because a screenshot stalls the graphics card. Add `--pictures` for a separate run that saves them.
  - `--busy` runs beside others. Then only draw calls, triangles, instances and moving parts are valid.
- Studio caps frames at 60 and the graphics card runs at low clocks there, so `gpu` reads higher than at a real 240 FPS. Compare before with after.
- `frame`, `wholeFrame` and `wait` include the wait for the cap. They are not work.
- `python lab/map.py <slug>` lists files; `python lab/map.py <slug> "word"` finds functions with line ranges. Do not print whole files.
- `bash scripts/check.sh` in the game folder (with `export PATH="$HOME/.rokit/bin:$PATH"`) formats, lints, types, builds and tests.

## What worked on Catalyst Isles with the full look kept (quiet PC, two plays each)
| slow frames (p95) | before | after | goal |
|---|---|---|---|
| scripts (`mainWork`) | 3.1 ms | 0.85 ms | 4.17 |
| render thread (`renderCpu`) | 5.3 ms | 4.5 ms | 4.17 |
| graphics card (`gpu`) | 7.5 ms | about the same | 4.17 |
It came from work nobody sees: hidden and idle interface no longer updated every frame, only active things scanned, lookups cached, properties written
only when they change, menus and test panel built when first opened, no sky repaint during play, meshes built in slices behind the loading screen,
play starting only when the ground is there, no shadows for birds and far islands. Read `git log 3248a5e..HEAD` in catalyst-isles for the code.

## Rules
- Measure, find the cause, change it, measure again. One cause, one commit. Undo what does not help.
- Never win by making the game uglier or emptier. Compare the same route pictures before and after with your own eyes.
- No new features. No asset ids: engine parts, code-made meshes and `rbxasset://` only. The server decides. All tests stay green, zero script errors.
- Studio only through `lab` (it runs on a hidden desktop). Never close a Studio you did not start: one of them is the owner's own.
- Never change Studio settings, fast flags or anything outside this project. Never push.
- No waiting loops. Run one long command and wait for it.
- Commit messages: conventional commits, body with the numbers before and after.
