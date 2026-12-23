# Notes: The Way You Came

> The game was redesigned on 2026-12-23: docs/design.md, and docs/rules.md for the code. What follows describes the first version.

Step 1 is chapter 1, endless floors, one player. Plan: docs/vision.md. Choices and sources: docs/decisions.md.

## Craft vocabulary

- **Echo**: everything the one behind you does is something you did sixty seconds ago.
- **Read**: you can always work out where it is from what you did.
- **Tell**: a sign of it (steps, a click, a lamp, a door) that carries its place.
- **Dread gap**: the quiet between two tells. Never longer than 45 s, because the tells carry further the longer it is quiet.
- **Margin**: studs or seconds between you and it at the closest point of a floor. Shrinks from 30 s to 8 s as you climb.
- **Loop**: a second way round. Every floor has one; the way back with the key must never be the way you came.
- **Wing**: the part with only one way in, where the key is.
- **Sight line**: windows across a courtyard, doors in a row. You see it long before it can reach you.
- **Anchor**: the light over the stair door, the ticking clock by the key, the blue pane over every door.
- **Release**: the landing. Safe, warm, and the place where the floor is explained by the dollhouse.
- **Wrong detail**: something small nobody points at (the photograph, the hall painting, the clocks at one minute to).

## How it is put together

- `src/shared/Sim`: rules without Roblox. House (generator), Walk (solver and routes), Trace (what is replayed), Verdict (the one line), Signs (hearing), Check (is a step possible), Rooms, Finds, Profile, Pacing.
- `src/server`: Main (remotes, tester), Group (a house belongs to a group: `players`, `behind`), Save.
- `src/client`: Main (glue), House/* (build a floor), Behind (its body), Landing, Dollhouse, Pictures, Title, Settings, Tester, Sound, Hud, Hands, Night, Watch (what tests can read).
- The server sends the plan of a floor; the client builds the walls. The server checks steps against the plan.
- One clock: `workspace:GetServerTimeNow()`. It is the trace at now minus 60.

## Learned the hard way

- Roblox draws any sky almost black at night, so the moon is the sun at 9.2 o'clock under a painted sky.
- Glass with any gloss reflects candles and hides who walks on the other side of the court. Panes are invisible.
- The lab's arrow keys arrive as KeypadFour and KeypadSix.
- Smooth plastic walls show a hard white spot beside every lamp; plaster does not.
- Furniture is carved while the title is open; a floor never waits for a piece, it is put in place when it is done.
- Coroutines that each watch their own clock add up: sixteen pieces at 5 ms each is 80 ms in one frame. They share one budget now.
- A ViewportFrame on a wall stays blank unless its SurfaceGui hangs under PlayerGui (Adornee points at the wall).
- Hidden test windows on this PC draw 15 frames a second while a Studio window is open on the desktop. Judge milliseconds (`lab/perf.py`), not frames.

## State and next steps

See the end of REPORT.md for results and gaps. Step 2 is two to four friends in one house: `Group.players` and `Group.behind` are lists already.
