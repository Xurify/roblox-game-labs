# Decisions: the bus and the road

"Measured by us" means: seen in a picture or a number from the hidden test Studio on 2026-12-23. That Studio runs at 15 pictures a second at most, so it says nothing about 240 FPS.

## How it works

| What | Why | How sure | Against it |
|---|---|---|---|
| The bus stands still at 0,0,0 and all road parts move past it in one call per frame (`BulkMoveTo`) | Nobody slides around while walking, and the place of everything follows from a seed and a distance, so nothing is sent over the network | guess, runs in the test without errors | hundreds of parts move every frame |
| Road parts are kept and used again, never destroyed | Making parts while driving causes stutter | measured by us: 0 to 1 stalls while driving in the four landscapes, against 10 to 18 while loading | they stay in memory for the whole night |
| Everything is carved in code (EditableMesh), no parts from the toolbox | One hand for everything, round and worn shapes, no Roblox bricks | measured by us: the bus is ready in 3 to 7 s, a landscape in 1.3 to 2.2 s | this must be hidden behind the title |
| A landscape changes inside a bank of mist 90 studs after a stop | Two landscapes at once would double the work, and a cut would be seen | measured by us: pictures at 40, 110, 200 and 330 studs | you see little for about 4 s after each stop |
| The mirror is a second small copy of the bus with the passengers in it, drawn 24 times a second and only when somebody can see it | Roblox has no real mirrors. The copy shows all ten seats, also in the dark | measured by us: it only draws when its screen lives in PlayerGui | passengers with many parts are paid for twice |
| The engine's sun is our moon, by day, under a painted night sky | At night the engine draws every sky almost black | measured by us | anything that asks Lighting for the time gets a wrong answer |
| Lamps glow in a brown (150, 111, 72), not in yellow | Neon burns far brighter than its colour. Ten colours side by side: 255,178,88 came out lemon white, 140,104,66 as warm amber | measured by us | the numbers look wrong in the code |
| Only three real lights for all street lamps, they hop along with the nearest ones | Lights are the dearest thing on a phone | guess | far lamps light nothing around them |
| Five row lights in the bus, every second one with shadows | One light per row can go out alone, which is the end of a night | guess | |

## The look

| What | Why | How sure | Against it |
|---|---|---|---|
| Four landscapes in four colours: blue sea, violet paper, green and gold fields, dark blue town with amber windows | You know in one look where you are | guess | |
| The landscape is made of something: stone and water, paper, quilt, wood and cobbles | "A handmade storybook" was the wish | guess | |
| Paper mountains, trees and houses lie flat until the bus comes and stand up on a hinge | It is the one thing only this landscape can do | measured by us that it runs, a guess that it delights | |
| The big quiet thing stands or walks beside the road, 300 to 640 studs away, and is at most about 28 degrees high | Seen from a seat the window ends at about 30 degrees | measured by us | from the far side of the bus you only see its lower half |
| Houses, hills and trees leave a gap on that side while it is there | In the first test the paper moon went up behind mountains and nobody saw it | measured by us | |
| No sound in this part | The sound builder owns all numbers of recorded sounds | | the bell, the door and the rain are silent until then |
| No words except the two signs at the fork and the sign over the windscreen | The owner's rule | the owner's words | |
