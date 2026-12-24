# Decisions

Every choice with its reason. **Measured** = we measured it, with the command or the picture. **Guess** = nobody has checked it yet.

| Choice | Why | How sure |
|---|---|---|
| Everything on the screen is a thing out of a sewing drawer, painted pixel by pixel in code | The owner asked for an interface that is really nice; the direction is in [look.md](look.md). Plain panels are gone completely. | **Owner**; not judged by them yet |
| Your size is a tape measure whose centimetres grow past a pin | The pin and the brass end stay where they are, so your own body is always the same length on the tape and the tape grows. That is exactly what happens to the room. A number in a box said nothing. | Seen in the lab |
| Denk One for signs, Merriweather for small lines | Nine of Roblox's fonts compared on our own label, tag and tape: [picture](pictures/fonts.jpg), reasons in [ui.md](ui.md). | Picture |
| The title is a matchbox on a table, and its open tray is a real window into the town | One strong idea; the picture shows what the game is about before a word is read. | Seen in the lab |
| Title to playing takes 8 seconds, Again 7.5, coming home about 9. Any key makes them up to 3.2 times as fast, slower in bends, instead of cutting | Nobody shrinks before something is taken, so it costs no time of the evening. Speeding up keeps it one movement. | Measured: rides have no jump (`lab/ui.luau`, line CAMERA). `tests/rides.spec` flies all of them at 240 pictures a second and fails on a jump, a spin, a tilt or a wall. It found the ride going through a shoe and a table top |
| The matchbox lies there after about two seconds, closed, and opens when the world behind it is made | Painting and sculpting the town takes some seconds. A dark screen for that long looks broken; a burning match does not. | Seen in the lab |
| The end never shows a zero. With empty hands the matchbox shows what is waiting on the shelf | The first thing the game said to a new player was that they have nothing. | [look.md](look.md) |
| The name is Thimble Town, not Smaller | A Roblox game with the same first idea in its name exists: [Roblox but you get SMALLER every second](https://www.roblox.com/games/10786650832). A web search on 2026-12-23 found no game called Thimble Town on Roblox or Steam. The folder stays `smaller`. | Looked up. Not a legal check |
| 32 studs are one metre: a person is 50 studs, a thumb 2 | The small one is where you spend most of the time, so the world is built big and the small one is close to normal Roblox sizes. | Guess that works in the lab |
| No Roblox character. An own body: one upright cylinder against boxes, the same code for players, simulated players and tests | A character that is scaled 25 times shakes and falls through floors. Here the size can change every frame, and 200 evenings can be played in a minute. | Measured: never below the floor in the lab evenings |
| The camera hangs firmly on your body, only steps are smoothed | Anything that follows slowly shakes when the size changes. | Measured, walking straight over the carpet at five sizes: from one frame to the next the speed of the camera changes by 0 to 1 % on average, 4 % at worst (`ROUTE=smooth`) |
| The camera feels its way up from the middle of the body and goes back level under low ceilings | In the little door, the best moment of the evening, it hung outside in front of the wall. | Measured (`ROUTE=views`): a wall in between at 6 of 33 places before, at none after |
| Your own body is moved on your machine, the server checks steps and decides everything else | It answers at once. Impossible steps are sent back. A determined cheater could still walk a bit faster. | Guess that this is enough for a first version |
| The server measures how far somebody went over the last second, not from one message to the next | After a hitch the train catches up in one jump. The server called that impossible and pulled the player back up to five times in a row. | Seen in nearly every lab run before (1 to 5 times), then changed. A spec plays it |
| The hall is closed by a cat flap that opens for the cat and the train only | In the first simulation, walking there while still big and waiting at the little door won almost always. Preparing meant nothing. | Measured: before the flap 98 to 100 % without preparing |
| Three ways, and two of them need two steps | One step for the slowest way, two for the quick ride and the way the cat cannot reach. | Guess |
| A red circle shows where the cat lands. It stands still 0.55 s before the leap | In our third lab evenings every dodge failed, 4 of 4: the aim was fixed only 0.3 s before the leap, nothing showed it, and the text said "Run!", which is exactly what gets you caught. | Measured: a spec plays it: straight on is caught, stopping after 0.35 s or turning after 0.45 s gets away. Not tried by a person |
| The cat naps 14 s after a theft, 7 s longer each time | Before, one evening had up to 15 thefts in a row. The longer nap keeps a bad evening winnable. | Measured: with 100 simulated evenings each: high way 70 to 84 %, nothing prepared 17 % |
| In somebody's first evening the wagon is already on the train, the cat ducks longer, naps a minute longer after a theft, and the door stays open a minute longer. The second evening half of that, the third nothing | The first evening should end in the town. One pull of a lever is then a whole way, and it is the ride. | Measured: a clumsy simulated player who pulls the lever arrives in 98 to 100 %, one who does nothing in 3 % |
| The draught blows for 1.5 s, you see it half a second before, and who walks against it stays | In the lab our player fell off the coat shelf again and again and could not see why. | Measured: high way 84 %. The streaks are not judged by a person yet |
| Once the first of several friends is in the town, the others have 75 s | Nobody should look at a result for two minutes. | Guess |
| The cat walks home after its nap without hunting | You always get one free walk after you fetched the thing. | Measured with the same runs |
| You begin to shrink when you take the first thing, not when the evening starts | Who stands still at the start would be tiny with empty hands. And it is clear: you take it, and it happens. | Reasoned, seen in the lab |
| Caught costs the thing, not the evening | Asked for in the task. The basket is in the living room, about 25 s from the flap. | Task |
| The door closes after 4 minutes, not 5 or 6 | Prepared players arrive after 110 to 160 s. A longer evening only made the wait longer. | Measured with simulated players. People will be slower |
| The train waits at the station until somebody small steps onto the wagon | With a fixed timetable you stood there for up to 45 s after everything was done right. | Measured: seen in the lab, then changed. Door reached after 79 s in the next lab evening with the cup |
| The cup: drink and shrink five times as fast. Once a way is open a line says so | Who prepares one way in 6 s had up to 60 s to wait. | Measured: longest quiet stretch 59 s without, 7 s with the cup (high way), door after 110 instead of 138 s |
| Lines that explain (step onto the wagon, walk up the wool) only in the first three evenings, each once | The owner hates text; a newcomer needs four or five plain instructions. | Guess |
| Marks with one word at each thing to prepare, a line of lights for each way | A new player has to find five things in a room 7.5 m long. The line has a gap until the way is whole. | Seen in the lab. Not tried by a new player |
| Your size in centimetres on top | It is the clock of the game, and everybody understands it. The seconds only show in the last minute. | Guess |
| You keep the last thing you prepared; at the end you can choose another. It lasts one evening | One key (1 to 5), no menu. | Guess |
| The way that brought you home is closed next evening, unless you kept its tool: the wagon, the ruler or the biscuit is simply not there | Who knew the game could do the same every evening: one lever, the cup, the ride, 80 s. And a kept biscuit would have opened the wall for ever. | Measured: a spec plays 40 evenings of somebody who always wants the train: never three times the same way. If it makes people press Again: guess |
| In the little door the cat cannot get you | In the lab on the phone it took the music box 1 stud before the end, with the player already in the door. | Seen in the lab, then changed |
| On phones everything is drawn at least at 0.6 of its size | At 0.42 the text was 11 px and Play 40 px high. | Measured by the lab's audit |
| After an evening the camera shows what you brought, from the gate | It stood behind the card in one evening. | Seen in the lab, then changed |
| A new thing on the shelf after 1, 2, 3, 4 and 5 things | Every one of the first evenings ends with a picture of something new. | Guess |
| The townspeople run to the thing you brought and stand around it on the side of the gate | They were meant to come and never did: they waited for you behind a line that the evening ends before. | Seen in the film sheet, then changed |
| Little bulbs on the way hang in the town for good | A reason to look around when you wait. | Guess |
| With friends one stays big 55 s longer, drawn by lot; in an evening that is already running it is whoever comes in second | So somebody can lift the others, as asked in the task. Two people never press Play in the same second, so before, the first evening together had no big one. | Measured with two real clients: 4 s apart, 145 cm and 42 cm in the same second. Not tried with people |
| Whether a friend came or left is told by its own message, never read from the quick snapshots | An old snapshot arrived after the message "a friend came", and the friend was invisible for the whole evening. | Seen in the lab with two clients, then changed and seen again |
| A friend in your hand is put on the table if one is within your arm's length, else on the floor | In the lab they landed 2 studs in front of the chest. | Spec, seen in the lab |
| The first one in the town takes no time from a friend who has just come: the door waits until 133 s after they took their thing | 75 s were not enough for somebody who came in late. | Spec |
| Somebody new waits up to 8 s when the others are looking at what they brought | Before, their Play tore the others out of the end picture. | Reasoned, not tried |
| Sounds get deeper as you shrink, your steps lighter | Asked for in the task. | Not listened to yet |
| Dust falls slower and the air gets hazy as you shrink | The far wall has to become far away. | Seen in the lab pictures |
| The rim of the cat's basket is low (6 cm) | With the heavy clock nobody could hop over it: our lab player hopped there for 2 minutes until the door closed. The test for getting stuck had only carried the light lamp, now every second one carries the clock. | Measured: the clock arrived in 25 % of the wall evenings before, 48 % after; 200 random evenings, none stuck |
| The clock is heavy, slow and loud | "Heavy things need a good way" from the task. | Measured: 0 % without a way, 48 % on the wall and the high way, 70 % by train. The light things 86, 89 and 93 % |
| No eating, no blood, no lost child: the cat only wants the thing | Fine from 9 years on. | Task |
| Once a way is whole, the key at the chest offers the cup, not the drawers | The cup stands on the chest. In the lab our player stood in front of it for 28 s and was only offered the drawers. | Seen in the lab, then changed |
| The town is a hill of four steps around a street of buttons, houses made of what falls behind a wall | From the door you see all of it at once, and every new thing has houses above it that light up. A flat street hid everything behind the first row. | Seen in the lab pictures |
| Orange lamps against blue moonlight, in the town, the room and the hall | The first pictures were one single orange-brown. Two colours of light give depth. | Seen in the lab pictures |
| Haze starts at 50 studs and stays dark when you are small, hardly any blur | The first haze was light violet and near: at 6 cm the picture looked washed out and the far wall was gone. | Seen, then changed |
| The cat's feet stay where she puts them, her back bends, her eyes shine only when she hunts | The shining eyes tell from far away whether she means you. | Seen in the lab pictures |
| The train has a lamp that throws shadows | At 6 cm the shadow of a chair leg runs across the whole floor. | Seen in the lab pictures |
| The way through the wall has doors, windows, stamps and a ribbon on the floor | It was forty metres of brown boards at that size. Now you can see that somebody lives here. | Seen in the lab pictures |
| You hear the cat's paws only when you are small | It is the warning that comes before you see her. | Not listened to yet |

## Last measurement (100 simulated evenings each, `lune run scripts/play 100 1`)
| Player | Arrives with the thing | At the door after | Longest stretch with nothing to do |
|---|---|---|---|
| Prepares nothing | 18 % | 159 s | 17 s |
| Biscuit | 86 % (with the cup 95 %) | 163 s (109 s) | 65 s (10 s) |
| Drawers and ruler | 89 % (95 %) | 138 s (118 s) | 59 s (7 s) |
| Wagon and switch | 93 % (98 %) | 140 s (86 s) | 64 s (11 s) |
| First evening, slow, pulls the switch | 100 % | 143 s | 65 s |
| Slow, does not dodge, only the biscuit | 66 % | 162 s | 64 s |

The aim was 75 to 90 % prepared and at most 35 % unprepared. The train is a little above that. The numbers move by about 4 points from one run to the next. The first thing was in the hand after 5.6 s at the latest (7.1 s for the slow ones). 200 evenings of random keys: all 200 could still reach the door (`lune run scripts/lost 200 1`).
