# Notes: The Way You Came

The design is docs/design.md. The rules in code are docs/rules.md. What server and client say is src/shared/Contract.luau.

## Craft vocabulary

- **Line**: your dolls, one every 15 s, all on your one recorded walk.
- **Meeting**: where you and a doll cross on your way out. The spots follow from how you walked in.
- **Pocket**: the wide spot before a narrow piece, where you stand aside and look.
- **Telegraph**: red prints 3 s ahead of a doll, the knock 1.5 s before the front door opens.
- **Slip out**: the 5 s in which a doll comes in and you go out: 1 s before its step until 4 s after.
- **Close pass**: near a doll without touching it. Pays more in a row.
- **Crash**: two dolls of one line meet. A close pass now is a crash 15 s later.
- **Chalk**: the prints of your last try, so you can plan the next one.
- **Greed**: everything you carry only counts outside.
- **Fast retry**: at most 2.4 s from the touch to walking again.

## How it is put together

- `src/shared/Sim`: rules without Roblox. Night (houses), Run (a night as a state machine), Bots (test players), Check (which steps the server believes), Profile (the save), House and Rooms (what stands where).
- `src/server`: Main (remotes), Group (up to four people in one house), Save.
- `src/client/Main`: glue only. Tell messages go through one queue; `night` builds the house and the rest waits for it. One place per frame decides who has the hands and the mouse (`Watch.state == "in"` and the pause sheet shut). It also decides whether a doll you see has reached you.
- `src/client/World`: everything you see in a night, behind one door. House/* builds rooms, front, traps, gate. Behind (dolls), Prints, Person, Wear (gifts).
- `src/client/Hud`, `Title`, `Caught`, `Result`, `Settings`: the screens. Kit/Sewing draws all of them. Above is the model of the house seen from above.
- `src/client/Watch`: what tests can read: state, world, path, and `beats`, a list of what happened and when.
- Hands never uses the mouse directly: look speed changes what Roblox's own camera just turned, so mouse, thumb and stick feel the same.
- A break: `World.hear("broken")` calls `impact` (lamps dip, short stop, kick), `Behind.Line.burst` and `Doll.burst` (pieces, red glow). `Hud.smash` does the beads, `Above.play` the same burst on the map.
- Eyes: `Doll.eyes`. `World.step` opens them at 6.5 studs in plain sight, the server's "close" again, `Behind.Line.stare` and `World.dread` in the caught moment.
- `Client/Bust` draws the head for the beads from the real character. Carved meshes stay invisible in a ViewportFrame, so the head there is a plain egg with the face painted over it.
- One clock: `workspace:GetServerTimeNow()`. Pausing moves every start time by the length of the pause.

## Learned the hard way

- Roblox draws any sky almost black at night, so the moon is the sun at 9.2 o'clock under a painted sky.
- A Modal button frees the mouse even inside a hidden list. Only make them while a screen is open and destroy them with it.
- The hidden lab cannot lock the mouse, so mouse faults only show in a real Studio window. The routes count Modal buttons instead.
- The lab's arrow keys arrive as KeypadFour and KeypadSix.
- Glass with any gloss hides who walks behind it. Panes are invisible.
- A trap set under your own feet is hidden by the person's mittens. It goes on the footprint nearest to 4 studs in front of you.
- Hidden test windows on this PC draw about 15 frames a second. Judge milliseconds (`lab/perf.py`), not frames.

## Test runs

From the top of the worktree:

- `python lab/playtest.py the-way-you-came --seconds 330 --out lab/out/play` plays nights 1, 2 and 3 with real keys.
- `python lab/playtest.py the-way-you-came --routes lab/routes/caught --seconds 240 --out lab/out/caught` does the awkward moments: caught, turning in the front door, standing in a sinking gate, pause, nights 4 and 5.
- `bash lab/routes/friends/run.sh 110` plays night 1 with two real clients. It only gives logs, the pictures stay empty.
- Add `--device iphone_14` to the first two for a phone screen.
- What happened: `grep -a "LAB_LOG\|DRIVER_ERR\|rror" lab/out/<name>/the-way-you-came/output.log`

## State and next steps

What works, what was not tested and the known faults are sections 4 to 6 of REPORT.md. Next: somebody plays nights 4 and 5 and listens, then the list of faults from the top.
