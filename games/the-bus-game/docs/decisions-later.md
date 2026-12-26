# Decisions: a copy of us, four more switches, a day in the sun, loose things on the roof

Built on 2026-12-25 on Linux, from [`briefs/cloud-copycat.md`](briefs/cloud-copycat.md). **Nobody has seen any of this in Studio.** "Spec" = a rule that a test holds. "Measured" = simulated crews. "Picture" = our real models drawn outside Studio (`scripts/outside/later`). Labels as in [`docs/DECISIONS.md`](../../../docs/DECISIONS.md).

## A fake that copies one of the crew (`Sim/Copycat`, `client/Later/Copycat`)
| What | Why | How strong | Against it |
|---|---|---|---|
| It comes on trip 17 for the first time, then on 29, 34, 39 and so on | The owner: from trip 11, never together with another new thing. In the table of `decisions-together.md` trips 11, 12, 14, 15, 16, 18 and 19 each bring something, 13 is the day in the sun | **Owner** for the rule, we for the number, spec | Whoever stops at trip 15 never meets it. To see it earlier something else has to move |
| On trip 17 it takes the place of one of the two dangers | It is met alone, and the trip does not get fuller | spec | |
| It gets on last, when the bus drives off, on a road after the school without a danger | At the stop everybody is busy. So it stands there when somebody turns round | Guess | |
| Exactly ten seconds late, up to four more when somebody stands in its way | The owner's number. It waits instead of pushing: nobody is ever blocked by it | **Owner**, spec | who stands still for long sees it stand still, too |
| It copies ways, the thing in the paws, jobs, presses, a wave, sitting down, and both paws up after a wrong grab | "It copies a mistake as well" | **Owner**, spec | what the friend looked at is not kept, so it looks where it walks |
| It holds the mop the wrong way up | A line in `copy.md` says so, and it is a small thing to notice | copy.md, picture | only for mop and broom |
| "Check card" stands on every friend while it is on board, not only on the copy | A prompt that is only on the copy would give the answer away. A real friend turns up empty paws | we, spec for the rule | one prompt more on friends, but behind every other one |
| It never takes a seat, the wheel or a thing, and does no mischief | The owner: useful, funny, never in the way | **Owner**, spec | who does not care about it loses nothing. That is meant |
| Nobody finds it: it waves and gets off at Lantern House. No loss | It meant well | Guess | |
| Grabbed, it is a fake like all others: hops, box, +5 s, +8 coins | One way to catch, nothing to learn | we | |
| Only places and gestures, at most 75 notes of one player on the server, thrown away when it gets off | The owner's limit | **Owner**, spec | |

**Bots** notice it like a person who looks up from the work (sharp ones soon, careless ones late or never), look at its card and grab it.

## Lights, wipers, door and radio on the panel (`Sim/Cockpit`, `client/Later/Cockpit`)
| What | Why | How strong | Against it |
|---|---|---|---|
| Headlights on trip 21, wipers 24, door lock 27, radio 28 | One new thing a trip, and up to 20 every trip has one. After 20 there was hardly anything new to learn | **Owner** for the rule, spec (`news.spec`) | few players get there. The Tester shows all four on any trip |
| Before its trip a switch is there, pale | The brief. Until now the four places held a gauge and a loudspeaker | **Owner**, picture | |
| The gauge is smaller and stands before the lamps, the loudspeaker is gone | The row was needed. The gauge says the same as the lamps | we, picture | |
| Headlights and wipers take power like a heated row, lock and radio do not | With three lamps, lights and wipers leave one warm row: a choice | the brief for the lights, a Guess for the rest | |
| Without lights in the dark: 85 % of the speed and one scared kid. Never a crash | One feels it, nothing is lost | Guess, spec | |
| Wipers stop by themselves after 6 s | They would be left on, and that is no fun, only a lamp less | Guess | a real wiper stays on |
| The drops leave the place before the wheel free, even at the worst | The owner: "sees less, never nothing" | **Owner**, picture | on a phone in portrait not looked at |
| A fake runs beside the bus for 7 s, on 6 of 10 trips. Locked: it knocks, waves and stays. Open: it hops in and can be caught at once | Else a lock would have nothing to keep out | Guess for the numbers, spec | one fake more for whoever does not look at the door |
| At a stop the lock springs open after 8 s | A forgotten lock must never end a trip | we, spec | |
| Nobody can lock the door at a stop | Else somebody could tease the kids | we, spec | |
| The radio says one true thing about this road or the next, in a line of Marge's | A hint, no list. It names nothing | the brief, spec for "true" | |
| Its music is the kids' own tune on the smallest voice there is | No new recording, and it fits with their humming: the same five notes | Guess | must be heard in Studio first |
| Nothing the switches do is work that somebody does by hand in the bus | "The panel never replaces running around in the bus" | **Owner** | |

**Bots** put on lights and wipers when they need them, forget now and then which switch it was, and lock the door when somebody runs.

## A day in the sun, once in a run (`Sim/Sunny`, `client/Later/Sun`)
| What | Why | How strong | Against it |
|---|---|---|---|
| It is trip 13 for whoever began a run on 13 or before, else trip 23 | The owner: once, from trip 6 on, with nothing new. 13 is the first such trip, and the depot board already called it a calm one | **Owner** for the rule, spec | the first trip that is deep all the way is now 14, and what trip 13 used to tell comes on 14, too |
| Ira, Mrs. Park and Rory may have a small moment on that day, the story of the storm rests | It would cost them an evening | spec | `stories.spec` now gives a career 30 trips instead of 25, as on `feat/bus-more-dangers`: with 25 it hung on luck, before this branch 2 of 48 careers missed the end of a small story, now 4 |
| Sun, dry streets, houses, all windows open, doves. The storm is not drawn at all | "One sees it on leaving the garage": the sky is blue before the first stop | **Owner**, picture | |
| Large puddles, now left, now right, one every six seconds. They splash if one steers into them faster than 20 studs a second | There has to be something to do at the wheel, and it can only be won | the brief for the puddles, spec | |
| The splash is one thin sheet of water beside each wheel and a few drops | Drops alone looked like soap bubbles | picture, three tries | |
| No fake, danger, breakdown, wrong card, cold, fear or quarrel. Kids are only thirsty, want their thing, or hum | "It has to feel like a present" | **Owner**, spec | who likes it hard has three quiet minutes |
| Two thirds as long: four houses instead of six, shorter roads | The owner's number | **Owner**, measured: 57 % for one player, 66 % for two | |
| The lead over the storm is afterwards what it was before | A present must not turn into a loan, nor make the next trips easier | spec | |
| No gas is used and no gas station comes | A tank that runs dry would be a danger | we, spec | |
| At first the kids do not trust it, on the way to the garage the clouds come back | The joke in `copy.md`, and the next trip begins as always | copy.md | |

**Bots** steer into every puddle they can reach.

## Loose things on the roof (`Sim/Roof`, `client/Later/Roof`)
| What | Why | How strong | Against it |
|---|---|---|---|
| A suitcase, a parcel or the ladder. From trip 7 on, on 3 of 4 trips that have a road for it, and only while somebody has a free paw | The owner: "loose things on the roof, jobs for two". Rare like a danger, so it stands beside the table of one new thing a trip, as the round hatch does | **Owner** for the thing, a Guess for the numbers | trips 16 to 20 never have it, and many deep ones neither |
| Never on a trip with the balloon, before a dive, on the sunny day, or on a road with a danger, a storm, a lever or a story | The rolled-up balloon lies where the hatch opens. Everything else would be two things at once | **Owner**, spec | |
| 8 seconds for one, 4 for two, a third does not help | "Alone it takes twice as long", and `Sim/Both` as everywhere | **Owner**, spec | |
| It falls after 22 seconds of driving. While somebody holds it or the bus stands it does not slide | Enough for one player who first has to leave the wheel | measured: simulated crews get there almost always | maybe too easy |
| Tying it down wins back 5 seconds of lead (8 for a crew of two, 4 for more), and it does not count as urgent work | Without that trips 6 to 10 got harder: 66 of 100 careful crews finished them before, 61 with the roof. Two feel it most: one of them drives. Now two finish 57 of 100, before 58 | measured, 640 runs each for two | luck alone moves these numbers by 2 to 3 |
| It comes back at the next stop, wet, beside the door, with a line from whoever found it | "Somebody gets it back, wet and a little offended; nothing is lost" | **Owner**, spec | |
| Until then its owner misses 0.1 of its mood | A reason to go up. It gets all of it back | Guess, spec | |
| One hears it knock twice, more often towards the end. A strap swings past the window of row 4, through the hatch one sees it lean over the hole | The owner: "one hears it, sees it through the hatch or a window" | **Owner**, picture, three rounds | the knock is an old cue (`gate_knock`), in Studio it may sound like somebody at the door |
| Others see you climb the ladder until your head is outside. Your own eyes stay below | Moving the camera through the ceiling could let go of the job one is holding, and that cannot be tried here | we | going up yourself would be nicer |

## For all four
| What | Why | How strong | Against it |
|---|---|---|---|
| Every new line has the voice of whoever says it: radio, kid, family or fake (`Shared/Voice`) | Before, the first word of a line chose the sound, and the new ones would have been silent. Nothing new has to be measured | spec (`soundCatalog`) | |
| A candy wrapper falls after the quiet stretch, not in it | Found on the way: "nothing begins in the quiet" | spec (`cosy`) | |
