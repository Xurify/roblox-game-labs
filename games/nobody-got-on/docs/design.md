# Nobody Got On (working title)

**The game in one sentence:** you and up to three friends run the last bus: fetch odd passengers from strange places, look after them on the road, and work out which one never got on.

This file is the plan everybody builds from. Change a number when you measured that it is wrong, and write that down in `decisions.md`.

## What is new here, and what is not
- Already done by others, so not our main idea: deciding at the door who may come in (Animal Hospital on Roblox); a night bus with rules; a passenger count that is wrong (The Last Passenger, The Last Bus on itch.io).
- Ours: **looking after somebody is how you find out what they are.** There is no inspection screen. You hand over a cup of tea, and the cup stays full.
- Ours: the bus goes to places, and **every stop is its own small game with one rule**. 20 stops are planned (`stops.md`).

## One night, 5 to 8 minutes
1. **Stop** (45 to 90 s). A strange place with one rule. You bring back 1 to 3 passengers.
2. **Road** (about 60 s). You drive through a huge, beautiful landscape. Passengers want things. One of them is not a passenger.
3. **Choice** at the fork: *Next stop* (more passengers, more pay) or *Depot* (keep what you have). Steered, no menu: left goes on, right goes home.
4. **Depot.** They get off one by one and pay. One number: how many people you brought home tonight.

First action within 10 s of spawning, first passenger on board within 60 s, no text to read first. Night 1 is always the same, has two short stops, and its wrong passenger is easy.

## The bus
- One seat left and one seat right, five rows. Row 5 is at the back, row 1 is right behind the driver. Ten seats, at most eight passengers: two seats stay free for the ones who never got on.
- **The bus never moves. The world moves past it** (client side). So walking inside is always smooth, and the landscape can be as big as we like. A stop is a real place the server knows, standing next to the bus when you arrive.
- Steering is light: the bus drifts to one side, more on bends and in wind. Off the road it bumps, passengers get upset, tea spills. The old bus holds its lane alone for about 12 s, so one person can drive AND look after people, running back to the wheel. With friends, one drives.
- Big mirror above the driver: you see every seat in it. It is the most important thing in the bus.
- Stations: tea at the back, blankets on a rack, a hand lamp on a hook. You carry one thing at a time.
- A ladder to the roof: you can sit up there while a friend drives. Only because it is beautiful.

## Looking after people
Each passenger asks for one thing at a time, shown by what they do (shivering, dry coughing, staring at the dark window) and a small drawn picture above the head. Never a sentence. A sign needs a moment before you can see it: 1.5 s on the first night, up to 6 s late in a long one.

| They want | You bring | A real passenger | The wrong one |
|---|---|---|---|
| warm | blanket | it rises and falls with their breath | it lies flat and still |
| thirst | tea | the cup empties, the window beside them fogs | the cup stays full and stops steaming, the glass stays clear |
| dark | lamp | they lean toward it | the lamp gets darker |

A happy passenger pays more. Nobody dies of being ignored: they only pay less.

## The one who never got on
- From the second leg on (night 1) or any leg (later nights) there is one passenger more than you fetched. It looks like an ordinary passenger, sits in the back row and asks for things like the others.
- **When nobody looks at it, it moves one row closer to the driver.** You never see it move. At least one row per leg. Looking means: somebody's camera or the mirror shows it.
- When it sits in row 1 and nobody looks, it takes the wheel. The lights go out one by one from the back. Night over: what you had not brought to the depot is gone. Your passengers still get home, you just are not paid. Back in the bus within 3 s, same night again.
- **Put it off:** pull the cord, the bus brakes, the door opens, choose a seat. Right: it stands up, and you see what it really is as it walks past you and out. Then it stands on the road behind you and gets smaller. Wrong: a real passenger gets off, sad, with their bag. They wait at the first stop of your next night. Every braking also gives the wrong one a free row, so you cannot just try everybody.
- From stop 3 on the light in the bus goes out for half a second now and then. Nobody can look then.
- From stop 4 on there can be two.
- Always fair: at least two honest signs before it can reach row 1. No loud jump scare without a warning.

## Why again
- The fork: one more stop. Pay per passenger grows with every stop: 5, 8, 12, 18, 25.
- The number: people home in one night. `Best 9`, and the next mark right after it.
- **Regulars.** Each kind of passenger you bring home three times becomes a regular and hangs something from their place in your bus. Rare versions of each kind; the odds are shown.
- **The bus.** What you earn makes it better where everyone can see it: more seats, a heater, a radio, a glass roof, paint, a second floor. Never power for money.
- **The line map** on the bus wall: 20 stops, new ones open as you get further. No daily limits, no streaks.

## Friends
2 to 4 players in one bus. More players: more passengers and shorter tempers, not a bigger monster. Alone it must be just as good; no helper bots in the bus.

## Look
A handmade storybook. A small, warm, lit bus in a huge blue night. Warm inside, cold outside, one bright accent per place. Round shapes, worn edges, stitched and painted surfaces. The passengers are charming odd creatures, not people and not children. Each leg has one moment that makes you stop: something enormous and quiet seen through the windows for about 10 s.
On screen: almost nothing. No bars, no lists. Words allowed so far: Next stop, Depot, Off, Best 9, 6 home, Again, and "1 in 12" when a rare passenger pays (the odds have to be shown). A new word needs a reason here.

## Fairness, measured with the simulated players
- Careful player (watches the mirror, looks after everybody, puts one off when two signs agree): brings home night 1 in at least 95 %, a three-stop night in at least 85 %, a five-stop night in 45 to 65 %.
- Player who never looks after anybody and never uses the mirror: loses at least 60 % of nights from night 2 on.
- Player who guesses: right at most 1 in 3.
- Alone and with four players the careful numbers differ by at most 10 points.
