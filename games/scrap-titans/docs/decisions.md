# Scrap Titans: why it works this way

The labels (**Research**, **Guess** and so on) are explained in [docs/DECISIONS.md](../../../docs/DECISIONS.md). The plan itself is in [vision.md](vision.md).

| Choice | Why | Based on | Against it | Where it stands |
|---|---|---|---|---|
| One enemy at a time instead of team fights | Nobody could follow the fight | **Owner**, 2026-12-23: "there is so much going on". **Measured**: 4 against 4, and 520 sounds a minute | Less spectacle. Team fights stay in the yard | Built. Sounds are down to 196 a minute |
| What you tear off, you wear | In the old game the arm was thrown away and your robot never changed | **Owner**: "Nothing about it makes me still want to play". **Platform**: a game without progression becomes "repetitive, boring, and shallow" ([Roblox](https://create.roblox.com/docs/production/game-design/core-loops)) | None found | Built |
| You start with one arm | The empty shoulder explains the goal without a tutorial | **Guess** | A weak start could feel unfair | Built. The second arm is on after 15 to 33 s in scripted play |
| Your height is your score | You can see it, compare it and take a picture of it | **Guess** | Bigger may just mean easier to hit | Built: 9 m to about 24 m |
| After a run you keep one part, the rest becomes credits | Every run gives you something, even a lost one | **Owner** asked for credits you earn by playing. Keeping one part is a **Guess** | None found | Keeping a part is built, credits are planned |
| You start as your own Roblox character in a garage, and money is tight | You feel how big the Mecha is, and it is yours | **Owner**, 2026-12-23 | It delays the first fight. Roblox says players decide "[within minutes](https://create.roblox.com/docs/production/game-design/onboarding)", so the first visit must be quick | Planned |
| Cockpit view in fights | It makes the machine feel huge | **Owner** suggested it. **Developer**: Lost Planet 3 moved its mech rides to first person to show scale. Producer Andrew Szymanski: "another way to immerse the player like he/she is driving a mech" ([GameWatcher, 2013](https://www.gamewatcher.com/2013-14-08-lost-planet-3-goes-first-person-in-mechs-to-immerse-in-scale)) | You see less of what you built. **Example**: Armored Core 6 has no cockpit view at all; the writer guesses that is because its fights are so fast ([Gamepressure, 2023](https://www.gamepressure.com/newsroom/armored-core-6-is-there-cockpit-view-fpp-explained/z05de2)) | Built. **Measured** with a scripted player in three paired runs: the aim was on the arm 67, 50 and 70% of the time in the cockpit, and 83, 74 and 84% from outside. It turns with the arrow keys, so a mouse may change that |
| `V` switches between cockpit and outside | People differ, and we don't know yet which one is better here | **Platform**: "Allow players to choose between 1st and 3rd person camera views" ([Xbox guideline 117](https://learn.microsoft.com/en-us/gaming/accessibility/xbox-accessibility-guidelines/117)) | Two views to keep working | Built. The outside view is the default until a person has tried both |
| Almost no camera bob or shake in the cockpit | It makes some players feel sick | **Platform**: the same guideline says to avoid camera shake and bobbing, or let players turn them off. It also asks for an adjustable field of view | Less feeling of weight, so sound and the arms must carry it | Bob is limited. A field of view setting is not planned yet and should be |
| Classes differ in where parts can go | You can see the difference before you read anything | **Owner** asked for classes. Splitting them by sockets is a **Guess** | None found | Planned |
| 1 against 1 with a friend, where the loser loses nothing | Losing your things to a friend is no fun | **Owner** asked for duels. **Research**: [connection with others predicts coming back](https://link.springer.com/article/10.1007/s11031-006-9051-8) | Without stakes it could feel empty, so the winner gets a copy of a part | Planned |
| Fuse: two friends become one titan | A reason to bring a friend that other games don't have | **Owner** liked it best. **Platform**: Roblox counts "[co-play](https://create.roblox.com/docs/videos/recommended-for-you-algorithm-q-a)" when it recommends games | Hard to build, and the second player needs enough to do | Planned |
| Robots are called Mecha, the game stays Scrap Titans | "Mecha" is a common word for giant robots, but a game called [Mecha Mayhem](https://www.roblox.com/games/128310806163809/Mecha-Mayhem) already exists on Roblox | **Owner** suggested the word | None found | Built in the climb. Some older yard screens still say "mech" |

## Smaller choices in the climb

| Choice | Why | Based on |
|---|---|---|
| Each part adds more height than the last: about 1.6, 2.2, 2.8, 3.4 and 4 m | Every bolt-on has to feel bigger than the one before | **Measured**: 9 m to 23.9 m in a full climb. That it feels better is a **Guess** |
| The enemies are 12, 16, 22, 30 and 42 m tall, give or take 2% | The first set, 11 to 31 m, did not tower over you | **Measured** from pictures. The exact sizes are a **Guess** |
| Order: rail, lightning, mortar, twin guns, giant rail | Each gun looks and fires differently, and the first is a plain straight shot | **Guess** |
| Only the big arm comes off | The small arm was loot that made you no taller | **Measured**: seen in a run |
| Enemies aim slightly behind you | Moving should be how you avoid getting hit | **Measured**: in an early run 58% of their shots hit |
| An enemy lands where you are looking | He could land behind you | Found in the code, then fixed |
| In the cockpit, a bolt-on swings the camera out for 1.5 s | Otherwise you never see yourself grow | **Guess**, looks right in pictures |
| Things between you and the camera turn to glass | A container filled the screen for 2 s | **Measured** |
| Short rests between sounds, and a hush around a tear and a bolt-on | Those two moments have to stand out | **Measured**: 247 sounds a minute down to 196. Nobody has listened to it yet |
| After a full clear, enemies are 8% taller and 14% tougher | There is always a taller you | **Guess**, tried in a simulation |
| Dropped: shoulder joints and the back part in the cockpit view | They hung in front of the crosshair | **Measured**: seen in pictures |

## What we learned from similar games

- [Break Apart: Mech Battles](https://allthings.how/roblox-break-apart-mech-battles-how-to-play/) (Roblox): cockpit fights, duels with friends, parts bought with scrap, and a pilot who is thrown out. The guide does not mention wearing enemy parts, growing or fusing.
- [Mecha Mayhem](https://www.roblox.com/games/128310806163809/Mecha-Mayhem) (Roblox, beta): build, customise and pilot giant mechs, against bots, players and waves of monsters. The page showed nobody playing when we looked on 23 December 2026.
- Robocraft, where this game started: see [INSPIRATION.md](../INSPIRATION.md).

## Not used as a source

Pages we could not open, so we don't lean on them: a Softpedia piece on Lost Planet 3, "Of Mechs and Men" on Medium, and a PC Gamer article on why mech games rarely let you leave the cockpit. Worth reading in a browser before we build Eject.
