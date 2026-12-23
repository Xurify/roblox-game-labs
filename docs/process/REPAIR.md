# Repair card: one game, at most three flaws, about an hour

This replaces BRIEF.md for repair passes. Read nothing else first. BRIEF.md is for building from zero.

## You get
- Three flaws to fix, picked by the lead, each with a number from the play-test card or a picture.
- `lab/out/play/<slug>/card.txt`: what a script measured while it played the game.

## The loop (one flaw at a time)
1. **Find.** `python lab/map.py <slug>` once (2k tokens: every file, one line each). Then `python lab/map.py <slug> "word"`
   for the function and its line range. Read that range only. Never print a whole file: re-sent source was 47% of the
   context cost of the first builds.
2. **Change** the cause, not the symptom. If the same thing is wrong in the Kit, fix it in the Kit and say so.
3. **Check.** `bash scripts/check.sh | tail -5`
4. **Play.** `python lab/playtest.py <slug> --out lab/out/play --seconds 130 | tail -30`. Your number must move, and no other
   may get worse. Runs differ, so a change under a third needs three runs and the median.
5. **Look** at two pictures at most: the flagged moment, and the same moment now.
6. **Commit.** One flaw, one commit.

## Stop when
- the three flaws are fixed and measured, or
- two different fixes for the same flaw failed: write what you learned in NOTES.md and hand it back.

## Never
- Poll for a result. Run long commands in the background and end the turn, or run them with `timeout 110`.
- Add a feature, a screen or a decoration that no flaw asks for.
- Score your own work.

## What testers marked down most (88 flaws, 11 games)
1. Something stands in front of what the player must see: banners, name plates, the player's own body, a wall. In all 11 games.
   - While the player is acting, only the world is in the middle of the screen. Callouts use one lane above it, one at a time.
   - Art made with Kit/Mesh has no collision, so Roblox's camera walks through and behind it. Thin it out or move the lens.
2. The same sound over and over, or none at all. Over 900 sounds a minute is noise. A cue nobody hears in a round is a bug.
3. Stalls over 100 ms: building meshes, cloning or loading during play. Do it behind the loading screen, or a little each frame.
4. Text under 16 px on a 1080p screen.
5. An idle player is never in danger; the first match has no threat.
6. A claim that isn't true: "New best!" on the first run.
7. A button that doesn't say what happens next.

A script catches 1 to 4. You must look for 5 to 7.
