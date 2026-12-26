# Decisions

## The Bus Game: the plan after the paper test (2026-12-23)

Three testers played the plan on paper, each on their own: a co-op designer (2,000 simulated legs), two friends of eleven, a producer. "Paper" means it comes from them: walking times and arithmetic, nobody has played it. "Guess" means nobody has checked it at all.

| Choice | Why | How strong | Against it |
|---|---|---|---|
| Always two aliens in a trip, one with a card, one that jumps on in the storm. Stopping one at the door starts the hunt | With one alien for six kids, a careful pair had 0.4 left in the bus. All three found that good players never see the best part | paper, three of three | stopping one at the door feels less like winning |
| A third one, a false hare, already at the first shelter | Otherwise the first change of shape comes after 1:45 or never. The hare and the moth still wait there as the owner wants | paper, one tester; guess that it is not too much at once | the first minute gets fuller |
| The eye glows in the mirror only for 2 s after mischief and every 12 s, and is larger than a head | Always on, the search was over after 4 to 5 s. On a phone an eye would be 2 or 3 pixels | paper, three of three; pixels counted in our own pictures | alone you see it, get up, and may lose it: so it keeps still for 8 s |
| Only the one at the wheel is told where the eye is | All other cooperation follows from it. We found no bus or train game that does this; in Animal Hospital [some signs are only on camera](https://bloxguidesgg.com/games/animal-hospital), which anybody can look at | guess that it is new, we cannot know every game | a silent stranger at the wheel: therefore pointing in the mirror |
| One sign on every fake card: the real kid in the photo moves | You see it without reading, and it is already the next goal. Keeping strange passengers off a bus exists: [Last Bus Home](https://www.roblox.com/games/78522133652946/Last-Bus-Home), [Route Zero](https://www.roblox.com/games/127213206825037/Route-Zero). Wrong photos and wrong ears are [signs in Animal Hospital](https://bloxguidesgg.com/games/animal-hospital) | guess | one sign may get old. Then it moves less often, before we add a second |
| Three kids hold up cards at once and hurry in by themselves; you act only to stop one | One at a time was 25 s of work for one and nothing for the others | paper, three of three | somebody who does nothing lets all in. That is allowed |
| It hops, at most three times, and is cornered by standing on both sides | A free chase over seats and ceiling needs two thumbs at once on a phone and hides behind your friend's coat | paper | less wild than running over the ceiling |
| Benches along the walls, 18 wide, blankets in front and cocoa at the back | Rows hid the kids behind their seat backs, two big animals could not pass, and all jobs were in one corner | measured by us in a picture of the stand-in, `lab/out/demo-Plain`, and by `tests/busplan.spec.luau`: 9.6 studs free | the drawn bus of today is 13 wide and has to be made again |
| No kid climbs out, no new wishes while nobody is inside | You were punished for doing the job outside | paper | a little less pressure; the storm is enough |
| Work outside: 20 s alone, 10 s for two, no more for three | Then going together or leaving somebody inside is a real choice | paper | all troubles have the same length |
| Needs every 10, 5.5, 3, 2.3 s for 1 to 4 players | One rate gave one player 3.2 open jobs and three players 0.46 | 10, 5.5 and 3 from 2,000 simulated legs; 2.3 is a guess | to be measured again with the real rules |
| Roads of 15 to 35 s, two homes, Lantern House last | With 40 to 60 s and six homes a trip was 8:50 to 11 min and flat after the storm | paper, arithmetic of all three | less looking out of the window |
| Homes known by one colour and one mark (replaced on 2026-12-25 by a number, see `decisions-signs.md`) | "Who lives here?" after four minutes. The marks are all different, so nobody needs to see colours | paper; the marks are checked by a test | |
| A pedal: slow at the kerb, kids only on the right, a friend catches them | At 46 studs a second a kid is in reach for 0.35 s, and there is only one door | arithmetic | alone the bus has to stop |
| Nobody at the wheel: it goes on at 60 %, for ever | The bus left the road after 12 s, a catch alone took 13 | paper | driving matters less |
| The world never moves while somebody is outside; horn, 3 s, rope | The bus stands still and only the picture moves, so a player outside would stand on a road that slides through his legs | how our road works, `decisions-road.md` | no hanging on a rope behind a moving bus |
| Late friends come in through the back hatch after 6 s | Waiting for the next stop took up to 90 s | paper | |
| The town moves down, the bus stays. Houses have entrances 0, 12 and 24 high | The same three doors, the same floor to stand on, dry, afloat and under water. Nothing can slide or tip | guess, arithmetic fits | waves are only drawn |
| Things you hold down (`hold`) are counted by the server | One rule for all work, two can share everything, nobody can cheat it | guess | a slow connection feels it a little late |
| Four rounds; each finished before the next | Three productions at once would all be half done | paper, the producer and the two friends | the full boat comes later than the owner may hope. The 30 s on floats in trip 3 are the answer |

**Not taken:** the boat already on trip 2 (one new thing per trip, `story.md`); caught aliens on a shelf instead of in the box; the lamps as a clock for the storm (they are the lives now); starting at the shelter instead of in the workshop (the title and the sitting down happen there); four players only later (the owner decided); sitting rules like cat and mouse, coffee for the crew, the night light, the kid who climbs out, umbrellas.

**To know before publishing.** Our shapes are made with EditableMesh. In a published game the owner has to be [13 or older, ID-verified, and has to switch it on; making a shape may return nothing when a device is short of memory](https://devforum.roblox.com/t/client-beta-in-experience-mesh-image-apis-now-available-in-published-experiences/3267293). Places for friends can be kept free with [social slots](https://devforum.roblox.com/t/experience-join-improvements-server-size-join-queues-and-social-slots-reservations/2294621); that page does not say clearly what is allowed for a server of four.

## After the first playtest (2026-12-24)

| Choice | Why | How strong | Against it |
|---|---|---|---|
| A button that is shown is never refused | "Close window" was shown and the server said no, 310 times in one test trip: the screen measured from the middle of the body, the server from the feet. The server now allows two studs more, and a test tries every place in the aisle | measured | somebody who cheats reaches two studs further |
| The sign with the next step follows every message of the server | Before, it only knew the state at the start of a stretch, so wishes, repairs and petrol never got a sign | seen in our pictures; tests replay whole trips | |
| One server at a time owns a save. A second one waits up to 18 s, then takes over | Two servers could write the same save, and the older one could win | read in the code; a test covers the rules | after a crash the first start takes 18 s longer |
| The first landscape loads before everything else, and nobody can sit at the wheel before it is there | With the faster start the bus drove into black for a whole stretch | seen in our pictures | |
| Snow foxes instead of moths | The owner: the moth is uncanny and "gives me goosebumps" | the owner's words | |
| You let every kid on yourself | The owner: "I should have to allow them" | the owner's words | a stop takes a little longer |
| Refused kids and fakes never board; refused fakes spit soft green goo and leave; driving away is the safe choice | The owner: "if you disallow a kid entry on the bus then they shouldn't come on the bus. They should just get mad and walk away, if it's an alien then it should spit something on you. The safest method would be to just drive away to avoid the anomaly" | the owner's words | fewer door-triggered bus chases unless a fake slips past or hops on in the storm |
| Take a kid's or fake's hand instead of grabbing/carrying | The owner: "being able to grab kids doesn't really make the most sense" | the owner's words | requires room beside the player in the aisle |
| Lost & Found chest can be opened and closed at any time; if opened with a fake inside, it peeks out and pops back out into the bus after 4 s unless shut | The owner: "I should be able to open the glowing chest at any time as well I think". A 4 s window lets players peek and laugh at caught fakes, then slam it shut; if left open, one fake escapes back into the bus to be led back in — small, funny, never a lost trip | the owner's words; matches co-op rule 4 | someone peeking while distracted can let a boxed fake back out |

# The old night game

| What | Why | How sure | Against it |
|---|---|---|---|
| One game with 20 stops, not 20 games | The owner asked for one breathtaking experience; our 11 separate prototypes mostly felt thin to them | measured by us (the owner's words, 2026-12-22 and 23) | a weak stop drags the whole game down |
| Care is the test | The owner likes the Animal Hospital mix. There the check comes before the patient enters ([thespike.gg](https://www.thespike.gg/roblox/animal-hospital)), treating comes after. We make them one thing | guess | the signs must be readable at a glance, or it is just more chores |
| Not built around a wrong count | [The Last Passenger](https://github.com/Agneay-Community-Hub/The-Last-Passenger) and [The Last Bus](https://astrowwx.itch.io/the-last-bus/devlog/1881375/the-last-bus-is-out-your-shift-starts-at-240-am) already use it | strong | players will still count, that is fine |
| It moves a row when nobody looks | One rule, visible without words, and it makes the mirror matter | guess | "do not look away" is a known trick |
| The bus stands still, the world moves | People can walk in the bus without sliding, and the landscape is only drawn on each player's own computer | guess, to be measured | everybody must see the same road |
| No once-a-day content | The owner doubts it fits Roblox | the owner's words, 2026-12-23 | |

## The rules (2026-12-23)

"Measured" here means measured by us with simulated players: 300 or more nights for each number, `python scripts/fair.py`. A simulated player walks at 13 studs/s, overlooks a sign 1 time in 10 and notices a changed seat 1 time in 2. Real people will differ; these numbers are a start, not proof.

| What | Why | How sure | Against it |
|---|---|---|---|
| Its patience runs on while you look at it; it moves in the moment you look away | With a pause while watched, a player who only stares at the mirror never loses, and four players never lose either | measured: careful players with four won five-stop nights 100 % of the time before, 58 % now | somebody may feel cheated when it moves right after a look |
| From stop 3 on the light in the bus goes out for half a second now and then. Then nobody sees anything | Otherwise four people always see every seat and it can never move. It is also a warning everyone understands | measured (99 % to about 80 % with four); the picture itself is a guess | not in design.md, new |
| It asks for its first thing by its own clock: 5 s after it sat down, later 8, 11 to 15 | So there is always a fair test, and it does not depend on how many others ask | measured: no unfair night in 2,700 | |
| The sign needs time: 1.5 s on the first night, up to 6 s at stop 5 | A full cup looks the same in both hands at first. Late nights cost attention, not reflexes | guess, tuned by measuring | waiting six seconds beside a cup may be dull |
| It always comes in through the back row. A second one waits until the first has moved up | Starting in row 3 it was in row 1 after 16 s, which nobody could answer | measured: that was the main reason careful players lost | |
| Row 1 only after it asked for something and moved once, and at least 5 s there before it takes the wheel | "At least two honest signs", from design.md | measured, spec `tests/ride.spec.luau` | |
| If both seats in front of it are taken it changes places with a passenger | It must be able to come closer in a full bus. It also makes "somebody sits elsewhere" a hint and no proof | guess | |
| At most 8 passengers | Ten seats, and two must stay free for the wrong ones. More seats as a thing to buy are dropped for now | our bus plan | design.md wanted more seats; that needs the second floor |
| Each stop gives 2 passengers at first, 1 or 2 later, 3 at the first stop with three or more players | The eight seats have to last for five stops, or going on makes no sense | measured: before, the bus was full after four stops | |
| Pay belongs to the stop where somebody got on: 5, 8, 12, 18, 25 | You see at the fork what the next one is worth | guess | |
| Whoever you fetch at the shelter walks nearly as fast as you (13 against 14 studs/s) | At 9 studs/s everybody who simply walked back to the bus lost them after five seconds and saw it only at the door | measured in the lab: the test player stood at the door for 46 s | |
| Only the bus, the depot and the town are carved before the start; the sea and the passengers while you walk to the wheel | Everything before the start took 18 s in the lab and 55 s with three Studios at once, and the first thing to do has to come within 10 s | measured in the lab, not on a normal screen | somebody very fast sees the first stop a moment late |
| At the depot everybody pays in the door, one after the other | Before, the coins came at once and the end screen covered the bus before anybody had walked out | seen in our pictures | eight passengers take about 9 s |
| The fork is steered: left goes on, right goes home, and the bus waits up to 25 s | No menu, and the same as the signs on the road | guess | a passenger at the back may miss it, so it goes home alone |
| Steering counts after 0.8 s, then the bus holds its lane for 12 s again | One person can drive and look after people: 12 s away, 1 s back at the wheel | guess, played in the lab | |
| Two stops of night 1 always come without a fork | design.md | | |
| The person put off by mistake stands at the first stop of the next night | design.md | | |
| Coins buy things you see in the bus, two at a time have a price tag, only at the depot | No shop screen, no list | guess | with friends only the one who has been there longest can buy, it is their bus |
| A stove and a radio make passengers ask 8 % less often each | They should be worth more than a picture, but not needed to win | guess | |
| Rare passengers: 1 in 12 and 1 in 60, they pay double | Same odds as the passenger builder uses for version 2 | guess | "1 in 12" stands beside the coins when such a passenger pays, nowhere else |
| 20 places on the line map open at 0, 0, 3, 8, 16 ... 1,900 people home | 20 minutes a day opens about 14 in 28 days; two hours a day is not through on day 14 | measured, `tests/economy.spec.luau` | only four stops exist so far |
| Everybody at one bench looks different, on the bus two may be alike | Two paper ladies side by side looked like a mistake. If the whole bus had no doubles, a double would give the wrong one away, because it copies one of the riders | seen in the lab | |
| On a phone the cord stands above the right thumb, and Roblox's own stick and jump button go away at the wheel | The right arrow lay on top of the cord and the stick shone through | seen on a phone screen in the lab | nobody has played it with thumbs |
| When the night is lost your head turns to it: to the mirror if you drive, else to the wheel. It unfolds in 2 s, the lamp over the wheel goes out last, then black | You should see why you lost. Before, the screen was black 0.6 s after it began to move | guess, looked at in the lab | 2.9 s until "Again" |

### What did not work
- A wrong one that shares its wishes with everybody else: with four players it was asked after 27 s, alone after a minute, so the two could not be balanced.
- A depot taken out of the game (`Parent = nil`) instead of parked: the road took it for gone and built a second one, with twice the lamps.
- A longer wait before the sign as the only way to make nights harder: it hurts one player far more than four.

### 2026-12-23: four players at most, tuned for two, in a wider bus
Before this the plan said three, because there were three jobs. The many dangers added a fourth.
- **Animal Hospital, checked again.** [Roblox itself](https://games.roblox.com/v1/games?universeIds=10148749921) says 30 per server. That is not the size of a team: when we counted, the public servers held about 1,600 of about 13,700 people playing, so most were somewhere else (our reading: in hospitals of their own; not proven). For one team we found only fan pages and press: [up to four per party](https://www.gosugamers.net/entertainment/news/78741-animal-hospital-becomes-roblox-s-latest-horror-sensation-here-s-everything-you-need-to-know) in summer, [five, raised from four in October](https://animalhospital.blog/multiplayer/) now. Nobody on our side has seen it in the game.
- **Why four works:** the director of Aliens: Fireteam Elite 2 says four is better than three ["because you can do two and two"](https://www.techradar.com/au/gaming/aliens-fireteam-elite-2-director-says-making-the-game-four-player-is-a-challenge-because-theres-now-four-times-the-amount-of-things-that-you-need-to-put-on-screen-but-it-works-better-in-a-pve-game). With three, the one who splits off is a liability.
- **Why not more:** the makers of Evolve say people can keep track of three friends, [with a fourth "it feels like I'm always losing one"](https://gameranx.com/updates/id/20061/article/evolve-wouldn-t-work-with-more-than-four-players/).
- **Others:** [Lethal Company](https://store.steampowered.com/app/1966720/Lethal_Company/) up to 4, [PEAK](https://store.steampowered.com/app/3527290/PEAK/) 4, [R.E.P.O.](https://store.steampowered.com/app/3241660/REPO/) up to 6.
- **Wider bus:** our three paper tests, each on its own, found 5.4 studs of aisle too narrow for two big animals.
- **Not proven:** that a fourth person has fun. The gate in `design.md` decides.

### 2026-12-23, late: courage for each player, the same game alone, petrol, the kid in the costume
Asked for by the owner. The details are in `wear.md`.

| Choice | Why | How strong | Against it |
|---|---|---|---|
| Courage belongs to each player, no longer ten lamps for all | The owner wants one player to be able to revive another. We had written that pages disagree about Animal Hospital; [its wiki says "a health meter for the player"](https://animal-hospital.fandom.com/wiki/Sanity), and [a teammate revives you with a Teddy Bear, you cannot do it yourself](https://www.anomalyhospitalguide.com/guides/how-to-play). Both are written by fans | the owner's words; strong for how Animal Hospital works | somebody can be down while the others play. So at most about 15 s |
| A happy kid gets you up when no friend does, for every crew size | Without it, playing alone would have another ending than playing with friends. It also makes kindness to the kids useful | guess | may be too generous: each kid once per trip, and the top button stays dark |
| No tricks that only one player sees | The owner: single player and multiplayer should be 1:1. Alone nobody could tell you that the kid is not there | the owner's words | the dark is a little less creepy |
| The green eye stays at the wheel | It belongs to a place, not to a person. Alone you sit down there, see it, and the alien keeps still for 8 s | guess, our reading of "1:1" | |
| Dangers overlap for one player as for four | We had "alone, no two at once before trip 16". That was another game for one player | guess | to be measured: one alone within 10 points |
| Petrol is used up by distance, two stations on every trip from trip 4, free of charge | A decision every second or third trip, and nobody can get stuck without coins | worked out over 26 trips with the legs of `Sim/Plan`: 100 = 600 s, a trip has 207 to 227 s of road, one stop every 2.5 trips, never dry for whoever stops when it blinks. Whoever drives past half of the time is dry in 62 % of those cases. A first version with 450 s left trip 4 dry before its second station | driving style does not matter for petrol |
| The nozzle fills by itself | Then one player has something else to do as well, like the mugs | guess | |
| What the kid in the costume keeps is gone until the end of the run, not for ever | "Can't be retrieved" has to hurt, but nobody should lose what they paid for | guess, our reading | |
| It is a real kid and nobody hands out sweets | Animal Hospital had [costumed visitors who want candy, and a TRICK button](https://animal-hospital.fandom.com/wiki/Halloween_Event) this autumn | strong | |
| Engine from trip 7 instead of 3, headlamps from 9 instead of 4, door from 8 instead of 6 | Room for the station and the costume: one new danger and one new thing on the road per trip | arithmetic | |
| Every part of town has its own light, landmark, big quiet creature and sketchy side; always the same streets, dry, flooded, sunk, in the sky (`worlds.md`) | The owner wants beautiful, scary and sketchy places, an underwater city and the sky. Knowing a street again is worth more than a new one | five pages by makers of Firewatch, Abzu, Little Nightmares, End of Abyss and BioShock Infinite, linked in `worlds.md`; that it delights is a guess | a new landscape in round 1 costs building time |
| The danger of a trip lives in the sketchy side of town, and the road that pays more goes through more of it | A place you are wary of before anything happens; the choice at the workshop gets a face | guess | players who always take the calm road see less of it |
| One plate with the next step, a glowing thing and an arrow, only the first two times | In two of our games the owner did not know what to do. Animal Hospital does exactly this in its first shift and then lets go | watched in two recordings, times in `polish.md` | one more thing on the screen; "almost nothing on screen" holds from trip 3 on |
| First trip about 3:00 instead of 4:10, tree and storm wave move to trip 2 | Animal Hospital's first shift has two patients, no danger and takes 2:45 | watched; that it is better for us is a guess until somebody new plays it | the storm is seen late |
| At most 4 players stays | the circles in Animal Hospital's lobby said `0/4` in June 2026 and `0/5` in December | seen in recordings | five friends have to split up |
| ~~Nobody can pay to get up again~~ Changed by the owner on 2026-12-25: it may be sold later, the free ways stay (`robux.md`) | Theirs has `Revive All` | the owner's decision | "never sell power" now has this one exception |
| The kids draw one player after each trip, the others get a thank-you | The owner wants a best worker as in Animal Hospital. A drawing by the kids fits a game about bringing them home, and Lethal Company shows that titles work even when they [give nothing but a laugh](https://dotesports.com/indies/news/lethal-companys-employee-notes-explained) | the photograph `BEST` was seen in a recording; Lethal Company from a search summary, page not opened; that ours delights is a guess | somebody never gets it: hence the rule about who had it last time |
| Courage comes back to 50 at once, the rest at the stove or from a mug | The break needs something quiet to do together | guess | who leaves at once starts weaker |
| Shift report instead of ticket | The owner: "A shift report makes more sense, no?" A ticket is bought by passengers, a report is written about the crew. Inside the code it stays `ticket` | the owner saw the sketch: "so cute and amazing" | a clipboard is not a thing from the bus; it belongs to Marge's office |
| Few blankets, dried on a rack inside the bus, not in a laundromat | The owner loves it. It gives the crew something to plan, and the rack hides a part of the mirror, so two jobs meet. A laundromat every trip is an errand with waiting | guess; numbers from the needs table, to be measured | one more thing to do; so only from trip 3 |
| Three better racks in the shop: room, speed, out of the mirror | The owner wants upgrades as in Animal Hospital's shop. Each one removes something the player has already been annoyed by, so nobody needs an explanation | guess | none of them may be needed to finish a trip |
| Marge is a woman with a body and an office in Lou's hall | The owner. Until now nobody could see her | the owner | one more figure and room |
| A boss who rides along, never punishes, and does not believe in aliens | The owner wants somebody who checks on us. In Animal Hospital Dr. Harlow [grades each shift](https://allthings.how/every-animal-hospital-character-in-roblox-explained/); ours is in the way while you work, and may be an alien himself | page read; that it is fun is a guess | another interruption, so only every fifth trip and never together with a danger |
| Nikita (was Kevin) gets a decision in front of the boss, and both answers are good | What people remember of [Barney](https://allthings.how/barney-in-animal-hospital-every-request-and-both-police-endings/) is the decision. There one answer pays and the other does not, here both lead to a joke that stays | two pages read, they disagree about the shifts he comes in | with strangers one player may decide for all; a cocoa within 5 s stops it |
| ~~Sleeping kids are carried home instead of woken~~ Changed on 2026-12-24: nudged awake and walked home by the paw, see above | In [the biggest Animal Hospital video](https://www.youtube.com/watch?v=8jpDxbX7t00) two of the four most replayed moments are carrying somebody who fainted. With us it is the heart of the game | YouTube's own curve and the pictures at those times | costs a pair of hands at a stop; stops may get longer |
| Every danger has a second, kinder answer that nobody tells you | About one in six of 760 top comments under Animal Hospital videos is a tip | counted with a word list, so roughly | more to build for each danger |
| Friends can foam and box each other | Two of the replayed moments are friends' mistakes | the same | can annoy with strangers: 2 s, no loss, once in 10 s |
| No AI pictures in the game | Animal Hospital's developer [had to apologise](https://www.gosugamers.net/entertainment/news/79296-roblox-s-animal-hospital-developer-apologises-for-using-ai-in-the-game-s-latest-update) | page read | our words are written with AI: the owner decides before release |

### 2026-12-24: what the owner said while playing
Every line here began with a sentence of the owner while the game was open in front of them. "How strong" is therefore about our answer, not about the wish.

| Choice | Why | How strong | Against it |
|---|---|---|---|
| Quiet by default: at the start only the room, everything else when it happens | "The sounds are a bit too much, no?" | the owner; nobody else has listened | a very quiet workshop |
| The hills, houses, trees and gardens stand level and in rows, nothing flies or floats that has no reason to | "There are so many random elements" | pictures before and after, looked at by us | fewer surprises beside the road |
| The storm is grey mist with lightning in it, no towers | They looked like snowmen | pictures | less of a shape to be afraid of |
| The Lost and Found box is a small black hole, its lid shuts after it has swallowed something | The owner's idea | seen in pictures | |
| On the screen it says "fake", never "alien" | "It's not a known thing": the player is meant to find it out | the owner | the first one may confuse |
| Windows open, and a kid can get too hot | The owner's idea: it gives the windows a use and the blanket an opposite | played by the test players | one more wish to learn |
| When the last kid is in, 45 s, then everybody outside is pulled in, with a countdown for the last 20 | One player can be busy outside while a friend waits at the wheel | guess | somebody may want to stay |
| Closed curtains make the bus darker | The light comes from outside | the owner | dark scares kids, so it costs something |
| Players can sit on every seat and give way to a kid | "Players should be able to sit in the seat as well" | tested | |
| The bus is never full: there are never more kids on a trip than seats | Turning a kid away in a storm would be the wrong game | tested | no choice of whom to take |
| Folded benches carry a note that says what to buy | They looked broken | the owner asked what they were | one more note |
| One extinguisher, beside the cocoa machine | "We don't need two fire thingies". A second one is now always a fake, which is easier to read | alone 75 % of careful trips 6 to 10 get home, before 70 % with it at the other end | |
| Paw prints only where a hand does something | "A bit too many dog paws everywhere. It feels a bit too odd and like AI slop" | the owner, who thought about a few on the bus again and decided against it | |
| **The private school.** A kid remembers what bothered it for 14 s. At its door it tells, and the parent gets angry at once. About 20 s later Marge calls: one call for each stop, however many kids complained | The owner: the parents complain to the school, "which then will hurt me and my job". One call a stop keeps a bad stop from ending the game by itself | the simulated careful crews get 0.2 to 0.5 calls a trip and were never fired in 12 runs each; with people nobody knows | one more thing to watch |
| 3 calls cost 30 coins, 5 end the job, a trip without one takes one off | You can always work your way back | guess | |
| A jar with five candies: one candy, one complaint, once for each kid and trip | The owner's idea. A limited jar makes you choose | the test crews use 1 to 2 of the 5 a trip, so it may be too generous | candy instead of care: that is why it never makes a kid warm or brave |
| Loading is a drawn page with the bus on its way, no wet windscreen | "I don't like this loading screen". The bus shows how much is built | seen in pictures | |
| The title stands outdoors, with the bus on the evening road. No sign with bulbs, no brass | "The UI here just feels a bit too cheap". The best picture we have is the game itself, and it is there anyway | pictures from the lab, desktop and phone | whoever joins a trip that is under way sees the inside of the bus instead |
| One flat button and one flat label in the whole game | The same sentence. It replaces "coral enamel in a brass frame" in `decisions-ui.md` | | less of a thing from the bus |
| What has to be read is printed in dark ink. Handwriting only where a person wrote it | "It's kinda hard to read" | | |

### 2026-12-24: the review with Gemini 4 Neon

Gemini saw 20 pictures of real trips without knowing what we meant by them, and gave marks for ten things: from 4 (hands, "do I know what to do") to 8 (characters, the loop, co-op). Only what we both called a fault was changed.

| What | Why |
|---|---|
| Prompts hang lower and are 20 % larger | they lay on the bus card, exactly where you have to read |
| The radio is a flat panel with a face and the whole sentence at once | the paper strip pushed the words out one by one, and half of a sentence was often all you saw |
| No cocoa prompt while the stove burns, no prompts through the wall of the bus | a prompt must never offer the wrong thing |
| "Hand to parent" from 13 studs | from 9 you saw only "Set kid down", right in front of the parents |
| The sign over a hot kid is a sun | the window with an arrow looked like "close the window" |
| The floats of the boat do not show on the road | they looked like a flat tyre under the whole bus |
| The end sheet takes no key in its first 1.4 seconds, and the game asks for the new trip until it begins | found by our own test player: whoever lost while holding E to get up was stuck for good |

Kept against the review: a blanket on the head like a hat is a clue (a fake does not know how to wear one), "Wake up the sleeping kid" is right while the bus drives, and the mirror stays warm because the lamps in the bus are on.

**Second and last round.** Marks out of ten, first round to second:

| | Round 1 | Round 2 |
|---|---|---|
| First impression | 7 | 7 |
| World | 7 | 8 |
| Characters | 8 | 8 |
| Hands | 4 | 4 |
| Looks of the interface | 7 | 8 |
| Easy to read | 5 | 7 |
| Do I know what to do | 4 | 6 |
| The loop | 8 | 8 |
| Playing together | 8 | 8 |
| Want to play again | 7 | 7 |

Changed after it: a line is shown under the name of whoever says it, a player who carries a kid gets no candy prompt, and all words on the title screen begin on one line.

Still open: the hands, the view when you arrive in the workshop (it faces the parts wall without prices), a clearer blanket clue, and one picture where the camera stood inside a wall.

### 2026-12-24: first-person paws, wall-safe reach, and on-object charge
| Choice | Why | How strong | Against it |
|---|---|---|---|
| Shared pure `Sim/Reach.luau` wall, floor, roof and door line-of-sight check on both client (`Hands`) and server (`Sim/Trip`) | Before, `Trip.near()` only checked distance (1,181 grab-throughs in a 500-position fuzz test) and `Hands.clear()` ignored closed doors, roofs, floors and across-bus rays (8 leaks). Sharing one pure module guarantees 0 grab-throughs and keeps client prompts aligned with server acceptance | measured: 1,181 -> 0 server grab-throughs and 8 -> 0 client leaks across 9,995 blocked trials in `tests/reach.spec.luau` | slightly tighter reach near the doorway edge when the door is closed (intended) |
| Plump, claw-free storybook animal paws (`Animals.luau`) with snug rolled matte cuffs (`Coat.luau`) | Owner playtest A9 ("bad model") + fixed rule ("soft and cute, no rows of hard pointed shapes") + `model-check.md` (wrist meets sleeve with no gap, no flat shine). Removing sharp lathe claws and skinny celery toad toes makes close-up first-person paws warm and charming | verified in zoomed Studio close-ups across bear, toad, goose, badger, goat | slightly softer silhouette than pointed claws (intended) |
| Parent-driven socket-locked first-person hand rig (`Crew/Paws.luau`) with 3-phase start/held/release timelines and low rest pose | Before, paws drifted off held items during movement, crossed into an X during wiping/helping up, vanished at rest or shot straight up in the air during curtain pulls. Locking wrists to exact unscaled model grip sockets eliminates finger clipping and floating items | verified in desktop 1600x900 and phone 844x390 Studio close-ups | item socket coordinates must stay aligned with `Folk/Goods.luau` |
| Physical sight glass and brass pressure dials on the fire extinguisher (`Folk/Goods.luau`) and cocoa machine (`Bus/Inside/Galley.luau`), removing text charge notes from prompts | Owner request: charge must live on the object itself, not on a sign, with zero new on-screen text | visible in world, first-person, and third-person views | player reads level visually instead of digits |
| Suppress background seat/curtain/empty-grab prompts while holding the fire extinguisher | Previously `spray:1` used `anywhere = true` and was shadowed by every bench, window and kid in the bus, making the extinguisher unusable almost everywhere (playtest A10) | measured in code and verified in Studio | put down the extinguisher to sit down or draw non-tapped curtains |
| Third-person body (`Crew/Figure.luau`) uses closed gripping paws and mirrors `spray`, `pour`, `blind`, `grab`, bare-handed `wipe` and `up` | Friends must see the same actions on your third-person body, including foam shooting from the physical nozzle | verified in Studio third-person front and side shots | adds a `shut` paw mesh part per side |
| Raincoat sleeves (`upper`, `fore`, `cuff`) use matte `Enum.Material.Fabric` and rounded elbow overlap | Round 1 close-up crops caught a flat bright specular stripe on `SmoothPlastic` sleeves and a visible elbow pinch when bent | verified in Round 2 zoomed desktop and phone shots | slightly softer fabric sheen instead of glossy vinyl |
| Cuffs kept as zero-shine `SmoothPlastic` (`plain = true`) while sleeves stay `Fabric` | Round 2 crops showed Roblox's default `Fabric` overlay darkened unpainted stripe-colored cuffs into muddy maroon/charcoal | verified bright stripe-matched cuffs + matte sleeves in Round 3 shots | cuffs are slightly smoother than the woven yellow sleeves |
| Extinguisher pressure dial mounted on upper tank shoulder (`y = 1.24`, below trigger) and sight-window rotated to `-0.18 rad` | Round 1 close-up showed the brass trigger poking through the dial face and the sight-window angled edge-on away from the player | verified unobstructed dial, moving needle, and player-facing charge bar in Round 2 close-ups | dial sits slightly lower on the tank collar |
| Rest paws pronated (`thumb` inward-up, fuzzy backs up-outward), mop pitch flipped positive (`+0.46 rad`), rag sculpted as plush organic folded cloth, cocoa sight-tube interior lightened (`RGB 224,214,198`) | Round 1 crops showed rest paws curled palm-up like fists, mop head pointing backward toward the player, rag reading as a rigid white brick, and low empty-vs-full sight-tube contrast | verified in Round 2 desktop + iPhone XR crops | slightly higher triangle count on the folded rag |
| Plain, calm raincoat sleeves & jacket (removed left-sleeve bead strap, dashed sleeve/coat stitches, brass cups, and 5 neon chest bulbs; kept 2 flat matte buttons) | Parent review of PR #13: sleeve bead row read as light bulbs ("flat, calm, no brass, bulbs, enamel, stitches") | verified in Round 4 desktop, iPhone XR, and third-person crew shots | first-person courage relies on the hood closing & heartbeat rather than glowing sleeve beads |
| Lower-corner shoulder origin (`y = -1.56`), downward forearm clamp (`elbowDir.Y <= -0.18`), extinguisher held from behind/below in lower half, larger rag (`0.78 * NEAR`) placed visibly on the puddle with short bottom-right arm | Parent review of PR #13: right arm entered from top-right above mid-screen while spraying, and long yellow sleeve obscured the small wiping cloth | verified in Round 4 zoomed desktop + iPhone XR shots | extinguisher sits slightly lower in view (all gauges remain clearly visible) |

### 2026-12-24: plain words, captions off, honest job signs

| Choice | Why | How strong | Against it |
|---|---|---|---|
| Radio captions and speech bubbles start off in Settings | Owner rule ("captions off by default"). On Trip 1 they added 84 words of text clutter and overlapped the job sign on phone | measured in `base-desktop` (214 words total) and `base-phone` (text overlap flag) | players who want dialogue text have to flip the switches in Settings |
| Cut all masking-tape wall notes (`note_*`) and folded-bench notes | 24 words of wall clutter on Trip 1; objects should show what they do | measured in `base-desktop`; green one-eye badge added to Lost & Found box aisle front, driver-facing end, and lid; smoke added to broken tyre/lamps/door; stronger shiver and cold breath on cold kids | new players do not get written tips on the bus walls |
| Cut coat-button text popups (`Sense.why`) | Coat/hood feedback and sound already show courage gains and losses without popping extra words onto the screen | measured in `base-desktop` | less explicit text when courage changes |
| Cut spooky after-trip radio/Lou lines (`aft_radio_*`, `aft_gate_*`, `aft_box_*`) | Owner flagged "Hold your mugs, something just leaned against my gate" as nonsense; cut-off `...` radio tropes read like AI writing. The knock, crackle, and giggling lid already play in the world | owner playtest (`playtest-1.md` A16) | quieter break after the report |
| Rewrite Marge, boss, Nikita, and Lou lines into plain one-sentence speech; cut "warm oil" and "tomato tin" jokes | Owner flagged "Tell Lou to stop holding you for warm oil" as nonsense; every remaining radio or character line now says one clear thing a 10-year-old understands at first glance | owner playtest + line-by-line audit | less quirky banter |
| Shorten prompts (`act_*`) and job signs (`job_*`) to 1-2 plain words; drop card field headers (`Name`, `Home`, `Stop`) and `"lead"` on the route slip; icon-only 5-phone calls bar and report coin row | Target is at most 25 words on screen across all of Trip 1 (excluding kid and place names); the warm highlight rim and world icons already name the target | measured against real Trip 1 route | prompts rely on the highlight rim to name the object |
| Sync `exposed`, `waving`, `leaks`, and all client state transitions in `Sim/Follow.luau`; check loose fakes, storm waves, fights, and all 8 road troubles in `Ui/Guide.luau` | In `base-desktop` and `base-phone`, the job sign told the player "Get back inside the bus" and "Sit at the wheel to drive" while a fake was loose inside the bus. Full real-message replay in `tests/guide.spec.luau` now checks client state against server state on every beat | measured in `base-desktop`/`base-phone` and verified by Lune replay spec | |
| Make the blanket clue readable at a glance in the world (`Rack.luau`, `Galley.luau`, `Folk/Puff.luau`, `Folk/Pose.luau`) | Review flagged the blanket clue as unclear. Cold kids blow brighter cold breath while shivering; wet blankets on the rack and kicked onto seats visibly drip blue water drops and steam over the heater; dry blankets behind the driver are plumper, warmer, and lit softly; a fake's blanket hovers stiffly above its cap | review feedback | slightly more particles near the drying rack |
| Cut thin-handwriting captions from Shift Report remarks and kid crayon drawings (`Trip.luau`, `Drawing.luau`, `Signs.luau`) and drop redundant `"Report"` / `"HOME"` labels | Owner taste requires flat, calm panels with no thin handwriting; the crayon drawing, Polaroid color, stat rows, and grade stamp already tell the whole story and save 9 words on Trip 1 (plus fix `Sing again!` overlapping `Board.Paper`) | owner taste + real Trip 1 audit | no handwritten note under the report stats |
| Add a larger green one-eye badge to the driver-facing end of the Lost & Found box (`Galley.luau`) | Zoomed crop of `false-thing.jpg` showed the original eye badges on the aisle side and lid top were hard to see when walking back from the front of the bus | visual inspection of cropped screenshot | |

### 2026-12-24: solid world, keep-outs, ground continuity, and workshop arrival
Every fix below followed a measured failure from `lab/solid_probe.py`, `lab/five_trips_probe.luau`, or `tests/family.spec.luau`.

| Choice | Why | How strong | Against it |
|---|---|---|---|
| One grown-up per species at Lantern House (`Live.people`, `hide`, `greet`) | `tests/family.spec.luau` found 61 mismatches across trips 1–15 when 3–4 species got off at Lantern House and only 2 grown-ups spawned | Lune spec: 61 → 0 mismatches | up to 2–3 extra NPC figures at Lantern House only when 3+ species ride together |
| Ground `Scenes.scooter()` to `y = 0` | Studio float probe measured `Road/scooter` floating `0.44` studs above the pavement (`WALK = -1.44`) | measured: 0.44 → 0 | none (0 parts, 0 triangles added) |
| Lower `HILL` wall cat from `y = 1.42` to `y = 0.80` | `Green.wall` capstones sit at `LOW (-2.1) + 2.915 = 0.815`, so the cat floated `0.60` studs above the wall (`playtest-1.md` B6) | arithmetic + picture check (`hill_cat.jpg`) | none |
| Stop speed/odo creep cleanly when parked (`Ride.travel`, `Bus.step`) | Studio probe caught all 4 wheels rotating at `stop_school` (`speed = 0.747`) and `workshop_return` due to exponential decay | measured: 4 → 0 spinning wheels | none |
| `Solid.free(..., busOnly)` for workshop walls | `Shop.walls` called `Solid.free` with house-stop routes (`FRONT_DOOR`, `CARD_SPOTS`, `CREW_OUT`, `LINE_FROM`), cutting walkable holes through Lou's furniture/wall (`6` unblocked `Hall_*` meshes) | measured: 6 → 0 in workshop | none |
| Activate place `Solid` boxes immediately when parked | `Solid.look` waited 2 consecutive `0.1` s ticks (`e.was ~= nil`), letting players walk into `Place_school` on arrival (`3` unblocked meshes on trip 1) | measured: 3 → 0 | none |
| Keep bus aligned with open hall gate (`0 → 28` studs) and reset `gateX`/`gateS` on `Road.open`/`jump` | Driving straight at `x = 0` slammed the center post and gate leaves through the bus on `drive_HILL` (3 intrusions), and stale `gateX` shifted `LOW` and `HILL` by `-15.5` studs into the bus | measured: `drive_HILL` 3 → 0, `jump_LOW` 10 → 0 | none |
| Cap hall-hold ground drop to `0.14` studs (`Shop.ground` passes `F - 0.12`) | `Road.fits()` pushed `street` tiles touching `Shop.BOX` down by `-0.25` studs, causing a `0.26`-stud cliff under the wheels at `d = 93`/`132` on trip 1 | measured: `ground_jump` 3 → 0 | road sits `0.12` below hall floor (still zero z-fighting) |
| Shared `inKeepOut()` in both `Road.put()` and `Road.pose()`, plus non-depot keep-outs in `Road.arrive()` | Trip 6 had `16` `Road` props (`tree1`, `bush1`, `lighter`, `post`, `shutter`) standing inside `Place_shelter` because `Road.arrive()` ignored non-depot stops and `pose()` did not re-check keep-outs after path re-lays | measured: `stop_shelter` intrusions 16 → 0 | none (drops overlapping props) |
| Add `lighter = true` and `bush = true` to `HILL`/`RIVER` `SOLID` tables | Players walked through the lamplighter ladder and bushes beside stops | measured: 0 unblocked stops | tiny client-only Solid boxes when stopped |
| Turn workshop arrival (`Trip.luau:begins()` and `Shots.ENTER`) toward `(37, y, -24)` | Players spawned facing the bare side of the bus with their backs to the wall of parts and prices; now they first see the parts wall, Lou's counter, and the bus right beside them | inspected in `workshop_arrival.jpg` | |

### 2026-12-24: Duo co-op job pacing, boat mode on trip 6, and zero-desync state sync
Measured first on two real Studio clients (`scripts/duo.sh`, trips 1, 3, 6) and Lune (`scripts/duo/sim.luau`). Baseline showed Trip 1 spending 41% of the trip with <1 open job/player, Trip 3 spending 26.6% with >2 open jobs/player and dropping courage to 7, Trip 6 still running dry on wheels with a 12.1 s idle gap, and 5–7 client desyncs per trip from yielding mesh carves inside `Ride.hear.board` and `Ride.hear.soon`.

| Choice | Why | How strong | Against it |
|---|---|---|---|
| Total-Crew Job Director in `Sim/Trip` (`Trip.openJobs` + throttling routine wishes/leaks/mischief at `N+1` and accelerating below `N`, plus rain gusts on empty/quiet road legs) | Rule 2 (nobody waits; 1–2 open jobs per player ~90% of trip). Stops both empty 6–12 s droughts on Trip 1 and 6-job pileups on Trips 3 and 6 | measured in Lune (92–97% in 1–2 band, max gap <= 4 s) and verified on two real Studio clients | very fast duos see a brief rain-gust chore on empty leg 1 / return leg |
| Boat mode enabled on Trip 6+ (`Sim/Plan` `legs[1].change = "boat"`, `water = "boat"`, `stop.level = "boat"`, return `"dry"`) with live hull leaks (`BusPlan.LEAKS`) | Trip 6 is the Boat stage; client water, floats, upstairs ledges and leak emitters were already built, only the simulation was dry. Corking a leak takes 2.4 s alone, 1.2 s when the driver holds the wheel steady (Rules 1, 2, 7) | measured in Lune and two real Studio clients | adds one more boat-only station job |
| Bus-only duo moments: Steady Wheel Hot Pour (`1.8s` vs `3.0s`), Boat Steady Cork (`1.2s` vs `2.4s`), Rack Mirror Clear (instant eye flash), Mirror Callout & Brake Squeak Test, Fake-Kid Corner, Card Split, Sleeper Relay, Rush Split (front blanket + back cocoa within 7 s), Candy Calm (calming a complaining private-school kid before the stop while driver keeps smooth), Storm Wave Catch, Two-Paws Fix | Rules 1, 3, 7: gives every trip >= 4 genuine two-paws moments that only work on a moving bus, while every single one remains doable alone more slowly | measured (>= 4 per trip on Trips 1, 3, 6; solo 15/15 finishes) | small lead bonuses (+1–1.5 s) slightly help tight duos |
| `Tune.JOIN = 5.6`, `Tune.DARK = 2.5` (restoring `wear.md`'s 2/s), `Tune.STRIKE = 10`, `Tune.PRANK = 12`, `Tune.CUPS = 8`, `Tune.OFF = 0.75`, `Tune.SHUT = 1.2` | Rule 6 (late join on board via back rope in <= 6 s on land and water), Rule 7 (solo courage low stays comfortably > 20 instead of dropping to 0–7), and brisker stops/cocoa | measured (solo min courage 68–100; join <= 5.82 s on land & water) | slightly gentler lightning/dark drain |
| `Ride.hear.board` and `hear.change` update `state.riders` / clear old fake `things` before yielding in `newFigure`; guard `toSeat` after jump; `hear.soon` spawns `build` async; `Trip.state()` includes `charge` and `leaks`; `dangers("fire")` broadcasts zeroed `mugs`; `"alien"` preloaded in `everything()` | Eliminates 1–17 s client state desyncs on kid seats, cocoa level, fake-kid form, and broken parts | measured on two real Studio clients (0 desyncs) | waiting roadside figures appear as soon as house finishes carving |
| `roadStep` updates `m.last = self.t` alongside `m.did = self.t` while driving forward (`not slow`) | Driving straight down a calm river for >20 s previously expired `Tune.ACTIVE`, dropping `Trip.active()` from 2 to 1 and starving the non-driver for 30 s (`duo-final-t3-r1`) while `Trip.lazy()` still uses `driverSince` to relieve AFK drivers (Rule 2) | verified in `coop.spec` and Trip 3 real-client runs | none (`driverSince` still handles AFK wheel relief) |

### 2026-12-24: Candy from the jar at any time
The owner: "I should be able to take candy out of the candy jar as well and hand it to kids at any time."

| Choice | Why | How strong | Against it |
|---|---|---|---|
| Take candy from the dashboard jar (`BusPlan.CANDY_JAR`) in any active phase (workshop, stop, road stopped or moving, trouble, caught), carry it in the right paw below mid-screen, and hand it to any kid on the bus or waiting at a stop | Players saw the physical glass candy jar on the dashboard and expected to reach in and carry a sweet like a cocoa mug. Taking from the jar first makes candy tactile and server-authoritative (distance + wall-safe reach + held-item check) | owner's words; verified in `tests/candy.spec.luau` and Studio play run | takes a quick walk to the front dash instead of instant click-on-kid |
| Jar holds `Tune.CANDY = 5` (`CANDY_BIG = 10` with upgrade), refills slowly at 1 candy per `Tune.CANDY_BACK = 90` s (the owner, 2026-12-24: "Make candy 90 second refill"; was 60) (counting candies held in paws so jar + paws never exceeds cap), and refills to full between trips | A 4–7 min trip produces ~35–55 wishes for 2 players. 5 starting candies plus ~3–4 slow refills (~1 per road leg) covers at most ~15% of wishes—playful and usable any time without becoming a button to win every wish or permanently locking out `candy_calm` if a player tries candy early | arithmetic + `tests/candy.spec.luau` | very frugal players may rarely see the empty jar |
| Candy satisfies calming wishes (`scared`, `fight`, packing leavers) and forgives 1 complaint per kid (`candy_calm` duo moment preserved); non-matching physical wishes (`cold`, `hot`, `thirsty`, `asleep`) or happy kids get a small mood lift (`+0.12`, `+0.05` repeat) without erasing the physical wish | Keeps blankets, cocoa, windows, and carrying sleepers essential while letting candy feel genuinely helpful on any kid (and lifting starting mood of waiting kids at stops) | `tests/candy.spec.luau` | candy alone does not warm a cold kid or cool a hot kid (intended) |
| Returning a held candy to the jar (or dropping it by sitting at the wheel / grabbing another tool) puts it back in the jar | Matches dry blankets returning to the pile; prevents accidentally losing a scarce candy when switching jobs or jumping back to the wheel | `tests/candy.spec.luau` | none |
| Disguised fakes (on seats or at stops) greedily shove the whole wrapped candy into a wide-open mouth, gulp it down with wrapper bits, and freeze in an overly innocent stare (`fake = true`, zero on-screen text) | Gives observant players a funny, honest visual tell without adding any UI text or ever printing "alien" | verified in `tests/candy.spec.luau` and `Folk/Pose` | subtle if the player turns away immediately |

### 2026-12-24: start-up speed, frame budget, and device detail tiers

| Choice | Why | How strong | Against it |
|---|---|---|---|
| Priority queue (`MAX_LIVE = 7`; four since "a steady picture" below), deduped `AddColor` / `AddNormal` / `AddUV`, integer weld keys in `Kit/Mesh.luau`, and `Mesh.fast` skipping per-40-tri pacing yields behind the loader | Profiling showed 442 `EditableMesh` builds before ready (1.13M tris) and ~100–400 ms per `CreateDataModelContentAsync` + `CreateMeshPartAsync` call regardless of triangle count | measured on `base.rbxl` | 7 live meshes leaves 1 slot headroom instead of 2 |
| Defer `Workshop` `Stock` items (16 shop parts) and Lou/Marge figures out of synchronous `Shop.new` into `Shop.stream()` run in `later` | None of the 16 shop parts are buyable on trip 1 (0 coins) and they blocked the title with ~35+ `EditableMesh` calls | measured (`workshop` took 8.2–15.4 s before ready) | on trip 2+ shop items appear on the wall shortly after the title |
| Defer `land.dark` and `land.late` skyboxes in `Road.load` until after `self.lands[kind]` is ready | Neither sky is shown at start-up; painting all three blocked the primary evening sky | code read | storm/dusk sky finishes in background right after hill loads |
| Remove `0.35 s + 0.75 s` sleeps before `title()` in `Main.client.luau` and raise `Heaven.budget`, `Craft.slice`, `Road.slice`, and `Paint.image` slices behind the drawn loading page | `Glass.wipe()` animates on its own without blocking the title; larger slices finish sooner while the page covers the viewport | code read | loading screen moves off slightly faster |
| Set `CastShadow = false` on flat ground planes (`street`, `walk`, `banks`, `meadow`, `land`, `river`, `shore`, `paving`, `field`, `leaves`, `chalk`, `hole`, `pool`, `pondWater`), emissive `*Lit`/`*Dusk`/Neon panes, and distant horizon rings (`ring0..5`, `puff`, `birds`) in `Road/Hill` | Baseline `perf.py` showed `triShadow` = 5.0M triangles vs `triScene` = 842k (6× overdraw); none of these cast visible shadows. Solid houses, trees, props, bus shell, and workshop walls keep `CastShadow = true` | measured in `perf.py` | none physically visible |
| Batch static same-material meshes via `Kit/Batch.luau` in `Bus/Shell` (8 calls → 1–2) and `Bus/Inside` (16 calls → 3), splitting at 13,500 tris | Cuts per-call IPC overhead at start-up and reduces runtime draw/shadow calls | measured on `base.rbxl` | none visible |
| Move title-view neighbourhood (`tree2..4`, `lime1..3`, `border2..3`, `field1..4`, `verge1..4`, `knoll1..4` + `Lit`, `ladder`, `leaves1..2`, `cat1..3` + `Lit`) into `Road/Hill` core `load()` and keep non-title themes/props in `loadMore()` | Owner rule: looks beat speed. Previously `title.jpg` showed a bare green field with an empty road right after `client ready` (10.8 s) before `loadMore()` finished. Building the title camera's own neighbourhood first guarantees the full village hill, apple and autumn lime trees, fences, stone wall, flowers, cat, ladder, and leaves are already drawn the moment Drive appears | lead review of `speed-rebased/title.jpg` vs `pair_01_title.jpg` | adds title-view bakes before `client ready` (measured against 10.8 s baseline) |
| Add device-aware detail tiers (`Quality.luau`): `high` (QualityLevel 7–10 / Automatic default: 100% full looks), `mid` (4–6 / sustained > 25 ms), `low` (1–3 / sustained > 45 ms) | Owner requested full beauty on capable devices while staying fast on weaker ones; `Automatic` starts at `high` and steps down only after 3 s of sustained slow frames | Roblox `UserGameSettings.SavedQualityLevel` docs | lower tiers trim far draw distance, particles, passing lights, small-prop shadows, and sky resolution |
| Share one `Candy` template in `Bus/Inside/Jar.luau` tinted by `MeshPart.Color` (10 bakes → 1) and defer unused `Floats`, `Parts`, and `Rack` upgrades/wet blankets into `Bus.stream()` called after the title | Removed 38 `EditableMesh` bakes from blocking `Bus.new()` | Round 3 A/B: 479 → 210 pieces (-56%) | boat floats and optional shop parts finish in background shortly after title |

### 2026-12-24: real drop-offs, parents at the door, seatbelts
The owner: "make sure that all the kids aren't always being dropped off at the same house. It should be kinda like real life, multiple stops, or sometimes multiple getting off at one house (friends, siblings, etc). Some randomness and multiple stops is good. If a kid is sleeping and it's their stop we need to wake them up and walk them out the bus to their home". Then: "make the kids' parents wave from the door (it can be random though, not always happen)" and "Make the kids wear seatbelts too".

| Choice | Why | How strong | Against it |
|---|---|---|---|
| Eight family houses, three a trip and four from trip 4, one to three kids at each. The houses of one trip belong to different kinds of animal, the next trip takes the other house of a kind | the owner's words. A different kind at every door means the cap mark and the animal both say who gets off | owner; `tests/dropoffs.spec.luau`: no trip sends most kids to one house | five more places to carve and keep in memory |
| Two houses can lie ten seconds apart (`near`), with no trouble or petrol on that road | more stops without a longer trip | measured in Lune (`scripts/time.luau`, 60 trips each, main → now): alone 359 → 383 s, two players 279 → 293 s; from trip 6 on alone 664 → 705 s, two players 360 → 375 s | trips are 4 to 7 % longer |
| At least one pair of brothers and sisters gets off together before the storm; from trip 2 on, three trips in ten have a friend who stays the night. The friend keeps its own kind and cap, its card shows the host's house | the owner's words. A friend with another cap is a small surprise the card explains | owner; the share of 30 % is a **Guess** | a friend's cap mark does not match the house, so the card must be read |
| Lantern House never gets more kids than all other houses together | it was the one house everybody went to | spec | |
| A sleeper is nudged first (1 s), gets up cross and sleepy, then takes a paw and walks. Not woken: it rides on, sleeps at Lantern House, and costs a little mood | the owner's words. In real buses finding a sleeper near home is the point of the check: "It is much better to find a sleeper as close to home as possible" ([School Bus Fleet, 10 tips for bus checks](https://www.schoolbusfleet.com/articles/10-tips-to-bolster-bus-checks-for-sleepers)) | owner + source | one more press than before |
| Belts stay shut until the bus stands (`Tune.UP` 5 → 0) | nobody unbuckles in a moving bus | **Guess** from everyday life | kids reach the door about half a second later |
| A lap strap in soft blue cloth, cream buckle, one coral button. No shoulder strap | lap belts are what small school buses had ([NHTSA report on school bus belts](https://cde.ca.gov/ls/tn/or/nhtsa3702.asp)); a strap across the chest would cut through scarves, bags and paws | source + pictures | the same report found little benefit from lap belts in large buses; this is a toy bus and not advice |
| Belts are for looking at: no job, no waiting. The "little kid cannot reach" moment was left out | stops already have cards, sleepers and hands; another job there would stretch them | **Guess** | a small co-op moment less |
| At about 45 % of the homes one parent waves (slowly, one arm), the others nod. A woken kid gets a paw on its cap at the door (its shoulder is out of reach for a grown-up's arm) | the owner: random, not always | owner; 45 % is a **Guess** inside the asked 1 in 2 to 1 in 3 | |
| Belt sounds are two recordings already in the library (cloth, a latch) cut short and played higher | real recordings only, and quiet: -38 dBFS like the other small kid sounds | measured, `docs/sounds.md` | |

### 2026-12-24: the flow of a trip: garage, horn, a friend who misses the bus, gauges
The owner: "What about if you miss getting on the bus?", "we should also be able to use the horn at any time", "Show a really nice and well designed HUD for the useful indicators that we need to keep track of." Before and after were played in the same way in a real Studio.

| Choice | Why | How strong | Against it |
|---|---|---|---|
| The garage stands on the road from 1100 studs on, the bus waits at its shut gate (`Tune.GATE` = 96 studs before the end), the gate goes up in 1.7 s, the bus rolls in at 26 at most | Played before the change: nothing at 371 studs, a garage at 239, and at 107 the bus went into the shut doors at 46 | measured in pictures `home01` to `home06` | about 5 s more at the end of a trip |
| The road under the hall sinks fully | the road lay on top of the wooden floor | seen in the pictures | none |
| A stop is built 700 studs ahead (15 s), not at 8 s. Not on a leg with something lying on the road or rising water | A stop that appears in front of you looks like magic | guess for the number 700; the old one was 368 studs | the PC builds it earlier; legs with a trouble still use the old moment |
| The horn sounds whenever the driver presses F, once every 0.8 s. At a stop it only starts the leaving when a friend is still outside. Kids beside the road wave back, fakes too | Owner's words. [Drivers use the horn to call others' attention](https://en.wikipedia.org/wiki/Vehicle_horn). Fakes wave too, so that the horn never gives anybody away | owner; 0.8 s is a guess | with many players it can be a noisy toy |
| Late: horn, door open for 3 s, "Bus is leaving" for whoever is outside, the bus pulls away, the friend runs along it, jumps on the step and comes in at the back. Bots too | Owner's words. Old London buses had an [open platform at the back](https://en.wikipedia.org/wiki/AEC_Routemaster), so the back is where a late passenger gets on. Before, the friend was pulled through the shut front door | owner; seen by both of two real players | the late player cannot steer for about 4 s |
| Gauges come only when they matter (`Sim/Gauge`): storm under 30 s, courage under 50, gas under 30 or filling, kids at a stop, calls after a ring and from 3 on, coins in the workshop. Nothing on a calm road | Roblox: swap information [depending on what is useful in each context, without the clutter](https://create.roblox.com/docs/production/game-design/ui-ux-design). A [dynamic HUD](https://en.wikipedia.org/wiki/HUD_(video_games)) shows a thing only when it is relevant | two pages read, and the owner's taste; the limits are guesses | somebody may miss a number that is always there |
| Each gauge is a navy panel with one coloured tile, a picture, a word and a number. Red when it is urgent | Colour must [not be the only sign](https://www.w3.org/WAI/WCAG22/Understanding/use-of-color.html), so the number and the bar say it too. Same colours as the manual | page read; look approved in the manual only | five short words more on the screen |
| At the upper left on the road, lower right in the workshop | The road and the mirror stay free; at Lou's the prices are on the right | checked in pictures at 844 x 390 and on a desktop | |
| Cut: the brass storm glass, the tin purse, the call record | Owner: no brass. The driver could not see the storm glass at all | owner; picture `road` before | |
| Close on the shift review and the button of the last sheet are 58 pixels high on a phone (Close was 32) | [Buttons too small](https://gameaccessibilityguidelines.com/ensure-interactive-elements-virtual-controls-are-large-and-well-spaced-particularly-on-small-or-touch-screens/) is a common complaint; WCAG asks for [44](https://www.w3.org/WAI/WCAG22/Understanding/target-size-enhanced.html), our own rule for 56 | measured on an iPhone 14 screen | |
| "Catch fake" instead of "Take hand" on Q | On a sleeping kid E and Q both said "Take hand", but Q accuses it and costs 8 s when it is wrong | seen in a picture | the word "fake" is on the screen more often |
| A kid that just got something lets the others ask first for 25 s, and nobody asks for the same thing twice running if the other wish makes sense | One duckling wanted cocoa, a blanket and cocoa again within 45 s | from the log of a trip; 25 s is a guess | the longest quiet stretches stay as they were: 7 of 48 simulated sessions have one above 75 s, before and after |
| Letters of at least 22 pixels on a phone: prompts, job sign, gauges and a wide flat sheet for the shift review and the last sheet | Measured on a whole trip at 844 x 390: prompts 18, job sign 19, "Home" on the review 11 | measured; 22 is the rule of this project | the gauges take 229 of 844 pixels; the window begins at 265, so they touch its frame, never the road or the mirror |
| No prompt while you run after the bus | "Mop" stood on the screen in the middle of the run | seen in a picture | |
| Lines: thirsty kids say that they are thirsty, no seat belts (the bus had none yet), no "back window" when it is shut | They said something that was not so | read against the code | |

### 2026-12-24: Arms stay outside of bodies
The owner, about the field guide: "Some of the animals arms in the guide look messed up and like they are weirdly inside their bodies".

| Choice | Why | How strong | Against it |
|---|---|---|---|
| Every arm of the crew, the kids and the grown-ups goes through `Sim/Arms`: the paw is moved out of the cloth, the shoulder comes along when the way is far, the elbow turns outwards only as far as needed | A pose only said where a paw should be, and the straight way there led through the belly: in 194 of 288 measured poses more than 5% of an arm was inside. One rule for all poses also covers poses that come later. [Solid drawing](https://en.wikipedia.org/wiki/Twelve_basic_principles_of_animation): forms need volume and weight | measured before and after: `manual/camera/Manual/Arms.luau`, `tests/arms.spec.luau` | resting arms stand a little wider |
| Kids have an elbow, and arms 0.06 to 0.11 studs longer in all | One stiff piece of 0.6 studs cannot lie round a belly 1.2 studs wide: it was a stump or it was hidden | measured, pictures | two more small meshes per kind and outfit |
| A cold or sulking kid holds one paw above the other in the middle instead of crossing its arms | The crossed arms needed a way through the chest | measured, pictures | a little less like rubbing its arms |
| Somebody who points uses the arm on that side | The right arm pointed left through its own chest | measured, pictures | none |
| A sleeping kid that is handed over as a model lies on both arms in front of the coat, below the chin of the bear. Only the manual shows this: in the game kids are led by the hand | It was sunk into the chest | pictures | the manual shows something the crew does not do in play |
| The animals and the wish kids stand smaller in the manual, each as wide as it needs | With their arms outside they are wider: neighbours covered each other's arms, and the page edge cut the elbow of the goat | pictures of the page at 1280 and 390 pixels | figures are up to a quarter smaller on the page |

Measured last: 18 of 288 poses over 5% (194 before), none deeper than 0.05 studs (146 before).
### 2026-12-24: trips 16 to 20, the bus flies
**The wings were replaced by the blimp on 2026-12-25: [`decisions-blimp.md`](decisions-blimp.md).** The town in the sky, the floating kids and trip 20 stay as described here.

The story already had wings and the fakes' broken bus for this stage ([`story.md`](story.md)); this is how they were built. The rules are in `Sim/SkyWay` and `Sim/Air`, so that the plans of trips 1 to 15 are never touched: a finished plan is lifted into the air, or left alone.

| Choice | Why | How strong | Against it |
|---|---|---|---|
| The wings are two of Lou's ladders with raincoats, a tablecloth and a shop awning sewn on, umbrella ribs, door hinges, bicycle wheels as propellers and a stable door as rudder | The brief: they must look built by Lou from things in his workshop, not magic | the lead's words | many small parts; they are baked once and stay hidden before trip 16 |
| The bus never steers up and down. It climbs by itself between two streets and comes down before the next one. The driver only does what they did on every trip | "More to do, never harder single jobs" (shared rules). A third axis would make the one job everybody shares harder | rule of the owner | less of a flying game |
| Every stop, breakdown, gas station and hitchhiker has its own piece of street under it, `SkyWay.STAND` = 78 studs to both sides | People walk there. All jobs outside work as they did on the ground, without falling | spec: height is 0 wherever the bus can stand | the bus is in the air for a bit more than a third of the way, not all of it |
| The kid that was left behind waits on the roof of the big store, and so do the kids at the Rain Shelter | The brief asks for stops on porches and on roofs. The rescue is on every one of these trips, so every trip lands on a roof once | the lead's words; 1,000 simulated plans: one rescue in each | a roof garden with an apple tree is odd, on purpose |
| Nobody can fall. The edges are closed | Falling out of the sky would be a new punishment, and nobody is left behind | **Guess** | no fear of heights |
| The job that exists only up here: a kid gets light, floats out of its seat to the roof and laughs. Hold its feet for a moment and it sits again | Quick, seen from far away, funny, and it needs hands and no tool. It is not a danger: a kid that floats too long drops into its seat, frightened (`ALOFT_LONG`) | **Guess** | none yet |
| One kid floats every 28 s alone, 15 s with two, 11 s with three and with four | Simulated trips: at the same rate for everybody one player alone was too busy, and a crew of four had nothing to do. It was 9 s for four until the real drop-offs made trips longer: then 15 kids floated up on one trip, more than the limit of 14 | simulation in `tests/sky.spec.luau` | not judged by people yet |
| The longest stretch without anything nice may be 50 s in the sky. The repo's own rule, no dead stretch over 45 s, holds as before for crews of 1 to 4 | A stricter count than the rule: only what went well or began new, also a danger that is over. At most 50 s alone in 15 simulated trips | simulation | |
| The camera leans less in the air than on the river, slowly, and a quarter as much with the calm setting | Repeated up-and-down or sideways movement should be avoided or have a way to turn it off: [Xbox Accessibility Guideline 117](https://learn.microsoft.com/en-us/gaming/accessibility/xbox-accessibility-guidelines/117) | page read | |
| Lilac, rose and gold, never grey | [`worlds.md`](worlds.md) 7, from the making of BioShock Infinite, linked there | read by the author of that page | |
| Trip 20: three things to hold on the little bus (lamp, wing, hole), all the fakes from the Lost & Found box get on, and it flies home. The door stays open for a slow crew: the fakes mend one part themselves after a while | "You help the fakes get home." The three jobs can be shared, and nobody can be stuck | the lead's words; spec | |
| No leaks and no windows to shut in the air, and none of the dangers from under water. These trips keep the people of the road: the hitchhiker and the others | The rules of trips 11 to 15 would go on otherwise. Up here nothing is wet, and the kids that float are the job of this stage | the story: a stage has its own trouble | |
| Whoever pulls the lever sees the wings open from outside, also while their own view is still moving | A playtest: alone you have only just got up from the wheel and sit down again at once, and the picture was left out | seen in a playtest of trip 16 | |
| While the bus is seen from outside (wings, boat, the fakes' bus going home), my paws, what I hold, the button signs and the thumbs sink out of the picture | A playtest: two paws, a pile of blankets and "Drop" hung in front of the bus while the wings opened. They belong to my own eyes | seen in a playtest of trip 16 | |
| When the bus itself breaks down between two streets, a short street comes up from the clouds and the bus sets down on it | A playtest of trip 20: the headlamps went out, the bus stopped above nothing, and the cones and the driver stood on air. The driver decides when to stop ([`wear.md`](wear.md)), so the street has to come to the bus | seen in a playtest; spec | |
| The town in the sky is carved before everything that can wait | A playtest of trip 20: whoever drove off within a minute saw haze instead of the wings. It was waiting behind things nobody needed yet | seen in a playtest | |
| Only "send them home" is built. The other lever in [`copy.md`](copy.md) 11, "let them stay", is not | The brief says they go home. A choice needs passengers with real cards on all later trips | the lead's words | the story had a choice there |


### 2026-12-24: Pictures for the front page
The owner: "Create screenshots of really cool scenes as well" and "We need more pictures".

| Choice | Why | How strong | Against it |
|---|---|---|---|
| A camera of its own beside a trip that three simulated friends play (`scripts/photos.sh`) | The test player looks at its work, so its pictures show hands, feet and prompts. Nothing is placed for a picture: only the moment and the camera are chosen, and some troubles are started with the test commands | seen in over 500 pictures | the friends never sit by the stove, so that picture is empty of people |
| Nearly all without the signs of the game; the title, one door, the wheel and the Shift Review as the player sees them | Roblox asks that thumbnails are ["representative of the actual in-game visuals"](https://create.roblox.com/docs/production/promotion/thumbnails), and signs of the game are allowed in them | owner's words for the clean ones | who wants to see the prompts finds only four pictures |
| 1600 x 900, JPEG at 85% | GitHub shows a page about 1000 pixels wide; all 40 together are about 10 MB | measured | not sharp enough for a poster |

### 2026-12-24: twists, trip 21 and on

What `story.md` promises for trip 21: a twist on every trip, two from trip 30, one picture on the workshop door. Nine twists. Each one is a rule, not a costume, and each one can be handled alone.

| Choice | Why | How strong | Against it |
|---|---|---|---|
| At most two twists at once, and pairs that ask for the same paws at the same time never meet (`APART` in `Sim/Twists.luau`) | [Deep Rock Galactic](https://deeprockgalactic.wiki.gg/wiki/Mutators) also stops at two mutators on a mission | page read; the pairs are our guess | fewer combinations: 30 of 36 |
| A shuffled deck: all nine before one comes back | It is how [Tetris deals its pieces](https://tetris.wiki/Random_Generator): the seven in random order, then a new bag. Pure chance gives the same twist two trips in a row | page read; `tests/twists.spec.luau` | after eight trips you can guess the ninth |
| The seed of the run decides, no calendar | [Left 4 Dead 2](https://left4dead.fandom.com/wiki/Mutations) gave each Mutation one week, and in 2012 made all of them playable at any time. The owner wants no once-a-day content | page read; the owner's rule | nothing brings you back on a certain day |
| Every twist moves the work to another place | The kitchens of [Overcooked](https://en.wikipedia.org/wiki/Overcooked) change with every level, and that is what makes the same cooking hard again | page read | |
| The picture hangs low on the door you drive out of, a second one on the leaf beside it | Higher up the mirror hides it from the wheel | seen in our own pictures | it covers part of the painted road |
| Hedgehogs: a bump or a hard brake scares two kids | Everybody looks alike, so you read the card and the cap, and you drive gently | guess, simulated | |
| Cake: three layers, 10 coins for each that arrives. It leans when you steer | The driver and somebody in the back need each other. Alone you let go of the wheel at a quiet moment | simulated, 12 trips alone: 1.2 of 3 layers arrive on average | losing it costs only the bonus |
| Power cut: a lamp burns 120, 90, 75 or 60 s for 1 to 4 players, then you light it again. Kids get scared in the dark, but they do not complain about it at home | Lamps are your lives in the storm, so now you choose which rows stay lit. With the normal rule, 14 s in a dark row was a complaint and five calls ended the trip at the last stop | simulated, 120 trips alone: 109 finished before, 120 after, 653 s against 643 s without a twist | lots of small jobs for one player |
| Asleep: kids nod off, a bump or the horn wakes them. At most two are carried at a stop, three at Lantern House | Carrying takes both paws. More than that was only walking | simulated | |
| Class trip: real twins, who want the same thing at the same moment | Two alike was always a sign of a fake. Today it is not | guess | |
| Bags: a bag has the number and colour of a house (until 2026-12-25 its mark), brothers and sisters may have each other's | Two bags that look the same must count as the same, or the game says no and nobody knows why | our own rule, spec | |
| Fakes: more fake cards, and three kids under the tree instead of one | More looking at the door. The three pay 12 coins each, not 25 | simulated | |
| From trip 21 on: wheels to the school, the boat for two stops, then under water | `story.md`: "changes in the middle of the trip, all of them". Between the two levers lies an ordinary road, so no two roads in a row are alike | simulated, all nine twists | the submarine stage said "from 13 on everything is deep"; that now ends at 20 |
| Fog: the mirror mists up after 30 s. Wipe it, or leave a window open | An open window makes kids cold, so both ways cost something | simulated | |
| Wind: gusts push the bus and open windows. Under water it is a current: it pushes and opens nothing. An open window takes the blankets of its row | The wheel is stronger than the wind (1.3 against 0.5 lanes a second), so you can always hold it | simulated | |

**Not taken:** "the aliens drive for a minute" from `story.md`. It takes the wheel out of your paws, and the player starts everything. Its line `rad_tw_07` is gone.


### 2026-12-24: Nikita's badge is a bus
The lead: the steering wheel on his raincoat looks like the Mercedes star.

| Choice | Why | How strong | Against it |
|---|---|---|---|
| The badge on all five disguises is a small red bus in crayon, on the same taped card | A circle with three even spokes is the mark of a car maker: DMG ["registered both a three-pointed and a four-pointed star as trademarks"](https://en.wikipedia.org/wiki/Mercedes-Benz) in 1909. A bus also says sooner what he wants to be | seen in close-ups | |
| His paper-plate wheel and the wheel on the drawing for the best driver have six spokes and a red hub | The same three even spokes were in both. Six read as a wagon wheel | seen in close-ups | the wheel of the bus itself has four |
| The small "drive" sign keeps its two arms and one post | It is a T, not three even spokes, and it has a wide hub | looked at in the code | |

### 2026-12-24: ready to be published

| Choice | Why | How strong | Against it |
|---|---|---|---|
| Saving never gives up while the server lives; the player hears of it after two failures, in one sentence at the bottom, and once more when it works | Somebody who knows can wait before leaving. A window with buttons would ask for a decision nobody can make | measured with the store off (`scripts/ready.sh`) | if the server itself shuts down during an outage, what was earned since the last save is lost |
| A save that could not be read at the start is not overwritten: what is earned is added when it can be read | The old way would have replaced a rich player's save by an empty one | measured, 530 of 530 coins; `tests/vault.spec.luau` | |
| "Less camera movement" takes away the bobbing and shaking and leaves a tenth of the leaning | At three tenths the lean only fell from 1.2 to 0.7 degrees, which is not calm. Without any lean curves feel broken | measured; the last tenth is a guess | |
| On a phone settings, sound and pause are one plain wide sheet, not the upright clipboard | The clipboard had letters of 12 px. The brief asks for 22 | measured in the lab at 844 x 390 | looks different from desktop |
| The log book lies on plain paper until its picture is painted | The words stood on the road for some seconds, on desktop and phone | seen in our own pictures | |
| The title goes away while the stage cards hang there; on a phone the trip number stands on the picture | Cards and title covered each other, and two lines of 22 px do not fit under the picture | seen in our own pictures | |
| What a screen knows follows the order of the news, not the end of the drawing (`Follow.show`) | A friend joined late, and the host's screen fell back from the road to the last stop for 37 s: the kids of that stop took 2.9 s to build, and then "stands" was written over "drives on". Anybody with a slow device could get it, alone too | seen with two clients; `tests/order.spec.luau` | |
| Kids and grown-ups are built before scenery far away, but not before the first landscape (`Mesh.ahead`) | After the title everything went to the back of one queue, the kids of the first stop behind shop goods and hills. Two screens showed them up to 2.4 s apart | gap 1.7 and 2.4 s before, 0.44 s after, with two clients | the hills far away are complete a little later |
| The numbers at the upper left, the horn key and the labels at the upper right fade in where they stand, and move only inside the room between them and the edge | They slid in from outside the screen. For a moment half a word stood at the edge, each time: "Kids home" 2 s in one play, 4.5 s in a long one. The action words already faded, so all small help now comes the same way | measured in every frame, `scripts/ready.sh <name> <device> edges`: 5.6 s for "Drive" and 0.2 s for "Kids home" before, 0 after | the blind with the name of the trip still rolls down from the upper edge: a blind does that |
| Feet up to one stud below the floor count as standing on it (`Reach`), and a wheel that is too far away answers "no" | The server took legs that give way after a jump (0.3 deep) for somebody under the bus, and refused everything without a word, while the button was on the screen | seen with two clients: refused at 0.38 below, taken at 0; `tests/coop.spec.luau`. Under the bus (ground 1.5 below) is still refused: `tests/reach.spec.luau` | |
| 19 funnel steps for trips 1 to 3 with fixed numbers, sent only by the server, each once per visit | Roblox's onboarding funnel wants steady step numbers: Roblox's own skill `rbx-instrument-analytics`, read in Studio | Roblox's guide; not yet seen with real players | adding a step later means a new funnel |
| Jumps are 3 studs high, as the rules always said, and there is no jump with a kid on the arm or curled up (`CharacterUseJumpPower` off) | Roblox starts in its older mode, where ["JumpPower is used"](https://create.roblox.com/docs/reference/engine/classes/Humanoid) and the height is ignored. People jumped 10 to 14 studs and landed on top of the workshop shelves, 17 studs up | measured with the real space bar, before and after; `tests/place.spec.luau` | whoever liked the high jump loses it |

### 2026-12-24: a steady picture: no stutter, fewer triangles, no memory warnings
The owner wants 240 pictures a second and a world that is as pretty as before. Looks came first: a saving that could be seen was not taken. Draws and triangles are counts and do not depend on how busy the PC is; times do.

| Choice | Why | How strong | Against it |
|---|---|---|---|
| One line for all builders that work in the background (`Kit/Pace`), with 30 % of a frame for all of them together, 1.25 to 5 ms | The road and the sky each had their own clock and started it again for every builder that woke up: ten builders took ten times 4 ms in the same frame. That was the stutter | measured on a quiet PC, 16:12 to 16:24. Trip 1: 95 % of the heartbeats under 59.3 ms before, 10.9 after. Trip 6: 68.1 and 12.5. Worst frame after Drive: 162 > 74 ms and 207 > 47 ms | things that are not needed yet are finished 9 s later on trip 1 and 14 s on trip 6; behind the loading page single frames still take up to 0.35 s |
| After Play first the things of the workshop and the hills, then the bus and all others | Everything started at once, and the paint trolley and the toys on the shelf came last although they are in view | seen in a picture of the workshop | what is bought later on is built later |
| `RenderFidelity.Automatic` for all generated meshes | Roblox: [let the engine choose the detail by distance](https://create.roblox.com/docs/performance-optimization/improve). Near by it is the full shape | page read; the road at three times its size looks the same with both; triangles in view on the road 1.97M before, 1.25M after | the page does not say at which distance |
| No shadows from flat things that lie on the coach (paint, patches, rims, belts) and from parts of a figure smaller than 0.8 studs | They lie on something that throws the same shadow. Roblox: [switch shadows off on small parts where nobody sees them](https://create.roblox.com/docs/performance-optimization/improve) | page read; compared in pictures; 0.8 is a guess | |
| Long meshes of the hall and the bus are cut where the light of the lamps ends | A lamp draws a whole mesh for each of its six sides, even when only one end is lit | counted: shadow triangles in the workshop 6.50M before, 4.96M after | up to 5 % more draws in view; the wood grain sits differently on some beams |
| Four open meshes at a time, not seven (`MAX_LIVE` in `Kit/Mesh`) | With seven of ours open the engine had no memory for its own copies and warned "Failed to create EditableMesh" 13 to 41 times in a run. All 92 warnings we logged came while all seven were taken. The meshes themselves were never missing | same run of 75 s: 7 open 13 warnings, 4 open none, 3 open none; a whole trip of 287 s with 4 open: none. On a quiet PC main did not warn either, so it takes a busy or slow one. Ready after 12.8, 14.2 and 13.3 s with 7, after 13.4, 14.2 and 13.6 s with 4 (quiet PC) | about 0.3 s later at the start, and the world outside is full about 1 s later |
| Kids in the same coat share the upper arm | It is only a sleeve. 12 different ones instead of 24, and exactly the same shape and colours | read in the code | none |

**Not taken:** holding the place in the line until the part is finished (27 warnings instead of 28, so no help); one white arm coloured for each kid (colours are cut off at white, so light sleeves would change a little); sharing lower arms (the paw has the colour of the fur, and every pair of fur and coat is different); fewer interface objects (the 199 draws were only the loading page, 11 to 17 in play); standing still the small things that swing under a lamp (about 5 % of the shadows, and you would see it); no shadows from the dashboard (they can be seen).

| View | Shadow triangles | Triangles in view | Draws in view |
|---|---|---|---|
| Workshop | 6.50M > 4.96M | 0.96M > 0.93M | 214 > 223 |
| Hall | 6.89M > 5.36M | 1.45M > 1.24M | 282 > 297 |
| Inside the bus, workshop | 6.55M > 5.20M | 0.75M > 0.73M | 157 > 160 |
| Road | 2.68M > 1.62M | 1.97M > 1.25M | 175 > 184 |
| Seats, on the road | 3.53M > 2.25M | 1.94M > 1.30M | 222 > 232 |
| Outside | 2.73M > 1.62M | 0.41M > 0.37M | 124 > 124 |
| Boat | 2.73M > 1.70M | 0.39M > 0.41M | 128 > 126 |

Pictures, before on the left: `docs/pictures/speed/frame-*.jpg`. Count again with `scripts/bench_speed/census.sh <place> <out> tour` and `pairs.py`.

**240 pictures a second is not reached or proven.** The hidden Studio stops at 60 and does not tell how long the graphics card takes. On the quiet PC the main thread needed 5.7 ms for a middle frame of trip 1 and 10.6 ms of trip 6, half of it background building that takes more when frames are long; 240 leaves 4.17 ms.

## The look of the mock-ups (2026-12-25)
Everything about it, with the measurements and links: [`look.md`](look.md), "One place for every surface", "Light like the mock-up", "Colours and shapes". Nobody has seen it in Roblox yet.

| Choice | Why | How strong | Against it |
|---|---|---|---|
| Every surface comes from one table, in four versions, with a switch in Studio | Three guesses about the material were wrong. The next one has to be one word to change | the owner's brief | one more thing to know when you build a shape |
| Default: a see-through skin of our own (C), and `Cardboard` when the engine refuses it | [Overlay shows the part's own colour where the map is see-through](https://create.roblox.com/docs/art/modeling/surface-appearance#overlay), and [the vertex colours tint that](https://devforum.roblox.com/t/surfaceappearence-colormap-does-not-respect-baked-vertex-colors/985602) | documentation and two forum threads; about 75 % | a roughness map alone gave white spots here, nobody knows why |
| `Cardboard` and not `Rubber` for B | Fewest spread of colour and rougher; measured in Roblox's own pictures | measured | its picture is darker than plaster |
| No knit, threads, brush strokes, hairs | "coats and hats have none", and the mock-up has none | the owner's brief | tartans went as well (back since 26 December, next table) |
| More light in the shadow, weaker lamps, half the contrast | Dark mahogany was black, yellow burnt out | arithmetic on one real picture | **Guess** until photographed |
| Mirror and portraits show things without the skin | [Painted colours do not always show in a ViewportFrame](https://devforum.roblox.com/t/viewport-issues-with-vertex-color/4433191) | one report | in the mirror a coat is a trace less matt |
| Trees in three soft tones instead of a picture of leaves | From the road the picture was noise that shone at the edges | seen in our own drawings | close up a crown is plainer |

**Dropped:** `TintMask` (it does not take the colour of the part), a `MaterialVariant` (its pictures cannot be set by a script while the game runs, so it would need uploads).

## The second round on the look (2026-12-26)
The owner's brief: [`briefs/cloud-beauty-two.md`](briefs/cloud-beauty-two.md). Drawn outside Roblox by our own code, nobody has seen it in Roblox yet.

| Choice | Why | How strong | Against it |
|---|---|---|---|
| Tartans and stripes are back, as flat ink in the colour map of their own matt skin | They belong to a character, the grain does not. A shape can wear only one `SurfaceAppearance`, so the ink has to lie in the skin | the owner's brief; [somebody showed vertex colours through a half see-through map](https://devforum.roblox.com/t/vertex-coloring-support-for-surfaceappearance/3981469) | 1 MB of pictures |
| Not in the vertex colours | Six bands with sharp edges around a coat need some 4,000 triangles for each kid, a picture needs none | counted | needs memory for a picture; without it the coat is plain |
| Hitchhiker and Tapper are animals now, a llama and a greyhound | They were the last human faces in the game, with whites in the eyes and a moustache. "Dislikes: uncanny or human faces, white in the eyes" | the owner's brief of 25 December, newer than `decisions-folk.md`, which had left their eyes as they were | which animals: **Guess**. They are a little less strange |
| The Other Bus is night blue instead of nearly black | A hole in the shape of a bus is no bus | seen in our own drawing | **Guess** for the light of the game |
| Crowns are an eighth darker below than in the middle, once. Before, three layers of dark lay on each other | One stands under them, and there the engine gives no sun | seen in our own drawings | against real light, which is darkest there |
