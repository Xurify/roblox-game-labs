# Why we do it this way

Every design choice that shapes a game is written down here with its reason and its source, so we can go back, check it, learn from it, or change our mind.

This page holds the choices that count for all games. A game's own choices are in `games/<game>/docs/decisions.md`, and where its idea came from is in `games/<game>/INSPIRATION.md`.

## How strong is the reason?

| Label | Means |
|---|---|
| **Research** | A study measured it |
| **Platform** | Roblox, Microsoft or another platform recommends it |
| **Developer** | Someone who made a game explains their own choice |
| **Example** | Another game does it. That shows it can work, not that it will |
| **Owner** | Xurify decided it, or felt it while playing |
| **Measured** | We counted or timed it in our own games |
| **Guess** | Our own idea. Nothing proves it yet |

A real person playing beats every other label.

## Worth reading first

| Source | What it taught us |
|---|---|
| [Loops and arcs](https://lostgarden.com/2012/04/30/loops-and-arcs/), Daniel Cook | "The goal of both loops and arcs is to update the player's mental model." A round is worth repeating when it teaches you something |
| [Personal bests and quitting](https://pmc.ncbi.nlm.nih.gov/articles/PMC5828569), PNAS 2018 | Across 133 million chess games, setting a new best came with "a 4.5 percentage point, or 20%, increase" in stopping |
| [Why people keep playing](https://link.springer.com/article/10.1007/s11031-006-9051-8), Ryan, Rigby and Przybylski 2006 | Choice, skill and connection with others each predict whether people come back |
| [Core loops](https://create.roblox.com/docs/production/game-design/core-loops), Roblox | "Without a progression system, a game becomes repetitive, boring, and shallow" |
| [Onboarding](https://create.roblox.com/docs/production/game-design/onboarding), Roblox | "New players typically decide their interest in a game within minutes" |
| [How Roblox recommends games](https://create.roblox.com/docs/videos/recommended-for-you-algorithm-q-a), Roblox | Play time, days played, playing together and spending all count |

## Choices for all games

| Choice | Why | Based on | Where it stands |
|---|---|---|---|
| The game's loop fits in one sentence. One enemy or goal in view at a time, and one key has one meaning | If you don't know what to do or why, you leave | **Owner**, 2026-12-23, after Scrap Titans: "there is so much going on and I don't really understand the core game loop". **Platform**: it is critical that players understand "both what they are expected to do and why they should do it" ([Roblox](https://create.roblox.com/docs/production/game-design/onboarding)) | Built in Scrap Titans, the owner still has to play it. Catalyst Isles got a calm start. Other games not checked yet |
| Winning changes something of yours that you can see | A number going up is easy to ignore | **Owner**, same day: "Nothing about it makes me still want to play". **Platform**: [Roblox on progression](https://create.roblox.com/docs/production/game-design/core-loops) | Built in Scrap Titans, not played by a person yet |
| The end screen shows one truth, one number and one next step | Right after a round is when people quit | **Research**: [133 million chess games](https://pmc.ncbi.nlm.nih.gov/articles/PMC5828569). Details in [LOOPS.md](design/LOOPS.md) | Built, each game in its own way (see its `NOTES.md`) |
| Never punish a missed day | People carry on more when their streak is intact than when it shows as broken | **Research**: [seven studies on streaks](https://doi.org/10.1093/jcr/ucac029). We could only read the summary, the full paper is behind a paywall. **Against it**: the same studies show an unbroken streak does pull people back, so we give up some pull on purpose | Built: days only count up. Four games still called it "days in a row" or a "streak" until 2026-12-23 ([#3](https://github.com/Xurify/roblox-game-labs/pull/3)) |
| Give friends a reason to play together | People come back for each other, and Roblox counts it | **Research**: [connection predicts coming back](https://link.springer.com/article/10.1007/s11031-006-9051-8). **Platform**: ["co-play" is one of the signals](https://create.roblox.com/docs/videos/recommended-for-you-algorithm-q-a) | A bonus for playing together is in six games. Fuse and duels are planned for Scrap Titans |
| Robux never buys power | It ruins fair fights | **Guess**: our reading of what held Robocraft back. Its players' reasons are not proven | Rule |
| Show the odds of anything random that costs money | Roblox requires it | **Platform**: "you must indicate all possible outcomes and the actual numerical odds" ([paid random items](https://create.roblox.com/docs/production/monetization/paid-random-items)) | Rule |
| A rival may remember you and change itself, but never another character | Stays well clear of a patent on rival systems | [US 10,926,179](https://patents.google.com/patent/US10926179B2/en), read cautiously. Not legal advice | Rule |
| Rounds wait until a player's opening ad has finished | Otherwise the game starts without them | **Platform**: [pre-roll ads](https://devforum.roblox.com/t/pre-roll-ads-a-new-way-to-earn-on-roblox/5032249). Details in [PREROLL.md](design/PREROLL.md) | Built in six games |
| Looks win over frame rate | The owner's call. 240 FPS is the goal, but never at the cost of what you see | **Owner**, 2026-12-22. Details in [PERF.md](design/PERF.md) | Rule. 240 FPS is not proven in any game |
| Desktop first | Design for one screen well before the next one | **Owner**, 2026-12-21 | Rule. Touch still has to work |
| Sounds are made in code | Generated sounds felt "too fake and cheesy/cheap" | **Owner**, 2026-12-22 | Built. Nobody has judged the full mix yet |
| A person's reaction beats a test score | AI testers gave Scrap Titans 8.9. The first person to play it lost interest | **Measured**, 2026-12-23 | Rule |

## Add a choice

Add a row when you decide something a player would notice, or when you drop an idea.

1. Say what you chose, and why, in words anyone understands.
2. Label how strong the reason is. If it is a guess, write **Guess**.
3. Link the page you read yourself. A search summary is not a source.
4. Write down what speaks against it, if you found something.
5. When a choice changes, keep the old row and add what changed and when.

Links on this page were opened on 22 or 23 December 2026.
