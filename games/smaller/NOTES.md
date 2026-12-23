# Notes for the next builder

Working title in the code: `Config.title`. Read `docs/design.md` first (one page), then this.

## State
First version, one whole evening, 1 to 4 players. Shapes are plain on purpose; the look is the next job.

## Words we use
- **evening**: one round. **thing**: what you carry. **preparation**: what you do while big (`Room.Preps`).
- **way**: a line of lights that is whole when its preparations are done (`Room.Ways`, `Room.Broken`).
- **flap**: the one-way cat flap. It only opens for the cat and the train.
- **kept**: the one preparation that is already done next evening. **tired** (saved) and **gone** (tonight): the tool of the way that brought you home last time; it is not in the room, so that way stays closed (`Profile.evening`, `Round.may`).
- **via**: the way somebody came through to the hall. **worth**: what the end screen offers to keep.
- **the red circle**: where the cat lands (`Cat.Lead`, `Cat.Lock`, `Cat.Paw`; drawn by `spot` in `Main.client`). Keep it visible on every floor: it is what makes the cat fair.

## How it hangs together
- `Room.Solids` is the only description of what is solid. `House` draws it, `Body` walks on it, `Cat` looks past it, `Nav` finds ways in it. Change a box there and everything follows. Do not add collisions anywhere else: parts have `CanCollide = false`.
- `Body.step` is the only movement code. It runs on your machine for you and in the simulation for the simulated players.
- `Round` runs on the server. The client keeps a mirror of it (`Main.client`, table `ON`) so that `Round.can` answers there too.
- Angles: the camera and people use `CFrame.Angles(0, yaw, 0)` (0 looks to -z). The cat and the angle of "put down" are `atan2(dz, dx)` (0 looks to +x).
- Point lights may reach 120 studs now (tried in the lab). The lights in `House` use that.
- Highlights: at most 31 at once in Roblox. We use up to 11.

## If you change the look
- Keep the bones: every part from `Look.box` is asked by the camera (`CanQuery`), everything from `Look.part` is not.
- Things are built at the size beside a person of 50 studs and scaled with `Things.scale`.
- `House.marks` are the models that light up when they can be used.
- Nothing may stand on the floor that is not in `Room.Solids`, or people walk through it.

## What is still open
- Nobody has played it with a mouse, a gamepad or a real finger, and nobody has listened to the sounds.
- An evening of somebody who knows the game lasts 45 to 110 s, of a slow newcomer 2 to 4 minutes. The task asked for 5 to 6.
- With nothing left to do and without the cup you wait up to 65 s to be small. The cup is the answer; look whether people find it.
- The town is sparse: three houses at the start, one more per thing. It should become the prettiest place in the game.

## Measuring
- `bash scripts/check.sh` before every commit.
- `lune run scripts/play 100 1 [kind]`, `lune run scripts/lost 200 1`, `lune run scripts/heavy 60 clock`, `lune run scripts/trace <kind> <seed>`.
- `bash lab/go.sh <name> "<plans>" <seconds>` plays with real keys in a hidden Studio. The lab cannot move the mouse, it turns with the arrow keys.
- `bash lab/friends.sh` runs two real clients on one server.
