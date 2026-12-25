# Ten nights, each lie a puzzle (agreed by the owner, 2026-12-25)

Owner's words: the confusion is the point, "it's like a puzzle"; it must work solo and with a friend. This replaces the older rule "never confused about what to do" and the solo-only false garden.

## Rules
1. Dolls and footprints never lie. They are always the clue. Hiding a print is allowed only in the hall of night 2 (traps need your own prints everywhere else).
2. Every puzzle can be solved alone. With a friend each sees or does half. If the friend leaves, the one who stays gets everything.
3. No chat needed: dancing means "here!".
4. A wrong answer costs time, never buttons or the kid. Stuck for a while: the clue glows.
5. Each night: see the trick safely on the way in, solve it with dolls behind you on the way out. "One more" twists the same trick.

## Nights
| # | Name | The lie | Alone | With a friend | "One more" twist |
|---|---|---|---|---|---|
| 1 | The little house | The house is also a toy on a table | A door is blocked. Move the block in the little house; a giant hand (yours) does it in the big one | One moves, one walks | The little house shows where the dolls are |
| 2 | The way you came | The front door leads back into the hall; then there are several | Only the real one has your prints coming in | In the hall you see only each other's prints | Old prints from the last trip are there too: the newest are right |
| 3 | The mirrors | One mirror is not a mirror | Every reflection dances with you; one is 15 s late. That is your doll, and that glass is open | One reflection is your friend | More glass, and it moves |
| 4 | The toy train | You are tiny | The train needs a lever pulled while you ride. Your doll pulls it 15 s later | One rides, one pulls | Two levers |
| 5 | The wrong kid | Two of the same kid | Photos on the walls show the real one; the other has one thing wrong | One room has the photo, the other the kids | Three kids |
| 6 | Lights out | The dark is empty | Your dolls carry the only lights. Let them come close to see | Your dolls light your friend's way, theirs light yours | Fewer lights |
| 7 | The walls | Up is not up | Prints run up the wall. Follow them and the room turns. A doll holds the plate below | One on the floor, one on the ceiling, opening doors for each other | It turns while you carry |
| 8 | The lost kid | You are the kid. A doll of you comes for you | It knows the way out. Follow it, unseen | One carries, one is carried and sees behind | You swap halfway |
| 9 | Backwards | Doors open only if you back into them | Your own prints in front of you show the way | One walks backwards, the other guides | The dolls walk backwards too |
| 10 | The swap | You were the doll | Copy the you in front exactly. At the door, do something it did not do: then you are real | You copy each other, then break it together | none, the story ends |

Endless opens after night 10: a random house, each "One more" adds a trick, score = kids out in one run. Needs a list of tricks that can be mixed.

## Order of work
A: nights 1 to 3. B: 4 to 6. C: 7 to 10. D: endless. Each part is played alone and with two players before the owner gets it.

## How nights 1 to 3 are built (part A)
- **Night 1**: a crate stands in the first doorway of the route (`plan.block`). At the little house the button lifts the small crate, a giant hand lifts the big one. No doll clock before that: the line starts when the crate goes, with the walk from the doorstep filled in.
- **Nights 2 and 3, one mechanism**: an extra room far from the house, `plan.loop = { kind = "doors" | "mirrors", ... }`. Whoever carries the person over the line (night 2: the front door, night 3: the doorway out of the person's room) stands in the extra room after a blink. The clock runs. The jump is part of their line, so their dolls jump too, 15 s later. One exit is right, for each player their own, chosen by the server and shuffled after every wrong one.
- With friends it takes everybody who is in the house at once, so that they are in there together. Only the one with the person sets it off.
- **Night 2 clue**: prints that come IN from the right door. Your own wrong tries leave prints that go OUT. While a friend is in there too you see only theirs, never your own. Later trips: older, paler prints from a wrong door as well.
- **Night 3 clue**: five panes, five of you. One is a beat (1.5 s) late, or, with a friend in there, does what the friend does. That pane is open, the others are glass.
- After a jump nobody can be caught for 2.5 s.
- After 25 s in there (45 s with a friend) the clue glows. The solo-only false garden goes away.
