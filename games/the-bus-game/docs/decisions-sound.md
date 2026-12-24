# Decisions: sound

"Measured by us" means a number from a lab run or from the recording itself. "Guess" means nobody has listened yet: the lab has no ears.

| What | Why | How sure | Against it |
|---|---|---|---|
| Only recordings by ProSoundEffects, music only from APM Music | Real field and foley recordings. The owner called the synthetic ones fake, and none was used here | measured by us (creator, name and length read for every number) | the same library is open to every other game |
| The engine is one old car from the front (Rolls-Royce, 1934) and the same car from the exhaust | One engine heard from two sides stays one engine when you walk to the back. The modern coach recordings sound like a city bus | guess for the taste | it is a car, not a bus |
| Wheels are a real 1974 bus on the road | So that the part you hear most at speed is really a bus | measured by us (steady for its whole length) | |
| Doors, air brakes and horn are a real bus too | A folding air door tells you with closed eyes that you are on a bus | guess | it is an American coach |
| Four gears in a small piece of code (`Sim/Gearbox`) | One pitch that only goes up is what makes game engines sound cheap. Pull, breath, next gear is a bus | measured by us (test: three changes, no hunting between two gears) | no gear lever moves in the picture |
| Places, not kinds: inside, outside, roof, screen, music | The wall and the door only have to be right once. Open the door and everything outside comes in | measured by us (loudness per place in the lab) | a sound right on the doorstep belongs to one side only |
| Roblox's newer audio objects instead of Sound and SoundGroup | Roblox recommends them, and only they give a filter and an echo per place | measured by us (they load and play in the lab) | about 45 more objects |
| Every recording is brought to the same loudness by a script; the recipe only says how loud it should be | Then one number means the same for a cup and for a door | measured by us (all of them) | very quiet recordings bring some noise along |
| Long recordings go over into their own start with two players | A bed that starts again audibly is the first thing one hears as cheap | measured by us (loudness at the seam) | two players for each long bed |
| The wrong one's cup never rings and it never breathes under the blanket | A second way to find it, for people who sit with their back to the passengers. It only repeats what one can see | guess | too good a sign? It only starts when the eyes could know it too |
| Losing ends in silence, about one second without any sound, then a match | Nothing is louder than nothing. The engine, the rain and the hall are all off | measured by us (the mix goes to nothing) | on a muted phone it is lost |
| The theme is an old radio beside the stove in the hall | The hall gets music without a music player. It stays behind when you leave, and you hear it before you see the hall when you come home | guess | after many nights one knows the tune by heart |
| Music only twice: that radio, and one long held note under the big quiet things | Silence before something happens is worth more | guess | long rides have only engine, rain and people |
| The engine steps back by half when something big goes by | The whale should be louder than the bus without being loud | guess for the amount | |
| Nothing for `want_` and `give_` | The passengers already make that sound themselves; twice at the same moment sounds like a fault | measured by us (the calls come in the same frame) | |
