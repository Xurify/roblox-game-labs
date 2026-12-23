--!strict
-- What kinds of rooms there are and what stands in them. Sizes in studs: w along the wall, d away from it, h up.
export type Item = { w: number, d: number, h: number, lamp: boolean? }
export type Kind = {
	min: { number }, -- smallest size in cells, short side first
	max: { number }?,
	island: string?, -- stands in the middle; you walk round it
	wall: { string }, -- in order of importance
	floor: string,
	windows: number, -- chance per outside wall cell
	say: string, -- name used in lines about you
}

local Rooms = {}

Rooms.items = {
	sofa = { w = 7, d = 3.4, h = 3.3 },
	armchair = { w = 3.4, d = 3.4, h = 3.8 },
	fireplace = { w = 8, d = 2.4, h = 11 },
	sideboard = { w = 6, d = 2.2, h = 3.05, lamp = true },
	bookcase = { w = 5, d = 1.8, h = 8.6 },
	dresser = { w = 6, d = 2.2, h = 8.2 },
	stove = { w = 4.6, d = 2.8, h = 10 },
	sink = { w = 7, d = 2.6, h = 3.4 },
	bed = { w = 5.6, d = 8.4, h = 4.6 },
	nightstand = { w = 2.2, d = 2, h = 2.5, lamp = true },
	wardrobe = { w = 5, d = 2.4, h = 8.6 },
	crib = { w = 4.8, d = 2.8, h = 3.8 },
	toyhouse = { w = 4.2, d = 2.6, h = 5 },
	horse = { w = 4.2, d = 1.8, h = 3.8 },
	desk = { w = 6, d = 3, h = 3, lamp = true },
	chair = { w = 2.2, d = 2.2, h = 4.2 },
	piano = { w = 6, d = 2.8, h = 4.52, lamp = true },
	harp = { w = 3.4, d = 2, h = 6.6 },
	bathtub = { w = 6.8, d = 3.2, h = 2.6 },
	basin = { w = 2.8, d = 2, h = 6.4 },
	palm = { w = 3.2, d = 3.2, h = 7.4 },
	fern = { w = 2.6, d = 2.6, h = 4.2 },
	bench = { w = 6, d = 2, h = 2 },
	dressform = { w = 2.2, d = 2.2, h = 6 },
	sewing = { w = 4.4, d = 2.2, h = 3, lamp = true },
	coats = { w = 6, d = 1.7, h = 7.4 },
	trunk = { w = 4.4, d = 2.6, h = 2.5 },
	washtub = { w = 3.2, d = 3.2, h = 3.4 },
	shelves = { w = 5, d = 1.8, h = 8 },
	barrel = { w = 2.6, d = 2.6, h = 3.4 },
	covered = { w = 5.6, d = 3.6, h = 4.4 },
	coveredtall = { w = 2.4, d = 2.4, h = 6.3 },
	clock = { w = 2.4, d = 1.8, h = 8.8 },
	console = { w = 4.4, d = 1.8, h = 3.15, lamp = true },
	statue = { w = 2.2, d = 2.2, h = 6.8 },
	-- islands
	longtable = { w = 15, d = 9, h = 3 },
	roundtable = { w = 9, d = 9, h = 3 },
	worktable = { w = 9, d = 5, h = 3.2 },
	rugset = { w = 9, d = 7, h = 2 },
	linens = { w = 13, d = 7, h = 8 },
	plinth = { w = 5, d = 5, h = 7 },
	stacks = { w = 11, d = 4.2, h = 8.6 },
	planter = { w = 9, d = 5, h = 7 },
} :: { [string]: Item }

Rooms.kinds = {
	parlour = {
		min = { 3, 3 },
		island = "rugset",
		wall = { "fireplace", "sofa", "clock", "sideboard", "armchair", "bookcase" },
		floor = "boards",
		windows = 0.6,
		say = "the parlour",
	},
	dining = {
		min = { 3, 3 },
		island = "longtable",
		wall = { "dresser", "sideboard", "clock", "chair", "chair" },
		floor = "boards",
		windows = 0.6,
		say = "the dining room",
	},
	kitchen = {
		min = { 2, 3 },
		island = "worktable",
		wall = { "stove", "sink", "dresser", "barrel" },
		floor = "tiles",
		windows = 0.7,
		say = "the kitchen",
	},
	bedroom = {
		min = { 2, 3 },
		wall = { "bed", "nightstand", "wardrobe", "chair", "trunk" },
		floor = "boards",
		windows = 0.6,
		say = "the bedroom",
	},
	nursery = {
		min = { 2, 3 },
		wall = { "crib", "toyhouse", "horse", "nightstand", "wardrobe", "chair" },
		floor = "boards",
		windows = 0.6,
		say = "the nursery",
	},
	library = {
		min = { 3, 3 },
		island = "stacks",
		wall = { "bookcase", "bookcase", "desk", "bookcase", "armchair", "bookcase" },
		floor = "boards",
		windows = 0.3,
		say = "the library",
	},
	study = {
		min = { 2, 2 },
		wall = { "desk", "bookcase", "armchair", "clock" },
		floor = "boards",
		windows = 0.6,
		say = "the study",
	},
	bathroom = {
		min = { 2, 2 },
		max = { 3, 3 },
		wall = { "bathtub", "basin", "chair", "nightstand" },
		floor = "tiles",
		windows = 0.5,
		say = "the bathroom",
	},
	music = {
		min = { 3, 3 },
		island = "plinth",
		wall = { "piano", "harp", "chair", "chair", "chair", "sideboard" },
		floor = "boards",
		windows = 0.6,
		say = "the music room",
	},
	garden = {
		min = { 2, 3 },
		island = "planter",
		wall = { "palm", "fern", "bench", "palm", "fern" },
		floor = "tiles",
		windows = 1,
		say = "the winter garden",
	},
	sewing = {
		min = { 2, 2 },
		wall = { "sewing", "dressform", "dressform", "trunk", "dressform" },
		floor = "boards",
		windows = 0.5,
		say = "the sewing room",
	},
	cloakroom = {
		min = { 2, 2 },
		max = { 3, 4 },
		wall = { "coats", "coats", "bench", "coats", "trunk" },
		floor = "tiles",
		windows = 0.2,
		say = "the cloakroom",
	},
	laundry = {
		min = { 3, 3 },
		island = "linens",
		wall = { "washtub", "sink", "shelves", "washtub" },
		floor = "tiles",
		windows = 0.5,
		say = "the laundry",
	},
	gallery = {
		min = { 2, 3 },
		island = "plinth",
		wall = { "bench", "statue", "statue" },
		floor = "boards",
		windows = 0.15,
		say = "the picture room",
	},
	storeroom = {
		min = { 2, 2 },
		wall = { "covered", "coveredtall", "covered", "coveredtall", "coveredtall", "trunk" },
		floor = "boards",
		windows = 0.4,
		say = "the storeroom",
	},
	larder = {
		min = { 2, 2 },
		max = { 2, 3 },
		wall = { "shelves", "barrel", "shelves", "barrel" },
		floor = "tiles",
		windows = 0.2,
		say = "the larder",
	},
	-- given by the plan, never drawn at random
	hall = {
		min = { 1, 1 },
		wall = { "console", "chair", "clock", "statue" },
		floor = "runner",
		windows = 0.4,
		say = "the hall",
	},
	entry = {
		min = { 1, 1 },
		wall = { "console", "clock", "chair" },
		floor = "boards",
		windows = 0.8,
		say = "the entrance",
	},
	bay = { min = { 1, 1 }, wall = {}, floor = "tiles", windows = 1, say = "the glass room" },
	stairwell = { min = { 1, 1 }, wall = {}, floor = "boards", windows = 0, say = "the stairs" },
	court = { min = { 1, 1 }, wall = {}, floor = "none", windows = 0, say = "the courtyard" },
} :: { [string]: Kind }

Rooms.drawn = {
	"parlour",
	"dining",
	"kitchen",
	"bedroom",
	"nursery",
	"library",
	"study",
	"bathroom",
	"music",
	"garden",
	"sewing",
	"cloakroom",
	"laundry",
	"gallery",
	"storeroom",
	"larder",
}

-- One strong colour per floor. The client turns the name into wallpaper, paint and light.
Rooms.moods = { "moss", "oxblood", "ink", "ochre", "plum", "petrol", "rose", "ember" }
Rooms.papers = { "damask", "stripe", "sprig", "trellis", "birds", "scallop" }

function Rooms.fits(kind: string, w: number, d: number): boolean
	local k = Rooms.kinds[kind]
	local a, b = math.min(w, d), math.max(w, d)
	if a < k.min[1] or b < k.min[2] then
		return false
	end
	local m = k.max
	return m == nil or (a <= m[1] and b <= m[2])
end

return Rooms
