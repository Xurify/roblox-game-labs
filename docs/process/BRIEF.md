# Redesign brief (all 11 games)

The user's words: "completely redesign our games and make them look really nice and fun to play", "really amazing and fun to play. Pay great attention to the UI and interface. Make sure it looks nice and polished and match our game's feel", "Make something(s) that is fucking beautiful."

You own ONE game. The code underneath works: loop, bots, saving, tests. What the player sees, hears and feels in the first ten minutes is generic and ugly. Replace that. You are art director, world builder, UI designer, animator, sound designer and game-feel engineer. Your game's art direction is in `games/<slug>/docs/direction.md`: treat it as the taste target. Improve on it when you see something better, never dilute it.

## Keep the cost down (owner's request, 2026-12-22 evening)
Every tool call re-sends everything you have read so far, so many small calls are what costs most. This does not lower the bar for what you prove.
- Plan first, then batch: put independent reads, edits and runs into one step. Read line ranges, not whole files. Print less than 40 lines per command.
- One run answers several questions; look at contact sheets, and at a full-size picture only for text or a doubt.
- **Builder whose prompt quotes a "newest tester result":** this is a repair pass, and this line replaces the time in your prompt: about 30 minutes, about 60 tool calls. Fix the tester's blockers and majors, then the minors that take one small edit, then ONE change that raises the lowest area. Touch nothing the tester praised. List the rest under not_fixed.
- **Tester:** two solid runs are enough when they cover the whole route; a third only to settle a doubt.

## What the user has already decided
- **Desktop first.** Design for 1600x900 and 1920x1080 with mouse and keyboard. Existing touch and gamepad controls must keep working (hide touch buttons on desktop), but spend no time polishing phone layouts. This relaxes the "mobile-first" rule in `CLAUDE.md` for this task.
- **Studio may run, but only through the rig below**, which uses a hidden Windows desktop. Never start Studio any other way: it must not appear on the user's screen.
- Everything else in `CLAUDE.md` still binds: engine primitives and built-in `rbxasset://` files only (no asset IDs, no free models, no uploads, no paid generation), zero script errors, server authority, original IP, no selling power, Tester Panel, specs. Never push, never add remotes, never touch another game's folder, `lab` or `kit`. Never publish or open anything.

## The bar
Someone scrolling Roblox sees one screenshot and stops. Someone pressing Play grins within 30 seconds. Check yourself against these, on real screenshots:

**World**
1. The spawn view is a postcard: a hero landmark (60-200 studs tall) framed dead ahead, a foreground, a midground with something moving, a far silhouette layer, and a painted sky. Set the spawn facing and first camera angle on purpose.
2. Shape language comes from sculpted meshes (`Kit/Mesh`): tapered, bevelled, curved, bent. No visible raw boxes, cylinders or balls at eye level except where the style wants them. A bare studded or grass baseplate is a failure.
3. One dominant hue, one support, one accent (60/30/10). Shadows are coloured, never black. Brightest contrast sits on what the player should look at. Never let bright floors blow out to white: check the shots.
4. Light tells a story: a clear key light, coloured ambient, practical lights (lamps, fires, windows) in pools, Atmosphere for depth, gentle bloom and colour correction. Everything stays readable: if the player squints to find an enemy, lift the ambient and add rim light (Highlight or a rim-lit mesh).
5. The world breathes: cloth sways, smoke rises, birds or dust drift, machines turn, crowds bob. At least 6 ambient motions in view of the main play space.
6. Density is composed: clusters and rest areas, not random scatter. Ground has edges, paths, tufts, puddles, decals and height changes.

**Characters and enemies**
7. The player looks like they belong: give them a costume piece, tool or silhouette from the game's world (built in code, welded to the avatar), plus shadow and trail effects.
8. Bots, monsters, vehicles are designed characters with silhouettes, faces or eyes, and animation: idle, anticipation, action, follow-through, hurt, death. Procedural animation through Motor6D, AnimationConstraint, IKControl or client-side CFrames is expected. No sliding statues.

**Interface (the user cares about this most)**
9. The UI is made of the game's world: its materials, its lettering, its shapes. Screens should feel like objects from that world (use `Kit/Paint` plates, `Stage` 3D icons, real layout). If a panel could sit in another game, redo it. Dark translucent rounded rectangles with Gotham are banned.
10. In play, the HUD shows only what matters this second. Aim for at most 5 clusters, anchored to corners and edges, centre clear. Put prompts in the world near the thing. Everything else sits behind one well-designed menu.
11. Type: one display face with character, one clear text face, 4-5 sizes. At 1600x900: body at least 16 px, numbers that matter 28+ px. Text always readable on its background (stroke, shadow or plate). No clipped, overlapping or truncated text. No key names in brackets inside labels: draw a small key-cap.
12. Buttons feel physical: hover lifts, press squashes, release springs, sound on each. Panels enter with a designed move in 150-300 ms and leave faster. Numbers count up, bars chase, rewards fly to their counter.
13. Designed empty, locked, selected, disabled and new states. Icons are real icons or 3D renders, never emoji, never letters.
14. Roblox's own top-left buttons take the first ~170 x 58 px: keep clear (use `Screen.topbar()`). Hide the player list, backpack, health bar and start with chat closed.
15. The Tester Panel stays, but as a tiny quiet tab at a screen edge (F2). It must never look like part of the game.

**Feel and fun**
16. A title moment: the game's logo in its own lettering over a slow camera move across the hero landmark, 2-4 s, skippable by any input, and it hides mesh building. Then straight into play. No walls of text.
17. First meaningful action within 10 s of control, first real win within 60-90 s, something new to do or see at least every 45 s. Guide with light, motion and one short line, not paragraphs.
18. Every hit, pickup, build, unlock lands with layered feedback: hit-stop, camera impulse, particles, squash, sound, number. Bigger moments get bigger layers. Restraint for small ones.
19. One signature moment people would clip, and it happens to a new player inside three minutes, by design.
20. Cut friction: walking to menus, waiting, dead air, unclear goals. If a system is boring, change it. You may retune config, waves, spawn, pacing and rules, and add mechanics, as long as specs stay honest (update a spec only when the design changed, and say so).
21. Sound: every action, UI touch, impact, pickup and ambience, mixed (ui, world, music groups), with pitch variety. Only 11 sample files exist; layer and pitch them to get a palette that fits your world, and write an actual small theme with `Sfx.music` that shifts intensity with the action. If a sound is ugly, quiet or cut it.

## How to work
1. `cd` to your game folder, `git rev-parse --show-toplevel`, `git status`, read `NOTES.md`, `README.md`, your direction file, then your client and server code. Look at the "before" shots.
2. Copy the kit: `cp -r ../../kit/client/Kit src/client/Kit`. Read the module you are about to use; each has usage comments. You may change your copy freely.
3. Write an "Art direction" section at the top of `NOTES.md` (palette hexes, type, materials, motion, sound, layout sketch), so you can recover after a context reset. Keep a short "Status / next" list there and update it with each commit.
4. Order of work: (a) light, sky, spawn postcard; (b) HUD and the main screen rebuilt from scratch; (c) characters, enemies, main action feel; (d) every other screen; (e) sound and music; (f) first-three-minutes playthrough with a driver, fix the dull or confusing parts; (g) second polish pass over everything in screenshots.
5. After every meaningful change: `bash scripts/check.sh`, then a rig run, then LOOK at the shots with Read. Judge them as a harsh art director: write down the three ugliest things, fix them, repeat. Compare against the best Roblox games and good indie games, not against the "before". Never call something good without having looked at it.
6. Two failed fixes for the same problem means change approach.
7. Commit small working steps on the current branch with conventional messages ending with a blank line and `Co-Authored-By: Claude Opus 5.6 <noreply@anthropic.com>`. Commit before any risky rewrite. If your context gets long, commit, update NOTES.md, and carry on from it.
8. **Feedback file:** at every milestone (and at least every 25 minutes) read `games/<slug>/docs/feedback.md` if it exists. The lead art director writes notes there after looking at your shots. Handle new notes first.
9. Work solo: no subagents, no workflows, no web services. Don't stop early. You have hours, so use them: when the list is done, take new shots of every screen and every 30 seconds of play and keep improving the weakest one until the end time you were given (`date` tells you the time).

## The rig (`lab`, read-only for you)
`python ../../lab/lab.py build/<slug>.rbxl <outdir> --driver <driver.luau> --size 1600x900 --seconds 60` (12-35 s per run; at most 8 run at once across all builders, extra ones wait). Prints errors, warnings, `LAB_*` lines, shot paths; full log in `<outdir>/output.log`. Drop `--driver` and pass `--shots 4,12` for a quick look. `--server file.luau` runs a server-side driver (`return function() ... end`) to force states.
Keep `--seconds` as short as the check needs and combine several shots in one run. Build first: `check.sh` or `rojo build default.project.json -o build/<slug>.rbxl`.
Driver: `return function(Lab) ... end` with
- `Lab.shot(name)`, `Lab.audit(tag)` (reports SMALL, TEXT_CLIPPED, TEXT_TINY, OFFSCREEN, UNDER_TOPBAR, OVERLAP, TEXT_OVERLAP), `Lab.fps(seconds)`, `Lab.log(...)`, `Lab.wait(s)`, `Lab.time()`
- real input: `Lab.key("W", hold)`, `Lab.keyDown/keyUp`, `Lab.click(name|text|object)`, `Lab.clickAt(x, y)`
- `Lab.find(name)`, `Lab.shown(name)`, `Lab.root()` (HumanoidRootPart), `Lab.cam(eye, target, fov)` for beauty angles and `Lab.cam()` to give the camera back, `Lab.gui`, `Lab.player`, `Lab.finish()` (always end with it, so the run stops early)
- The grey "ROBLOX PLAYER LIST" box and round buttons in shots are stand-ins for Roblox's own UI: keep clear of them, don't try to remove them.
- `python ../../lab/sheet.py out.jpg <cols> <cellwidth> a.jpg b.jpg ...` makes a contact sheet.
Put drivers and shots in your scratch folder (given in your prompt), not in the repo. A driver that plays the first three minutes with real input and logs when each thing happens is worth writing early.

## Kit (`src/client/Kit/*`), all proven in the engine
- `Screen` safe areas, `layer`, `scale`, `onLayout`, `hideCore`, `closeChat`. At client start the viewport is 1x1: lay out inside `Screen.onLayout`.
- `Motion` springs, `button`, `pop`, `enter`, `stagger`, `count`, `shake`, `kickFov`.
- `Icons.make(parent, "trophy", 28, color)`: vector icons, names in `kit/ICONS.txt`. There is no skull, bomb, snowflake or wrench.
- `Paint.plate{w,h,look,shape,color,...}` paints panels and buttons: looks plain, paper, wood, metal, enamel, leather, stone, cloth, glass; shapes round, chamfer, notch, torn, brush, slant; rivets, stitch, planks, gloss, wear. Nine-sliced, so paint small and stretch (a 360x220 plate takes ~0.3 s; paint during the title). `Paint.image(w, h, fn)` paints anything: textures, logos, patterns, map art, decals. Swatches: `kit/demo/shots/paint.jpg`.
- `Stage.show(slot, meshOrModel, {yaw, pitch, roll, spin, tint})` puts a live 3D render inside the UI. Use it for every item, weapon, character, ship, prop.
- `Mesh` builds sculpted geometry in code: loft, lathe, extrude, tube, blob, bevelled box, sheet, mirror, noise, baked vertex light. Examples: `kit/demo/mesh.luau`, picture `kit/demo/shots/mesh.jpg`. About 30 ms each: build templates once during the title with `Mesh.all`, then clone. `build` can return nil, so always have a plain fallback. Neon material on meshes blows out to white; use SmoothPlastic with bright vertex colours plus a light or Highlight.
- `Dress.on(tag, fn)`: **the server owns plain collider parts with CollectionService tags; the client dresses them with meshes** (`Dress.hide`, `Mesh.place`, `Mesh.attach`). Meshes made on the server do not reach players in a live game, so all mesh, paint and sky work is client-side. Keep gameplay parts, sizes and hit tests on the server unchanged by looks.
- `Sky.paint{...}` paints a skybox (~1.7 s): do it once, pass `sun = Lighting:GetSunDirection()`.
- `Sfx` v2: `define/play/chord/riser/impact/duck/place/loop/music/report`, sustained `tone` and `choir` voices. Full guide: `docs/design/SOUND.md`.
- Also proven: `UIShadow` (drop and inset), `UIBlur`, `UIGradient` radial/conical/repeat, per-corner `UICorner`, `Path2D`, `EditableImage`, `CreateSurfaceAppearanceAsync` with a painted ColorMap on meshes, Decals with painted content. `UIStroke` with `LineJoinMode.Bevel` plus per-corner radii draws broken corners: use Round.
- Fonts: `Font.new("rbxasset://fonts/families/<Name>.json", weight, style)`: AccanthisADFStd AmaticSC Arimo Balthazar Bangers BuilderExtended BuilderMono BuilderSans ComicNeueAngular Creepster DenkOne Fondamento FredokaOne GrenzeGotisch Guru HighwayGothic Inconsolata IndieFlower JosefinSans Jura Kalam LuckiestGuy Merriweather Michroma Montserrat Nunito Oswald PatrickHand PermanentMarker PressStart2P Roboto RobotoCondensed RobotoMono RomanAntique Sarpanch SourceSansPro SpecialElite TitilliumWeb Ubuntu Zekton.

## Limits
- 60 fps on this PC with the whole game running; check `Lab.fps` in the busiest scene. Under ~6,000 parts in view, shadows off on small props, few shadow-casting lights, particles in the low hundreds.
- Title to play in under 6 s even while meshes build. Never freeze the frame for more than ~100 ms: spread work.
- Zero errors and warnings from your scripts in the rig log.
- Keep file sizes sane: split big UI files into modules by screen.

## Done means
- `check.sh` passes, everything committed, working tree clean.
- README.md, NOTES.md and REPORT.md updated to describe the redesign (REPORT keeps the structure from `CLAUDE.md`, with honest self-scores and known gaps).
- Final desktop shots, 1600x900, saved as `<scratch>/final/1-title.jpg, 2-spawn.jpg, 3-play.jpg, 4-moment.jpg, 5-menu.jpg, 6-extra.jpg` from the final build.
- One quick phone run (`--device iphone_XR`) with zero errors and usable buttons.
