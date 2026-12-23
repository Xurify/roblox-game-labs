# Chaos Channel: build report

## 1. Open it

- **File:** `C:\Users\Stream\Projects\_Roblox\chaos-channel\build\chaos-channel.rbxl`
- **Solo:** double-click it, then press **Play (F5)**. Bots fill every empty seat, and `Mx. Volt` directs when no person does.
- **Multiplayer:** **Test > Clients and Servers**, 2 to 4 players.
- **Phone:** **Test > Device Emulator**, any phone, landscape.

## 2. 60-second test

1. **Title.** Contestants stand on a lit stage under the show's name. Press **GO ON AIR**.
2. **On air.** Within a few seconds you are on the Sunset Backlot set with nine bots. Output shows `[Chaos Channel] server ready` and `[Chaos Channel] client ready`.
3. **First hit.** Run at the Stagehand and swing. The hit pops, the audience reacts, and a knockout stamps **CANCELLED!** across the sky.
4. **First prize.** Run into a trunk. It opens on contact and the parts fly to your gear slots.
5. **First disaster.** Open the Tester drawer (**F2**) and press **Low grav** or **Meteor**. A striped banner names it, and red rings mark each meteor before it lands.
6. **The loop.** Press **End** in the Tester drawer. Results show your place, one number to beat and who got you. Pick one of three cards and press **ROLL IT!** The next show opens with the disaster on that card.

## 3. Retention hooks (Tester drawer: F2 or the hammer tab)

| Hook | What it is | How to trigger it | What you should see |
| --- | --- | --- | --- |
| H1 | Playing within seconds | Jump to **Rookie**, then GO ON AIR | In the arena in seconds, with one hint at a time and no tutorial |
| H1 | An early win | **Rookie**, then **Start** | A soft Stagehand nearby, a Co-Star on your side, a bonus for the first knockout |
| H1 | Never an empty queue | **2 more**, **2 fewer**, **Start** | Bots fill all ten places at once |
| H2 | One more show | **End**, or **Trailer** | Results, then three cards, then a show that runs the picked card |
| H2 | A rival with a score | **Rival** | The bot that got you is booked again; the plate shows the score |
| H2 | An unlock in sight | **XP** | The level bar names the next unlock |
| H2 | Rare rolls | **Mutation**, or open a crate | Reveal stage with the real odds; rare ones are announced to the server |
| H3 | Previously on | **Been away**, then **Rejoin** | A short recap, once per visit, skippable |
| H3 | Overnight timers | Start a workshop job, then **1 day** | The costume is ready to collect |
| H3 | Two-hour merchant | Open the Prop Cart, press **1 hour** twice | New stock |
| H3 | Co-play bonus | Two or more players | +20% pay per extra person, up to +60% |
| H3 | A new layer on day 4 | Jump to **Day 4** | Glowshroom Marsh and the Director perks open |
| H4 | Trading | Open the Swap Meet | Player trades, plus the trader bot Fennel |
| H4 | Hourly prime time | **Prime 2x** | Coins and XP double for the show |
| H4 | Weekly call sheet | **7 days** | Four new challenges and a finale reward |
| Save | Leave and rejoin | **Rejoin** | Profile saves, clears and loads back |

Shop purchases are stubbed in Studio. Nothing for sale adds power.

## 4. Checks

`bash scripts/check.sh`:

```text
ok   format
ok   lint
ok   sourcemap
ok   types
ok   build
ok   tests
CHECK PASSED
```

Specs:

```text
economy casual: day7 L10 13 outfits | day28 L17 16/20 outfits 4/5 mutations, done day nil
economy heavy : day7 L24 17 outfits | day28 L45 20/20 outfits 5/5 mutations, done day 21
pacing: 200 sessions, end progress median 72% (p10 51%, p90 90%), first elimination median 22s (p90 27s), worst gap 32s, matches/session 4
signature: 1000 episodes, median 330s (p10 278s, p90 412s), director events min 8 avg 12.7, worst cold gap 17.0s
tests: 32 passed, 0 failed
```

Played in Studio by a scripted driver using real key and mouse input. These numbers are from one 147-second run:

- In the match 1.7 s after GO ON AIR, first hit 1.8 s later, first knockout at 3.6 s, first loot at 7.5 s, launcher made at 11.8 s.
- Knocked out at 81.1 s; results on screen at 84.9 s. Place, knockouts, coins, XP, tokens and rival score all matched the server.
- ROLL IT! pressed, and playing again 7.0 s later. The Low Gravity opener on the picked card really opened the next show.
- 0 script errors, 0 warnings, 55 fps on a shared desktop PC, 2,442 parts.
- A second run on a later build gave the same loop: results at 82.5 s, playing again 8.0 s after the press, 0 errors, 58 fps.
- Phone (iPhone XR in the emulator): the rejoin recap, trailer, rival and mid-show vote ran with 0 errors at 61 fps. The combat HUD was re-laid so the plate, props, mallet and jump button never overlap.
- Two players (local server, 40 s): both clients joined the same stage with 0 errors. They did not play a match together.

## 5. Self-score

Independent tester, 2026-12-23: **8.8 / 10**, given before the last round of fixes. The table below is the builder's own view.

| Area | Score | Evidence |
| --- | --- | --- |
| First-minute clarity | 8 | One button on the title; the driver landed a hit 1.8 s into the match |
| Game feel | 7 | Hit-stop, knockout stamps, synthesised hits and a reacting audience; the mix has not been judged by ear |
| Mobile comfort | 7 | Buttons are 56 px or larger and layouts are checked in the emulator; no real phone yet |
| D1 hook | 8 | The next show runs the card you picked, and the bot that beat you comes back |
| D7 hook | 7 | Overnight workshop, two-hour merchant and the day 4 arena; simulated, not tested on players |
| Originality | 9 | A variety show where the audience and a director change the rules live |

**Top 3 gaps**

1. **Sound is confirmed by log, not by ear.** Every event fires its sound, but the balance needs a person with speakers.
2. **ROLL IT! to playing takes about 7 s,** because the trailer plays first.
3. **No real players yet.** Difficulty, pacing and return rates come from simulations and bots.
