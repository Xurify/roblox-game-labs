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

`F2` or the gear on the left edge opens the test bench. `Tab` opens the dossier.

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
@@CHECK@@
```

Lune: 53 passed, 0 failed.

- Bots move like guests: worst gap 5.0% to 6.8% over three seeds (target under 10%). Standing still or sprinting is 132% and 114% off, so the crowd gives those away.
- Crowd of 80: 0.007 ms a tick on average, 0.012 ms at p95 (target 1 ms).
- A first session ends at 65% of the way to the next unlock (median).

Played in Studio by a driver that walks and presses keys like a player:

@@PLAY@@

## 5. Scores

| Axis | Score | Evidence |
| --- | --- | --- |
@@SCORES@@

## Known gaps

@@GAPS@@
