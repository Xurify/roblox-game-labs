# Why it looks and works this way

Reasons are marked: **Owner** (asked for it), **Measured** (we counted it here), **Compared** (we made both pictures and looked), **Rule** (repo or Roblox rule), **Guess** (our idea, nothing proves it). Written 2026-12-23. No person outside the team has seen these pictures.

## The game

| Choice | Why | Reason |
|---|---|---|
| Something swims under the carpet, stay on the furniture, throw to lure it, bell, lift, rescue | The idea to be judged | **Owner** |
| Third person from close behind, not first person | In first person you do not see that you stand on a sofa, and that is the whole rule. You also lose your own figure, and players like to see it. First person is scarier, the bulge fills more of the picture. So the camera sits low and close | **Compared** (first person: `mockups/extra-first-person.jpg`), the part about players is a **Guess** |
| Dots show where the vase flew | You see what caused what in one still picture. In the game they would show only while you aim | **Guess** |
| Two curved lines on each side of the bell | A picture has no sound. In the game the bell is heard. The lines could stay for players without sound | **Guess** |
| Home is green with an arrow up, Deeper is red with an arrow down | Colour, arrow and place say the same thing, so nobody has to read | **Guess** |
| The lift shows the bulge waiting outside | You see what "deeper" means | **Guess** |
| Whoever is caught looks out from under the edge with both arms | The rule "no blood". Everybody sees at once whom to pull | **Owner** for no blood, the pose is a **Guess** |

## Words on the screen

All of them: Play, Stay off the carpet, Jump, Throw, Pull, Home, Keep $640, Deeper, Floor 2. The three bag slots and the money have no words. **Owner**: as few words as possible.

## The look

| Choice | Why | Reason |
|---|---|---|
| Eyes in the carpet | Flat it is a pattern. When the back lifts it, the eyes turn and look at you. It also shows the shape better than a plain carpet, because you know how an eye should look | **Guess**, seen in our own pictures. The owner asked for a pattern of our own and not the one from The Shining |
| Dark green silk with gold fans, oxblood wood, brass | A grand hotel at night | **Owner** for the colours, the fans are a **Guess** |
| Light comes from the lift and the side | With light from above the bulge was almost invisible | **Compared** |
| Second look: late sun, pink stripes, a carpet of waves in green, red and cream | The same room has to feel like another hotel, not like another lamp. Funnier and less creepy than the first | **Compared**, which one is better is for the owner to say |
| The title is woven into the carpet and the bulge lifts it | The name and the threat in one picture | **Guess** |
| Chunky furniture without thin parts | Readable on a phone and close to Roblox figures | **Guess** |
| Everything is sculpted and painted in code | The repo does not allow free models | **Rule** |
| The figures wear free clothes and hair made by Roblox | They only stand in for real players, who bring their own. The repo says no asset numbers, so in a game these numbers have to go | **Exception from a rule**, on purpose |
| Letters: Josefin Sans, comes with Roblox | Looks like an old hotel sign and stays readable | **Guess** |

## The carpet

| Choice | Why | Reason |
|---|---|---|
| A real mesh whose corners are moved every frame | The pattern has to stretch and the light has to follow the shape. A moving part under a flat carpet cannot do that | **Owner** asked for a real bulge |
| One corner every 0.55 studs | Coarser corners made the back look like cut paper | **Compared** |
| The shape is a formula, not physics | It looks the same for everybody and a test can check it | **Guess** that it is enough, the pictures look right to us |
| Patches where nothing moves are left alone | See the numbers below | **Measured** |
| Never lower than 0.12 studs | The wake dipped through the floor and wood showed | **Measured**, seen in our pictures |
| Light beams are drawn with Roblox beams | A see-through painted mesh showed dots | **Compared** |
| The old carpet is thrown away before the next scene is built | In one play-test the fifth scene never appeared: the old carpets still held the memory | **Measured**, `lab/round.luau` goes through all scenes twice |
| Two carpet meshes, only the patterns a scene needs, two builds at a time | Roblox allows live pictures and live meshes 80 MB together on a player's machine | **Measured** |

### Numbers

Measured in the lab on 2026-12-23, on the owner's PC, with four to six Studios open at the same time. Other work was running, so single numbers jump by a third. Time is what our script needs for one new shape of the carpet.

| First room | Triangles | Middle | Best |
|---|---|---|---|
| A corner every 0.55 studs (all pictures) | 31,044 | 18 ms | 12 ms |
| Every 0.8 studs | 21,602 | 11 ms | 8 ms |
| Every 1.1 studs | 17,364 | 10 ms | 6 ms |

- The corridor carpet has 23,940 triangles and needs about 16 ms.
- About 1 of the 18 ms goes into handing the corners to Roblox. The rest is our own arithmetic. So there is room to make it faster.
- Patches that sleep save about a fifth at the lift and in the title, and between nothing and a seventh in the first room. This carpet is small and the wake touches nearly all of it. They will help more in bigger rooms.
- A smooth game on a PC has 16 ms for everything, on a phone our script should stay under about 4 ms (**Guess**). So this carpet is right for pictures and **too slow for a game as it is**. What we would try: 1.1 studs between corners (`mockups/extra-lowest-graphics.jpg` was made that way and the shape holds up), a new shape only 30 times a second, and native or parallel code. None of that is tried except the corners.
- A scene takes 3 to 18 seconds to build, because every pattern and piece of furniture is made on the spot.

### When Roblox lowers its graphics

While two other lab runs kept the graphics card busy, the same room lost its shadows, its glow and its darkness: `mockups/extra-lowest-graphics.jpg`. The first pictures of that run were even completely black except for the lamps. We think that is Roblox's lowest graphics level, which weak phones get too, but Roblox did not tell us the level. The rule and the bulge stay readable, the mood does not. A real game needs a second set of lights for that case.
