# The Other Family

**In one sentence:** two families live in the same house and cannot see each other, only what the others move. Scare them out before they scare you out.

**The one rule:** what you move, they see. What they move, you see.

## A round (4:30, four against four, bots fill up)
1. You start in the house in the evening. Your family has autumn and warm lamps, the others have the same house in deep snow. Seven rooms on three floors, four stairs.
2. Everybody carries a hand lantern. You see the lanterns of the others floating through your house, and where they shine is where they look. Put yours out (Q) and they lose you, but in the dark a fright hits you harder.
3. Go to a thing near a light. Wait until the ring is full (it was quiet in this room for 16 s) and the thing turns gold (one of them looks at it). Press E.
4. A fright is worth 1 to 100: power of the thing x near x in the middle of the view x dark x **quiet before** x rested. 55 or more is strong and counts one point.
5. A strong fright shakes your view, your heart beats, your lantern falls. After three you run out of the house for 10 seconds.
6. Signs: doors, candles, creaking boards, footprints in the flour, breath on a window, a bell on the door, things that float past.
7. More strong frights at the end: you keep the house. All of the others outside at once: won at once.
8. The end: all lamps go on, autumn and winter flow into each other, both families see each other for the first time. Then the best fright from both sides at the same time: what you did, what they saw. Then Again.

## What stays
- Your strongest fright and the next mark (60, 70, 80, 88, 94, 98, 100).
- The level of the other family, 1 to 8, always on the screen: one up after a round won, one down after a round lost.
- After 3 rounds a music box stands in the hall, after 6 a jack-in-the-box in the nursery.
- You change sides every round.

## Alone and with friends
One to four players. Friends are dealt out over both families, so they scare each other. The bots only know what a player could know: lights they see, noises they hear. One exception, the director: when a real player with a burning lantern was not properly frightened for 24 seconds, one bot is told the room and takes special care. Whoever hides the light is left alone. After the round they are shown as bots with their names.

## Who knows what
There are no Roblox characters, because Roblox would send every position to everybody. A client gets its own family, the burning lanterns of the others that can be in sight, and the things that move. Everything else comes at the end. `tests/secret.spec.luau` reads every message of whole rounds and checks this.

## Not in this version
Shop, daily things, trading, passes, more than one house, a thread as a trap.
