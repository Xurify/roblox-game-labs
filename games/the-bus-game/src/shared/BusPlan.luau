--!strict
--[[ BusPlan: where everything is. The bus stands still at 0,0,0 and faces -Z; its floor is y = 0; the world moves past it.
Everybody (server, bus, figures, places, signs, simulated crews) reads these numbers, nobody types them again.
What they mean and who uses them: docs/contract.md, "Where things are". ]]
local BusPlan = {}

-- A drawn bus says `Bus.PLAN = 2` when it fits this plan. Until then Main shows the stand-in from Plain.
BusPlan.PLAN = 2

local v3 = Vector3.new

-- ---------------------------------------------------------------- the body
BusPlan.WIDTH = 18 -- outside. The inner faces of the walls are at x = -8.6 and 8.6
BusPlan.LENGTH = 48 -- z -24 (front) to 24 (back)
BusPlan.HEIGHT = 13 -- the ceiling inside is at 12.4
BusPlan.INNER_X = 8.6
BusPlan.AISLE_X = 3.3 -- between the rows the floor from -3.3 to 3.3 is free: 6.6 studs, two animals pass each other
BusPlan.ROOF_Y = 13.4 -- you stand here on the roof, or on the second floor
BusPlan.UPPER_TOP = 23 -- highest point with a second floor. Every arch, gate and tunnel leaves CLEAR_WIDE x CLEAR_HIGH free
BusPlan.CLEAR_WIDE = 28
BusPlan.CLEAR_HIGH = 26

-- ---------------------------------------------------------------- front
BusPlan.DRIVER = CFrame.new(-5.2, 2.9, -17.1)
BusPlan.MIRROR = CFrame.new(-2.8, 8.6, -21.5) -- looks back along the bus
BusPlan.LEVER = CFrame.new(-1.6, 3.4, -19.4) -- wheels, floats, dive. In reach from the wheel and from the aisle
BusPlan.CHEST = { x0 = -2.17, x1 = -0.43, z0 = -21.55, z1 = -18.85, high = 1.2 } -- the low chest it stands in, with the toys
-- The control panel stands on the dashboard between the wheel and the lever and leans back a little. Its middle; +Z looks at
-- whoever uses it. What sits where on it: Sim/Dash
BusPlan.PANEL_LEAN = -0.3
BusPlan.PANEL = CFrame.new(-2.8, 4.1, -21.62) * CFrame.Angles(BusPlan.PANEL_LEAN, 0, 0)
BusPlan.PANEL_STAND = v3(-0.9, 0, -18.4) -- here one stands beside the driver and reaches every switch
BusPlan.CANDY_JAR = CFrame.new(2.8, 3.23, -22.25) -- glass candy jar on the dashboard under the windscreen
BusPlan.ROUTE = CFrame.new(1.8, 10.9, -21.6) -- middle of the route strip over the windscreen
BusPlan.ROUTE_SIZE = Vector2.new(10, 1.5)
BusPlan.RADIO = CFrame.new(-7.2, 4.6, -20.6)
BusPlan.LOG_BOOK = CFrame.new(-8.3, 5.2, -15.6) * CFrame.Angles(0, -math.pi / 2, 0)
BusPlan.LIGHT_SWITCH = CFrame.new(-2.3, 5.4, -14.7) -- on the end of the board behind the driver
BusPlan.BLANKETS = CFrame.new(-6.4, 3, -13.2) -- behind the driver
BusPlan.BROOM = CFrame.new(8.2, 3, -12.6) -- broom and mop, beside the door
BusPlan.CLOTH = CFrame.new(8.2, 4.7, -12.6) -- the cloth for sticky seats, between the two
BusPlan.PERISCOPE = CFrame.new(1.8, 8, -18)

-- ---------------------------------------------------------------- back
BusPlan.TEA = CFrame.new(-6.4, 3, 21.8) -- the cocoa machine (the old game made tea here)
BusPlan.MUGS = { v3(-5.4, 3.1, 21), v3(-7.4, 3.1, 21) } -- the two places where a mug fills
BusPlan.LOST_BOX = CFrame.new(6.45, 0, 20.6) -- Lost and Found, under the stairs, opens toward the aisle
BusPlan.BACK_LOCK = CFrame.new(0, 0, 23.7) -- round hatch, 4 wide and 5 high. Fish kids leave here, late friends come in here
BusPlan.ROPE = v3(3, 5.05, 23.6) -- the coil on the back wall beside it, for whoever has missed the bus
BusPlan.PUMP = CFrame.new(3.4, 2, 22.6)
BusPlan.FUSE = CFrame.new(-3.1, 5.1, 23.2) -- the fuse box, on the back wall between the round hatch and the cocoa machine: as far from the panel as it gets. The pump of the fish has the other side
BusPlan.CORKS = CFrame.new(-8.1, 2.4, 19.6)

-- ---------------------------------------------------------------- under the balloon (trips in the air, client Bus/Blimp)
-- The stove hangs under a hole in the roof over the aisle of row D, behind the rack; one pulls its cord. The roof hatch with its
-- ladder is over row E. Where the paws are
BusPlan.BURNER = v3(0, 6.6, 11.6)
BusPlan.HATCH = v3(0, 6.8, 17.5)
BusPlan.SACKS = 8 -- sacks of sand along the roof rack, as many as Tune.BLIMP.SACKS

-- ---------------------------------------------------------------- the door
BusPlan.DOOR = CFrame.new(9, 0, -16) -- middle of the doorway, floor height, on the right side
BusPlan.DOOR_WIDTH = 5
BusPlan.DOOR_WIDE = 7 -- with the part "door"
BusPlan.IN = v3(5.2, 0, -16) -- first place inside
BusPlan.STEP_OUT = CFrame.new(14, -1.5, -16) -- the ground in front of the door

-- ---------------------------------------------------------------- rows, windows, lamps
BusPlan.ROWS = 5 -- row 1 is right behind the driver, row 5 is at the back
BusPlan.ROW_Z = { -9, -2.5, 4, 10.5, 17 }
export type Side = "L" | "R"

BusPlan.ROW_NAME = { "A", "B", "C", "D", "E" } -- letters, because the houses have numbers

-- windows 1 to 5 on the left from front to back, 6 to 10 on the right. Each has a pane that opens and a curtain
export type Window = { at: CFrame, row: number, side: Side }
BusPlan.WINDOWS = {} :: { Window }
BusPlan.WINDOW_SIZE = Vector2.new(5, 4.6) -- wide, high
for i = 1, 10 do
	local side: Side = if i <= 5 then "L" else "R"
	local row = (i - 1) % 5 + 1
	local x = if side == "L" then -8.8 else 8.8
	-- looks into the bus
	BusPlan.WINDOWS[i] =
		{ at = CFrame.lookAt(v3(x, 6.7, BusPlan.ROW_Z[row]), v3(0, 6.7, BusPlan.ROW_Z[row])), row = row, side = side }
end

-- the shelves over the windows 1 to 9: the middle of the board things stand on. Window 10 has none, the stairs come there
BusPlan.SHELVES = {} :: { Vector3 }
BusPlan.SHELF = { X0 = 7.1, X1 = 8.5, LONG = 5.2 }
for n = 1, 9 do
	BusPlan.SHELVES[n] = v3(if n <= 5 then -7.8 else 7.8, 9.95, BusPlan.ROW_Z[(n - 1) % 5 + 1])
end

-- the ten lamps, 1 and 2 over row 1, 9 and 10 over row 5, odd ones on the left. They go out from the back: 10 first.
-- They hang so low that a crew animal reaches them
-- where one lights a lamp, for the rules. The glass sits flat on the ceiling at 12.4, and what is shown on screen goes there
BusPlan.LAMPS = {} :: { Vector3 }
for i = 1, 10 do
	BusPlan.LAMPS[i] = v3(if i % 2 == 1 then -3.4 else 3.4, 8.6, BusPlan.ROW_Z[(i + 1) // 2])
end

-- ---------------------------------------------------------------- seats: rows as in a real bus, everybody faces forward (-Z)
export type Seat = { at: CFrame, row: number, side: Side, upper: boolean, bench: number }
BusPlan.SEAT_Y = 1.7 -- top of the cushion
-- One bench: the middle of it in x, how wide it is, and in z from ROW_Z where the cushion begins, where the back begins and
-- where the wood behind it ends. TOP is as high as a back may be: from the aisle, also from two rows away, everybody sees the
-- face or the cap of every kid over it (tests/rows.spec.luau). 4.6 as in the mock-up hid them
BusPlan.BENCH = { X = 5.9, WIDE = 5.2, FRONT = -1.35, BACK = 1, END = 1.62, TOP = 3.35 }
BusPlan.ARM = { Y = 1.98, Z = -0.05 } -- on top of the leather between two places: here a flat thing can lie, Z from ROW_Z
BusPlan.SEAT_GAP = 1.3 -- from the middle of a bench to each of its two places
BusPlan.WAY_IN = -2.55 -- from ROW_Z: here one walks in, past the knees of whoever sits at the aisle
-- upstairs they still stand along the walls and face the aisle
BusPlan.UPPER_X = 7.2
BusPlan.UPPER_GAP = 1.4
-- 1-12 always, 13-18 with the part "seats" (folded up against the wall before), 19-26 with "floor2".
-- Two neighbours: 1 and 2, 3 and 4 and so on. The odd one sits at the window and is taken first, so nobody climbs over
-- anybody. Row 5 right has no bench: the stairs come there
BusPlan.SEATS = {} :: { Seat }
do
	local benches: { { any } } = {
		{ 1, "L", false },
		{ 1, "R", false },
		{ 2, "L", false },
		{ 2, "R", false },
		{ 3, "L", false },
		{ 3, "R", false },
		{ 4, "L", false },
		{ 4, "R", false },
		{ 5, "L", false },
		{ 2, "L", true },
		{ 2, "R", true },
		{ 3, "L", true },
		{ 3, "R", true },
	}
	for bench, b in benches do
		local side = if b[2] == "L" then -1 else 1
		for place = 1, -1, -2 do -- the window, then the aisle
			local z = BusPlan.ROW_Z[b[1]]
			local at = CFrame.new(side * (BusPlan.BENCH.X + place * BusPlan.SEAT_GAP), BusPlan.SEAT_Y, z)
			if b[3] then
				local x, y = side * BusPlan.UPPER_X, BusPlan.SEAT_Y + BusPlan.ROOF_Y
				z -= place * BusPlan.UPPER_GAP
				at = CFrame.lookAt(v3(x, y, z), v3(0, y, z))
			end
			table.insert(BusPlan.SEATS, {
				at = at,
				row = b[1],
				side = b[2],
				upper = b[3],
				bench = bench,
			})
		end
	end
end

-- what is solid of the nine benches downstairs, for the server's boxes and the tests: the cushion with its chest, and the back
export type Solid = { x0: number, x1: number, z0: number, z1: number, high: number, bench: number }
function BusPlan.benches(): { Solid }
	local b, list = BusPlan.BENCH, {}
	for bench = 1, 9 do
		local s = BusPlan.SEATS[bench * 2]
		local x, z = if s.side == "L" then -b.X else b.X, BusPlan.ROW_Z[s.row]
		local x0, x1 = x - b.WIDE / 2, x + b.WIDE / 2
		table.insert(
			list,
			{ x0 = x0, x1 = x1, z0 = z + b.FRONT, z1 = z + b.BACK, high = BusPlan.SEAT_Y, bench = bench }
		)
		table.insert(list, { x0 = x0, x1 = x1, z0 = z + b.BACK, z1 = z + b.END, high = b.TOP, bench = bench })
	end
	return list
end

-- where one stands in the aisle to reach something that is there: beside the rows close to a bench, elsewhere a bit wider
function BusPlan.stand(at: Vector3): Vector3
	local rows = at.Z > BusPlan.ROW_Z[1] + BusPlan.BENCH.FRONT and at.Z < BusPlan.ROW_Z[5] + BusPlan.BENCH.END
	local most = if rows then BusPlan.AISLE_X - 1.1 else 3.9
	return v3(math.clamp(at.X, -most, most), 0, at.Z)
end

-- where a damp blanket lies: 1 to 26 on that seat, from 101 on in the aisle beside seat n - 100, when somebody or something is there
function BusPlan.damp(n: number): Vector3
	if n <= 100 then
		return BusPlan.SEATS[n].at.Position
	end
	local s = BusPlan.SEATS[math.clamp(n - 100, 1, #BusPlan.SEATS)]
	-- the two of one bench beside each other, clear of the middle where everybody walks
	return v3(if s.side == "L" then -2.5 else 2.5, 0, BusPlan.ROW_Z[s.row] + (if n % 2 == 0 then 1 else -1))
end

-- the shelf over this seat. The last row on the right has none: the one in front of it
function BusPlan.shelf(n: number): number
	local s = BusPlan.SEATS[n]
	return math.min(#BusPlan.SHELVES, s.row + (if s.side == "L" then 0 else 5))
end

-- which seats can be used with these parts
function BusPlan.open(parts: { [string]: any }): { number }
	local list = {}
	for n = 1, #BusPlan.SEATS do
		if n <= 12 or (n <= 18 and parts.seats) or (n > 18 and parts.floor2) then
			table.insert(list, n)
		end
	end
	return list
end

-- ---------------------------------------------------------------- stairs and the second floor
BusPlan.STAIRS = { x = 7, wide = 3.2, z0 = 13.4, z1 = 23.2 } -- first step at z0 on the floor, last one at z1 on ROOF_Y
BusPlan.UPPER_BELL = v3(-8.2, 17.6, 11)

-- the way on foot from the ground in front of the door to a seat, corner by corner. Backwards it is the way out.
-- The last but one is in the aisle beside the row, the last one between the rows in front of the place itself
function BusPlan.way(n: number): { Vector3 }
	local s = BusPlan.SEATS[n]
	local x, z = s.at.Position.X, BusPlan.ROW_Z[s.row] + BusPlan.WAY_IN
	local list = { BusPlan.STEP_OUT.Position, BusPlan.IN, v3(0, 0, -14) }
	if s.upper then
		local st, up = BusPlan.STAIRS, BusPlan.ROOF_Y
		x, z = if s.side == "L" then -4.4 else 4.4, s.at.Position.Z
		table.insert(list, v3(0, 0, st.z0 - 0.6)) -- between the bench of row 4 and the first step
		table.insert(list, v3(st.x, 0, st.z0 - 0.6))
		table.insert(list, v3(st.x, up, st.z1))
		table.insert(list, v3(3, up, st.z1))
		table.insert(list, v3(0, up, z))
		table.insert(list, v3(x, up, z))
	else
		table.insert(list, v3(0, 0, z))
		table.insert(list, v3(x, 0, z))
	end
	return list
end

-- ---------------------------------------------------------------- loose things: where one may stand (its foot)
-- 1 is the real extinguisher. An alien that turns into a thing stands on one of the others
BusPlan.THINGS = {
	v3(-3.2, 0, 22.6), -- beside the cocoa machine, which is what burns
	v3(-1.9, 0, -13.8),
	v3(-8.1, 0, -5.75),
	v3(8.1, 0, -5.75),
	v3(-8.1, 0, 0.75),
	v3(8.1, 0, 0.75),
	v3(-8.1, 0, 7.25),
	v3(8.1, 0, 7.25),
	v3(-8.1, 0, 13.75),
	v3(5, 0, -12.6),
}
BusPlan.MEDICINE = CFrame.lookAt(v3(8.5, 5.6, 13.75), v3(0, 5.6, 13.75)) -- the box on the post behind row 4, right. As far from the blankets as it gets
BusPlan.CAKE = v3(6.5, 0, 14.9) -- the foot of the small table for the birthday cake, on trips that have one
BusPlan.LEAKS = { v3(-8.5, 1, -6), v3(8.5, 1, 1), v3(-8.5, 1, 7), v3(8.5, 1, -6), v3(-8.5, 1, 14), v3(8.5, 1, 8) }

-- ---------------------------------------------------------------- what kids leave behind (Sim/Keepsakes): 24 fixed places
-- The middle of the thing on what it hangs on, looking into the bus (-Z); a cushion stands on its place. The wooden ribs between
-- the windows end at RIB, the frames round the windows at SASH. Nothing here covers a window, a lamp, a hook or a shelf
-- (tests/keepsakes.spec.luau). The order inside a kind is the order in which they fill up
export type Keep = { what: string, at: CFrame }
BusPlan.RIB = 8.36
BusPlan.SASH = 8.4
BusPlan.KEEPS = {} :: { Keep }
do
	local function wall(what: string, side: number, x: number, y: number, z: number)
		table.insert(
			BusPlan.KEEPS,
			{ what = what, at = CFrame.new(side * x, y, z) * CFrame.Angles(0, side * math.pi / 2, 0) }
		)
	end
	for _, q in { { -1, 0.75 }, { 1, -5.75 }, { 1, 7.25 }, { -1, -5.75 }, { 1, 0.75 }, { -1, 7.25 } } do
		wall("drawing", q[1], BusPlan.RIB, 7.55, q[2])
	end
	for _, q in { { 1, 2, 1.35 }, { -1, 3, -1.35 }, { 1, 4, 1.35 }, { -1, 2, -1.35 }, { 1, 3, -1.35 }, { -1, 4, 1.35 } } do
		wall("sticker", q[1], BusPlan.SASH, 4.32, BusPlan.ROW_Z[q[2]] + q[3])
	end
	for _, q in { { -1, 0.75, 6.4 }, { 1, 13.75, 7.4 }, { 1, 0.75, 6.4 }, { -1, 13.75, 7.4 } } do
		wall("star", q[1], BusPlan.RIB, q[3], q[2])
	end
	for _, bench in { 3, 6, 2 } do
		-- in the middle of the bench, between its two places, against the back
		local s = BusPlan.SEATS[bench * 2]
		local x = if s.side == "L" then -BusPlan.BENCH.X else BusPlan.BENCH.X
		table.insert(
			BusPlan.KEEPS,
			{ what = "cushion", at = CFrame.new(x, BusPlan.SEAT_Y, BusPlan.ROW_Z[s.row] + 0.58) }
		)
	end
	-- the last one hangs lower: over it is the hook with the paper fish (Bus/Inside/Clutter)
	for _, q in { { 1, 0.75, 4.95 }, { -1, 0.75, 4.95 }, { -1, 13.75, 4.35 } } do
		wall("plant", q[1], BusPlan.RIB, q[3], q[2])
	end
	for _, q in { { -1, 7.25 }, { 1, 7.25 } } do
		wall("scarf", q[1], BusPlan.RIB, 6.5, q[2])
	end
end

-- the open case with the pad and the pencils, on a small shelf on the bare wood behind the driver, beside the blankets: seen from the
-- whole aisle, four steps from the wheel. Its foot; -Z looks to the back of the bus. BOARD is the plane of that wood
BusPlan.BOARD = -14.55
BusPlan.CASE = CFrame.new(-3.3, 1.9, -13.98) * CFrame.Angles(0, math.pi, 0)

-- ---------------------------------------------------------------- outside
BusPlan.GROUND = -1.5 -- the ground, jetty or window ledge everybody steps on, dry and in the boat
BusPlan.ROAD_HALF = 13 -- from the middle of the road to the kerb
BusPlan.LANE = 3.5 -- so far the world shifts when the driver steers all the way. More than that is the verge
-- Where a place may be. Nothing of it is ever nearer to the bus than x0
BusPlan.STOP = { x0 = 12, x1 = 230, z0 = -130, z1 = 90, y0 = -60, y1 = 140 }
BusPlan.CLEAR = 6 -- studs around STEP_OUT that stay flat and empty: here everybody gets on and off

-- in Lou's hall: here somebody stands and holds something out (Sim/Hand). In view from where everybody begins, clear of the step
BusPlan.HAND = v3(20, -1.5, -13)

-- Every place but the school puts its people here, so that the server never has to ask a place anything
BusPlan.CARD_SPOTS = { v3(18, -1.5, -19.5), v3(19, -1.5, -16), v3(18, -1.5, -12.5) } -- three hold up their cards, facing the bus
BusPlan.LINE_FROM = v3(24, -1.5, -16) -- the others stand behind, 2.4 studs apart along +X
BusPlan.LINE_GAP = 2.4
-- At the school everybody waits in one line up the path to its door, the first three with a card (docs/decisions-world.md)
BusPlan.LINE = {
	x = 21, -- the first one: from the ground in front of the door you see its face and its card together
	last = 49, -- nobody stands further back, there the steps of the school begin
	gap = 3.2, -- with more than ten kids they stand closer, so that all of them fit
	side = { 0, 1.3, -1.3, 1, -1.2, 1.3, -1 }, -- so far beside the middle, by place and never by kid: it tells nothing about a fake
	lane = 3.5, -- so far beside the middle one gets past the others
}
function BusPlan.inLine(stop: any): boolean
	return stop.kind == "school"
end
function BusPlan.linePlace(stop: any, n: number): Vector3
	local line = BusPlan.LINE
	local gap = math.min(line.gap, (line.last - line.x) / math.max(1, #(stop.waiting or {}) - 1))
	return v3(line.x + (n - 1) * gap, -1.5, -16 + line.side[(n - 1) % #line.side + 1])
end
function BusPlan.cardSpot(stop: any, spot: number): Vector3
	if BusPlan.inLine(stop) then
		return BusPlan.linePlace(stop, spot)
	end
	-- a single kid under a tree stands in the middle
	return BusPlan.CARD_SPOTS[if stop.kind == "rescue" and #stop.waiting < 2 then 2 else spot]
end
-- where the i-th of those without a card stands. cards = how many stand there with one
function BusPlan.queueSpot(stop: any, cards: number, i: number): Vector3
	if BusPlan.inLine(stop) then
		return BusPlan.linePlace(stop, cards + i)
	end
	return BusPlan.LINE_FROM + v3((i - 1) * BusPlan.LINE_GAP, 0, 0)
end
local function lane(from: Vector3): number
	return -16 + (if from.Z < -16 then -BusPlan.LINE.lane else BusPlan.LINE.lane)
end
-- the way past those in front, for somebody who is let on from further back in the line
function BusPlan.lineOn(stop: any, from: Vector3): { Vector3 }
	if not BusPlan.inLine(stop) or from.X < BusPlan.LINE.x + 1 then
		return {}
	end
	return { v3(from.X - 0.8, -1.5, lane(from)), v3(BusPlan.LINE.x - 1.5, -1.5, lane(from)) }
end
-- the way back of somebody who was stopped: first out to the side, then up the path, up the steps and into the school
function BusPlan.lineBack(stop: any, from: Vector3): { Vector3 }?
	if not BusPlan.inLine(stop) then
		return nil
	end
	local z = lane(from)
	return {
		v3(from.X, -1.5, z),
		v3(50.9, -1.5, z),
		v3(53.2, -0.54, -16 + (z + 16) * 0.4),
		v3(58, -0.54, -16),
		v3(64, -1.08, -16),
	}
end
BusPlan.FRONT_DOOR = CFrame.lookAt(v3(28, -1.5, -16), v3(0, -1.5, -16)) -- a home: the front wall is at x = 28, the family stands here
BusPlan.FILLER = v3(9.1, 1.6, 7.25) -- the petrol cap, outside on the right, below the windows
-- where the two workers stand when the bus itself is broken: beside the right front wheel, or in front of the hood
BusPlan.FIX = {
	tyre = { v3(12, -1.5, -8.5), v3(12, -1.5, -3.5) },
	boil = { v3(-3, -1.5, -28), v3(3, -1.5, -28) },
	lamps = { v3(-5, -1.5, -28), v3(5, -1.5, -28) },
	door = { v3(12.4, -1.5, -16), v3(5.4, 0, -14.6) }, -- one pushes outside, one pulls inside
} :: { [string]: { Vector3 } }
-- trip 20: where one stands to fix the broken bus of the fakes: its nose, the wing on this side, its tail
BusPlan.MEND = { v3(24, -1.5, -34), v3(24, -1.5, -20), v3(24, -1.5, -5) }
BusPlan.LOO = v3(27, -1.5, -5) -- in front of the door of the little house at a petrol station
BusPlan.MARGE = v3(27, -1.5, -41) -- in the hall, in front of the corner window of her glass box
BusPlan.PETROL = v3(16, -1.5, 7.25) -- the foot of the pump at a petrol station
BusPlan.CREW_OUT = { v3(15, -1.5, -10), v3(15, -1.5, -22), v3(19, -1.5, -8), v3(19, -1.5, -24) } -- where a simulated crew waits outside

-- trouble on the road: everything is in this box in front of the bus, in the light of its lamps
BusPlan.TROUBLE = { x0 = -10, x1 = 20, z0 = -56, z1 = -28 }
BusPlan.TROUBLE_AT = CFrame.new(0, -1.5, -40)
BusPlan.HANDLES = { v3(-6, -1.5, -37), v3(6, -1.5, -37) } -- where the two workers stand, whatever the trouble is

-- the storm wave: kids at the kerb, only on the right. Before the driver steers
BusPlan.KERB_X = 15
BusPlan.CATCH_Z = 8 -- a kid is in reach while it is no further than this before or behind the door
BusPlan.CATCH_X = 14 -- ... and not further out than this (so the driver has to keep to the right)

-- ---------------------------------------------------------------- water
-- One town, one set of houses. The bus never moves up or down: the town does. A house has a front door on its ground, an
-- upstairs window 12 higher and a roof hatch 24 higher, all three in one line above each other.
export type Water = "dry" | "boat" | "roofs" | "dive" | "air"
BusPlan.STOREY = 12
BusPlan.SINK = { dry = 0, boat = -12, roofs = -24, dive = 0, air = 0 } -- so far the town is moved down
BusPlan.WATER_Y = { boat = -2.5, roofs = -2.5, dive = 34 } -- the surface. Floats carry the bus, so the ledges stay at GROUND
BusPlan.CHANGE = 6 -- seconds from one to the next. Everything moves smoothly, nobody is thrown
BusPlan.CHANGE_DIVE = 8 -- the same down to the front doors and up again

-- ---------------------------------------------------------------- how fast (studs a second)
BusPlan.WALK = 16 -- the crew
BusPlan.KID_WALK = 5
BusPlan.KID_RUN = 10 -- waved in, or caught in the storm
BusPlan.DRIVE = 46
BusPlan.SLOW = 18 -- the pedal held
BusPlan.AUTO = 0 -- nobody at the wheel: it rolls out and stands (docs/playtest-1.md, A3)

-- ---------------------------------------------------------------- only for the old night game, goes away with it
BusPlan.LAMP = CFrame.new(5, 5, -12.6)
BusPlan.CORD_Y = 8
BusPlan.LADDER = CFrame.new(0, 0, 23)
function BusPlan.seat(row: number, side: Side): CFrame
	return CFrame.new(if side == "L" then -BusPlan.BENCH.X else BusPlan.BENCH.X, BusPlan.SEAT_Y, BusPlan.ROW_Z[row])
end

return BusPlan
