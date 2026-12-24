# Sounds

Every sound is a real recording from Roblox's own library, creator **ProSoundEffects**. The three pieces of music are licensed music (APM). Nothing is generated. All 144 numbers live in `src/client/Sound.luau`; a spec checks that each has a line here and stands nowhere else.

114 numbers come from our horror game, where names and loudness were checked. The other 30 (marked new) were looked up on Roblox and measured in the hidden test window on 2026-12-23. **Nobody has listened to the new ones yet**: they were picked by name and waveform, so the first listen matters.

**To swap one:** open `https://create.roblox.com/store/asset/<number>`, listen, and name the number.

## What you hear, and what it is made of

| Moment | Name in the code | Made of |
|---|---|---|
| your step on boards | `foot` | foot, plank |
| your step on a rug | `rug` | rug |
| a step of your relatives | `others` | plank |
| a door opens | `open` | bolt, hinge |
| a door slams | `slam` | door, bolt, deep |
| a candle or lantern is lit | `light` | press, blow |
| a candle or lantern goes out | `blow` | blow |
| the fire goes out | `douse` | blow, rustle |
| the rocking chair, the rocking horse | `rock` | wicker, timber |
| a cupboard opens | `doors` | groan, crack, pan |
| a trunk opens | `lid` | groan, body |
| a cupboard or trunk shuts | `shut` | door, plank |
| a blanket is pulled off | `sheet` | whump, drag |
| a picture is turned round | `turn` | scrape, plank |
| one note on the piano | `piano` | piano |
| the clock strikes | `clock` | chime, tick |
| books fall off the shelf | `books` | bag, pages, body |
| the flour sack tips over | `flour` | bag, drag |
| the bell on the door | `bell` | sleigh |
| the music box | `musicbox` | windup, noteE5, noteG5, noteB5, noteD6 |
| the jack-in-the-box | `jack` | spring, body, giggle |
| something is picked up | `lift` | scrape, rustle |
| something is thrown | `throw` | whump |
| a chair or vase lands | `crash` | thump |
| the doll lands | `soft` | body |
| the ball bounces | `bounce` | bounce |
| a board creaks | `creak` | floor, timber |
| a step in the flour | `print` | rug |
| breath on a window | `breath` | gasp |
| you get a strong fright | `boo` | strings, deep |
| you get a weak one | `uneasy` | low, strings |
| somebody gasps | `gasp` | gasp |
| a lantern falls | `lantern` | crack, bell |
| your heart after a fright | `heart` | low |
| you gave a strong fright | `got` | noteE5, noteB5, noteE6 |
| you gave a weak one | `weak` | noteD5 |
| somebody runs out of the front door | `run` | door, gust |
| wind and an old house, now and then | `windy` | gust, pane, timber |
| a button | `press` | press, click |
| the mouse is on a button, a setting moves | `touch` | tick |
| the key turns in the lock | `key` | press, bolt |
| a board comes down on its ropes | `knock` | plank, timber |
| a window lights up on the score | `window` | press, blow |
| the line round a thing is closed: it was quiet long enough | `closed` | rustle, noteE5 |
| one of them looks at it; at the end: they see each other | `look` | noteB5 |
| the front of the house swings on its hinges | `swing` | groan, hinge |
| the front or the front door falls shut | `clap` | door, deep |
| a hand on the window pane | `palm` | body, pane |
| the hand wipes the fog away | `wipe` | drag |
| snow and leaves pour through the house | `pour` | gust, rustle |
| you land in the leaves | `heap` | bag, rustle |
| the last seconds | `time` | tick |
| the end | `over` | chime, noteG5, noteB5, noteD6, noteG6 |

## Long ones

| Where | Number | Name | Level |
|---|---|---|---|
| title | 9044807803 | Wind-Up Birdsong | x0.5 |
| while you play, very low | 9040115499 | Transparencies 3 | x0.34 |
| the end | 1837383236 | Hear You Singing | x0.55 |
| outside: crickets, nearly gone in the snow | 9112764558 | Crickets Night 2 | x2.2 |
| fireplace (not used yet) | 9112780193 | Fireplace Constant Burning Flame 1 | x4 |

## Takes

Start and length in seconds: the part of the file that is used. Level: the factor that makes all takes equally loud.

| Takes | Number | Name | Start | Length | Level | |
|---|---|---|---|---|---|---|
| foot | 9114523345 | Foot Stomp 3 | 0.00 | 0.30 | x2.63 |  |
| foot | 9114523358 | Foot Stomp 4 | 0.00 | 0.30 | x2.40 |  |
| foot | 9114523629 | Foot Stomp 7 | 0.00 | 0.30 | x2.48 |  |
| foot | 9114523161 | Foot Stomp 1 | 0.00 | 0.30 | x1.61 |  |
| foot | 9114523351 | Foot Stomp 2 | 0.00 | 0.30 | x3.22 |  |
| foot | 9114523612 | Foot Stomp 6 | 0.00 | 0.30 | x1.52 |  |
| foot | 9114523636 | Foot Stomp 5 | 0.00 | 0.30 | x1.34 |  |
| plank | 9120910993 | Wood Impacts 1X2 Planks Hitting Floor 12 | 0.00 | 0.30 | x2.07 |  |
| plank | 9120910010 | Wood Impacts 1X2 Planks Hitting Floor 3 | 0.00 | 0.30 | x1.59 |  |
| plank | 9120910658 | Wood Impacts 1X2 Planks Hitting Floor 7 | 0.00 | 0.30 | x2.19 |  |
| plank | 9120911163 | Wood Impacts 1X2 Planks Hitting Floor 15 | 0.00 | 0.30 | x1.57 |  |
| plank | 9120910970 | Wood Impacts 1X2 Planks Hitting Floor 11 | 0.00 | 0.30 | x1.53 |  |
| rug | 9113315357 | Baseball Shoe Stomp Base Bag 10 | 0.55 | 0.25 | x5.51 |  |
| rug | 9113315380 | Baseball Shoe Stomp Base Bag 11 | 0.40 | 0.25 | x9.99 |  |
| rug | 9113314880 | Baseball Shoe Stomp Base Bag 6 | 0.67 | 0.28 | x13.00 |  |
| rug | 9113314711 | Baseball Shoe Stomp Base Bag 1 | 0.52 | 0.28 | x7.56 |  |
| rug | 9113314703 | Baseball Shoe Stomp Base Bag 2 | 0.57 | 0.28 | x6.36 |  |
| door | 9113283834 | Barn Doors 2 | 0.31 | 0.69 | x0.59 |  |
| door | 9113283836 | Barn Doors 3 | 0.27 | 0.63 | x0.63 |  |
| door | 9113283827 | Barn Doors 1 | 0.14 | 0.56 | x1.43 |  |
| hinge | 9120839010 | Wood Door Creak Squeak 2 | 0.63 | 1.02 | x4.75 |  |
| hinge | 9120839364 | Wood Door Creak Squeak 9 | 0.71 | 0.94 | x6.48 |  |
| hinge | 9120839599 | Wood Door Creak Squeak 11 | 1.33 | 0.67 | x7.64 |  |
| groan | 9126265063 | Wood Groan Creak Opening Wood Chest Coffin 2 | 0.04 | 0.82 | x1.99 |  |
| groan | 9126264414 | Wood Groan Creak Opening Wood Chest Coffin 2 | 0.38 | 0.27 | x1.97 |  |
| groan | 9126264174 | Wood Groan Creak Opening Wood Chest Coffin 1 | 0.03 | 0.27 | x1.18 |  |
| groan | 9120880880 | Wood Groan Creak Opening Wood Chest Coffin 1 | 0.04 | 0.27 | x2.61 |  |
| bolt | 9114539694 | Front Door Latch 2 | 1.71 | 0.26 | x1.06 |  |
| bolt | 9114539854 | Front Door Latch 5 | 1.79 | 0.26 | x1.17 |  |
| bolt | 9114539628 | Front Door Latch 1 | 1.83 | 0.27 | x1.61 |  |
| bolt | 9114539741 | Front Door Latch 3 | 1.85 | 0.23 | x1.13 |  |
| scrape | 9113776610 | Chair Scrape 2 | 0.12 | 0.38 | x1.04 |  |
| scrape | 9113776616 | Chair Scrape 1 | 0.15 | 0.43 | x0.56 |  |
| scrape | 9113776775 | Chair Scrape 3 | 0.08 | 0.67 | x0.55 |  |
| scrape | 9113597285 | Brush Scrub Rubbing On Wood Floor 5 | 0.74 | 0.56 | x0.95 |  |
| scrape | 9113597177 | Brush Scrub Rubbing On Wood Floor 3 | 0.75 | 0.55 | x0.80 |  |
| crack | 9120801590 | Wood Break 1 | 0.16 | 0.64 | x0.31 |  |
| crack | 9120802003 | Wood Break 6 | 0.05 | 0.45 | x0.71 |  |
| crack | 9126242477 | Wood Crate Smash Crunching Cracking Splinter | 0.19 | 0.76 | x0.41 |  |
| crack | 9126242455 | Wood Crate Smash Crunching Cracking Splinter | 0.29 | 0.46 | x0.67 |  |
| crack | 9126242263 | Wood Crate Smash Crunching Cracking Splinter | 0.36 | 0.29 | x1.54 |  |
| scatter (not used yet) | 9117974558 | Puppet Kick Wooden Pinocchio Hits 1 | 0.14 | 0.81 | x0.85 |  |
| scatter (not used yet) | 9117974639 | Puppet Kick Wooden Pinocchio Hits 2 | 0.01 | 0.61 | x0.90 |  |
| scatter (not used yet) | 9113559266 | Bowling Ping 2 | 0.88 | 0.97 | x0.34 |  |
| scatter (not used yet) | 9120855029 | Wood Drop Boards Falling To Floor 13 | 1.06 | 0.44 | x0.75 |  |
| scatter (not used yet) | 9120855225 | Wood Drop Boards Falling To Floor 16 | 0.03 | 0.92 | x0.69 |  |
| scatter (not used yet) | 9120855331 | Wood Drop Boards Falling To Floor 17 | 0.03 | 1.37 | x1.01 |  |
| bell | 9116470868 | Mantle Clock 28 | 0.34 | 0.78 | x1.42 |  |
| bell | 9116470119 | Mantle Clock 19 | 0.13 | 0.27 | x1.40 |  |
| bell | 9116470793 | Mantle Clock 26 | 1.15 | 0.35 | x1.55 |  |
| bell | 9117040151 | Music Box Soft Sustained Scraping 1 | 0.24 | 0.36 | x1.32 |  |
| bell | 9113421788 | Bell Rings 5 | 0.17 | 0.68 | x2.12 |  |
| windup | 9117044099 | Music Box Winding Up 4 | 0.45 | 0.55 | x5.69 |  |
| windup | 9117044349 | Music Box Winding Up 5 | 0.48 | 0.60 | x8.03 |  |
| windup | 9117044078 | Music Box Winding Up 3 | 0.37 | 0.61 | x8.03 |  |
| windup | 9114016851 | Cuckoo Clock 4 | 0.97 | 0.98 | x4.33 |  |
| windup | 9114016658 | Cuckoo Clock 1 | 0.74 | 0.68 | x3.64 |  |
| tick | 9117043852 | Music Box Winding Up 1 | 0.00 | 0.18 | x3.55 |  |
| tick | 9117044346 | Music Box Winding Up 6 | 0.00 | 0.22 | x7.54 |  |
| tick | 9117044083 | Music Box Winding Up 2 | 0.10 | 0.22 | x4.64 |  |
| cloth (not used yet) | 9113819586 | Cloth Flap 11 | 0.03 | 0.27 | x0.61 |  |
| cloth (not used yet) | 9113820124 | Cloth Flap 20 | 0.03 | 0.29 | x0.59 |  |
| cloth (not used yet) | 9113819689 | Cloth Flap 12 | 0.04 | 0.28 | x0.84 |  |
| cloth (not used yet) | 9113819607 | Cloth Flap 9 | 0.03 | 0.25 | x0.92 |  |
| rustle | 9113823418 | Cloth Movement 13 | 0.27 | 0.48 | x2.93 |  |
| rustle | 9113824230 | Cloth Movement 24 | 0.30 | 0.60 | x4.27 |  |
| rustle | 9113823112 | Cloth Movement 6 | 0.20 | 0.30 | x2.56 |  |
| strings | 9117323317 | Piano Strings Attack 6 | 0.19 | 1.11 | x0.64 |  |
| strings | 9117323053 | Piano Strings Attack 2 | 0.08 | 1.02 | x0.55 |  |
| strings | 9117323019 | Piano Strings Attack 1 | 0.10 | 1.20 | x0.67 |  |
| strings | 9117323316 | Piano Strings Attack 5 | 0.10 | 1.20 | x0.39 |  |
| strings | 9117323076 | Piano Strings Attack 3 | 0.16 | 1.14 | x0.77 |  |
| deep | 9125484367 | Deep Hits Big Reverberant Booms Rumbling Tai | 0.01 | 1.79 | x0.36 |  |
| deep | 9125484743 | Deep Hits Big Reverberant Booms Rumbling Tai | 0.01 | 1.79 | x0.26 |  |
| deep | 9125484700 | Deep Hits Big Reverberant Booms Rumbling Tai | 0.03 | 1.77 | x0.25 |  |
| low | 9119879867 | Synth Whomps 9 | 0.01 | 0.59 | x0.91 |  |
| low | 9119882039 | Synth Whomps 38 | 0.03 | 0.57 | x0.88 |  |
| low | 9119883471 | Synth Whomps 57 | 0.01 | 0.59 | x1.02 |  |
| press | 9120880067 | Wood Grab Muted Thuds 15 | 0.00 | 0.25 | x3.78 |  |
| press | 9120880314 | Wood Grab Muted Thuds 17 | 0.00 | 0.25 | x4.07 |  |
| press | 9120880810 | Wood Grab Muted Thuds 24 | 0.00 | 0.25 | x2.54 |  |
| press | 9120880071 | Wood Grab Muted Thuds 13 | 0.00 | 0.25 | x4.00 |  |
| click | 9119719754 | Switches Big And Small Clicks 14 | 0.08 | 0.22 | x1.42 |  |
| click | 9119719267 | Switches Big And Small Clicks 9 | 0.15 | 0.23 | x1.07 |  |
| click | 9119719266 | Switches Big And Small Clicks 7 | 0.19 | 0.26 | x0.84 |  |
| click | 9119719009 | Switches Big And Small Clicks 2 | 0.08 | 0.30 | x1.14 |  |
| timber | 9114837030 | House Creaks 12 | 0.39 | 1.36 | x3.00 |  |
| timber | 9114837030 | House Creaks 12 | 2.01 | 1.29 | x3.37 |  |
| timber | 9114837030 | House Creaks 12 | 3.62 | 0.88 | x2.66 |  |
| timber | 9114836811 | House Creaks 9 | 0.96 | 1.94 | x1.90 |  |
| timber | 9114838018 | House Creaks 8 | 0.54 | 1.96 | x4.28 |  |
| timber | 9114836915 | House Creaks 10 | 1.14 | 3.16 | x2.90 |  |
| floor | 9120835184 | Wood Creaks 33 | 0.75 | 0.25 | x3.92 |  |
| floor | 9120835184 | Wood Creaks 33 | 1.08 | 0.48 | x3.54 |  |
| floor | 9120835184 | Wood Creaks 33 | 1.60 | 0.32 | x3.17 |  |
| floor | 9120835184 | Wood Creaks 33 | 2.21 | 0.54 | x2.97 |  |
| floor | 9120835433 | Wood Creaks 37 | 4.46 | 0.29 | x4.43 |  |
| gust | 9116432106 | Magic Wind Airy Whooshy Wind 4 | 4.92 | 2.38 | x3.22 |  |
| gust | 9116431856 | Magic Wind Airy Whooshy Wind 2 | 0.71 | 3.19 | x1.27 |  |
| gust | 9114229142 | Eerie Wind Distant Airy Swells 1 | 1.00 | 4.80 | x3.40 |  |
| gust | 9116432084 | Magic Wind Airy Whooshy Wind 3 | 1.20 | 2.10 | x3.65 |  |
| pane | 9120764684 | Window Rattle 49 | 0.74 | 0.51 | x1.08 |  |
| pane | 9120763470 | Window Rattle 31 | 1.13 | 0.97 | x1.19 |  |
| pane | 9120764684 | Window Rattle 49 | 2.37 | 0.58 | x2.07 |  |
| owl (not used yet) | 9117181273 | Owl Hooting Reverberant Dry Several 2 | 1.57 | 1.43 | x2.05 |  |
| owl (not used yet) | 9117181271 | Owl Hooting Reverberant Dry Several 3 | 1.45 | 1.55 | x2.19 |  |
| spring | 9116801211 | Metal Ronk Ring Stretch Of Pull Cord Wire 4 | 0.54 | 0.96 | x0.82 |  |
| noteD5 | 9117043643 | Music Box Swan Lake Single Notes 18 | 0.69 | 2.58 | x1.07 |  |
| noteE5 | 9117042664 | Music Box Swan Lake Single Notes 7 | 0.80 | 2.59 | x1.51 |  |
| noteG5 | 9117041276 | Music Box Swan Lake Single Notes 12 | 0.58 | 2.58 | x0.90 |  |
| noteB5 | 9117043866 | Music Box Swan Lake Single Notes 20 | 0.58 | 2.59 | x0.65 |  |
| noteD6 | 9117043076 | Music Box Swan Lake Single Notes 10 | 1.33 | 2.59 | x0.69 |  |
| noteE6 | 9117042974 | Music Box Swan Lake Single Notes 8 | 0.36 | 2.58 | x0.98 |  |
| noteG6 | 9117042460 | Music Box Swan Lake Single Notes 6 | 0.70 | 2.59 | x0.73 |  |
| noteB6 (not used yet) | 9117043411 | Music Box Swan Lake Single Notes 15 | 0.62 | 2.59 | x0.46 |  |
| piano | 9117314551 | Piano Keys Impact 1 | 0.00 | 3.10 | x0.57 | new |
| piano | 9117314322 | Piano Keys 4 | 0.18 | 1.80 | x0.40 | new |
| piano | 9117325570 | Piano String Strum 2 | 0.24 | 2.20 | x0.37 | new |
| chime | 9114133612 | Door Chime Single Dings 1 | 0.08 | 3.60 | x1.71 | new |
| chime | 9114133632 | Door Chime Single Dings 2 | 0.25 | 2.60 | x1.45 | new |
| bounce | 9113337936 | Basketball Dribble Letting The Ball Bounce 1 | 0.88 | 0.40 | x0.34 | new |
| bounce | 9113337962 | Basketball Dribble Letting The Ball Bounce 2 | 4.99 | 0.35 | x0.37 | new |
| gasp | 9125573322 | Gasps Male Deep Breaths Fast Pants Frightene | 0.06 | 0.40 | x0.75 | new |
| gasp | 9125572450 | Gasps Male Deep Breaths Fast Pants Frightene | 0.08 | 0.55 | x0.67 | new |
| gasp | 9125572759 | Gasps Male Deep Breaths Fast Pants Frightene | 0.02 | 0.45 | x1.10 | new |
| gasp | 9125572950 | Gasps Male Deep Breaths Fast Pants Frightene | 0.25 | 0.45 | x1.30 | new |
| blow | 9113702967 | Candles Blow Out Airy Breath Exhale 1 | 0.02 | 0.45 | x4.80 | new |
| blow | 9113702955 | Candles Blow Out Airy Breath Exhale 2 | 0.02 | 0.42 | x3.64 | new |
| blow | 9120439676 | Vocal Blows 2 | 0.00 | 0.50 | x6.67 | new |
| wicker | 9120829478 | Wood Creak 1 | 0.04 | 0.90 | x1.00 | new |
| wicker | 9120829478 | Wood Creak 1 | 2.70 | 1.15 | x0.56 | new |
| wicker | 9120829478 | Wood Creak 1 | 1.40 | 1.00 | x1.00 | new |
| thump | 9126241463 | Wood Crash Interior Chair Dropping Concrete | 0.20 | 1.30 | x0.29 | new |
| thump | 9126241225 | Wood Crash Interior Chair Dropping Concrete | 0.09 | 0.80 | x0.38 | new |
| thump | 9126241164 | Wood Crash Interior Chair Dropping Concrete | 0.24 | 0.80 | x0.28 | new |
| thump | 9126241222 | Wood Crash Interior Chair Dropping Concrete | 0.20 | 1.40 | x0.36 | new |
| body | 9113481218 | Body Fall Wood 4 | 0.04 | 0.70 | x1.58 | new |
| body | 9113481976 | Body Fall Wood 4 | 0.40 | 0.50 | x1.22 | new |
| whump | 9113819689 | Cloth Flap 12 | 0.05 | 0.20 | x0.61 |  |
| whump | 9113820125 | Cloth Flap 19 | 0.05 | 0.20 | x0.73 | new |
| drag | 9119079222 | Shirt 4 | 0.00 | 1.50 | x2.00 | new |
| bag | 9113245457 | Bag Drop Slide 5 | 0.42 | 0.60 | x0.18 | new |
| pages | 9113549794 | Books No Paper 1 | 1.90 | 0.50 | x0.82 | new |
| sleigh | 9114826597 | Horse Harness Bells Small Metallic Ringing 2 | 0.70 | 1.60 | x1.14 | new |
| sleigh | 9114826444 | Horse Harness Bells Small Metallic Ringing 1 | 0.20 | 1.80 | x3.16 | new |
| pan | 9117197803 | Pan Drop Various Metal Pans Hit Wood Floor 6 | 1.28 | 1.00 | x0.18 | new |
| giggle | 9114571613 | Ghost Giggle Breathy Cu Creepy Possessed 10 | 0.34 | 1.10 | x2.55 | new |
| giggle | 9114571779 | Ghost Giggle Breathy Cu Creepy Possessed 13 | 0.38 | 0.90 | x3.33 | new |
