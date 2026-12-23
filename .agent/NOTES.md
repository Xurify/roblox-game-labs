# Resume here

- 2026-12-23: the 11 game repos and the shared folders were joined into this repo, `Xurify/roblox-game-labs` (private). Layout: [README.md](../README.md).
- Everything below is the older log, unchanged. Its paths are from before the move: `_kit` is now `kit` and `docs`, `_lab` is `lab`, `<slug>` is `games/<slug>`, `PLAY` is `play`. Old commit numbers: `docs/commit-map.txt`.
- Play-test results, recordings and pictures from before the move were not copied. They are only in the old folder on the owner's PC.

# Redesign of the 11 Roblox games (started 2026-12-21, deadline about 00:30 EST 2026-12-22)
- User asks: beautiful, fun, UI polish that matches each game's feel; desktop first; Studio only on a hidden desktop; one builder per game plus a couple of reviewers.
- Shared brief: `_kit/BRIEF.md`. Art directions: `_kit/directions/<slug>.md`. Lead notes to builders: `_kit/feedback/<slug>.md`.
- Kit: `_kit/client/Kit` is copied into each game's `src/client/Kit`. Test rig: `_lab/lab.py`.
- Server owns plain tagged parts; client dresses them with code-built meshes (Mesh/Image APIs must be enabled in a published game's settings).
- Sound is limited to Roblox's 11 built-in samples.
- Nothing is pushed or published. Each game commits on its own feature branch.

## 2026-12-22 20:55: owner's decision on where and how to work
- Stay in this parent thread ("just do what makes the most sense") and be efficient on token costs. Do not move work into the [RBX] threads.
- Measured at 20:53, 14 minutes in, 11 builders: 5.7M tokens cache write, 54M cache read, 0.5M output. Cost = number of calls x context, so passes are now short and targeted (new section in `_kit/BRIEF.md`).
- Promised to the owner (20:57): at the very end, update each of the 11 [RBX] threads with one review message: what changed, how to open the build, a 60-second test route, best shots (absolute paths), final score, known gaps. A send starts a turn there, so write the full text here, use `t3_thread_send` with `freshContext: true`, and ask the thread only to show it, no tools.
- After workflow wf_d9425906-c69 ends: no more rounds for all 11 at once. Only games with a clear, named flaw get another pass, a few at a time; a game that gains less than 0.2 in a pass is parked and reported to the owner with the reason.

## 2026-12-22 20:42: signed in again, round 2 running
- The owner signed in at 20:34. Rig proven: 1 lab run, 1 two-player run, 5 parallel lab runs, starts about 4 s apart, no sign-out. The owner has two Studio windows open (their own, leave them alone).
- Round 2 (and 3 where needed) launched for all 11 games from the parent thread with scratchpad `rounds.js`; results land in `_kit/feedback/<slug>.md`.
- The owner knows that the redesign ran in the parent thread and not in the 11 [RBX] threads (idle since 2026-12-20) and may ask to move it there.

## 2026-12-22 15:45: cleanup without Studio finished, still signed out
- All 11 games: check.sh PASS, clean trees. Nine games hold commits that were NEVER PLAYED (subjects say so); `build/*.rbxl` of those nine is deliberately the older version from before 13:25. The new builds are in scratchpad `unplayed/`; running check.sh in a game replaces its build with the new version.
- `playchecks/<slug>.md` in the scratchpad: what to look at first and open review questions; `rounds.js` points builders to them.
- Known: frostline `Match.snatch` (781e9f2) has no remote or button, so players cannot use it yet.
- Sign-in watches ended 15:32, 17:30 and about 19:25 without a sign-in; no watch is running now. Resume when the user says they signed in: one `lab.py` run, one `mp.py` run, 2-3 parallel runs to prove the start gate, then launch `rounds.js` fresh for all 11.

## 2026-12-22 13:36: Studio signed out, round 2 stopped
- 13:25 round 2 started eight Studios within 2 s. They all renewed the same saved login; since 13:26 every Studio stops at the login page. Likely Roblox revoked the login; not proven. Only the owner can sign in.
- Rig fixed: `_lab/lab.py` and `mp.py` start one Studio at a time (`slots/start`), stop within 2 s when signed out (`slots/signed_out`), print "NOT RUN, this is not a pass" and exit 3. Signed-out path tested; the start gate with real parallel runs is NOT tested yet.
- Round stopped 13:33. Unfinished edits still in the work trees of cloudwright, sandsail-corsairs, doppel-agents, catalyst-isles, chaos-channel (check.sh fails: missing imports/types) and primal-hunt (passes). Copies: scratchpad `clean/<slug>.edits.patch`.
- `build/*.rbxl` of nine games were rebuilt from the last commit before 13:25, so they are playable. Commits after 13:25 (dodgeblitz, scrap-titans, frostline, catalyst, sandsail) were never run.
- After sign-in (`_lab/wait_signin.py` ends): one lab run, one mp run, three parallel runs, then launch scratchpad `rounds.js` fresh. Goal: 9.7 for every game from independent testers.

## Redesign night, 2026-12-21 (lead log)
- 20:50: `_lab/lab.py` had missed all script errors (it read only the CreatorOutput tag). Fixed and proven with planted errors. "0 errors" results from before then don't count.
- `_lab/mp.py`: hidden two-player test. `_lab/verify.py <outdir>`: final check of all games (check.sh, desktop, phone, two players, git).
- `_kit/bar/`: pictures that set the interface standard. `_kit/feedback/<slug>.md`: lead and tester notes, newest first.
- Plan: testers round 1 about 21:50, round 2 about 22:50, builders stop 23:35, final check, report by 00:30.

## PAUSED 2026-12-21 21:06 (user needs the usage; resume after the session reset, when they say so)
- All builders, monitors and test Studios are stopped. Nothing is running. No play-tester round has run. Final check has not run.
- The work is unfinished; edits in progress are on disk, uncommitted. Read `git status`/`git diff` in each game before changing anything.
- check.sh passes and tree clean: anvil-brawl, catalyst-isles, dodgeblitz-arena. Passes with 12 uncommitted files: prop-panic.
- check.sh fails because builders were stopped mid-edit: chaos-channel (19 dirty), cloudwright (8), doppel-agents (13), frostline-express (13), primal-hunt (17), sandsail-corsairs (6), scrap-titans (13).
- Interfaces: done or close in anvil-brawl, catalyst-isles, dodgeblitz-arena, frostline-express. Still the old one at last look: prop-panic (new felt HUD committed 20:58, not seen by the lead), chaos-channel (seen 21:05). Others not seen since 20:50.
- Phone and two-player checks: only frostline-express and primal-hunt done (clean). The run for the other nine was stopped before any result.
- To resume: `.agent/pause-2026-12-21/builders.js` is the builder script (its clock times are old: update them), `review.js` the play-tester script, `shots/` the latest pictures. Unread notes for each builder are at the top of `_kit/feedback/<slug>.md`. The user's five hours stopped at 21:06 with about 3 h 25 min left.
- The build files of the seven failing games are the last ones their builders made, not the half-edited code. Running check.sh overwrites them.

## RESUMED 2026-12-22 06:25
- Eleven new builders continue from the saved work until 09:05. Testers about 07:25 and 08:25. Final check 09:05, report by 09:45.
- Backups of the unfinished trees: `.agent/pause-2026-12-21/<slug>-wip.tgz`.
- Builder run: wf_9d4a8690-3ba (task w25zlyu2p), script builders2.js in the scratchpad; copy in .agent/pause-2026-12-21/builders2.js.

## 2026-12-22 09:40 (final stretch; report before 11:00)
- Loops: one designed loop per game, built and played by a driver (`_kit/LOOPS.md`, each repo's README and INSPIRATION.md).
- Sound: no ElevenLabs (user finds it cheap). Two layers: built-in-sample engine `_kit/client/Kit/Sfx.luau` plays now; own synthesised sheets in `<slug>/assets/audio/*.ogg`, made by `_kit/foundry/build.py`, play once the owner uploads them. `_kit/foundry/upload.py` uploads with the owner's own key and writes the ids (tested only against a fake local server).
- Running: play-testers wf_17623966-94c, final builders wf_ab709051-541 (freeze 10:18, done 10:35). Then `_lab/verify.py`, frame rates with `fpswrap.py`, report.

## RESUMED 2026-12-22 13:20: goal is 9.7 for every game
- User: "It's fine, just continue to work on things until all of the projects are at a 9.7". No clock deadline. Usage window about 13:20 to 18:20.
- The 10:08 usage limit stopped the final builders; their work is committed or in the working tree. check.sh 11/11 at 13:22. All own sounds packed.
- Method: builder round, then an independent tester per game with `_kit/RUBRIC.md` (five areas, flaws and ceiling), repeat while under 9.7. Testers are not told the goal.

## RETROSPECTIVE 2026-12-22 21:00 (user asked to stop and learn; repair rounds are off until they answer)
- Round wf_d9425906-c69 was stopped at 20:57, nothing finished. Do not resume it. Uncommitted edits from it are still in ten trees (all but catalyst-isles);
  copies in `.agent/wip-20261222-2058/<slug>.patch`. They have not been checked or played.
- Where the usage went (own logs, input-equivalent tokens): builders 93%, independent testing 2.6%. 47% of the text builders re-sent was source code printed in chunks.
  A builder had read 121k to 149k tokens before its first edit.
- Testers wrote 88 flaws. 50 can be measured by a script. The most common, in all 11 games: something stands in front of what the player must see.
- New tools: `_lab/playtest.py` plays a build by a fixed route and writes `card.txt` (cover, camera, text, stalls, sounds). `_lab/map.py` lists files and functions, so nobody prints whole files.
  `_kit/REPAIR.md` replaces BRIEF.md for repair passes.
- Limits of the play-test: it caught 29 of those 50 (same kind of fault in the same game, a loose match). Frame rates are only valid with one or two Studios running:
  eight at once take the PC to 91% CPU. Two plays of one build can differ a lot, so compare the median of three.
- False alarms fixed: wide text boxes around short words, glow pictures, key caps, bounding boxes of arches, sample layers counted as sounds.
- Test Studios are signed in as the user's Xurify account. PID 85244 is the user's own Studio: never close it.

## 2026-12-22 21:40 repair pass and performance pass
- User: use Gemini Neon for a performance pass (audit, verify, fix); goal is a stable 240 FPS. Neon = provider `antigravity`, model `gemini-4-neon`.
- Running: repair workflow wf_9b605eb0-6d9 (ten games, at most three flaws each; was cut off once by a T3 restart and resumed) and the Neon pilot on catalyst-isles
  (brief `_kit/PERF.md`; it writes `_kit/PERF-RECIPE.md`).
- catalyst-isles 3248a5e: callouts out of the fight. Median of three plays each: middle covered 16% to 10%, overlapping words 11% to 6%.
- `_lab/perf.py` measures milliseconds per frame part, one Studio at a time. Catalyst before Neon: render thread 4.8 ms median, 7.7 p95; graphics card 5.3 and 7.6; budget 4.17.
- Next: quiet baseline of all 11 with perf.py, Neon applies the recipe to the other ten, then one independent tester per game on the final builds, then the report and the review message in each [RBX] thread.

## 2026-12-22 22:55 repair pass done (ten games, check.sh green, all committed, trees clean)
- Flaws: {'already fixed': 17, 'fixed': 29, 'better': 9, 'not fixed': 8}. Slow code seen on the way: `_kit/perfhints/<slug>.md`. Full results: workflow wf_9b605eb0-6d9 journal.
- Still open:
  - anvil-brawl: NEW, found while testing: a wave that never ended (90 s, no foe in reach) and a knockout at 97 health with only 12 damage taken -> A guard in 3aa2068 drops a lost foe from the wave and puts a lost player back in the ring within 0.4 s at full health (forced test for the player; the foe half is covered
  - chaos-channel: 4b. Words overlap 19% of the time -> 4, 2, 5 and 1% on desktop as the fixes went in. The final code was played once on desktop: 1%. Two more causes fixed: a disaster banner across the replay (e2bfb7e, 9 s in
  - chaos-channel: Seen, not on the list: disaster banners cover the middle of the screen -> 21, 18, 18 and 19% on desktop, 25 and 27% on a phone. I left the banner's place and size alone. The small rise is within what I would expect between plays, but with one p
  - chaos-channel: Seen, not on the list: by touch, a tap on a prop you hold makes another one instead of using it whenever MAKE is showing, so a medkit cannot be used f -> Unchanged.
  - doppel-agents: Measurement: the middle is covered about half of the time. What really hides the player or the goal? -> Note and marker now hang above the player's head, headlines end above the middle, telegrams wait for headlines, and the guard's '!' is capped at 150 px (it reached 702 px
  - doppel-agents: Middle covered on a phone (iPhone XR) -> Card 89%, my tally 85% (1 play). The orders card reaches into the left edge of the measured area; it does not lie on the player or the goal. The note's share fell from 13
  - doppel-agents: Measurement: view blocked by walls and arches close to the lens -> Card: 9, 10, 9, 8%. iPhone XR: 8%. The lens steps aside up to 3.6 studs, follows through doors and tilts over stairs. STILL ABOVE THE CARD'S LIMIT OF 6%: what is left is 
  - doppel-agents: Flaw 5, second half: a column hid the player completely -> Columns and stair posts beside the lens or between it and the player fade, decided 5 times a second. 'Player hidden' is unchanged within noise: 3, 1, 3% before, 2, 1, 2, 
  - doppel-agents: Seen on the way: the fixed route logged STUCK (against a desk, a sofa) in 3 of my 7 plays with the new lens and in none of 4 plays of the old build -> 3 of 7 plays. Cause not found. Walking from two of the same spots I got free 6 of 6 times on both the old and the new build, with almost equal distances, and my changes n
  - frostline-express: 6. The crew stands on top of the player and fills the lower half of the dining car -> 3 runs, medians: 0.1% hidden, somebody within 3 studs in 6% of samples, crew in front fill 6.8% of the lower half (runs 3.2, 6.8, 10.7). Standing on top of the player is 
  - frostline-express: Side check: 'lens blocked' on the fixed route -> 63%, 15%, 53% and 72% on the new builds. The spread is too wide to call it better or worse. In the 72% run the Mail Car luggage rack was near the lens for 46 s, probably 
  - sandsail-corsairs: Fixed route overall: words overlap -> words overlap 1%, 3 fails (hidden, stalls, fps), no script errors; one run
  - sandsail-corsairs: Seen, not on the list: card says 'player hidden' (captain behind the ship's lamp, wheel and own crew) -> 86% of the time in one run each. I did not work on it or find out why it rose. The probe looks for the small captain; the ship you steer is in plain view.
  - sandsail-corsairs: Seen, not on the list: phone text and layout -> iphone_XR: small text 75% of the time (log page tags about 10 px), close button 41 px, guide line overlaps the right end of the hull bar, dune within 7 studs of the lens 
  - scrap-titans: 3b. The camera looks steeply down -> 24 to 26 degrees at most, and steeper than 20 degrees for a median 12% (9.7 to 22.7%, seven desktop plays; 17% on a phone). The skyline was in view in the final pictures 
  - scrap-titans: 3c. An ally hides the fight -> 0.8% and 1.5% on desktop, 1.9% on a phone. Compared with the unfinished edits, that gain is within the noise. My first version, which faded allies only 30 studs past the 
  - scrap-titans: New, seen on the phone play and not on my list: small text on the results screen -> Not touched; for a later pass.
  - anvil-brawl: rookie duels became too soft (walk and swing wins with 76 to 97 health); ideas in its NOTES.md
- `_lab/perf0/<slug>/perf.txt`: frame budgets of the ten repaired games before Neon. perf.py runs take turns through a lock file.
- Neon on catalyst-isles: commits 0fa4166 to e620d68; scene draws p95 380 to 169, scene triangles 673k to 181k, shadow triangles 710k to 54k. Pictures compared by the lead: same look.

## 2026-12-22 23:15 performance pass on the other ten games
- User rule: looks before performance (memory looks-before-performance, `_kit/PERF.md`); then "continue with the performance changes and then I will play the games, we can always revert".
- catalyst-isles de87bb6: full look restored, invisible savings kept. Quiet p95, two plays each: scripts 3.1 to 0.85 ms, render thread 5.3 to 4.5, graphics card unchanged. Neon's full version: branch neon-pilot-240fps.
- Five Gemini Neon tasks run, two games each: anvil+prop-panic, chaos+sandsail, cloudwright+doppel, dodgeblitz+primal, frostline+scrap. Before builds: `_lab/before/`.
- `PLAY/` holds stable copies for the user, who is new to Studio and may be playing now. Refresh it only after the final checks, and tell them.
- After Neon: look at every `_lab/looks/<slug>/pairs_*.jpg` yourself, quiet perf.py before and after, one independent tester per game, then the report and one review message in each [RBX] thread.

## Calm start in Catalyst (after the first human play)
- User was confused by the instant free-for-all. Built and committed; copy in PLAY/catalyst-isles-calm-start.rbxl. Old copy kept.
- Check the other ten for the same three faults: too many bots at once in the first minute, more than one goal on screen, goal text too small. Do it after Neon's passes, before new testers.
- Lab pictures (CaptureService) leave out AlwaysOnTop billboards: tell testers, never score a "missing" sign from pictures.

## Neon performance pass: checked by me
- anvil-brawl 5668d7c, prop-panic 18f7660: ACCEPTED. All pairs read at full size except prop-panic pairs_6 (one row); no visible loss. check.sh passes, trees clean. Prop shadows are scoped per house for still props only, players are not affected.
- Still to do for both: quiet perf.py before (`--builds _lab/before`) and after, once no other Studio runs. Prop-panic is limited by lamp shadows inside the house; cutting more would show.
- Kit/Motion.luau KitCamera wrote FieldOfView every frame after the kick settled; fixed in both games, sync to _kit and the other nine.
- dodgeblitz-arena: accepted except 8760074 (hub building without shadow let tree shadows fall through onto the towers; undone by me). primal-hunt 7fe0166: ACCEPTED, yard retaken with the last build, no visible loss.
- looks.py fixed: old pictures are cleared first and missing pairs are named. Routes keep aiming the camera after cancel: use `--route _lab/routes/idle.luau --at 24` whenever wide views do not match. Neon's "all indistinguishable" missed both faults: always look yourself, and suspect any CastShadow=false on a big solid thing.
- Still open for both: quiet perf.py before/after.
- chaos-channel 925d1ce, sandsail-corsairs 09d5b00, frostline-express 90c96fb, scrap-titans 00fd588: ACCEPTED. Pictures retaken with the repaired looks.py and an idle player; I opened pairs_1 (four most different pairs) of each, no visible loss. chaos view5 had no picture. check.sh passes, trees clean.
- Touch buttons are now built on demand in sandsail and scrap. Tested on a phone screen with touch forced on (the emulator reports a keyboard and mouse, so touch HUDs never show there otherwise): same buttons, same places as before, no script errors.
- Seen, old: frostline's aurora has a hard vertical seam in the sky (both builds).
- Waiting: cloudwright + doppel-agents (Neon task ...39ec7c82...). NEXT: check those two, then quiet perf.py for ten games, one at a time, old and new; then the first-minute check from the Catalyst feedback; then new testers, PLAY refresh, thread messages.
- cloudwright b359813, doppel-agents 4d681c8: ACCEPTED (pairs_1 opened for both, no visible loss). All 11 games are through the performance pass.
- RUNNING: `_lab/timeall.sh 70 <ten slugs>` = quiet timing, results in _lab/time/{before,after}/<slug>/perf.txt. Do not start other Studios meanwhile. Two Studio windows of the user are open (85244 and 58664 = PLAY/primal-hunt): never close them.
- 2026-12-23 ~01:30: quiet timing done (_lab/time/*, run2). First-minute pass done and committed: chaos 6149e08, scrap 9be9931, prop a3b08c9, sandsail 95829a9, anvil 4bec368, doppel 49abe58. Route for it: _lab/routes_first, pictures _lab/first. Next: _lab/round2 = play-tests of the final builds, two testers (user limit: two delegates), then fix, verify.py, PLAY refresh, report, thread messages.

## 2026-12-23: pre-roll ad check and monetization ideas (docs only, no game code changed)
- `_kit/PREROLL.md`: 5 games need a join fix (chaos, dodgeblitz, prop, doppel, frostline), catalyst a small one, cloudwright optional, 4 are fine. From code reading; not tested with an ad. Ads reach such games from 2027-02-15.
- `_kit/MONETIZATION.md`: owner likes cheap purchases at tense moments. Revives only in co-op against bots, otherwise cosmetics. Not built.
- Round 2 scores and fix list: _kit/SCORES-round2.md. Fixing tester A's majors now.
- Later the same day: pre-roll fix built, tested and merged into the feature branches of dodgeblitz, prop, doppel, frostline and catalyst. Chaos merged at 01:25 (67f3b4d) and tested again (`src/server/Arrival.luau`). `build/` is new; `PLAY/` was not refreshed.
- Tester A's majors fixed and committed in primal, chaos, scrap, catalyst, anvil (2026-12-23). Real bug found: a Blood Moon while loading destroyed primal's cached sky and left the curtain down for the whole hunt. Not yet verified in play: chaos zone rush. Open: tester B's report, its majors, then verify.py, PLAY, final report, thread messages. playtest.py now clears old pictures first.

## 2026-12-23: tester B's fixes done
- Commits: cloudwright 5fadff7 (pirate chase: Config.Hunter, Bots.hunt, red ball shows where a shot lands; solid wrecks), doppel 8846b7d, frostline ba5dfc3, prop-panic ba3675b, sandsail 39e5851.
- Another user thread ("REPO game earnings estimate") added src/server/Arrival.luau (pre-roll ads) to catalyst, chaos, dodgeblitz, doppel, frostline, prop-panic. Keep it.
- Two Studios at once can lose key presses to one another: re-run alone before blaming the game.
- Final check passed (`_lab/final.txt`, re-runs in `_lab/final2`); PLAY refreshed (builds + pictures); all 11 [RBX] threads got their review message. Next: the user plays; their feedback decides the work.
- No re-score after the fixes: both allowed test rounds are used.
