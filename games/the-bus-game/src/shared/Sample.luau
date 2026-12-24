--!strict
--[[ Sample: the first trip of somebody new, written by hand.
  Sample.plan()   what is really played: about 3 minutes, a shelter, an alien, its card, the kid in the rain, two kids at school,
                  Lantern House. No tree, no storm wave: both come in trip 2 (docs/polish.md, Part 2, number 8)
  Sample.show()   the longer one for demos and tests. It shows every field of TripTypes at least once
  Sample.state()  a moment of show() with everything to look at ]]
local TripTypes = require(script.Parent.TripTypes)

local Sample = {}

local function rider(id: number, kid: string, kind: string, home: string): TripTypes.Rider
	return { id = id, kid = kid, kind = kind, look = id * 7 + 3, home = home }
end
local function honest(r: TripTypes.Rider): TripTypes.Waiting
	return { rider = r, card = { id = r.id, kid = r.kid } }
end

function Sample.show(): (TripTypes.Plan, TripTypes.Secret)
	local plan: TripTypes.Plan = {
		seed = 1,
		trip = 1,
		players = 2,
		flood = 0,
		road = "easy",
		legs = {
			{
				land = "HILL",
				seed = 11,
				seconds = 10,
				water = "dry",
				bumps = {},
				stop = {
					kind = "shelter",
					place = "plc_02",
					seed = 21,
					level = "dry",
					seconds = 25,
					waiting = {
						honest(rider(1, "kid_01", "hare", "lantern")),
						honest(rider(2, "kid_02", "fox", "lantern")),
						-- the alien: looks like Ira, shows the card of a duckling
						{
							rider = { id = 3, kid = "kid_01", kind = "hare", look = 10, home = "lantern" },
							card = { id = 3, kid = "kid_32", line = "a_crd_01", alive = 1.5 },
						},
					},
				},
			},
			{
				land = "HILL",
				seed = 12,
				seconds = 35,
				water = "dry",
				bumps = { { at = 0.4, x = -0.5 }, { at = 0.75, x = 0.6 } },
				stop = {
					kind = "rescue",
					place = "plc_08",
					seed = 22,
					level = "dry",
					seconds = 12,
					waiting = { honest(rider(4, "kid_32", "duckling", "fam_09")) },
					card = "kid_32",
				},
			},
			{
				land = "HILL",
				seed = 13,
				seconds = 15,
				water = "dry",
				bumps = {},
				stop = {
					kind = "school",
					place = "plc_01",
					seed = 23,
					level = "dry",
					seconds = 30,
					waiting = {
						honest(rider(5, "kid_33", "duckling", "fam_09")),
						honest(rider(6, "kid_03", "hedgehog", "lantern")),
						honest(rider(7, "kid_08", "duckling", "lantern")),
						honest(rider(8, "kid_12", "hedgehog", "fam_02")), -- no stop there today: sleeps at Lantern House
					},
				},
			},
			{
				land = "HILL",
				seed = 14,
				seconds = 30,
				water = "dry",
				bumps = { { at = 0.2, x = 0 } },
				trouble = { id = "tree", at = 0.5, seed = 5 },
				stop = {
					kind = "home",
					place = "plc_08",
					home = "fam_09",
					seed = 24,
					level = "dry",
					seconds = 15,
					waiting = {},
				},
			},
			{
				land = "HILL",
				seed = 15,
				seconds = 45,
				water = "dry",
				bumps = { { at = 0.5, x = -0.7 } },
				wave = {
					from = 0.1,
					to = 0.9,
					kids = {
						{ at = 0.25, wait = honest(rider(9, "kid_09", "hare", "fam_01")) },
						-- the alien that jumps on in the storm: a second Bruno
						{ at = 0.5, wait = honest(rider(10, "kid_03", "hedgehog", "lantern")) },
						{ at = 0.75, wait = honest(rider(11, "kid_13", "hedgehog", "fam_02")) },
					},
				},
				bridge = true,
				stop = {
					kind = "lantern",
					place = "plc_03",
					seed = 25,
					level = "dry",
					seconds = 20,
					waiting = {},
				},
			},
			{
				land = "HILL",
				seed = 16,
				seconds = 12,
				water = "dry",
				bumps = {},
				stop = {
					kind = "workshop",
					place = "plc_04",
					seed = 26,
					level = "dry",
					seconds = 60,
					waiting = {},
				},
			},
		},
	}
	local secret: TripTypes.Secret = {
		aliens = {
			{ rider = 3, leg = 1, real = "kid_32", turns = { "copy", "thing" } },
			{ rider = 10, leg = 5, turns = { "thing", "copy" } },
		},
	}
	return plan, secret
end

-- One new thing at a time: get on, look at a card, chase, box, fetch the kid from the card, wave two
-- in, a brother and sister at their door, a duckling next door, the last two to bed at Lantern House
function Sample.plan(): (TripTypes.Plan, TripTypes.Secret)
	local function stop(kind: string, place: string, seed: number, seconds: number, waiting: { TripTypes.Waiting }): any
		return { kind = kind, place = place, seed = seed, level = "dry", seconds = seconds, waiting = waiting }
	end
	local function home(id: string, place: string, seed: number): any
		local s = stop("home", place, seed, 16, {})
		s.home = id
		return s
	end
	local function leg(seed: number, seconds: number, bumps: { TripTypes.Bump }, to: any): any
		return { land = "HILL", seed = seed, seconds = seconds, water = "dry", bumps = bumps, stop = to }
	end
	local rescue = stop("rescue", "plc_08", 22, 12, { honest(rider(4, "kid_32", "duckling", "fam_09")) })
	rescue.card = "kid_32"
	return {
		seed = 1,
		trip = 1,
		players = 2,
		flood = 0,
		road = "easy",
		legs = {
			leg(
				11,
				10,
				{},
				stop("shelter", "plc_02", 21, 25, {
					honest(rider(1, "kid_01", "hare", "lantern")),
					honest(rider(2, "kid_02", "fox", "lantern")),
					-- the alien: looks like Ira, shows the card of a duckling
					{
						rider = { id = 3, kid = "kid_01", kind = "hare", look = 10, home = "lantern" },
						card = { id = 3, kid = "kid_32", line = "a_crd_01", alive = 1.5 },
					},
				})
			),
			leg(12, 32, { { at = 0.4, x = -0.5 }, { at = 0.75, x = 0.6 } }, rescue),
			leg(
				13,
				16,
				{},
				stop("school", "plc_01", 23, 28, {
					honest(rider(5, "kid_12", "hedgehog", "fam_02")),
					honest(rider(6, "kid_13", "hedgehog", "fam_02")),
				})
			),
			leg(14, 18, { { at = 0.5, x = 0.4 } }, home("fam_02", "plc_08", 24)),
			leg(17, 11, {}, home("fam_09", "plc_08", 27)),
			leg(15, 22, { { at = 0.5, x = -0.6 } }, stop("lantern", "plc_03", 25, 20, {})),
			leg(16, 11, {}, stop("workshop", "plc_04", 26, 60, {})),
		},
	}, { aliens = { { rider = 3, leg = 1, real = "kid_32", turns = { "copy", "thing" } } } }
end

-- in leg 4, before the tree, with everything to look at once: eight on board, two of them the same hare, every wish, and
-- three extinguishers
function Sample.state(user: number?): TripTypes.State
	local plan = Sample.show()
	local riders: { TripTypes.Seated } = {}
	local seat = 0
	for i = 1, 3 do
		for _, w in plan.legs[i].stop.waiting do
			seat += 1
			table.insert(riders, { rider = w.rider, seat = seat, mood = 0.7 })
		end
	end
	riders[2].want = "cold"
	riders[4].want = "thirsty"
	riders[6].want, riders[6].with = "fight", riders[7].rider.id
	riders[7].want, riders[7].with = "fight", riders[6].rider.id
	riders[8].want = "asleep"
	local windows, lamps = {}, {}
	for i = 1, 10 do
		windows[i] = { open = i == 4, curtain = i == 7 }
		lamps[i] = i <= 8
	end
	return {
		phase = "road",
		since = 0,
		leg = 4,
		dist = 300,
		mode = "wheels",
		water = "dry" :: "dry",
		lead = 60,
		lamps = lamps,
		fuel = 100,
		lit = true,
		door = false,
		windows = windows,
		riders = riders,
		things = {
			{ id = 101, kind = "extinguisher", spot = 1 },
			{ id = 103, kind = "extinguisher", spot = 4 },
		},
		mugs = { 1, 0.4 },
		mess = {},
		leaks = {},
		boxed = 1,
		cards = { "kid_32" },
		home = {},
		crew = {
			{
				user = user or 1,
				animal = "bear",
				stripe = 1,
				inside = true,
				active = true,
				courage = 100,
				top = 100,
				curled = false,
			},
			{
				user = 2,
				animal = "goose",
				stripe = 4,
				item = "blanket",
				inside = true,
				active = true,
				courage = 35,
				top = 80,
				curled = false,
			},
		},
		driver = 2,
		missing = {},
		parts = {},
		paint = "sun",
		small = {},
		coins = 120,
		reached = 1,
	}
end

return Sample
