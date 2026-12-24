# Style: storybook (premium stylised)

**One line:** big-hearted enamel machines, built by hand and looked after for years, in a green valley that has grown over the giants that came before them.

## Shape language

- The base form is a **rounded box that swells in the middle**: no part has a flat silhouette edge longer than half its length.
- Bevels are wide on armour (0.25 to 0.5 units, one build cell is 2 units), thin on mechanics (0.05 to 0.1). The bevel size alone tells you whether something is armour or a working part.
- Every bevel is painted lighter than the face it borders, and every place where two parts meet is painted darker. The light is in the paint, so the shapes read in shadow and on a phone.
- Curved parts always sit in something: a collar, a ring, a leather gaiter. Nothing floats and nothing is pushed through a plate without a rim around the hole.

## Proportions of the player's Mecha

**No head, no eyes, no mouth. Enemies have faces, you have a person.** Where a robot has its head, your Mecha has a glass wheelhouse with a thick rounded roof, and you sit in it. The chest is a bowl, wider than it is tall, then a broad belt with a ball joint on each side, thighs that close around those balls, boots 1.4 times as wide as the shin. Lamps come in threes, never in pairs. From behind and far away it must read as: *a person in a cabin, shoulders, two boots*.

**Joints carry the weight.** Every limb hangs on something you can see: a steel ball in a brass cup at the shoulder and the hip, a brass hinge at the elbow and the knee. A joint is at least 60% as thick as the limb on it, and the armour above it overlaps it.

**One hero part.** When you wear many parts, the big arm keeps its full size and the guns on shoulders and back are drawn at 68%. The gun on the back stands on a turntable on the cabin roof, never in front of the glass. Forearms, gun boxes and the bib stay in your own colours, so only the shoulder and the gun show who they came from.

## Three levels of shape

| Level | Share of the surface | What it is |
|---|---|---|
| Big | 70% | Chest shell, shoulder domes, gauntlets, boots. One colour, no lines except one engraved line that follows the edge |
| Medium | 25% | Rims, collars, knee caps, straps, window frame, pack |
| Small | 5% | Rivets, vents, hoses, buckles. **Only within one hand's width of a joint, a window or a muzzle** |

The rule behind it: put medium chunks on one strong primary form, with uneven sizes instead of halves ([Warframe art guide](https://www.warframe.com/en/steamworkshop/basic-art-guide), which asks for a good overall silhouette first and a 2 to 1 balance inside each layer). The 70/25/5 split is our own choice.

## Materials

| Material | Where | How it is made |
|---|---|---|
| Enamel | Armour | SmoothPlastic, reflectance 0.05, takes the robot's paint |
| Brass | Rims, window frame, muzzles, knee rings | SmoothPlastic, reflectance 0.14, never painted |
| Blued steel | Joints, pistons, barrels | SmoothPlastic, reflectance 0.14, dark, never painted |
| Leather | Gaiters, straps, seat, bedroll | Matt, warm brown, never painted |
| Cream enamel | Second colour, about a fifth of the armour | SmoothPlastic |

A white area in a sculpt takes the paint. Colours that must not change live in a separate mesh (`...works` for metal, `...soft` for leather and cloth).

## Palette

| Colour | Value | Allowed on |
|---|---|---|
| Pale light | `#C4F0FF` | The outline of an arm you do not have yet |
| Marigold | `#FFBE2E` | The player's armour and nothing else in the world |
| Cream | `#F7EBCF` | Second colour of the player, stone in the world (greyer) |
| Brass | `#DE9634` | Fittings on every machine |
| Leather | `#8F5232` | Gaiters, straps |
| Blued steel | `#3E4A5C` | Joints |
| Lamp white | `#FFF6DE` | The player's work lamps |
| Cabin light | `#FFD696` | The light around the person who drives |
| Cobalt | `#426CAC` | Tinpot |
| Plum | `#825C98` | Fusebox |
| Ember | `#DE5830` | Potshot |
| Mint | `#5CC0A0` | Hailstone |
| Old gold | `#BC7C30` | Old Brass |
| Grass light, dark | `#9AC054`, `#629648` | Ground and foliage. The ground near the fight is the palest, calmest part of the picture |
| Stone | `#E3DAC2` to `#A89F8C` | Ruins, walls, the sleeping giant |
| Water | `#5FC4C9` | The pool only |
| Sky | `#4C9BE0` to `#DDF1F5` | |

The world stays green, cream and blue. Anything red, orange, yellow or purple is a machine or a flower smaller than a boot.

## The five foes

| Foe | Idea | Silhouette from far away | Legs | Small hand |
|---|---|---|---|---|
| Tinpot | An enamel cooking pot | One round belly, a lid for a head, handles for ears, a big gauge | Bell-shaped stove feet | A red oven glove with a coffee spout |
| Fusebox | A tall switch cabinet | A narrow upright box between two stacks of insulator discs | Two ribbed transformers | A plug with three pins |
| Potshot | A cast-iron stove | Wide at the bottom, no neck, a chimney, a glowing grate | Stovepipes with iron toes | A coal grab |
| Hailstone | A bird of prey | A wedge: wide swept collar, tiny waist, a beak | Knees that bend backwards, bare shanks, claws | A spread wing |
| Old Brass | A retired king | The widest and tallest: a bell of a body, a mantle, a crown | Breeches, boots, curled shoes | A fist around a sceptre |

Each foe's big arm belongs to the same idea, so a torn-off arm still tells you who it came from.

## The valley

- **One landmark:** a giant that sat down and fell asleep, water running out of its cupped hands into a pool. It is the brightest and the largest thing, north of the yard. The article behind this: the centre of interest is brighter and more detailed, the background calmer, and lines lead to it softly ([Composition in level design](https://gamedeveloper.com/design/composition-in-level-design)).
- **Foreground:** short pale grass with a worn path that leads north. Detail only at the feet of cover.
- **Middle:** ten or so big trees and two broken arms of other giants, in groups with gaps between them.
- **Background:** three layers of hills that get bluer and flatter, then real clouds.
- Cover is something you can name: a sleeping head, a boot, a hand that grips the ground, a knee with a tree growing through it, two arm casings, fingers, boulders. Each one is tilted, sunk into heaped earth and hung with ivy. None stands on a plinth.
- Grass and flowers grow in drifts at the way and at the edge. The fighting ground has only broad painted patches. Fences and birds the size of people show how big you are.

## Engine facts we rely on

- `DoubleSided` shows both faces of leaf cards ([Roblox: MeshPart](https://create.roblox.com/docs/reference/engine/classes/MeshPart)).
- Seen in our own test runs: a texture set by script hides the part's `Color` but still multiplies the painted corner colours. So only the world has textures (grass strokes, stone); a robot's paint must stay changeable and has none.
- Seen in our own test runs: one mesh may be at most 2048 studs wide, and very large meshes fail on their number of normals. The land is therefore made in quarters.
- Seen in our own test runs: a `Highlight` draws nothing on parts that are almost see-through. The missing arm is therefore one single skin, a faint fill plus a `ForceField` copy that lights up at the rim.
- Seen in our own test runs: polished metal reads better when a dark tree line and a bright sky are baked into it by the way each corner faces (`Craft.glaze`).
- About 6,000 triangles is the ceiling for one sculpt. The metalwork of Fusebox, the giant's open hand, its two arms and the gripping hand are a little over it.
