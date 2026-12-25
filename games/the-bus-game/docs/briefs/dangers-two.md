# The dangers that are still missing (25 December 2026)

Rules of `docs/dangers.md`, rows 7 to 14, made to fit what the crew can already do. **No new button for any of them.** Rules go into one
new piece, `Sim/Strange.luau` (called through `pieces(self, "danger", d)` in `Sim/Trip`), scenes into `client/Dangers/<Name>.luau`,
bots into `Sim/Crews`, buttons into `Tester`, a spec into `tests/strange.spec.luau`.

| id | From trip | Sign | What the crew does | Right | Wrong | Uses |
|---|---|---|---|---|---|---|
| `substitute` | 7 | chalk scratching | Everybody in the aisle stands still while the tall teacher walks through. Whoever drives keeps driving, but no horn | she nods and gets off at the back | she turns round to whoever moved: the usual fright | positions of the crew |
| `otherbus` | 9 | a second engine | Honk twice | it turns away, its lights go on for a moment | the kids want to change buses: the usual fright | horn |
| `boots` | 21 | drip, drip | Wipe the wet prints before they reach a seat | one last print hops off the bus | an invisible somebody sits there: that row is cold | cleaning (Mess) |
| `falsestation` | 10 | a price that makes no sense, lamps in the wrong order | Drive past | it switches its lights off, offended | it licks the windscreen, the tank stays as it was | exit of the petrol station |
| `eye` | 12 | it gets quiet | Draw the curtains on its side | it looks for a while and swims or drifts off | it stays at the windows until the next stop, the kids are scared | curtains |
| `light` | 14 | two lights in the fog | Steer to the side of the one that blinks | the real lighthouse greets | a bump, and the storm comes nearer | steering |

**Why these changes**
- Big Eye: "stay below the windows" needs crouching, which the game does not have. Curtains do the same thing, and with three on one side there is work for two.
- Substitute: standing still is only asked in the aisle, never of the one at the wheel, or a crew of one could not win.
- Arms around the hull (row 12) are left out: tickling with the broom is one more tool rule on trips that already have five new ones.

**For all of them:** cute, never scary up close: no teeth, no whites in the eyes, no human faces. The sign comes first and names nothing.
Only one danger at a time, never two on neighbouring roads. A new one is met alone on its first trip.

**Also open:** a fake that copies one of the crew (from trip 11): it gets on in the coat and cap of a crew member and does what that one did
ten seconds ago. Told apart by asking it: Check card, as with every other fake.
