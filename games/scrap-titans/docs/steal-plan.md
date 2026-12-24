# Scrap Titans: rip, wear, steal

A plan, written 2026-12-23. Nothing here is built unless it says so. It fills in "Duel", "King of the Yard" and "Wall of Arms" from [vision.md](vision.md). The labels (**Owner**, **Measured**, **Guess** ...) are explained in [docs/DECISIONS.md](../../../docs/DECISIONS.md).

**In one sentence:** rip an arm off another player, wear it, and get out of the gate before somebody rips it off you.

**What the owner said, 2026-12-23:** plan the part-stealing mode; a trophy room "seems pretty cool"; "I do want to improve on our fighting mechanics and physics greatly to create something that is truly satisfying and fun to play and experiment with".

## What you can already do

| | Climb | Older team fight |
|---|---|---|
| Tear an arm off | yes, off bots | yes, off bots and players on the other side |
| Wear it and grow | **yes** | no, it is a club that breaks after 4 hits |
| Swing, throw or catch it | no | **yes** |
| Somebody takes yours | it falls off, only you can pick it up | a bot picks it up and throws it at you |
| Meet other players | never, everybody climbs in a private yard | yes |

Both halves exist, in two modes. Missing: anybody who can **wear your arm**, and other players in the climb.

## 1. The fight

**Now:** a Mecha is one stiff block that a lock keeps upright. Only clubs and throws push, by two fixed amounts. In the climb there is no way to hit or grab on purpose, so there is no reason to come close.

**The idea: loosen, grab, wrench, choose**
1. **Loosen** a shoulder with your guns. At about half strength the arm visibly hangs.
2. **Grab** it with your hand.
3. **Wrench:** hold on and pull back. A worn arm comes off quickly, a healthy one slowly, whatever the sizes.
4. **Choose:** wear it, swing it or throw it.

Tearing an arm off with guns alone stays possible but takes about twice as long. You only wear what you hold, so the long-distance E of the climb goes away.

### Rules
| Rule | Why |
|---|---|
| **The wrench is a timer, not a tug of war:** about 0.5 s for a loose arm, 2 s for a half-worn one | With real physics a 9 m Mecha could only rip an arm off a 23 m one below 0.5% strength, and the 23 m one could rip a healthy arm off a starter (**calculated** from the test) |
| **Damage, push and wind-up are numbers per part** | The raw physical push of one identical punch came out as 6.0, 7.4 and 9.9 (**Measured**). Rocket League's talk also asks for "consistent, controllable physics" ([slides](https://media.gdcvault.com/gdc2018/presentations/Cone_Jared_It_Is_Rocket.pdf)) |
| **Physics is for the look:** arms that lag and hang, a victim who is dragged | It is what you see and feel, and it cannot make a fight unfair |
| **Falling is a state:** legs off for a moment, then stand up. It opens the shoulder and back parts to the hand | A starter cannot reach those on a 23 m Mecha. Today the game puts a fallen Mecha upright after 1 s |
| **Big ones stomp or sweep low** when the target is below their waist | A level swing of a 24 m Mecha goes over a 9 m one (**Measured**) |
| **A hanging arm shoots badly** | Today it would still shoot perfectly |
| **On a hit** both stop for a moment and the victim shakes | **Developer**: [Sakurai's hit-stop techniques](https://nintendowire.com/news/2022/12/12/this-week-in-sakurai-12-5-12-11-fine-tuning-hit-stop-and-cheating-the-system/). A freeze already exists |
| **The cockpit stays level,** even in a fall | Already a rule of this game |

### One new button: the hand
It means "reach out". The punch starts at once on every press. If you still hold when it lands, the hand closes and pulls. After a tear, letting go keeps the arm, and a throw always needs a new press. On touch, dragging on HAND also turns the view. Right mouse, right bumper, HAND. E still means bolt on.

### Fun to experiment with
Each arm is a gun, a melee weapon and something to throw: the rail arm pokes, the mortar is a hammer, the lightning arm shocks what it holds. The test area already gives every part for free, so new things are tried there first. Loose cars and containers come later: today's props are fixed in place and flatten when you come close.

## 2. King of the Yard
- **Six Mecha** at most. Bots fill the empty places.
- **One goal on the screen:** the tallest wears a crown and a beam of light. Nobody else is marked. This guards against the owner's "what is all this chaos?".
- **A stolen arm keeps its owner's paint and name** during that visit.
- **Everybody starts equally tall and strong.** A part you bring changes how you fight, not how big you are. If it is stolen it counts for the thief now, but cannot be kept. This stops friends from copying a cannon.
- **The crown pays** for every second you wear it, and for taking it.
- **The gate** opens once you wear a stolen part, slowly and visibly (about 8 s), and a hit resets it. You keep one part, the rest becomes credits.
- **Leaving the game or pressing G** counts as being wrecked: your stolen parts drop.
- **Bolting on** takes 1.2 s and repairs only the new part, not everything as in the climb.
- **After a wreck** you come back at the far side with 3 s of protection that ends when you attack.
- **New players** meet only bots at first.

### Fair numbers
Today a full Mecha wrecks a starter in 0.9 s and the starter needs 16.9 s, if every shot hits. The yard needs its own numbers:

| | Today, 9 m / 23 m | Yard, 9 m / 23 m |
|---|---|---|
| Damage per second | 68 / 497 | 68 / 109 |
| Hull | 450 / 1150 | 450 / 1000 |
| One arm | 342 / 874 | to be set / 470 |

In 2,000 simulated fights per case with equal aim, two newcomers beat the king 50% of the time by tearing and wearing his arms, and 8% by shooting his body. One alone wins 0%. With the first draft's hull of 700, body shots won 95%, so nobody would have ripped anything. The simulation knows no walls, dodging or grabbing, so it is a starting point, not proof.

**Second aim:** a king who plays well keeps the crown 60 to 120 s in a full yard. Not simulated with these numbers yet.

## 3. The trophy room (Wall of Arms)
The garage exists and the game saves your last 12 parts, but shows 3, as buttons.
- They hang in your bay at full size, in the paint of the one who lost them, with a plate: "RAIL ARM, off TINPOT, 12 m".
- Walk up to one to wear it. E stays "climb in", so the wall needs its own way, such as hiding CLIMB IN while you stand there.
- Friends in the hall see your wall, and empty hooks show what is missing.

**Open:** a saved plate with another player's name stores something about that player. Until that is checked against Roblox's rules, saved plates name bots only.

## Steps
The owner plays each one before the next starts.

| Step | What | Good enough when |
|---|---|---|
| 1a | **A foe takes your arm.** In the climb a foe picks up your lost arm and wears it, in your paint. Stiff arms, no new physics | You go after your own arm |
| 1b | **The hand,** in the test area: one walking target, pick up, swing, throw, and the wrench as a timer. The arm hangs on the screen only, from damage the server already sends. Outside view, cockpit and phone | You want to rip the next one |
| 2 | **Wall of Arms.** Separate and small, fits with the garage redesign | You look at your wall before you climb in |
| 3 | **One motor arm** on one target, with the real drawn shells and simulated delay. Falling after that | It beats 1b. Otherwise drop motors |
| 4 | **Duel** with a friend, best of three | It works with two players and 100 ms of delay |
| 5 | **Credits,** then **King of the Yard,** bots first | The spec shows ripping beats body shots |

Before step 5, decide which older modes go away. A second "yard" next to team fights and raids would make the game busier again.

## For the builder: what motor arms would touch
Found by reading the code at 7915458, not by running the game. Lines may have moved.
- **Nothing would show.** `Rig.luau` works out its own arm from body and aim (1108-1176), and the cockpit hangs arms on the camera (1139-1151). Draw from the server's part instead.
- **Weight.** Legs and drive use `root.AssemblyMass` (`Mechs.luau` 1323-1348, 1433). An arm of its own no longer counts, and the two arms can be half the weight. Keep one stored total.
- **Welds** are made in both `spawn` and `regraft` and removed in `shed`. Use one shared function for an arm.
- **Collisions.** An arm must not collide with its own body. Debris only touches the world, so hits need a sweep of the fist's path.
- **Aim help** follows the right arm's box (`CameraDrive.luau` 532-549), so a swinging arm would drag the view.
- **Hand sizes** are fixed distances, the same for 9 m and 23 m.
- **Delay.** Start the wind-up on the player's own screen; today it waits for the server. Roblox's [server authority](https://create.roblox.com/docs/projects/server-authority) is not a quick fallback: the movement code would have to run on both sides, and code in there may not delete or move parts, which is what tearing does.

## What was tested, and what it does not show
A throwaway place with plain boxes, run by the server in Studio, without delay. Files are in [steal-plan-tests](steal-plan-tests).

| Finding | How sure |
|---|---|
| An arm on Roblox's [AnimationConstraint](https://create.roblox.com/docs/reference/engine/classes/AnimationConstraint) hangs when its strength drops: 10 degrees at 25%, 61 at 10% | One try each |
| A 9 m Mecha cannot push a 24 m one (0.2 studs/s), and a 24 m level swing misses a 9 m one | 4 tries each |
| At 1.6 times the size an arm never lands with the same motor | 6 tries |
| Eight Mecha with 16 such arms cost 0.17 ms per physics step | One run, 40 plain boxes. Real ones have about 280 parts |
| A punch tilts a Mecha with weak balance by 23 degrees | Weak: give or take 10, one-armed body, no run without a punch. Nothing ever fell over |
| Bigger arms hit harder | **Not shown.** The difference is within the noise |
| The same pull tears a worn arm and drags a healthy one | Only for two of equal size. This is why the wrench is a timer |

Nobody has played any of this, and nothing was tested on a phone.

## Against Break Apart
[Their guide](https://allthings.how/roblox-break-apart-mech-battles-how-to-play/) lists punching, grabbing the pilot, throwing wrecked parts, free for all and duels. It does not mention wearing enemy parts or growing. So wearing and stealing back come first here, and punching alone is not a goal. No glass to break and no grabbing pilots.
