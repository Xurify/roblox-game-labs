# Sound: grand, and yours alone

The user asked for this by name: "fitting sound effects that make our game(s) feel outstanding and grand". `src/client/Kit/Sfx.luau` in your game is now **v2** (everything you wrote still works), next to a new `SoundSheet.luau`. Commit both. Nothing here needs an asset ID.

## What is new
- **Sustained voices**: samples `tone` and `choir` (semi 0 = G4), `rumble`, `air`. Give them `hold` (seconds), `a` (fade in), `r` (fade out). This is how you get chords, horns, organ, choir, engines and drones instead of blips.
- **Layer fields**: `to` glide (0.4 falls, 2 rises), `chorus` 0-1 (one voice becomes a section), `trem` Hz, `wide` cents (detuned copy), `drive`, `wet` (long tail), `min` (layer only joins when `power` is at least this).
- **Recipe fields**: `duck` 0-1 with `duckTime` (music and the world step back for this sound), `far` (audible across the map), `group = "big"` for the three or four loudest moments, `"amb"` for beds.
- **Play options**: `Sfx.play(name, { at, power, step, range })`. `power` 0-1 from real force: soft hits lose their heavy layers. `step` climbs the scale: use it for combos, coins, streaks.
- **`Sfx.place(name, time?)`**: the space you are in: open, room, hall, stone, canyon, metal, wood, sky, snow. Call once at start, change it when the player goes indoors. No reverb until you call it.
- **`Sfx.riser(time)` then `Sfx.impact(vol?)` then `Sfx.chord({-12,0,4,7}, hold, {s="choir", a=0.02, strum=0.03})`**: the grand reveal in three calls. `Sfx.duck(depth, time?, back?)` for a breath of near silence just before it.
- **Music**: voices take `hold` (steps), `chord = {2,4}` (scale steps added), `a`, `r`, `chorus`, `wide`, `max` (stops above this intensity); song takes `swing`. `player.sting({0,2,4,7}, {s="tone", hold=0.6})` answers a win in key.
- **`Sfx.report()`**: returns what played and what never did.

## The rules of a good mix
1. **Transient, body, tail.** Every important hit has a click (under 20 ms), a body (thud, clang, tone) and a tail (air, ring, debris).
2. **Silence is the loudest tool.** 150-300 ms of ducking before the biggest moment beats +6 dB.
3. **Loudness ladder**: hover < click < footstep < hit < kill < signature moment. Only the last two duck the music.
4. **Never the same twice.** `jitter` on anything heard more than once a minute.
5. **Sound answers cause in the same frame.** Play your own hit when you act, not when the server replies.
6. **One material per game**: buttons, rewards and hits share it (your palette is in your feedback file).
7. **No harsh loops**: nothing sharp above ~5 kHz repeats more than twice a second.
8. **Two beds minimum**: an ambience you would miss if it stopped, and music with at least one sustained voice, whose intensity follows danger.

## Original sounds (the uploaded sheet)
Every game also has its own original sounds and music, synthesised by `kit/foundry` (no AI audio service, no samples) and packed in `games/<slug>/assets/audio/sounds.ogg` and `music.ogg`. They need a one-time upload by the owner, so the recipes above are what plays until then. To be ready:
- Keep your sound **names**. When the sheet is uploaded, `Sfx.play(name)` plays the synthesised sound for that name by itself.
- Give your song `track = "main"` (a second song: `track = "alt"`).
- Give your ambience loop layer `rec = "amb"`, a second one `rec = "amb2"`.
- Do not edit `SoundSheet.luau` by hand except the two ids at the bottom; `python kit/foundry/build.py pack <slug>` writes it.

## Check it
In a driver: play your real loop for 30 s, then `local a, b = Sfx.report()` and log both. Nothing important may be in `b`. Zero errors in the log. The rig is muted for the user, so test as much as you like.
