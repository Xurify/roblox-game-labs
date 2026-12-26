# Monetization ideas (2026-12-23)

Status: ideas the owner liked, not built. No prices or sales have been tested.

## Main idea: cheap purchases at tense moments
Offer one small, relevant purchase at the moment the player wants it, such as a revive right after going down.

Reference: Animal Hospital (Anomaly), Roblox place 78515283254292, public prices on 2026-12-22:
Revive 45 Robux, second revive 70, Revive Friend 49, Revive All 130, Detect Skinwalker 9, Rent Skin (until disconnect) 7.
Its revenue is not public, so these prices are an example, not proof that they work.

## Rules
- `CLAUDE.md` bans selling power. Paid revives are an exception for co-op against bots only, and need the owner's yes per game.
- Never sell revives, detectors or stat boosts where players compete with each other or on a leaderboard.
- Always keep a free way back (wait, teammate revive, or restart). Never threaten permanent loss.
- One offer per knockout, easy to dismiss, never covering the controls. No fake countdowns or discounts.
- Limit paid revives per run. The server grants them through `ProcessReceipt`, once per receipt.
- Purchases stay stubbed in Studio.

## Where it could fit
| Game | Candidate | Note |
|---|---|---|
| anvil-brawl | Revive in the co-op Wave Pit | Not in the Duel Ring |
| the-bus-game | Getting up again, and going on after the storm has caught the bus | Co-op against bots only. Plan: `games/the-bus-game/docs/robux.md`, built after the first test |
| scrap-titans | Skip the short respawn wait in Colossus Raids | Respawn is already free; not in matches |
| sandsail-corsairs | Crew rescue on a voyage against bots | Not against other captains |
| cloudwright | Cosmetics first | Some zones have player combat |
| catalyst-isles, chaos-channel, dodgeblitz-arena, doppel-agents, frostline-express, primal-hunt, prop-panic | Cosmetics only | Players compete with or against each other |

Cosmetic versions of the same idea: rent a skin for one session, a knockout or victory effect offered on the results screen, a one-use emote for the winner.

## First test
One game, one offer: the anvil-brawl Wave Pit revive. Compare purchases per knockout, runs per session and next-day return with and without it.
