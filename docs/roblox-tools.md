# Roblox tools and skills: what is worth it for us

Looked at on 24 December 2026. Stars and dates come from GitHub that day; nothing below has been installed.

## The short answer

Most "AI kits for Roblox" repeat what this repo already does (Rojo, strict types, selene, StyLua, Lune tests, playing the game in a
hidden Studio). They would not have caught one thing from the owner's playtest: floating prompts, kids pulled aboard, eerie faces.
Those are found by playing and looking. So: install almost nothing, use what Studio ships, and write down our own lessons.

| What | Verdict | Why |
|---|---|---|
| Studio's built-in skills (17) | **Use** | Made by Roblox, already connected. For us: `rbx-perf-profiling`, `rbx-device-simulator-lua` (phones), `rbx-network-simulator` (friends with a bad connection), `rbx-scene-analysis` (memory) |
| [roblox-suite](https://github.com/nonlooped/roblox-suite), 17 skills, 56 stars, MIT | **Use before publishing** | Saves, passes and remotes checked against the official docs. No help with look or feel |
| [clauderoblox](https://github.com/SnepCnep/clauderoblox), 1 star, five days old, MIT | Wait | Its check for invented API names is good, but luau-lsp in strict mode already does that here. Too new to trust |
| [roblox-dev-kit](https://github.com/WojciechJelen/roblox-dev-kit), 5 stars, MIT | Only if we start with Blender | Checks and uploads Blender models. We build everything in code today |
| [roblox-dev-skill](https://github.com/K-C-O-D-E/roblox-dev-skill), 0 stars, MIT | Skip | Good reading, overlaps with Studio's own skills |
| [bloxforge](https://github.com/princeofscale/bloxforge), 8 stars, MIT | Skip | Drives Studio like Roblox's own connection, but needs a plugin and HTTP requests switched on |

## Our own skill: yes, but small

A long skill would be worse than none: it costs reading in every session and goes stale. Worth keeping are only lessons that cost us a
round with the owner, each with a check that fails by itself:

1. **Two faces in one plane** (flickering door frames): a test that finds them in the built place.
2. **Solid world**: a walker that tries to leave the map and to walk through walls.
3. **Prompts**: one fixed place on the screen, never in the world; the reach is checked against walls.
4. **Small pictures of figures** (ViewportFrame): nothing in them may change its size, or they flicker.
5. **Faces**: small black bead eyes with one light, no whites, no teeth, thin brows. Whites only for whoever should be eerie.
6. **Waiting is the player's decision**: nobody is seated, pulled in or driven without a key.
7. **Hidden Studio play tests and simulated crews**: how to run them, in `lab/`.

The checks 1 and 2 belong into `kit/`, so that every game gets them.

Where it ended up: [LESSONS.md](LESSONS.md). `CLAUDE.md` tells every session to read it, so there is nothing to install or to switch on.
