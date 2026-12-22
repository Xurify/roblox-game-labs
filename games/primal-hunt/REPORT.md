# Primal Hunt: report (0.5.0)

## 1. Place file and how to run it
- Path: `C:\Users\Stream\Projects\_Roblox\primal-hunt\build\primal-hunt.rbxl`
- Solo: double-click it, wait for Studio, press Play (F5). Output shows `[Primal Hunt] server ready 0.5.0` and
  `[Primal Hunt] client ready 0.5.0`. The only expected warning is the one DataStore fallback line in an unpublished place.
- Multiplayer: Test > Clients and Servers, 2 to 4 players. Bots fill the empty roles.
- Phone: Test > Device Emulator, landscape.

## 2. 60-second test script
1. **0 s.** The title fades up over the lodge clearing. Press anything. You stand on the porch, facing the hunt arch.
2. **3 s.** Press H (or walk through the arch). You are in the forest in under a second with three bot hunters.
3. **5 s.** Hold the left mouse button at the nearest prey or beast. The fang mark under the cross snaps shut, bones pop out.
   First hit 1.2 s and first kill 2.1 s after the hunt starts, in the driver run.
4. **10 s.** Follow the paw mark to the beast. Right-click throws the harpoon and the line holds it.
5. **20 s.** Press F2 and choose **Evo**. The heartbeat speeds up, the cocoon cracks, everything goes quiet, the beast bursts out
   and the ground heaves.
6. **35 s.** F2, **Now** (the beast wins). It gets away and the lodge names it. The hide shows your wounds where you made them,
   one true line, one number and the next mark.
7. **40 s.** Press H: "Hunt Drag-Foot again" (your name will differ). The same beast is back with the same wound still open.
   Hits on that wound sound wet and show amber fangs.
8. **50 s.** F2, **Killed**. "It took 2 hunts. It is over." Go to the lodge: its plaque hangs on the wall.
9. **60 s.** F2, **Day away**. The porch line says where the beast was seen and fresh tracks lead from the porch.

## 3. Retention checklist (F2 or the small tab at the screen edge, Studio only)

| Hook | Tester button | What you should see |
| --- | --- | --- |
| H1 first action | none, press Play then H | in the hunt in under 1 s, first kill within seconds |
| H1 never an empty hunt | Bots: Add, Remove | the pack strip and the roster change at once |
| H1 signature moment | Evo, Stage 2, Stage 3 | cocoon, burst, ground heave, new body |
| H2 the one that got away | beast: Now, then hunt again | named beast, wounds kept, running score |
| H2 the kill | beast: Killed | trophy, number of hunts it took, plaque on the lodge wall |
| H2 rare mutation | Volcanic | a glowing trophy and a line to the whole server |
| H2 next unlock | Rank 4, Rank 10, Max | the unlock strip under the results and in Records moves |
| H3 overnight bench | Benches, or start one and add 1 day | the bench is ready to collect |
| H3 merchant every 2 h | add 1 h twice | new stock and countdown |
| H3 day 4 to 6 layer | Day 4 | Gloomwing, the winged beast, can be played |
| H3 coming back | Day away | "seen in the north-east woods", tracks from the porch |
| H4 trading | Rank 4, then Merchant | trophy swaps with the Lodge Trader |
| H4 hourly events | Blood Moon, Stampede, Chaos, Clear | red sky and choir; a herd; a 2 v 8 hunt |
| H4 weekly work | 7 days | new weekly tasks in Records |
| Saving | Leave and rejoin | the same bones, rank, trophies and open file |

## 4. Check and tests

```text
(see below)
```

@@RIG@@

## 5. Self-score
- **First-minute clarity 8/10:** one lit arch, one button. In the driver run the first hit came 1.2 s and the first kill 2.1 s after
  the hunt began. No person who had never seen it has tried it yet.
- **Game feel 7/10:** the shot, harpoon, wound hits and evolution all have their own picture and sound. Nobody has judged them by hand
  and ear; they were checked from frames, timings and the list of sounds played.
- **Mobile comfort 6/10:** buttons are sized for thumbs and the phone run has no errors, but no real phone was used.
- **D1 hook 8/10:** the beast that beat you has a name, your wounds and a next number, and is one press away.
- **D7 hook 7/10:** overnight benches, a merchant, a day-4 beast, tracks after a day away. Proven in simulation, not with players.
- **Originality 8/10:** the grudge file is built from your real damage, drawn on a hide in the game's own art.

## Top 3 known gaps
1. One forest and two beasts. The names and wounds vary, the place does not.
2. The trade screen only deals with the Lodge Trader. The server rule for player-to-player swaps exists, without a screen.
3. Sound mix and difficulty were tuned from logs and simulation, not by people playing.
