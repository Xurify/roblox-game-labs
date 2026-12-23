# Doppel Agents: report

## 1. Open it

- File: `C:\Users\Stream\Projects\_Roblox\doppel-agents\build\doppel-agents.rbxl`
- Alone: double-click it, then **Play (F5)**. Bots fill every empty place.
- More players: **Test > Clients and Servers**, 2 to 4 players.
- Phone: **Test > Device Emulator**, any phone, landscape.
- The Output window shows `[Doppel Agents] server ready (proto-0.1)` and `client ready`. One warning is expected in an unpublished place: DataStore is unavailable, so profiles stay in memory.

## 2. One minute of play

1. **Title.** Eight black silhouettes and one in ochre. Press any key. The curtain closes to a small hole and opens on the grand hall.
2. **First look.** A guest stands in front of you, to the side. Walk up, press `E`. You turn into them in a flip of paper scraps, and your paper doll in the corner changes too.
3. **First secret.** Follow the small arrow to a writing desk, press `E`, wait 2.5 s. You reach rank 2.
4. **Run (hold `Shift`) past the guests.** The eye in the corner opens, and the band loses its instruments one by one. Walk again and they come back.
5. **F2, then "Unmasking".** The music stops, a finger snaps, and the people who stood beside you take off their masks. Then the gazette: your longest cover, your open file on a rival, one button.
6. **Press `E`.** The next heist starts, with that rival on the guest list.

## 3. Retention hooks

`F2` or the gear on the left edge opens the test bench. `Tab` opens the dossier. "Photograph" there calls the photographer (not played yet): stand still, or be ringed.

| Hook | Test bench | You should see |
| --- | --- | --- |
| H1: first action in 10 s | Start the game | A guest worth copying in front of you |
| H1: a win by minute 2 | Search the first desk | Rank 2 and the Slate Suit |
| H1: no empty queue | "Remove rival", "Add rival" | The heist is always running with 8 agents |
| H2: one more round | "Unmasking" | Unmasking, longest cover, open file, "Beat Juniper again" |
| H2: rare looks | "Rare outfit" | A red ribbon on the card in the wardrobe, an announcement to the server |
| H2: visible next unlock | "End heist" | Rank bar and the next unlock on the gazette |
| H3: coming back | "8 h away" | A telegram: which rival is on tonight's guest list, and the score |
| H3: overnight reels | "Reel", dossier > Decoder, "+1 day" | The countdown ends and the reel can be collected |
| H3: tailor every 2 h | Dossier > Tailor, "+1 hour" twice | New stock |
| H3: new layer on day 4 | "Day 4" | Meridian Observatory and the agent Moth open |
| H4: trading | Dossier > Trade > "Sit down" | Swap with the fence, or with a player: both lock, both shake |
| H4: gala night, hourly | "Gala night" | 88 guests, a bonus vault, 3 times the rare looks |
| H4: weekly client | Dossier > Missions, "+7 days" | A new case file |
| Saving | "1,000 cred", "Leave + rejoin" | The balance, the open file and the longest cover are still there |

## 4. Checks

```text
ok   format
ok   lint
ok   sourcemap
ok   types
ok   build
ok   tests
CHECK PASSED
```

Lune: 53 passed, 0 failed.

- Bots move like guests: worst gap 5.0% to 6.8% over three seeds (target under 10%). Standing still or sprinting is 132% and 114% off, so the crowd gives those away.
- Crowd of 80: 0.007 ms a tick on average, 0.012 ms at p95 (target 1 ms).
- A first session ends at 65% of the way to the next unlock (median).

Played in Studio by a driver that walks and presses keys like a player:

- Two full heists, both won, 0 script errors, one expected DataStore warning.
- First new look about 6 s after the start, first secret and rank 2 at about 14 s, spotted at 15 s, lost the guard at 18 s.
- Heist one: longest cover 0:10, open file on Juniper 1 - 0. Heist two: longest cover 0:33, open file on Vesper 1 - 0. The numbers on the gazette match the server's.
- `E` on the gazette: the next heist is on screen 3.7 s later, and the driver walks in it. On a quieter machine 2.7 to 2.9 s.
- The next heist opens with "Vesper is here tonight. Always a blue gown and a feather".
- A third full run did not finish: the driver wedged itself under a side stair for 268 s. That gap is now a solid wood panel; a driver walked at two of them for 3 s each and was stopped outside.
- Two local clients in one server: both in the same heist, 0 errors, 38 to 43 frames a second on the client that had finished loading.
- 54 to 57 frames a second at 8,400 parts, on a machine that ran up to eight other Studios.

## 5. Scores

Independent tester, 2026-12-23: **8.7 / 10**, given before the last round of fixes. The table below is the builder's own view.

| Axis | Score | Evidence |
| --- | --- | --- |
| First-minute clarity | 8 | One order at a time; the driver had a look at 6 s and a win at 14 s without reading more than that |
| Game feel | 8 | Paper flip on every copy, an eye that opens, music that empties out, a real pause before the unmasking |
| Mobile comfort | 6 | Seen on a simulated iPhone XR, 0 errors, 48 fps on this PC: the hall, buttons, unmasking and gazette all fit. The driver pressed keys, so thumbs on the touch buttons are untested, and the action button icon and title position were fixed after that run |
| D1 hook | 8 | Open file, longest cover and the next mark all sit on one page with one button |
| D7 hook | 7 | Telegram, overnight reels, tailor every 2 h and a new map and agent on day 4; proven by specs and the test bench only |
| Originality | 8 | Hiding among guests who move like you, and a curtain call that shows who stood beside you |

## Known gaps

1. No person has listened to the sound mix. Which sounds play is logged; how they sound together is not judged.
2. Full heists have only been played alone against bots. Two local clients joined the same heist and saw each other with 0 errors, but no two people have played a round together. No published server, no real phone.
3. No full heist has been replayed since the stair panel went in.
4. A rare mutation dyes the costume in the dossier pictures, but not yet on the figure in the hall.
