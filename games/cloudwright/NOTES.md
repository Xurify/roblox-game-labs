# Cloudwright: working notes

## The loop (read this before changing anything)
- **Trigger:** the voyage page after each sale has one red button that names the next trip. A lantern left at a wreck is the second trigger: it gathers while you are away.
- **Question:** will I get the strongbox I flew past, and what did my lantern draw?
- **Truth:** nothing on the page is invented. The missed strongbox, its distance and the lantern's flames come from the server's record of that voyage (`Rounds`, `Lights`, `Sim/Voyage`, `Sim/Lantern`).
- **Number:** gleam for this haul, beside your best haul.
- **Next thing:** the button either fits a part your purse covers, or sets a course to the missed strongbox, your crates or your lantern.
- **Exit:** leave a lantern and close the game. It gathers 3 crates at most (2 min, 20 min, 2 h) and never spoils, so nobody is punished for staying away.

## Art direction
- **One sentence:** a hand-built toy airship over a peach and lilac cloud sea at golden hour.
- **Palette:** peach `#FFC9A3`, cream `#FFF3E0`, copper `#C0713A`, timber `#8A5A3B`, teal `#1E5C66`, indigo `#37406E`. Red `#D8412F` means "press this" or "this is you" and nothing else.
- **Lanterns are coral.** Yellow washed out against the clouds.
- **Type:** Fondamento for names, Ubuntu for facts and numbers. Nothing under 14 px at 1600x900.
- **Interface material:** stitched paper, brass, stained timber and blueprint cloth. No floating dark boxes. Prompts are luggage tags tied to the object they talk about.
- **Motion:** things arrive with weight and settle. The ship leads and the camera follows.
- **Sound:** one material (rope, brass bell, timber) in G major. The cast-off is the loudest musical moment. Each lantern flame plays the next note of the voyage tune, and taking the lantern in finishes it.
- **Signature moment:** the leviathan rises beside the boat and passes over the deck.

## Rules learned the hard way
- A rival must never cover your deck. They keep 74 studs clear of a captain's ship, never wear your first sail colour, and fade if they still come between you and the camera.
- Prompts belong to one place only: the object, or the bottom bar when the object is off screen.
- A tag may not hang across your own balloon, the notes under the compass, the lantern's sign or a phone's thumb buttons. `Prompts.survey` lists those boxes ten times a second and `aside` moves the tag.
- The winch takes the crate inside the rope corners. The client sends that crate's id, the server still checks reach and falls back to the nearest. A crate hidden by your own hull is picked last.
- `Notes.say` turns a note red, with the deny sound, by its colour alone. Never colour good news orange or red.
- Prebuild the desk and shipyard behind the title (`Table.warm`), or the first opening shows an empty page.
- A stopped ship ignores the wind (`ship.hold`). It used to drift 1 to 5 studs a second, which pulled the first strongbox out of swing reach for anyone who paused to look around.
- `task.delay(t, Sfx.play, name)` fails the strict check. Pass `nil` as the last argument.
- Do not edit `Kit/Sfx.luau` or `Kit/SoundSheet.luau` here. They are shared.

## Craft vocabulary
1. **Ship-local frame:** everyone on deck lives in the ship's frame, so world position is ship pose times local pose.
2. **Kinematic carry:** each frame the client moves its character by the ship's own movement.
3. **Dead reckoning with error decay:** the client replays the server's ship motion, then bleeds off the difference.
4. **Telegraph:** a leviathan lunge glows and rumbles 1.5 s before it lands.
5. **Hit-stop:** a wrenched strongbox and a cannon hit hold for a beat.
6. **Pity timer:** a rare crate is certain after enough plain ones.
7. **Rubber-banding:** rivals slow down near a new captain.
8. **Rookie bracket:** no player fights below rank 5, and beasts do half damage.
9. **Time gate:** the Storm Wall needs a keel, which needs 4 daily charts and an overnight forge.
10. **Run loot and banked loot:** only cargo in the hold is ever at risk, and sunk crates float where they fell.
11. **Coyote grace:** you stay with your ship for 1.5 s after leaving the deck.
12. **Session cliffhanger:** a first session ends most of the way to the next rank.

## Status
See REPORT.md for what has been measured and what has not.

## Next
1. Listen to the whole mix with ears and rebalance it. So far only the play log has been checked.
2. Trigger the last unheard cues in a run: rare, reward, sum and brush.
3. Free cannon aim. It still locks to the nearest target.
4. The swoop and the silver shoals were flown by a script once: 63 to 69 studs a second at height 40, ten fish in 4.6 s, 102 gleam. Numbers are in `ShipMotion.Swoop` and `Config.Shoal`.
5. At height 40 the cloud stands above the deck planks, so a skimming ship looks full of cloud.
