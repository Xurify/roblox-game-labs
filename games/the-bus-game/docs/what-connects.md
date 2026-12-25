# Why Animal Hospital connects with people, and what we do with it

## The rule for every job: alone works, together is fast
The owner, 2026-12-25: "I love this mindset. We should use this throughout." Everything built from now on follows it.
1. **One player alone can do every job.** Slowly is fine, impossible is not. No job ever needs two.
2. **A second one makes it take about half as long:** one more pair of paws on the same thing, or a second, different help (a blanket and the heating, a steady wheel and a cork).
3. **At most two count,** and nobody who helps ever makes it slower.
4. **You see that both help:** both figures work on it, and the ring fills faster. No words for it.
5. It has to feel right. Two do not drink from one mug. Whatever is left out gets a line that says why.

In code: a job that is held asks `Sim/Both` for its speed, so it has all this for nothing. Every job, alone and together: [decisions-rules.md](decisions-rules.md), "alone works, together is fast".

---

The owner, 2026-12-24: "Use allthings.how as the primary source to research Animal Hospital and also take a look at YouTube walkthroughs to better understand the gameplay and how to make a game really connect well."

**Read:** 18 pages of allthings.how (their list page refuses automatic readers, the single articles open), three news pages by GosuGamers, one by Tubefilter. **Measured:** YouTube's own "most replayed" curve of seven playthroughs together with what is said there (six) or seen there (one, the biggest), and 760 comments from the top of eleven videos.
**What this cannot tell:** guides by fans contradict each other in numbers. A replayed moment is one that viewers like, which is not always what players like. Nobody of us has played it.

## What we found

**1. People replay four kinds of moments,** and none of them is a plain scare.
| Moment | Where |
|---|---|
| **Carrying somebody in your arms with a clock running.** A visitor faints because you were slow, you pick them up, 38 seconds | two of the four most replayed moments of [the biggest video, 8.2 million views](https://www.youtube.com/watch?v=8jpDxbX7t00): 13:43 and 16:30 |
| **A friend has to come and get you.** "I'm being grabbed. Come to room three!" | [6.8 million views](https://www.youtube.com/watch?v=G4x7Zjuubnk), 6:35 |
| **A friend's mistake.** "You shot me again, Kat." "The medicine and antibiotics look very similar, and I gave him the wrong one." | [24:47](https://www.youtube.com/watch?v=v4cvctmcw50), [38:37](https://www.youtube.com/watch?v=EXvVY6LreGE) |
| **The praise, and a second later the next trouble.** "Look at that. Best." "Oh no, shutters. Shutter! Shutter!" | [4:59](https://www.youtube.com/watch?v=79GJKkSfTh8) |

**2. Players love to teach each other.** About one in six of the top comments is a tip (133 of 760, counted with a list of words, so roughly). They speak of coffee (67 times), maple syrup (63), sanity (48) and Barney (45), of scary 6, funny 6, cute 3 times. A creature is remembered as **a thing you give it:** syrup for the one under the bed, coffee for the one who bangs his head. And the best tips are small tricks nobody told you: drink two sips, give away the third.

**3. The most talked-about person is the one you decided about.** Barney, not the most dangerous one. One wrong photograph [ends Liz's story for that run](https://allthings.how/animal-hospital-how-to-visit-liz-s-house/), and people are annoyed by that.

**4. One shift is different, and it always comes.** [Rain](https://allthings.how/animal-hospital-rain-shift-how-it-triggers-and-what-to-do/): once in every run, between shift 3 and 8. Other visitors, leaks in the ceiling, and puddles that are good for you.

**5. Something new in nearly every shift,** [given by a person](https://allthings.how/every-animal-hospital-character-and-what-they-do-each-shift/): cameras after the first, rooms and the shop in the second, the taser in the third. After shift 20 [nothing new comes](https://allthings.how/animal-hospital-shift-100-what-actually-happens-at-high-shifts-roblox/).

**6. A small first goal and a far one.** The first class costs 10 coins and [a first shift pays 5](https://allthings.how/every-animal-hospital-class-in-roblox-and-what-it-costs/); the best costs 2,500.

**7. Friends first.** [Up to four in a party](https://www.gosugamers.net/entertainment/news/78741-animal-hospital-becomes-roblox-s-latest-horror-sensation-here-s-everything-you-need-to-know), 57,000 players at once in the first month, 580,000 seven weeks after the start.

**What people hold against it:** always the same loop, borrowed ideas ([one critic](https://www.youtube.com/watch?v=IreaJWgqIIw), few views, so weak), and **pictures made with AI**: the developer [had to apologise twice](https://www.gosugamers.net/entertainment/news/79296-roblox-s-animal-hospital-developer-apologises-for-using-ai-in-the-game-s-latest-update).

## What we change
"like Animal Hospital, but on a bus" is still not good enough (`design.md`). So each of these has our turn.

| # | What | Why | Who, when |
|---|---|---|---|
| 1 | **Walk them home, paw in paw.** (Until 2026-12-24: carry them. The owner: "holding a paw is better", so nobody is lifted any more.) A kid that sleeps at its stop is nudged awake, sleepy and cross. You **take its paw and walk it to its door,** through the rain, and its mother waves. Two sleepers: one on each side, or two players. **A friend takes the other paw:** it walks almost as fast as you, now and then it swings between you, and both are a little braver. Letting go is allowed: in the rain it is cross. Alone and together the same | the most replayed moment there is, and here it is what the whole game is about. That moment was somebody carried; that a paw does it as well is the owner's word, not measured | built: `Trip`, `Sim/Paws`, `client/Pair` |
| 2 | **Frozen kid.** In the storm wave now and then one kid is stiff with cold. A ring over its head, 25 s: a blanket or a cocoa, and the heating of its row (until 2026-12-25 it was carried to the heater). Nobody dies: too late means it sneezes for the rest of the trip and everybody near it catches it | urgency somebody else can help with | right after joining |
| 3 | **Every danger has a kinder answer.** The log book tells the safe one. The other one costs you something and nobody tells you, only a second, empty half of the page. **The Tapper:** hand him a dry blanket through the window, and he never knocks again on this run, he taps the beat of the kids' song. **The Hitchhiker:** throw him the thermos or a mug of cocoa while you drive past, and the next time his sign warns you of what lies behind the bend. **Fire in the cocoa machine:** hold a mug under it before you put it out, burnt cocoa, and one kid loves it | a tip to give to a friend. And it fits: we are the kind ones | Tapper and Hitchhiker right after joining, each new danger from now on |
| 4 | **Harmless accidents between friends.** Foam from the extinguisher makes a friend white for 6 s. You can put a friend into the Lost and Found box: 2 s, then the lid opens and they have a hat on. Brake hard and whoever stands in the aisle sits down. Never costs courage, never twice within 10 s | clips are made of friends, not of monsters | right after joining |
| 5 | **The clock is on the kid.** What is urgent has its ring over its head, readable from both ends of the bus, not only in the list | you see at once whom it is about | SIGNS now |
| 6 | **Praise, then something moves.** Within 3 s after the one word on the shift report something starts: the radio crackles, somebody knocks at the gate, the box giggles. At Lou's nothing dangerous, only curious | the best mood of a trip carries you into the next | right after joining |
| 7 | **The quiet trip.** Once in every run, between trips 6 and 9: the eye of the storm. Sun, steam on the streets, birds, no storm, no alien, washing on every line. **Puddles that you have to avoid on all other trips are now for splashing:** every splash and the kids cheer, and everybody gets courage | rhythm. And everybody asks: is that a trick? It is not | with round 2 |
| 8 | **Half a mug.** One mug is two halves. Drink half yourself, give the rest to a kid: both count. The kid notices | a small trick to find out | right after joining, if it is simple |
| 9 | **No story is ever lost.** Nikita and the others wait for you when you miss a step | the opposite annoys people | already so |
| 10 | **Two of you.** From trip 11 on an alien may turn into a copy of somebody of the crew. "Which one is you?" Alone it is you who stands in the aisle | a friend's mistake and an alien at once | round 3 |
| 11 | **No picture made by AI in the game.** All our models, patterns and drawings are built from code. It stays that way | it hurt them badly | always. **For the owner before release:** the words are written with an AI. Decide whether people should read over them and whether you want to say so |
| 12 | **Their own things.** Big things go up on a shelf, favourite things stay on the lap, and at its stop every kid wants its thing back. The house number is on it. What is forgotten waits for the next time. Later a fake says "that is mine", and the number is another one | a creature is remembered as a thing you give it (finding 2), and a friend's mistake is funny: "that was not his kite" (finding 1) | as built, 2026-12-25: `Sim/Shelf`, from trip 7 on, the fake from trip 17 on |

**Against "always the same":** two stretches in a row never have the same kind of event, and no two trips of a stage have the same order. To be measured over 30 simulated trips.
