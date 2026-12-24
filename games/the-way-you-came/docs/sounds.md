# Sounds

Every sound in the game is a real recording from Roblox's own library, creator **ProSoundEffects**. The music is by **APMOfficial** (APM Music), the music Roblox offers for use in games. Name and creator of all 177 numbers below were checked with Roblox itself. Nothing is generated and none of the old built-in sounds are left.

**To swap one:** open the link, listen, and say for example "the third doll step is bad" or name the number. All numbers live in `src/client/Sound.luau`.

Nobody has listened to these yet. They were picked by name and by measurement: every file was loaded and its waveform read in the hidden test window on 2026-12-23. Names can promise the wrong thing, so the first listen matters.

- **Starts at / length:** the part of the file that is used. Silent beginnings are cut off.
- **Peak after:** seconds from the start of the cut to its loudest moment. Every hit is there in 0.12 s or less; only wind, owl, timber, wheels, scrapes and the hinge swell in.
- **Raw loudness:** the loudest 50 to 200 ms of the cut, before levelling. The level in the code brings every take to -18.4 dB.
- **In the mix:** how loud the finished sound is when it is right next to you, worked out from the waveforms.

## What you hear, and what it is made of

| Moment | Name in the code | Made of | In the mix |
|---|---|---|---|
| **You** | | | |
| your step on boards | `boards` | foot, plank | -26 dB |
| your step on a rug | `rug` | rug | -28 dB |
| your step on tiles | `tiles` | foot, stone | -28 dB |
| the door of a wardrobe | `wardrobe` | see `Sound.luau` | |
| your breath inside it | `breath` | gust, very quiet. **A stand-in: no recording of breathing was found** | |
| a board gives under you | `creak` | floor | -32 dB |
| **Dolls** | | | |
| a doll's step | `doll` | wooden, limbs | -19 dB |
| the key in its back is wound | `windup` | windup | -24 dB |
| one tooth of the key | `tick` | tick | -29 dB |
| close pass | `pass` | scrape, noteB5 | -20 dB |
| a doll breaks | `break` | crack, limbs, scatter, bell, spring | -16 dB |
| two dolls break on each other | `crash` | crack, deep, scatter, bell, spring, wooden | -16 dB |
| the floor gives, before two dolls break each other | `strain` | floor, groan, plank | 150 on Roblox's meter |
| the floor lies down again, they will not | `mend` | floor, plank | 124 on Roblox's meter |
| **Front door** | | | |
| knock, 2.5 s before it opens | `knock` | knock | -19 dB |
| it opens | `open` | bolt, groan, hinge | -22 dB |
| it falls shut | `shut` | door, bolt | -18 dB |
| only the lock | `lock` | bolt | -23 dB |
| **Lever and gate** | | | |
| lever pulled | `lever` | lever, clunk | -19 dB |
| yarn over the wheel | `yarn` | whirr | -25 dB |
| gate goes up | `gateup` | ratchet, clunk | -20 dB |
| gate sinks | `gatedown` | sink | -23 dB |
| gate is down | `gateshut` | door, plank | -18 dB |
| **Mousetrap** | | | |
| picked up | `trapget` | teeth, jaw | -28 dB |
| set on a footprint | `trapset` | teeth, click | -22 dB |
| it snaps | `snap` | snap, jaw | -17 dB |
| **Finds** | | | |
| a button | `button` | chip, noteE6 | -26 dB |
| ring, thimble, locket | `treasure` | jingle, noteG6, noteB6 | -23 dB |
| the person climbs on your back | `person` | cloth, rustle, noteG5, noteB5, noteE6 | -23 dB |
| buttons pour into the jar | `jar` | pour, chip | -22 dB |
| one button into the jar | `jarone` | chip | -28 dB |
| something new to wear | `gift` | rustle, noteB5, noteE6, noteG6 | -22 dB |
| **Ends** | | | |
| caught | `caught` | strings, deep, wooden | -17 dB |
| out of the door with the person | `out` | noteE5, noteG5, noteB5, noteE6, noteG6, noteB6 | -19 dB |
| first star | `star1` | press, noteE6 | -24 dB |
| second star | `star2` | press, noteG6 | -24 dB |
| third star | `star3` | press, noteB6, noteE6, noteE5 | -23 dB |
| **Interface** | | | |
| any felt button | `press` | press | -26 dB |
| small switch | `click` | press, click | -29 dB |
| tape strip appears | `tape` | tape | -34 dB |
| **The place, played by itself** | | | |
| the house settles | `timber` | timber | -26 dB |
| wind | `gust` | gust | -27 dB |
| wind and a loose window | `pane` | gust, pane | -28 dB |
| an owl far off, porch only | `owl` | owl | -33 dB |
| low pulse when a doll is near | `low` | low | -21 dB |

`strain` and `mend` are new since "One more": no new recordings, only pieces that were in this list already, slower and lower. Their mix has no dB number. In the sound route (`lab/routes/twyc-sound`) Roblox's own meter, `PlaybackLoudness`, showed 150 and 124 at most; next to them a doll's step 238, a close pass 209, the knock 244, a crash 581 and a creaking board 123. Both started within 0.02 s. On the porch the dolls you hear in the house are the same `doll` steps through one wall, the ball of yarn is `yarn`, buttons into and out of the jar are `jarone`.

A doll's step is 7 dB louder than yours and pure wood, so you can tell them apart with your eyes shut.

## Music and the long sounds

| Where | Number | Name | Creator | Length | Mean loudness in the mix |
|---|---|---|---|---|---|
| Porch and title | [9044807803](https://create.roblox.com/store/asset/9044807803) | Wind-Up Birdsong | APMOfficial | 99 s | -31 dB |
| In the house, alone | [9040115499](https://create.roblox.com/store/asset/9040115499) | Transparencies 3 - Remastered | APMOfficial | 90 s | -31 dB |
| Somebody on your back | [1839909393](https://create.roblox.com/store/asset/1839909393) | Nursery Crime | APMOfficial | 101 s | -32 dB |
| Night won | [1837383236](https://create.roblox.com/store/asset/1837383236) | Hear You Singing | APMOfficial | 45 s | -31 dB |
| Night outside | [9112764558](https://create.roblox.com/store/asset/9112764558) | Crickets Night 2 | ProSoundEffects | 36 s | -39 dB |
| Fire on the porch | [9112780193](https://create.roblox.com/store/asset/9112780193) | Fireplace Constant Burning Flame 1 | ProSoundEffects | 36 s | -33 dB |

What the library says about the music: *Transparencies 3* is "a mysterious and poignant chime theme with a music box feel", *Nursery Crime* a "disconcerting music box arrangement of Oranges and Lemons", *Wind-Up Birdsong* a "whimsical, quirky underscore with woozy piano and whistling, sparkling chimes", *Hear You Singing* "delicate and confident, glockenspiel".

Near a doll the low and middle parts of the music drop by 26 and 13 dB and a low pulse gets faster, from one beat in 1.2 s to one in 0.5 s.

Measured and ready if you want something else: [Music Box 5](https://create.roblox.com/store/asset/9043210091) (a plain music box, 49 s, the loudest), [Ring a Roses](https://create.roblox.com/store/asset/1840021114) (ominous music box with bells, 141 s), [Child's Theme](https://create.roblox.com/store/asset/1848358734) (pretty, very quiet, 67 s), [Pause](https://create.roblox.com/store/asset/9042042890) (soft string drone, 101 s).

## Every take

All by ProSoundEffects.

**foot** (your foot)

| Number | Name | File | Starts at | Length | Peak after | Raw loudness |
|---|---|---|---|---|---|---|
| [9114523345](https://create.roblox.com/store/asset/9114523345) | Foot Stomp 3 | 0.4 s | 0.00 s | 0.30 s | 0.01 s | -27 dB |
| [9114523358](https://create.roblox.com/store/asset/9114523358) | Foot Stomp 4 | 0.5 s | 0.00 s | 0.30 s | 0.01 s | -26 dB |
| [9114523629](https://create.roblox.com/store/asset/9114523629) | Foot Stomp 7 | 0.4 s | 0.00 s | 0.30 s | 0.01 s | -26 dB |
| [9114523161](https://create.roblox.com/store/asset/9114523161) | Foot Stomp 1 | 0.5 s | 0.00 s | 0.30 s | 0.01 s | -23 dB |
| [9114523351](https://create.roblox.com/store/asset/9114523351) | Foot Stomp 2 | 0.5 s | 0.00 s | 0.30 s | 0.00 s | -29 dB |
| [9114523612](https://create.roblox.com/store/asset/9114523612) | Foot Stomp 6 | 0.5 s | 0.00 s | 0.30 s | 0.01 s | -22 dB |
| [9114523636](https://create.roblox.com/store/asset/9114523636) | Foot Stomp 5 | 0.5 s | 0.00 s | 0.30 s | 0.01 s | -21 dB |

**plank** (the board under it)

| Number | Name | File | Starts at | Length | Peak after | Raw loudness |
|---|---|---|---|---|---|---|
| [9120910993](https://create.roblox.com/store/asset/9120910993) | Wood Impacts 1X2 Planks Hitting Floor 12 | 0.5 s | 0.00 s | 0.30 s | 0.00 s | -25 dB |
| [9120910010](https://create.roblox.com/store/asset/9120910010) | Wood Impacts 1X2 Planks Hitting Floor 3 | 0.5 s | 0.00 s | 0.30 s | 0.00 s | -22 dB |
| [9120910658](https://create.roblox.com/store/asset/9120910658) | Wood Impacts 1X2 Planks Hitting Floor 7 | 0.5 s | 0.00 s | 0.30 s | 0.00 s | -25 dB |
| [9120911163](https://create.roblox.com/store/asset/9120911163) | Wood Impacts 1X2 Planks Hitting Floor 15 | 0.5 s | 0.00 s | 0.30 s | 0.00 s | -22 dB |
| [9120910970](https://create.roblox.com/store/asset/9120910970) | Wood Impacts 1X2 Planks Hitting Floor 11 | 0.5 s | 0.00 s | 0.30 s | 0.00 s | -22 dB |

**rug** (your foot on a rug)

| Number | Name | File | Starts at | Length | Peak after | Raw loudness |
|---|---|---|---|---|---|---|
| [9113315357](https://create.roblox.com/store/asset/9113315357) | Baseball Shoe Stomp Base Bag 10 | 1.3 s | 0.55 s | 0.25 s | 0.01 s | -33 dB |
| [9113315380](https://create.roblox.com/store/asset/9113315380) | Baseball Shoe Stomp Base Bag 11 | 1.4 s | 0.40 s | 0.25 s | 0.01 s | -38 dB |
| [9113314880](https://create.roblox.com/store/asset/9113314880) | Baseball Shoe Stomp Base Bag 6 | 1.4 s | 0.67 s | 0.28 s | 0.01 s | -41 dB |
| [9113314711](https://create.roblox.com/store/asset/9113314711) | Baseball Shoe Stomp Base Bag 1 | 1.1 s | 0.52 s | 0.28 s | 0.01 s | -36 dB |
| [9113314703](https://create.roblox.com/store/asset/9113314703) | Baseball Shoe Stomp Base Bag 2 | 1.1 s | 0.57 s | 0.28 s | 0.01 s | -34 dB |

**stone** (the tile under it)

| Number | Name | File | Starts at | Length | Peak after | Raw loudness |
|---|---|---|---|---|---|---|
| [9113921754](https://create.roblox.com/store/asset/9113921754) | Coral On Granite 2 | 0.5 s | 0.00 s | 0.30 s | 0.00 s | -17 dB |
| [9113921903](https://create.roblox.com/store/asset/9113921903) | Coral On Granite 4 | 0.5 s | 0.00 s | 0.30 s | 0.00 s | -20 dB |

**wooden** (a doll's foot)

| Number | Name | File | Starts at | Length | Peak after | Raw loudness |
|---|---|---|---|---|---|---|
| [9117974467](https://create.roblox.com/store/asset/9117974467) | Puppet Footsteps 3 | 5.7 s | 1.00 s | 0.20 s | 0.00 s | -22 dB |
| [9117974467](https://create.roblox.com/store/asset/9117974467) | Puppet Footsteps 3 | 5.7 s | 1.91 s | 0.21 s | 0.00 s | -15 dB |
| [9117974467](https://create.roblox.com/store/asset/9117974467) | Puppet Footsteps 3 | 5.7 s | 3.68 s | 0.20 s | 0.00 s | -25 dB |
| [9117974108](https://create.roblox.com/store/asset/9117974108) | Puppet Footsteps 4 | 3.3 s | 1.25 s | 0.20 s | 0.00 s | -25 dB |
| [9117973835](https://create.roblox.com/store/asset/9117973835) | Puppet Footsteps 1 | 2.0 s | 0.51 s | 0.16 s | 0.02 s | -22 dB |
| [9117973835](https://create.roblox.com/store/asset/9117973835) | Puppet Footsteps 1 | 2.0 s | 0.67 s | 0.23 s | 0.02 s | -19 dB |
| [9117973864](https://create.roblox.com/store/asset/9117973864) | Puppet Footsteps 3 | 4.5 s | 0.57 s | 0.18 s | 0.03 s | -13 dB |
| [9117973864](https://create.roblox.com/store/asset/9117973864) | Puppet Footsteps 3 | 4.5 s | 0.86 s | 0.19 s | 0.01 s | -16 dB |
| [9117973864](https://create.roblox.com/store/asset/9117973864) | Puppet Footsteps 3 | 4.5 s | 1.06 s | 0.19 s | 0.01 s | -20 dB |
| [9117973864](https://create.roblox.com/store/asset/9117973864) | Puppet Footsteps 3 | 4.5 s | 3.46 s | 0.24 s | 0.02 s | -18 dB |
| [9117973902](https://create.roblox.com/store/asset/9117973902) | Puppet Footsteps 2 | 5.1 s | 0.34 s | 0.18 s | 0.03 s | -23 dB |
| [9117973902](https://create.roblox.com/store/asset/9117973902) | Puppet Footsteps 2 | 5.1 s | 0.77 s | 0.23 s | 0.01 s | -16 dB |
| [9117973902](https://create.roblox.com/store/asset/9117973902) | Puppet Footsteps 2 | 5.1 s | 1.53 s | 0.22 s | 0.03 s | -15 dB |
| [9117973902](https://create.roblox.com/store/asset/9117973902) | Puppet Footsteps 2 | 5.1 s | 2.80 s | 0.22 s | 0.03 s | -16 dB |
| [9117973902](https://create.roblox.com/store/asset/9117973902) | Puppet Footsteps 2 | 5.1 s | 3.67 s | 0.21 s | 0.01 s | -18 dB |
| [9117973902](https://create.roblox.com/store/asset/9117973902) | Puppet Footsteps 2 | 5.1 s | 4.37 s | 0.23 s | 0.03 s | -23 dB |

**limbs** (its loose joints)

| Number | Name | File | Starts at | Length | Peak after | Raw loudness |
|---|---|---|---|---|---|---|
| [9117974962](https://create.roblox.com/store/asset/9117974962) | Puppet Rattle Miscellaneous Wooden 3 | 2.1 s | 0.06 s | 0.28 s | 0.00 s | -27 dB |
| [9117974962](https://create.roblox.com/store/asset/9117974962) | Puppet Rattle Miscellaneous Wooden 3 | 2.1 s | 0.62 s | 0.20 s | 0.00 s | -26 dB |
| [9117974962](https://create.roblox.com/store/asset/9117974962) | Puppet Rattle Miscellaneous Wooden 3 | 2.1 s | 1.14 s | 0.24 s | 0.05 s | -28 dB |
| [9117975079](https://create.roblox.com/store/asset/9117975079) | Puppet Rattle Miscellaneous Wooden 4 | 0.9 s | 0.00 s | 0.25 s | 0.00 s | -27 dB |
| [9117975482](https://create.roblox.com/store/asset/9117975482) | Puppet Rattle Miscellaneous Wooden 9 | 3.4 s | 0.58 s | 0.24 s | 0.00 s | -32 dB |
| [9117974855](https://create.roblox.com/store/asset/9117974855) | Puppet Rattle Miscellaneous Wooden 2 | 1.8 s | 0.92 s | 0.18 s | 0.05 s | -26 dB |

**knock** (knuckles on the front door)

| Number | Name | File | Starts at | Length | Peak after | Raw loudness |
|---|---|---|---|---|---|---|
| [9120918492](https://create.roblox.com/store/asset/9120918492) | Wood Knock Knocking On Wooden Door Hits 4 | 1.8 s | 0.32 s | 0.65 s | 0.03 s | -14 dB |
| [9120918621](https://create.roblox.com/store/asset/9120918621) | Wood Knock Knocking On Wooden Door Hits 8 | 1.6 s | 0.26 s | 0.79 s | 0.03 s | -13 dB |
| [9120918534](https://create.roblox.com/store/asset/9120918534) | Wood Knock Knocking On Wooden Door Hits 6 | 1.5 s | 0.23 s | 0.74 s | 0.03 s | -15 dB |

**bolt** (the lock)

| Number | Name | File | Starts at | Length | Peak after | Raw loudness |
|---|---|---|---|---|---|---|
| [9114539694](https://create.roblox.com/store/asset/9114539694) | Front Door Latch 2 | 3.4 s | 1.71 s | 0.26 s | 0.04 s | -19 dB |
| [9114539854](https://create.roblox.com/store/asset/9114539854) | Front Door Latch 5 | 3.6 s | 1.79 s | 0.26 s | 0.04 s | -20 dB |
| [9114539628](https://create.roblox.com/store/asset/9114539628) | Front Door Latch 1 | 3.2 s | 1.83 s | 0.27 s | 0.03 s | -23 dB |
| [9114539741](https://create.roblox.com/store/asset/9114539741) | Front Door Latch 3 | 3.1 s | 1.85 s | 0.23 s | 0.05 s | -20 dB |

**hinge** (the door swings)

| Number | Name | File | Starts at | Length | Peak after | Raw loudness |
|---|---|---|---|---|---|---|
| [9120839010](https://create.roblox.com/store/asset/9120839010) | Wood Door Creak Squeak 2 | 2.0 s | 0.63 s | 1.02 s | 0.12 s | -32 dB |
| [9120839364](https://create.roblox.com/store/asset/9120839364) | Wood Door Creak Squeak 9 | 2.2 s | 0.71 s | 0.94 s | 0.12 s | -35 dB |
| [9120839599](https://create.roblox.com/store/asset/9120839599) | Wood Door Creak Squeak 11 | 2.4 s | 1.33 s | 0.67 s | 0.12 s | -36 dB |

**groan** (old wood)

| Number | Name | File | Starts at | Length | Peak after | Raw loudness |
|---|---|---|---|---|---|---|
| [9126265063](https://create.roblox.com/store/asset/9126265063) | Wood Groan Creak Opening Wood Chest Coffin 2 | 1.0 s | 0.04 s | 0.82 s | 0.03 s | -24 dB |
| [9126264414](https://create.roblox.com/store/asset/9126264414) | Wood Groan Creak Opening Wood Chest Coffin 2 | 1.0 s | 0.38 s | 0.27 s | 0.05 s | -24 dB |
| [9126264174](https://create.roblox.com/store/asset/9126264174) | Wood Groan Creak Opening Wood Chest Coffin 1 | 0.4 s | 0.03 s | 0.27 s | 0.01 s | -20 dB |
| [9120880880](https://create.roblox.com/store/asset/9120880880) | Wood Groan Creak Opening Wood Chest Coffin 1 | 0.4 s | 0.04 s | 0.27 s | 0.00 s | -27 dB |

**door** (heavy door falls shut)

| Number | Name | File | Starts at | Length | Peak after | Raw loudness |
|---|---|---|---|---|---|---|
| [9113283834](https://create.roblox.com/store/asset/9113283834) | Barn Doors 2 | 2.7 s | 0.31 s | 0.69 s | 0.02 s | -14 dB |
| [9113283836](https://create.roblox.com/store/asset/9113283836) | Barn Doors 3 | 2.3 s | 0.27 s | 0.63 s | 0.02 s | -14 dB |
| [9113283827](https://create.roblox.com/store/asset/9113283827) | Barn Doors 1 | 1.7 s | 0.14 s | 0.56 s | 0.02 s | -22 dB |

**windup** (the key in a doll's back is wound)

| Number | Name | File | Starts at | Length | Peak after | Raw loudness |
|---|---|---|---|---|---|---|
| [9117044099](https://create.roblox.com/store/asset/9117044099) | Music Box Winding Up 4 | 1.6 s | 0.45 s | 0.55 s | 0.15 s | -34 dB |
| [9117044349](https://create.roblox.com/store/asset/9117044349) | Music Box Winding Up 5 | 1.2 s | 0.48 s | 0.60 s | 0.15 s | -37 dB |
| [9117044078](https://create.roblox.com/store/asset/9117044078) | Music Box Winding Up 3 | 1.3 s | 0.37 s | 0.61 s | 0.00 s | -37 dB |
| [9114016851](https://create.roblox.com/store/asset/9114016851) | Cuckoo Clock 4 | 2.6 s | 0.97 s | 0.98 s | 0.15 s | -31 dB |
| [9114016658](https://create.roblox.com/store/asset/9114016658) | Cuckoo Clock 1 | 2.8 s | 0.74 s | 0.68 s | 0.15 s | -30 dB |

**tick** (one tooth of the key)

| Number | Name | File | Starts at | Length | Peak after | Raw loudness |
|---|---|---|---|---|---|---|
| [9117043852](https://create.roblox.com/store/asset/9117043852) | Music Box Winding Up 1 | 0.2 s | 0.00 s | 0.18 s | 0.00 s | -29 dB |
| [9117044346](https://create.roblox.com/store/asset/9117044346) | Music Box Winding Up 6 | 0.5 s | 0.00 s | 0.22 s | 0.00 s | -36 dB |
| [9117044083](https://create.roblox.com/store/asset/9117044083) | Music Box Winding Up 2 | 0.6 s | 0.10 s | 0.22 s | 0.02 s | -32 dB |

**scrape** (wood drags past you)

| Number | Name | File | Starts at | Length | Peak after | Raw loudness |
|---|---|---|---|---|---|---|
| [9113776610](https://create.roblox.com/store/asset/9113776610) | Chair Scrape 2 | 1.1 s | 0.12 s | 0.38 s | 0.10 s | -19 dB |
| [9113776616](https://create.roblox.com/store/asset/9113776616) | Chair Scrape 1 | 0.8 s | 0.15 s | 0.43 s | 0.10 s | -13 dB |
| [9113776775](https://create.roblox.com/store/asset/9113776775) | Chair Scrape 3 | 0.9 s | 0.08 s | 0.67 s | 0.10 s | -13 dB |
| [9113597285](https://create.roblox.com/store/asset/9113597285) | Brush Scrub Rubbing On Wood Floor 5 | 1.5 s | 0.74 s | 0.56 s | 0.10 s | -18 dB |
| [9113597177](https://create.roblox.com/store/asset/9113597177) | Brush Scrub Rubbing On Wood Floor 3 | 1.5 s | 0.75 s | 0.55 s | 0.10 s | -16 dB |

**crack** (a doll breaks)

| Number | Name | File | Starts at | Length | Peak after | Raw loudness |
|---|---|---|---|---|---|---|
| [9120801590](https://create.roblox.com/store/asset/9120801590) | Wood Break 1 | 1.5 s | 0.16 s | 0.64 s | 0.03 s | -8 dB |
| [9120802003](https://create.roblox.com/store/asset/9120802003) | Wood Break 6 | 1.4 s | 0.05 s | 0.45 s | 0.03 s | -15 dB |
| [9126242477](https://create.roblox.com/store/asset/9126242477) | Wood Crate Smash Crunching Cracking Splinter | 2.1 s | 0.19 s | 0.76 s | 0.01 s | -11 dB |
| [9126242455](https://create.roblox.com/store/asset/9126242455) | Wood Crate Smash Crunching Cracking Splinter | 1.5 s | 0.29 s | 0.46 s | 0.01 s | -15 dB |
| [9126242263](https://create.roblox.com/store/asset/9126242263) | Wood Crate Smash Crunching Cracking Splinter | 2.1 s | 0.36 s | 0.29 s | 0.01 s | -22 dB |

**scatter** (its parts land)

| Number | Name | File | Starts at | Length | Peak after | Raw loudness |
|---|---|---|---|---|---|---|
| [9117974558](https://create.roblox.com/store/asset/9117974558) | Puppet Kick Wooden Pinocchio Hits 1 | 1.2 s | 0.14 s | 0.81 s | 0.05 s | -17 dB |
| [9117974639](https://create.roblox.com/store/asset/9117974639) | Puppet Kick Wooden Pinocchio Hits 2 | 0.7 s | 0.01 s | 0.61 s | 0.04 s | -18 dB |
| [9113559266](https://create.roblox.com/store/asset/9113559266) | Bowling Ping 2 | 2.7 s | 0.88 s | 0.97 s | 0.05 s | -9 dB |
| [9120855029](https://create.roblox.com/store/asset/9120855029) | Wood Drop Boards Falling To Floor 13 | 2.5 s | 1.06 s | 0.44 s | 0.05 s | -16 dB |
| [9120855225](https://create.roblox.com/store/asset/9120855225) | Wood Drop Boards Falling To Floor 16 | 2.3 s | 0.03 s | 0.92 s | 0.03 s | -15 dB |
| [9120855331](https://create.roblox.com/store/asset/9120855331) | Wood Drop Boards Falling To Floor 17 | 2.0 s | 0.03 s | 1.37 s | 0.01 s | -19 dB |

**bell** (its works ring out)

| Number | Name | File | Starts at | Length | Peak after | Raw loudness |
|---|---|---|---|---|---|---|
| [9116470868](https://create.roblox.com/store/asset/9116470868) | Mantle Clock 28 | 2.5 s | 0.34 s | 0.78 s | 0.05 s | -21 dB |
| [9116470119](https://create.roblox.com/store/asset/9116470119) | Mantle Clock 19 | 2.3 s | 0.13 s | 0.27 s | 0.01 s | -21 dB |
| [9116470793](https://create.roblox.com/store/asset/9116470793) | Mantle Clock 26 | 2.5 s | 1.15 s | 0.35 s | 0.05 s | -22 dB |
| [9117040151](https://create.roblox.com/store/asset/9117040151) | Music Box Soft Sustained Scraping 1 | 4.4 s | 0.24 s | 0.36 s | 0.03 s | -21 dB |
| [9113421788](https://create.roblox.com/store/asset/9113421788) | Bell Rings 5 | 2.8 s | 0.17 s | 0.68 s | 0.01 s | -25 dB |

**spring** (a spring jumps out)

| Number | Name | File | Starts at | Length | Peak after | Raw loudness |
|---|---|---|---|---|---|---|
| [9116801211](https://create.roblox.com/store/asset/9116801211) | Metal Ronk Ring Stretch Of Pull Cord Wire 4 | 4.3 s | 0.54 s | 0.96 s | 0.05 s | -17 dB |

**teeth** (the trap is set)

| Number | Name | File | Starts at | Length | Peak after | Raw loudness |
|---|---|---|---|---|---|---|
| [9116785204](https://create.roblox.com/store/asset/9116785204) | Metal Ratchet Small Ratchet Clicks 13 | 0.8 s | 0.10 s | 0.30 s | 0.00 s | -30 dB |
| [9116785580](https://create.roblox.com/store/asset/9116785580) | Metal Ratchet Small Ratchet Clicks 15 | 2.8 s | 1.16 s | 0.29 s | 0.05 s | -25 dB |
| [9116785580](https://create.roblox.com/store/asset/9116785580) | Metal Ratchet Small Ratchet Clicks 15 | 2.8 s | 1.94 s | 0.46 s | 0.05 s | -25 dB |
| [9116784861](https://create.roblox.com/store/asset/9116784861) | Metal Ratchet Small Ratchet Clicks 9 | 3.0 s | 0.37 s | 0.28 s | 0.04 s | -29 dB |

**snap** (the trap's spring)

| Number | Name | File | Starts at | Length | Peak after | Raw loudness |
|---|---|---|---|---|---|---|
| [9114001863](https://create.roblox.com/store/asset/9114001863) | Crossbow Fire 20 | 0.9 s | 0.02 s | 0.33 s | 0.02 s | -19 dB |
| [9114001801](https://create.roblox.com/store/asset/9114001801) | Crossbow Fire 21 | 0.8 s | 0.01 s | 0.29 s | 0.02 s | -20 dB |
| [9114001273](https://create.roblox.com/store/asset/9114001273) | Crossbow Fire 9 | 0.8 s | 0.02 s | 0.28 s | 0.00 s | -18 dB |
| [9114001365](https://create.roblox.com/store/asset/9114001365) | Crossbow Fire 13 | 0.8 s | 0.02 s | 0.28 s | 0.01 s | -17 dB |

**jaw** (the trap's bar)

| Number | Name | File | Starts at | Length | Peak after | Raw loudness |
|---|---|---|---|---|---|---|
| [9116723007](https://create.roblox.com/store/asset/9116723007) | Metal Latches 5 | 1.4 s | 0.00 s | 0.40 s | 0.00 s | -18 dB |
| [9116722683](https://create.roblox.com/store/asset/9116722683) | Metal Latches 2 | 1.5 s | 0.00 s | 0.42 s | 0.01 s | -18 dB |
| [9116722545](https://create.roblox.com/store/asset/9116722545) | Metal Latches 1 | 1.6 s | 0.00 s | 0.50 s | 0.01 s | -18 dB |
| [9116722865](https://create.roblox.com/store/asset/9116722865) | Metal Latches 4 | 1.6 s | 0.00 s | 0.50 s | 0.00 s | -16 dB |

**lever** (the lever comes down)

| Number | Name | File | Starts at | Length | Peak after | Raw loudness |
|---|---|---|---|---|---|---|
| [9116260154](https://create.roblox.com/store/asset/9116260154) | Lever Two Large Metal Pulls 2 | 0.9 s | 0.06 s | 0.49 s | 0.08 s | -20 dB |
| [9116259834](https://create.roblox.com/store/asset/9116259834) | Lever Two Large Metal Pulls 1 | 1.1 s | 0.03 s | 0.47 s | 0.08 s | -20 dB |
| [9116260150](https://create.roblox.com/store/asset/9116260150) | Lever Two Large Metal Pulls 3 | 1.5 s | 0.05 s | 0.45 s | 0.08 s | -17 dB |

**clunk** (wooden works answer)

| Number | Name | File | Starts at | Length | Peak after | Raw loudness |
|---|---|---|---|---|---|---|
| [9120874316](https://create.roblox.com/store/asset/9120874316) | Wooden Mechanism Jerks Squeaks 6 | 0.6 s | 0.02 s | 0.33 s | 0.00 s | -26 dB |
| [9120874804](https://create.roblox.com/store/asset/9120874804) | Wooden Mechanism Jerks Squeaks 11 | 0.8 s | 0.02 s | 0.48 s | 0.05 s | -24 dB |
| [9120875310](https://create.roblox.com/store/asset/9120875310) | Wooden Mechanism Jerks Squeaks 19 | 1.3 s | 0.01 s | 0.39 s | 0.01 s | -23 dB |
| [9120874180](https://create.roblox.com/store/asset/9120874180) | Wooden Mechanism Jerks Squeaks 2 | 0.7 s | 0.03 s | 0.35 s | 0.00 s | -23 dB |

**whirr** (yarn runs over its wheel)

| Number | Name | File | Starts at | Length | Peak after | Raw loudness |
|---|---|---|---|---|---|---|
| [9114452629](https://create.roblox.com/store/asset/9114452629) | Fishing Reel 6 | 1.3 s | 0.84 s | 0.34 s | 0.15 s | -29 dB |
| [9114451733](https://create.roblox.com/store/asset/9114451733) | Fishing Reel 5 | 0.5 s | 0.06 s | 0.43 s | 0.15 s | -12 dB |
| [9114449412](https://create.roblox.com/store/asset/9114449412) | Fishing Reel 19 | 1.7 s | 0.74 s | 0.86 s | 0.15 s | -20 dB |

**ratchet** (the gate is wound up)

| Number | Name | File | Starts at | Length | Peak after | Raw loudness |
|---|---|---|---|---|---|---|
| [9120956561](https://create.roblox.com/store/asset/9120956561) | Wood Ratchet 9 | 4.7 s | 0.94 s | 3.16 s | 0.20 s | -20 dB |
| [9126260880](https://create.roblox.com/store/asset/9126260880) | Wooden Ratchet Clicking Bursts Squeaking Whe | 6.4 s | 2.93 s | 2.57 s | 0.20 s | -20 dB |
| [9120955609](https://create.roblox.com/store/asset/9120955609) | Wood Ratchet 4 | 4.1 s | 1.67 s | 1.93 s | 0.06 s | -25 dB |
| [9126260828](https://create.roblox.com/store/asset/9126260828) | Wooden Ratchet Clicking Bursts Squeaking Whe | 2.8 s | 0.40 s | 2.20 s | 0.20 s | -23 dB |

**sink** (the gate sinks)

| Number | Name | File | Starts at | Length | Peak after | Raw loudness |
|---|---|---|---|---|---|---|
| [9120956280](https://create.roblox.com/store/asset/9120956280) | Wood Ratchet 7 | 2.4 s | 0.47 s | 1.63 s | 0.20 s | -24 dB |
| [9126260880](https://create.roblox.com/store/asset/9126260880) | Wooden Ratchet Clicking Bursts Squeaking Whe | 6.4 s | 0.43 s | 1.17 s | 0.20 s | -21 dB |

**chip** (a button)

| Number | Name | File | Starts at | Length | Peak after | Raw loudness |
|---|---|---|---|---|---|---|
| [9114126100](https://create.roblox.com/store/asset/9114126100) | Dominoes Smack 11 | 0.4 s | 0.00 s | 0.25 s | 0.01 s | -18 dB |
| [9114126099](https://create.roblox.com/store/asset/9114126099) | Dominoes Smack 10 | 0.5 s | 0.03 s | 0.27 s | 0.00 s | -20 dB |
| [9114126195](https://create.roblox.com/store/asset/9114126195) | Dominoes Smack 12 | 0.4 s | 0.00 s | 0.25 s | 0.00 s | -19 dB |
| [9114126420](https://create.roblox.com/store/asset/9114126420) | Dominoes Smack 16 | 0.3 s | 0.00 s | 0.25 s | 0.02 s | -26 dB |
| [9114126496](https://create.roblox.com/store/asset/9114126496) | Dominoes Smack 18 | 0.3 s | 0.00 s | 0.22 s | 0.00 s | -30 dB |
| [9114551884](https://create.roblox.com/store/asset/9114551884) | Gambling Chips 1 | 0.8 s | 0.04 s | 0.26 s | 0.01 s | -28 dB |

**jingle** (a small treasure)

| Number | Name | File | Starts at | Length | Peak after | Raw loudness |
|---|---|---|---|---|---|---|
| [9116170262](https://create.roblox.com/store/asset/9116170262) | Keys Grab Set Down 3 | 1.6 s | 0.00 s | 0.40 s | 0.02 s | -25 dB |
| [9116174828](https://create.roblox.com/store/asset/9116174828) | Keys Grab Set Down 24 | 0.9 s | 0.00 s | 0.50 s | 0.07 s | -28 dB |
| [9116170453](https://create.roblox.com/store/asset/9116170453) | Keys Grab Set Down 6 | 1.6 s | 0.35 s | 0.35 s | 0.08 s | -33 dB |

**cloth** (wool and arms)

| Number | Name | File | Starts at | Length | Peak after | Raw loudness |
|---|---|---|---|---|---|---|
| [9113819586](https://create.roblox.com/store/asset/9113819586) | Cloth Flap 11 | 0.5 s | 0.03 s | 0.27 s | 0.02 s | -14 dB |
| [9113820124](https://create.roblox.com/store/asset/9113820124) | Cloth Flap 20 | 0.6 s | 0.03 s | 0.29 s | 0.02 s | -14 dB |
| [9113819689](https://create.roblox.com/store/asset/9113819689) | Cloth Flap 12 | 0.6 s | 0.04 s | 0.28 s | 0.04 s | -17 dB |
| [9113819607](https://create.roblox.com/store/asset/9113819607) | Cloth Flap 9 | 0.5 s | 0.03 s | 0.25 s | 0.02 s | -18 dB |

**rustle** (she holds on)

| Number | Name | File | Starts at | Length | Peak after | Raw loudness |
|---|---|---|---|---|---|---|
| [9113823418](https://create.roblox.com/store/asset/9113823418) | Cloth Movement 13 | 1.1 s | 0.27 s | 0.48 s | 0.10 s | -28 dB |
| [9113824230](https://create.roblox.com/store/asset/9113824230) | Cloth Movement 24 | 0.9 s | 0.30 s | 0.60 s | 0.10 s | -31 dB |
| [9113823112](https://create.roblox.com/store/asset/9113823112) | Cloth Movement 6 | 0.9 s | 0.20 s | 0.30 s | 0.02 s | -27 dB |

**pour** (buttons run into the jar)

| Number | Name | File | Starts at | Length | Peak after | Raw loudness |
|---|---|---|---|---|---|---|
| [9119034358](https://create.roblox.com/store/asset/9119034358) | Shaker Pod South American Instrument 4 | 1.1 s | 0.43 s | 0.52 s | 0.06 s | -19 dB |
| [9119034605](https://create.roblox.com/store/asset/9119034605) | Shaker Pod South American Instrument 6 | 0.9 s | 0.15 s | 0.60 s | 0.12 s | -22 dB |
| [9119034593](https://create.roblox.com/store/asset/9119034593) | Shaker Pod South American Instrument 5 | 1.2 s | 0.41 s | 0.54 s | 0.12 s | -22 dB |
| [9117268552](https://create.roblox.com/store/asset/9117268552) | Pebbles Movement 3 | 0.8 s | 0.04 s | 0.66 s | 0.07 s | -29 dB |
| [9114768379](https://create.roblox.com/store/asset/9114768379) | Handling Stones 10 | 1.1 s | 0.00 s | 0.65 s | 0.01 s | -25 dB |

**strings** (caught)

| Number | Name | File | Starts at | Length | Peak after | Raw loudness |
|---|---|---|---|---|---|---|
| [9117323317](https://create.roblox.com/store/asset/9117323317) | Piano Strings Attack 6 | 3.4 s | 0.19 s | 1.11 s | 0.05 s | -15 dB |
| [9117323053](https://create.roblox.com/store/asset/9117323053) | Piano Strings Attack 2 | 1.5 s | 0.08 s | 1.02 s | 0.05 s | -13 dB |
| [9117323019](https://create.roblox.com/store/asset/9117323019) | Piano Strings Attack 1 | 2.6 s | 0.10 s | 1.20 s | 0.05 s | -15 dB |
| [9117323316](https://create.roblox.com/store/asset/9117323316) | Piano Strings Attack 5 | 2.6 s | 0.10 s | 1.20 s | 0.05 s | -10 dB |
| [9117323076](https://create.roblox.com/store/asset/9117323076) | Piano Strings Attack 3 | 3.6 s | 0.16 s | 1.14 s | 0.05 s | -16 dB |

**deep** (the floor under it)

| Number | Name | File | Starts at | Length | Peak after | Raw loudness |
|---|---|---|---|---|---|---|
| [9125484367](https://create.roblox.com/store/asset/9125484367) | Deep Hits Big Reverberant Booms Rumbling Tai | 4.4 s | 0.01 s | 1.79 s | 0.09 s | -10 dB |
| [9125484743](https://create.roblox.com/store/asset/9125484743) | Deep Hits Big Reverberant Booms Rumbling Tai | 5.3 s | 0.01 s | 1.79 s | 0.10 s | -7 dB |
| [9125484700](https://create.roblox.com/store/asset/9125484700) | Deep Hits Big Reverberant Booms Rumbling Tai | 4.4 s | 0.03 s | 1.77 s | 0.10 s | -6 dB |

**low** (the pulse when a doll is near)

| Number | Name | File | Starts at | Length | Peak after | Raw loudness |
|---|---|---|---|---|---|---|
| [9119879867](https://create.roblox.com/store/asset/9119879867) | Synth Whomps 9 | 0.9 s | 0.01 s | 0.59 s | 0.04 s | -18 dB |
| [9119882039](https://create.roblox.com/store/asset/9119882039) | Synth Whomps 38 | 0.9 s | 0.03 s | 0.57 s | 0.10 s | -17 dB |
| [9119883471](https://create.roblox.com/store/asset/9119883471) | Synth Whomps 57 | 0.9 s | 0.01 s | 0.59 s | 0.05 s | -19 dB |

**press** (felt under a finger)

| Number | Name | File | Starts at | Length | Peak after | Raw loudness |
|---|---|---|---|---|---|---|
| [9120880067](https://create.roblox.com/store/asset/9120880067) | Wood Grab Muted Thuds 15 | 1.2 s | 0.00 s | 0.25 s | 0.01 s | -30 dB |
| [9120880314](https://create.roblox.com/store/asset/9120880314) | Wood Grab Muted Thuds 17 | 0.7 s | 0.00 s | 0.25 s | 0.00 s | -31 dB |
| [9120880810](https://create.roblox.com/store/asset/9120880810) | Wood Grab Muted Thuds 24 | 0.9 s | 0.00 s | 0.25 s | 0.01 s | -27 dB |
| [9120880071](https://create.roblox.com/store/asset/9120880071) | Wood Grab Muted Thuds 13 | 2.0 s | 0.00 s | 0.25 s | 0.00 s | -30 dB |

**click** (a small switch)

| Number | Name | File | Starts at | Length | Peak after | Raw loudness |
|---|---|---|---|---|---|---|
| [9119719754](https://create.roblox.com/store/asset/9119719754) | Switches Big And Small Clicks 14 | 0.5 s | 0.08 s | 0.22 s | 0.02 s | -21 dB |
| [9119719267](https://create.roblox.com/store/asset/9119719267) | Switches Big And Small Clicks 9 | 0.8 s | 0.15 s | 0.23 s | 0.02 s | -19 dB |
| [9119719266](https://create.roblox.com/store/asset/9119719266) | Switches Big And Small Clicks 7 | 1.1 s | 0.19 s | 0.26 s | 0.02 s | -17 dB |
| [9119719009](https://create.roblox.com/store/asset/9119719009) | Switches Big And Small Clicks 2 | 1.3 s | 0.08 s | 0.30 s | 0.02 s | -20 dB |

**tape** (tape comes off the roll)

| Number | Name | File | Starts at | Length | Peak after | Raw loudness |
|---|---|---|---|---|---|---|
| [9113836687](https://create.roblox.com/store/asset/9113836687) | Cloth Rip Zippy 7 | 0.2 s | 0.00 s | 0.15 s | 0.05 s | -18 dB |
| [9113836714](https://create.roblox.com/store/asset/9113836714) | Cloth Rip Zippy 8 | 1.0 s | 0.00 s | 0.45 s | 0.08 s | -17 dB |
| [9113836182](https://create.roblox.com/store/asset/9113836182) | Cloth Rip Zippy 2 | 1.0 s | 0.25 s | 0.45 s | 0.08 s | -20 dB |

**timber** (the house settles)

| Number | Name | File | Starts at | Length | Peak after | Raw loudness |
|---|---|---|---|---|---|---|
| [9114837030](https://create.roblox.com/store/asset/9114837030) | House Creaks 12 | 6.3 s | 0.39 s | 1.36 s | 0.40 s | -28 dB |
| [9114837030](https://create.roblox.com/store/asset/9114837030) | House Creaks 12 | 6.3 s | 2.01 s | 1.29 s | 0.00 s | -29 dB |
| [9114837030](https://create.roblox.com/store/asset/9114837030) | House Creaks 12 | 6.3 s | 3.62 s | 0.88 s | 0.40 s | -27 dB |
| [9114836811](https://create.roblox.com/store/asset/9114836811) | House Creaks 9 | 4.5 s | 0.96 s | 1.94 s | 0.11 s | -24 dB |
| [9114838018](https://create.roblox.com/store/asset/9114838018) | House Creaks 8 | 3.7 s | 0.54 s | 1.96 s | 0.40 s | -31 dB |
| [9114836915](https://create.roblox.com/store/asset/9114836915) | House Creaks 10 | 6.5 s | 1.14 s | 3.16 s | 0.40 s | -28 dB |

**floor** (a board gives)

| Number | Name | File | Starts at | Length | Peak after | Raw loudness |
|---|---|---|---|---|---|---|
| [9120835184](https://create.roblox.com/store/asset/9120835184) | Wood Creaks 33 | 3.7 s | 0.75 s | 0.25 s | 0.03 s | -30 dB |
| [9120835184](https://create.roblox.com/store/asset/9120835184) | Wood Creaks 33 | 3.7 s | 1.08 s | 0.48 s | 0.07 s | -29 dB |
| [9120835184](https://create.roblox.com/store/asset/9120835184) | Wood Creaks 33 | 3.7 s | 1.60 s | 0.32 s | 0.09 s | -28 dB |
| [9120835184](https://create.roblox.com/store/asset/9120835184) | Wood Creaks 33 | 3.7 s | 2.21 s | 0.54 s | 0.08 s | -28 dB |
| [9120835433](https://create.roblox.com/store/asset/9120835433) | Wood Creaks 37 | 7.6 s | 4.46 s | 0.29 s | 0.02 s | -31 dB |

**gust** (wind at a window)

| Number | Name | File | Starts at | Length | Peak after | Raw loudness |
|---|---|---|---|---|---|---|
| [9116432106](https://create.roblox.com/store/asset/9116432106) | Magic Wind Airy Whooshy Wind 4 | 7.8 s | 4.92 s | 2.38 s | 0.66 s | -29 dB |
| [9116431856](https://create.roblox.com/store/asset/9116431856) | Magic Wind Airy Whooshy Wind 2 | 6.6 s | 0.71 s | 3.19 s | 0.46 s | -20 dB |
| [9114229142](https://create.roblox.com/store/asset/9114229142) | Eerie Wind Distant Airy Swells 1 | 6.5 s | 1.00 s | 4.80 s | 1.20 s | -29 dB |
| [9116432084](https://create.roblox.com/store/asset/9116432084) | Magic Wind Airy Whooshy Wind 3 | 5.5 s | 1.20 s | 2.10 s | 1.20 s | -30 dB |

**pane** (a loose window)

| Number | Name | File | Starts at | Length | Peak after | Raw loudness |
|---|---|---|---|---|---|---|
| [9120764684](https://create.roblox.com/store/asset/9120764684) | Window Rattle 49 | 4.0 s | 0.74 s | 0.51 s | 0.04 s | -19 dB |
| [9120763470](https://create.roblox.com/store/asset/9120763470) | Window Rattle 31 | 4.6 s | 1.13 s | 0.97 s | 0.04 s | -20 dB |
| [9120764684](https://create.roblox.com/store/asset/9120764684) | Window Rattle 49 | 4.0 s | 2.37 s | 0.58 s | 0.04 s | -25 dB |

**owl** (far outside)

| Number | Name | File | Starts at | Length | Peak after | Raw loudness |
|---|---|---|---|---|---|---|
| [9117181273](https://create.roblox.com/store/asset/9117181273) | Owl Hooting Reverberant Dry Several 2 | 8.8 s | 1.57 s | 1.43 s | 0.50 s | -25 dB |
| [9117181271](https://create.roblox.com/store/asset/9117181271) | Owl Hooting Reverberant Dry Several 3 | 8.0 s | 1.45 s | 1.55 s | 0.50 s | -25 dB |

**notes** (one real music box, played note by note)

The pitch was measured too. The box is in tune with itself, so finds and stars can climb one chord: E5, G sharp 5, B5, E6, G sharp 6, B6.

| Number | Name | Note | Pitch | Starts at | Length | Raw loudness |
|---|---|---|---|---|---|---|
| [9117043643](https://create.roblox.com/store/asset/9117043643) | Music Box Swan Lake Single Notes 18 | D sharp 5 (`noteD5`) | 622 Hz | 0.69 s | 2.58 s | -19 dB |
| [9117042664](https://create.roblox.com/store/asset/9117042664) | Music Box Swan Lake Single Notes 7 | E5 (`noteE5`) | 659 Hz | 0.80 s | 2.59 s | -22 dB |
| [9117041276](https://create.roblox.com/store/asset/9117041276) | Music Box Swan Lake Single Notes 12 | G sharp 5 (`noteG5`) | 829 Hz | 0.58 s | 2.58 s | -18 dB |
| [9117043866](https://create.roblox.com/store/asset/9117043866) | Music Box Swan Lake Single Notes 20 | B5 (`noteB5`) | 990 Hz | 0.58 s | 2.59 s | -15 dB |
| [9117043076](https://create.roblox.com/store/asset/9117043076) | Music Box Swan Lake Single Notes 10 | D sharp 6 (`noteD6`) | 1251 Hz | 1.33 s | 2.59 s | -15 dB |
| [9117042974](https://create.roblox.com/store/asset/9117042974) | Music Box Swan Lake Single Notes 8 | E6 (`noteE6`) | 1325 Hz | 0.36 s | 2.58 s | -18 dB |
| [9117042460](https://create.roblox.com/store/asset/9117042460) | Music Box Swan Lake Single Notes 6 | G sharp 6 (`noteG6`) | 1661 Hz | 0.70 s | 2.59 s | -16 dB |
| [9117043411](https://create.roblox.com/store/asset/9117043411) | Music Box Swan Lake Single Notes 15 | B6 (`noteB6`) | 1981 Hz | 0.62 s | 2.59 s | -12 dB |
| [9117040764](https://create.roblox.com/store/asset/9117040764) | Music Box Swan Lake Single Notes 6 | D sharp 7 (`noteD7`) | 2492 Hz | 0.74 s | 2.59 s | -12 dB |

## Test it again

`python lab/playtest.py the-way-you-came --routes lab/routes/twyc-sound --seconds 170 --out lab/out/twyc-sound` plays every sound once in the hidden window and logs which files loaded and how long each took to be heard. On 2026-12-23: all 173 sounds loaded 2.5 s after the start, every sound was heard within 0.12 s of being asked for, most within 0.02 s. The test window runs at 15 frames per second, so it cannot tell anything shorter than 0.07 s apart for sure.
