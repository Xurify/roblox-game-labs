# What the owner's playtests taught us

Read this before you build or change anything a player sees. Every line cost a round with the owner on 2026-12-23 and 2026-12-24.
Keep it short: add a lesson only when a real person ran into it, and take one out when a check finds it by itself.

| Rule | What went wrong | How to check |
|---|---|---|
| Prompts live in one fixed place on the screen, small and flat. No signs hanging in the world, no key tags on buttons | Prompts floated about and covered what you looked at; a brass "E" tag was hated everywhere it came up | Play one round and look at every picture for a sign that is not in its place |
| Nothing important happens by itself. The player gets on, lets kids in, drives off | The bus drove with nobody at the wheel, kids walked in without a yes | A spec: with no input for 60 s, nobody has boarded and nothing has moved |
| The world is solid, up to its edge | Walking through houses, falling off the map, taking things through the wall of the bus | A walker that pushes into every wall; the reach of a prompt is tested against walls |
| Two faces never share one plane | Door frames and signs flickered | Look for parts whose faces lie closer than 0.01 studs over each other |
| In a ViewportFrame nothing changes its size | The small pictures of the animals flickered when they blinked | No blinking and no squash in portraits |
| Cute faces: small black bead eyes, one light in them, small mouth, thin short brows. No whites, no teeth, no lashes that stick out, no moustache | Parents, kids and Marge looked eerie | Close-up pictures of every face. Whites are only for somebody who should be eerie |
| Soft shapes: no rows of small hard points or scales, no combs, no wood grain on a face, no eye patterns | The moth kid gave goosebumps | Look at the close-up and ask: could this be teeth, seeds or bones? |
| Parents are the same animal as their kids | They were not | A spec over all homes |
| A loading screen moves and shows how far it is | Half a minute of still picture looked like a crash | Time the start; print how long each part took |
| Words on the screen say what to do, in as few words as possible | "What box?" Riddles, jokes and radio lines nobody understood | Give the text to somebody who has not seen the game |
| A next step is true at every moment | "Get back inside the bus" while kids were still waiting at the door | A spec for each state, also the ones in between |

How we test without a person: `lab/playtest.py` plays in a Studio on a hidden desktop. It cannot feel the mouse and it cannot hear.
Which outside tools are worth using: [roblox-tools.md](roblox-tools.md).
