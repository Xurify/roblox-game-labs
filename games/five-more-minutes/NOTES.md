# Notes for the next builder

**State (2026-12-23):** the whole round is playable alone and with friends, in plain shapes. Rules, world and look are apart.

## Where is what
| Part | File | May the look builder touch it? |
|---|---|---|
| Every number of the rules | `src/shared/Config.luau` | no |
| The dream: things, hearing, catching, folds, alarm | `src/shared/Sim/Dream.luau` | no |
| Shape of the ground (server, feet and picture use the same function) | `src/shared/Sim/Land.luau` | only with `lune run scripts/odds` and the tests afterwards |
| List of things, weights, odds | `src/shared/Sim/Things.luau` | no |
| What server and client say | `src/shared/Contract.luau` | no |
| Order of an evening, one frame | `src/client/Main.client.luau` | the timing of the two journeys: `floorOf`, `bodyOf`, `shine` |
| Camera poses | `src/client/Eye.luau` (`fall`, `rise`, `home`, `dream`) | yes |
| Everything you see | `src/client/Look/*` | yes, replace freely; keep the functions named at the top of each file |
| Words and buttons | `src/client/Hud.luau` | yes, no new words |
| Sounds | `src/client/Sound.luau` + `docs/sounds.md` | yes |

## Things that cost time
- Behind a `BillboardGui` inside a `ScreenGui` nothing is drawn. It has to sit in PlayerGui itself.
- The hidden test window sends arrow keys as number keys (KeypadFour, KeypadSix).
- The server moves a body 0.4 s after it said so. Until then the client already draws the way, so nobody sees a jump. Keep that order.
- The bedroom hangs 320 studs above the middle of the dream (`Shared/Place`). Light and fog run on the height of the camera, so there is nothing to switch.
- The ground is one editable mesh of 65 x 65 points; rows are moved in turn, about 30 whole passes a second.

## Craft words we design with
bet, telegraph (hum before sight), last known position, line of retreat, push your luck, swap or keep, mercy at the layer change, honest near miss, trophy that lives, last-second grab.
