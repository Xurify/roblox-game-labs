# Decisions: the transitions

"Measured by us" means: seen in a picture or a number from the hidden test Studio on 2026-12-23. That Studio runs at 5 to 15 frames a second while other builders use the PC, so nothing here proves 240 FPS, and nobody has heard the sounds in time with the pictures.

## How it works

| What | Why | How sure | Against it |
|---|---|---|---|
| One camera for the whole game (`Moments/Rig`). What you see is your own head or a line through the world, plus what is left of the picture before it. That rest keeps its speed and runs out like a heavy door with a damper | Every change can start and stop at any time without a jump. Nobody has to think about what was on the screen before | measured by us: a check looks at every frame of every film and fails above 75 studs a second; a test in `tests/moments.spec.luau` breaks every line off every 0.35 s at 15, 60 and 240 pictures a second | the last few centimetres take a little longer than you would guess |
| Roblox's own camera keeps running all the time | Mouse, thumb and gamepad keep working during every change, and there is nothing to give back at the end | measured by us with keys, a guess for gamepad and touch | we have to write our picture over the one of Roblox in every frame |
| A moment is a list: a line for the camera, things that happen at a time, an end (`Moments.play`) | Eleven changes with one engine. When one is skipped, everything that must happen happens at once | measured by us | |
| The server only counts seconds. `Sim/Travel` turns them into metres: a heavy start, a soft brake, 0.9 s of standing before the door opens | The bus has weight, and nobody has more or less time because of a picture | tested: it never rolls backwards, never jerks and ends exactly where the rules end | the last 0.9 s of each road are spent standing |
| The light of the picture (warm, cold, dark) is six numbers that run after their goal (`Moments/Mood`) | A blink in the middle of a dark night in the middle of an arrival still works | guess | |

## What you see

| What | Why | How sure | Against it |
|---|---|---|---|
| Loading is the wet windscreen at night. Two lamps come on behind the rain, one stroke of the wiper, and there is the hall | You wait anyway; this way the wait belongs to the bus | measured by us in pictures | the wiper moves for 0.8 s. On a slow computer you see it in few steps |
| Title to play is one line of 5.4 s: over the sign, along the side, the door folds open, up the step, to your place. Any key skips it | The bus is the best thing we have, so you see it from outside once | measured by us in pictures | the second time it is long. That is why any key ends it |
| The gate of the hall is a roller door with a night painted on it. Behind it the landscape is put up | It hides the building, and it is a picture to look at while you wait | measured by us | somebody who runs to the wheel at once waits behind it |
| You get into the driver's seat around its side, not through its back | The straight way showed the inside of the seat for two frames | measured by us in pictures | 0.7 s instead of 0.4 |
| Two knitted gloves on the wheel | You see that you are the one who drives | measured by us in pictures | they cover a part of the dials |
| Four tunnels: a brick town gate, a rock with a small lighthouse, a book of paper arches, a quilt over hoops. In the middle of each the landscapes change places | A gate tells you where you are going. In fog alone you saw nothing for four seconds | measured by us in pictures | each costs about as much to carve as a large house |
| A tunnel gets longer, by one lamp at a time, until the next landscape is ready | A slow computer never shows an empty world | measured by us once | |
| At a stop the light of that place falls through the door. Its colour is taken from the lamps that stand there | Every stop has its own light on the floor without anybody setting it | measured by us in pictures | a place with no lamps gives blue moonlight |
| Whoever you put off walks past you and unfolds outside on the step, higher than the door. Then the bus drives and you look back at it in the red light, small, and gone | Until the last step nobody knows whether it was the right one | guess | 7.5 s instead of 6.5. With 8.5 s two of our fairness tests failed |
| A lost night: five clicks from the back to the front, dark, a match | It is the end of a night and the beginning of the next in 4.2 s. No text in between | guess | the script asks for three seconds, we need 4.2 |
| Out of the door the picture gets cold and clear, inside warm and close, in 0.45 s, with a short blink of the eye | You feel the door without a sound | guess | |
| Somebody who asked their computer for less movement gets short, straight ways, a quarter of the nodding and leaning | Movement of the picture that your body does not feel makes some people sick | guess, checked in the code only | |

## Tried and dropped

| What | Why |
|---|---|
| Changing the landscape in a bank of fog | You saw nothing, and it looked like a fault |
| A camera that is moved by tweens | Two tweens after each other stop in between, and breaking one off jumps |
| The one who never got on unfolds in its seat | You then know the answer 6 s too early |
