# Two players in one bus

Run from the game directory in Git Bash. Use a fresh directory for each recording. Reserve three Studio slots for each pair. The launcher closes as soon as its own test server starts. Do not run other tests from this checkout while a pair is running.

```bash
export LAB_STUDIOS=9
bash scripts/friends.sh 2 260 ../../lab/out/duo-first 1
bash scripts/friends.sh 2 460 ../../lab/out/duo-work 2
bash scripts/friends.sh 2 230 ../../lab/out/duo-cases cases
bash scripts/friends.sh 2 210 ../../lab/out/duo-curled drop-curled
bash scripts/friends.sh 2 250 ../../lab/out/duo-sleeper drop-sleeper
bash scripts/friends.sh 2 260 ../../lab/out/duo-road late
bash scripts/friends.sh 2 260 ../../lab/out/duo-stop late-stop
bash scripts/friends.sh 2 270 ../../lab/out/duo-wave late-wave
python scripts/friends/sheet.py ../../lab/out/duo-work phasestop1,work-tyre,work-tree,report-full 0
```

- Each pair uses a server and two Studio clients. The lab injects the drivers only in a copy. It uses real remotes and server proximity checks, with scripted positions and steering. The solo test uses keys.
- In a numbered trip, Player1 drives and Player2 checks cards, serves kids and boxes aliens. Both work outside. The first trip uses new profiles. Later numbers use the Studio trip selector.
- In `cases`, both players compete for the wheel, extinguisher, mug, Lost and Found box and sleeping kid. One client applies reliable messages 250 ms late. A server-side reset kills the driver's Humanoid. Rejoins discard the avatar, run the real leave and join functions and deliver ready before the profile. The test connection stays open until the driver actually leaves during the wave.
- `drop-curled` adds a client while the first is already in the workshop. That friend disconnects while curled. In `drop-sleeper` the carrier disconnects and the driver delivers the kid. Both require the remaining player to drive on alone.
- `late`, `late-stop` and `late-wave` launch a new Studio client via AddPlayers from the moving bus, the first stop or a forced trip 2 wave. Joining the server, spawning an avatar and finishing client startup happen at different times.
- Every 0.22 seconds plus scheduling time, each client logs applied state and replicated physics on the server clock. The comparison follows each kid, card, lamp and item separately. It checks the physical seat against the driver, and the door against both collision and the visual target. Lead samples are continuous, with one second of lead tolerance. Reports are compared field by field for fresh profiles. Personal records can differ between real accounts.
- Recordings include Creator logs and named in-game JPEGs. CoreScript diagnostics stay in the logs. The comparison counts them separately from game failures. Frame stalls can extend the measured time to the next agreeing sample. This test does not compare every rendered frame, exercise packet loss or prove human input on touch and gamepad.

## Co-op checks, 24 December 2026

Local recordings under `lab/out/` contain one Creator log per process and JPEGs for each player. Times to report use each client's own start. Overlap counts only the time both clients sampled on the same server clock, including the workshop after the trip. All rows below exited 0. No compared field differed for over one second.

| Run | Limit (s) | Overlap (s) | Observed |
| --- | ---: | ---: | --- |
| coop-work | 460 | 414.8 | Trip 2, tyre and tree, reports at 298.78 and 297.66 s, 10 home, 147 coins, 70 lead |
| coop-late | 260 | 165.5 | New client on moving road, 4 home, 52 coins, 80 lead |
| coop-stop2 | 225 | 112.3 | New client started during boarding, 4 home, 58 coins, 97 lead |
| coop-wave | 225 | 110.6 | New client in forced wave, only about 2 s of shared wave before it ended, 1 home, 12 coins, 86 lead |
| coop-faults | 220 | 112.4 | Races, pranks, reset, two curls, sleeper transfer, 250 ms receiver delay, wheel reclaimed 0.68 s after observing driver leave |
| coop-final | 260 | 206.0 | Trip 1 after merge, reports at 197.99 and 196.12 s, 5 home, 93 coins, 100 lead |
| coop-curled | 198 | 45.5 | Fresh client added in workshop, helped up then disconnected curled, remaining player drove to leg 4 |
| coop-sleeper | 212 | 88.4 | Carrier left, kid 1 returned to seat 2. Driver lifted the same kid 1.42 s later, delivered them and reached the workshop |

Trip 2 predates the extra physical door and mist checks. The road join predates the mist check. A previous stop join exposed a 1.85 s stale wish and 4.88 s of mist. A previous driver kept seeing an alien for over two minutes. The replay checks the actual client tables, door target, seat weld and report. The visual inspection is by selected pictures only. The keyboard solo trip in `coop-solo` finished in 237.9 s with exit 0. Its separate probe flagged 14 fps, stalls, small text and camera coverage including the mirror and trim.

### What failed and what changed

- A client could say ready before its profile loaded. The server remembers that request and sends the snapshot once it can answer. Joins at the end of a leg now reach the bus as well.
- A partial snapshot omitted waiting cards, hands, a live wave and other ongoing action. Building riders could yield while newer events ran. The snapshot includes live state, the client queues updates during that build, and preloads approaching riders and scenery. Rejoining the same leg no longer triggers the fog transition twice.
- An observer who missed the carrier could keep seeing a boxed alien. The box event now names the captive. A rescue waved through by hand could miss its bonus. Both boarding paths grant it once. The report rolled the handwritten remark once per player. It now rolls once per crew.
- A reset could leave the server wheel occupied, cancel movement speed limits incorrectly or keep an unfinished hold alive. Death releases the wheel, hands and actions. An empty seat or idle driver can be relieved. A boxed player cannot put the other player in a second box. Each drink has its own progress and each extinguisher has one holder.
- Replanning in the workshop could restock an already taken mug or lose a pending fitting. Preserve inventory, reject a duplicate pending purchase, track the carrier and clear or return the part when a player leaves.
- The rescue opening could look shut. The visual door follows the wave while the collision barrier keeps players inside. Lead and phase display now use the new state before drawing.

### Solo checks

`python scripts/fair.py 300 'solo trip'` gave identical results before and after changing the keyboard driver. No Tune changes. Trip 3 finished 100%, mean lead 50.1, mean minimum courage 38.8. Trip 5 finished 98%, mean lead 33.0, mean minimum courage 19.1. Zero storm endings in both. Trip 5 had 2% courage endings.

Keyboard results below use 5 s courage samples plus explicit curl events. These are separate generated routes. They do not isolate the effect of the key changes. The first trip 5 driver spent over a minute in the aisle in a wave. The updated player gets back to the wheel and uses the existing G action.

| Run | Seconds | Lowest in wave | Lowest overall | Curls | Exit |
| --- | ---: | ---: | ---: | ---: | ---: |
| coop-three | 423.5 | 44 | 4 | 0 | 0 |
| coop-five | 436.2 | 0 | 0 | 3 | 0 |
| coop-three-keys | 455.9 | 72 | 64 | 0 | 0 |
| coop-five-keys | 431.7 | 72 | 72 | 0 | 0 |

## UI handoff

At 933 × 623 the report starts about 60 pixels beyond the left edge when the drawing is present. Both players lose text. See `lab/out/coop-work/sreport-Player1.jpg` and its Player2 pair. Keep the slide but clamp the resting center against the scaled paper width. The following patch was checked with `git apply --check` and is left for the UI owner.

Use the file `lab/out/coop-work/shift-report.patch` with context, or use `git apply --unidiff-zero` for this compact version.

```diff
diff --git a/games/the-bus-game/src/client/Ui/Desk.luau b/games/the-bus-game/src/client/Ui/Desk.luau
--- a/games/the-bus-game/src/client/Ui/Desk.luau
+++ b/games/the-bus-game/src/client/Ui/Desk.luau
@@ -151 +151,5 @@
-		frame.Position = UDim2.new((o.x or 0.5) + from.X * x, d.shift.X * f, (o.y or 0.5) + from.Y * x, d.shift.Y * f)
+		local center = o.x or 0.5
+		if o.name == "Report" then
+			center = math.max(center, math.min(0.5, (o.w * 0.5 + 18) * f / math.max(1, Set.view().X)))
+		end
+		frame.Position = UDim2.new(center + from.X * x, d.shift.X * f, (o.y or 0.5) + from.Y * x, d.shift.Y * f)
```
