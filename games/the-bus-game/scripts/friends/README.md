# Two players in one bus

Run from the game directory in Git Bash. Use a fresh directory for each recording. Reserve three Studio slots for each pair. The launcher closes as soon as its own test server starts. Do not run other tests from this checkout while a pair is running.

```bash
export LAB_STUDIOS=9
bash scripts/friends.sh 2 260 ../../lab/out/duo-first 1
bash scripts/friends.sh 2 460 ../../lab/out/duo-work 2
bash scripts/friends.sh 2 230 ../../lab/out/duo-cases cases
bash scripts/friends.sh 2 210 ../../lab/out/duo-curled drop-curled
bash scripts/friends.sh 2 210 ../../lab/out/duo-sleeper drop-sleeper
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
