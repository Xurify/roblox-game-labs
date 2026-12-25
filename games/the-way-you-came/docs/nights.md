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

## How nights 4 to 10 and endless are built (parts B to D)
One mechanism for all: every trick is a **far room**, like nights 2 and 3. Whoever carries the kid from the last room into the entrance hall blinks and stands in it, with everybody who is in the house. Solved: they stand in the entrance hall. That is what makes endless possible: any tricks can follow one another.

- `plan.loops` = all far rooms of the night (one, in endless all of them). `Sim/Tricks.luau` has the rules, pure: `Tricks.new(loop, level, random)`, `Tricks.step(state, t, people, dolls)` gives "wrong" (who goes back to the start), "found" and what to tell. The server sends the state as "trick"; `client/Lies/<Kind>.luau` draws it. level = the trip, for the "One more" twist.
- **train** (4): giant nursery, you are tiny. Pull the lever and the toy train leaves almost at once: too far to run. Your doll pulls it again 15 s later, or your friend does. Sit in it by then. Twist: two levers, both within 4 s of each other.
- **kids** (5): the kid is off your back; two of them on stools, and a photo. One has one thing wrong. Walk up to the real one. With a friend everybody sees the photo, but each kid only uncovered for one of you, the other sees a sheet: dance at the right one. Twist: three, four kids.
- **dark** (6): pitch dark, five doors, a paper heart on the right one. Only dolls carry a lamp, and they walk where you walked: walk along the doors, step aside, look when the doll comes by. With a friend you see only the light of the friend's dolls. Twist: only every second doll has a lamp.
- **walls** (7): a square tube. Floor, wall, ceiling, wall lie side by side in truth (flat, so walking, dolls and catching need no new rules); the client folds them round you, so dolls on the other faces walk on your walls. Where prints climb you can go over the edge and the room turns. Bars on the way to the door are up while somebody, or a doll, stands on the plate. Twist: two plates, two bars.
- **follow** (8): you are the kid, small, and a doll of you walks through a hall with many doors. It turns round now and then: stand still while it looks. It ends at the right door. With a friend it is seen by one of you at a time, in turn. Twist: it looks round more often.
- **backwards** (9): three walls with three doors each. A door opens only for your back. Prints show the right one, but only while you look away from the doors. With a friend you see the friend's prints, they see yours. Twist: more walls.
- **swap** (10): the you in front walks from mark to mark and dances on some. Do the same, in order. At the end it takes one of two doors: take the other one. Taking its door starts it all again.
- **Endless** (night 11 on): a random house; person n of the run has n tricks on the way home (4 at most), never the same twice in a row. Score = people out in one run, which the game already counts.
- Stuck for 25 s (45 s with a friend): the clue glows, in all of them.
- The story ends on night 10 (`Config.Last`): the night-5 house and its ending move there, night 5 gets its own kid.

### State on 2026-12-25: all ten nights are built
- Rules `Sim/Tricks.luau` (tests `tricks.spec`), rooms `client/Rooms.luau`, plan `Lies.arrange` (`plan.loop.kind`), server `Group.trick`. Every way out is a door with a passage: the right one leads through the passage in the house into the entrance hall, a wrong one back into the room.
- The story ends on night 10 (`Config.Last`); night 5 has Sofia. After it the nine rooms come round again, one a night, in houses made at random.
- Q (Y on a gamepad) dances, E uses. In night 10 the key shows where the one in front of you danced.
- Play them: `bash lab/routes/nights/run.sh "4 5 6"` (alone, side by side), `bash lab/routes/nights-friends/run.sh "4, 5, 7" 130` (two players).

**Smaller than the plan says, still open**
- Night 7 with a friend: both walk on the floor and take turns on the plate; nobody starts on the ceiling. It has no "One more" twist.
- Night 8: you follow a doll of yourself, but you are as tall as always, and with a friend you do not carry each other or swap.
- Night 9: one wall with four doors, no twist.
- Endless: one trick a night, "One more" makes that one harder; it does not add a second trick yet.

## Transitions (owner, 2026-12-25: "the transition is so freaking bad, throughout"). Never a black screen
- **Into a far room: a passage** (`plan.loop.from` in the house, `plan.loop.entry` far away; `Elsewhere.passage`). A short hallway with a shut door at its end, built twice and lit alike. Half way in, your own client moves body, speed and eyes to the same spot in the other one; the server sees you there, checks that you were in the first (`Lies.into`) and starts the lie. The door ahead opens once the server has said what is behind it. For nights 4 to 10 this is the way in: `from` = the doorway of the entrance hall that the yarn goes through. The passage stands there only while somebody is carried.
- **Wrong doors of night 2** lead through the same passage back into the hall.
- **The open mirror** fills your eyes with silver as you walk into it (`Hud.silver`), and clears in the entrance hall.
- **Everything else** (title, new night, caught, a friend who is taken along): a navy cloth with a stitched hem, in from the right, out to the left (`Hud.fade`). After a jump the last picture stands still until the cloth covers it (`Hud.cover`).
- If a client does not move itself, the server still does it, 6 studs in, behind the cloth.
