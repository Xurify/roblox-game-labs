# The owner's first playtest, 2026-12-24, build "2026-12-24 a"

This list goes before every other plan. A point is done when it was seen or measured in the running game, not when the code looks right.
Pictures of the owner: `C:\Users\Stream\AppData\Local\Temp\claude\f1caf3d199ecec2f\412f717b-544d-48d9-b781-62b62b6467e2\scratchpad\lead\fb\*.png` (names in brackets).

## A. Controls, hands and rules (lead, branch feat/the-bus-game)
1. The game stands still on the rain picture. Measured in the owner's Studio: 29.7 s until ready.
2. The animals on the title flicker every few seconds.
3. The bus drives while nobody drives it (`BusPlan.AUTO = 28`).
4. You should walk onto the bus yourself.
5. "Put alien in the box": what box? (d5aab7c1)
6. School kids get on by themselves. You have to let them on.
7. Floating signs and tags are annoying, most of all on the bus (82900359, e7b8d6db, b52efd90).
8. Things can be grabbed through the wall of the bus (3b257c3b).
9. Hands: bad model, bad movement, nothing shows a grab, they always stick up in the air (9a8cd306).
10. The fire extinguisher cannot be used, and it should have a charge.
11. The cocoa machine needs a charge too.
12. Clean a puddle by holding the button on it.
13. Close the blinds at any time.
14. Can kids save me? Only another player should.
15. A kid who is lost to the cold: you should be able to put them out of the bus before the boss sees it.
16. Lines on the radio that make no sense: "Tell Lou to stop holding you for warm oil." "Hold your mugs, something just leaned against my gate."
17. The job says "Drive to the next stop" while you stand in the workshop.

## B. The world (branch wip/tbg-places)
1. The street stands inside the workshop: tree trunks, a street lamp, houses, a stone wall in the hall (b7b5915d, 2c732e85, e7b8d6db).
2. The lamp in the workshop shakes while you walk (b7b5915d, red box).
3. You walk through things: the office in the workshop (cf265527) and everything else that looks solid.
4. You can fall off the map (7f5b2879).
5. The land changes its shape while you drive, and the paving jumps from cobbles to slabs (7f5b2879, 84882f98: black sky under a lit meadow).
6. A cat floats beside the road, on the left.
7. The wheels turn while the bus stands in the workshop.
8. Parents and kids are not the same animal: a hedgehog kid comes home to two moles (picture "Lantern House").
9. Script error in the owner's console: `Workshop:638: attempt to compare number <= nil`.
10. Much looks broken or out of place (34e8096c, 8831ab77).
