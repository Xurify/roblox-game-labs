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
- **Trip**: once in and out again with somebody. A night has as many as you dare.
- **Hold**: the buttons of tonight that are out of the house but not in the jar. "Stop" keeps them, being caught loses them.
- **The turn**: your dolls walk out, stand beside the door for 7.5 s, and go in again.
- **Crack**: the floor opens where two dolls are about to break each other.
- **Hole**: what stays of it. The other dolls edge past it for the rest of the night.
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

## The loop, in the words of docs/design/LOOPS.md

Trigger: somebody is out, the night is won, and the door is still open. Question: one more? Truth: the map of the whole night, every trip on it. Number: people out in one night, big; "Best 3" from the second finished night on, a new best at once names 4. Next thing: "Next" (or the same night). Exit: "Stop", always there, keeps everything.

## One more: who draws what

- `Main`, handlers `saved`, `wait`, `choose`, `vote`, `trip`, `crack`, `heal`, and `onOut`: the order of things. Nothing is drawn there.
- `src/client/Porch`: the moment itself. Turns your view round to the door in 0.7 s while mouse, thumb and stick keep working, plays the steps of the dolls that are inside, pours the buttons into the real jar. While `Porch.isOn()` it is the only one that moves your view.
- `src/client/Choice`: only the patches. The names `OneMore` and `Stop` and `Choice.key` are what the test routes look for. E, Enter, Space or gamepad A = one more, Q = stop.
- `World.lure(who, trip)`: house dark, ball of yarn rolls in (`House/Ball`), waits in the hall. "trip" brings the lamps back and the ball runs on to the person. `World.lay` is the same yarn without the ball.
- `World.ending(done, final)`: `final = false` is the short look from the garden at what you just got, only when it is new. `final = true` is night 5.
- `House/Crack`: one crack. World opens it on `crack`, `broken` bursts it, `heal`, `again` and `out` close it. After a crash a new one is made at the server's `hole` and stays in `World.scars`: dark, some boards, `wake(k)` lets it glow while a doll goes past.
- Dolls at a hole: `Behind.Line.round(plan, holes)` bends the walk, `Behind.step` turns the arms, legs and head (`edge`, `look`), `Prints.round` moves the footprints.
- About a crack: It grows from the moment it hears of it until `at`, and it closes by itself 1.5 s after `at`.
- `Above.play{ trips }` draws all trips, `Above.row` the people on the table, `Above.spill` the jar that falls over. `Result` puts them in order and counts: every person that lands calls back.
- The best: `Title` shows it when `profile.ended >= 2`, `Result` when `showTop` is set. Both take `profile.top` and `mark` from the server.

What comes when (all fields are in `src/shared/Contract.luau`, THE PORCH):

1. You step out with somebody: `saved { by, night, name, colour, out, pay, have, stars, seconds, gift?, profile }`, `buttons { have }`, `door { till }` (far away: it stays open), `wait { ask }`, `pause { on = true, at, over = 1.2, porch = true }`. The server puts you on the porch and holds you. In 1.2 s the night runs on by 7.5 s, then it stands still. Your dolls do the same after you, 15 s and 30 s later: out, 7.5 s beside the door, in again.
2. 1.2 s later, at `ask`: `choose { out, have, lose, next = { name, colour, pay }, same, till? }`. `have` can be higher than in `saved`: a crash in between pays, too. Until then `crack` and `broken` can come quickly one after the other.
3. You answer once: `Ask("choose", "more")` or `Ask("choose", "stop")`. Everybody hears `vote { who, more }`.
4. More: `trip { trip, out, have, person = { name, colour, pay, room, x, z, route, length }, traps = { { id, x, z } }, most }`. You can walk. The clock still stands.
5. First step over the doorstep: `pause { on = false, shift }` (shift can be below 0), `door { till }`, then `line` with the wait beside the door. **No `go`**: the same line goes on. A friend who was still inside gets a new `go`.
6. Stop: `out` (Result) with `how = "stop"`, `buttons` = what went into the jar, `lost = 0`.
7. Caught on trip 2 or later: `caught { ..., last = true }`, after 2.3 s or `Ask("again")` comes `out` with `how = "caught"`, `buttons = 0`, `lost` = what is gone. Never `again`.
8. Night 5: `saved` and right after it `out` with `how = "home"`. No `wait`, no `choose`.
9. Out of the door without the person on trip 2 or later: `wait` without `saved`, then `choose` with `same = true`.
10. Any time after that: `knock { owner, k, at }`, 2.5 s before a doll that waited outside steps in again. World knocks and lights the red lantern.
11. At any time in the house: `crack { owner, k, other, x, z, at }` about 6 s before two dolls break each other. Then either `broken` with the same `owner`, `k` and `other` (burst), or `heal { owner, k, other }` (close it). `at` is server time: add `shift` when the pause ends. `again` and `out` end every crack without a `heal`.

Tester list (F2): "Out, choose" finishes the trip as if you had walked it, "Trip 3" puts you on the porch before the third trip with a house full of dolls, "Crash soon" makes two dolls break each other 24 studs from you in 7 s. Everything only works once you are over the doorstep, "Trip 3" also on the porch.

## The lies: who does what

- `Sim/Lies.arrange` puts them into the plan on the server: `plan.block` (night 1), `plan.loop` (nights 2 and 3, a room with `far = true`, 600 studs east). Tests that call `Night.make` themselves do not have them.
- `Group.lies` looks at every step: `stray` puts somebody into that room, `found` lets them out. The jump is an ordinary step of their line. `Run.at` and `Behind.step` do not slide over a jump (more than 40 studs in under a second).
- `client/Elsewhere` draws the room's doors, prints and mirrors. `House/Crate` is the crate and the hand. `client/LittleHouse` and `client/Shift` are the rest of night 1.
- `bash lab/routes/lies1/run.sh ["2 3"]` plays the nights side by side and lays the pictures out in `lab/out/lies`. `bash lab/routes/lies-friends/run.sh 130 90` plays them with two players.
- Tester panel: "Into the lie (nights 2, 3)" once you are inside.

## Learned the hard way

- A test player that does not hear the knock runs into the doll behind the front door. It looked like a fault in the rules and was none. Watch the ticks of one bad run before changing a rule.
- How long your dolls stand outside decides whether somebody who never looks gets through. Change `Config.Porch` only together with `scripts/pin.luau` and `scripts/trips.sh`.
- Roblox draws any sky almost black at night, so the moon is the sun at 9.2 o'clock under a painted sky.
- A Modal button frees the mouse even inside a hidden list. Only make them while a screen is open and destroy them with it.
- The hidden lab cannot lock the mouse, so mouse faults only show in a real Studio window. The routes count Modal buttons instead.
- The lab's arrow keys arrive as KeypadFour and KeypadSix.
- Glass with any gloss hides who walks behind it. Panes are invisible.
- A Beam with `Segments = 1` was never drawn in the hidden test Studio, with 12 it was. Look at the picture, not at `Enabled`.
- A forecast that looks every 0.05 s misses two dolls that see each other round a corner for a moment. All dolls walk the same walk, so one miss is a miss all night (`Sim/Crack`, `FINE`).
- After "Stop" the character turns to the camera's side as soon as nobody holds it. `World.ending` holds it until the screen is dark.
- All dolls walk the same walk, so where one pair breaks, every later pair would break, too. That kept the house empty until holes stayed open (`Sim/Hole`). Only one case is left: whoever stands about for 15 s makes dolls that stand in one another, and those still break every time. So the gate and the front door still have to work without a doll.
- Whatever moves a doll off its walk belongs into `line.path` (`Sim/Hole.bend`), never into the drawing alone: server, prints, touches and the forecast have to see the same place. And which way somebody walks is only known a moment later, so a step is final after 74 more steps. Before that rule server and client were 0.4 studs apart where somebody had stood still.
- Counting dolls in the house said nothing about fear: they were behind the player. Count what is **in sight** (`scripts/gauge`, `sight`), with a player who cannot see through walls (`scripts/four`). `Bots` can: it knows every doll within 60 studs.
- A clamp at the end of a smoothed way makes a jump. Whatever moves a doll aside has to be limited before it is spread, or along it (`SLIDE` in `Sim/Hole`).
- Test every "whoever stands at it" with somebody who stands beside it.
- Pictures of something fast: stop `world.frozen` in the route and hold back what the server says meanwhile (`lab/routes/hole`), otherwise the dolls in the picture break too early.
- The hidden lab can lose a single click when the PC is full. Click "Play" until the state changes.
- A trap set under your own feet is hidden by the person's mittens. It goes on the footprint nearest to 4 studs in front of you.
- Hidden test windows on this PC draw about 15 frames a second. Judge milliseconds (`lab/perf.py`), not frames.

## Test runs

From the top of the worktree:

- `python lab/playtest.py the-way-you-came --seconds 420 --out lab/out/play` plays with real keys what `PLAN` at the top of `lab/routes/the-way-you-came.luau` says: night 1 with two people, night 2 with two people, night 2 again and caught on the second trip.
- `python lab/playtest.py the-way-you-came --routes lab/routes/caught --seconds 240 --out lab/out/caught` does the awkward moments: caught, turning in the front door, standing in a sinking gate, pause, nights 4 and 5.
- `--routes lab/routes/porch --seconds 130` and `--routes lab/routes/crack --seconds 70` only take pictures: the whole moment on the porch with both results, and a crack from 13 and 24 studs away.
- `bash lab/routes/hole/run.sh 2` (night, then trip, how many, how near, seconds) takes pictures of dolls that pass an old hole, frame by frame, into `lab/out/hole2`.
- `bash lab/routes/friends/run.sh 110` plays night 1 with two real clients. It only gives logs, the pictures stay empty.
- Add `--device iphone_14` to the first two for a phone screen.
- What happened: `grep -a "LAB_LOG\|DRIVER_ERR\|rror" lab/out/<name>/the-way-you-came/output.log`

## State and next steps

What works, what was not tested and the known faults are sections 4 to 6 of REPORT.md. Next: somebody plays nights 4 and 5 and listens, then the list of faults from the top.
