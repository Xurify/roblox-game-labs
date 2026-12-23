--!strict
-- Where everything on the studio lot stands. The server builds colliders from it, the client builds the set.
local Domino = require(script.Parent:WaitForChild("Sim", 10):WaitForChild("Domino", 10))

local Layout = {}

Layout.HubRadius = 96
Layout.Spawn = Vector3.new(0, 0.5, 44)
Layout.StageCenter = Vector3.new(0, 0, -58)
Layout.StageRadius = 25
Layout.StageHeight = 3
Layout.ArchZ = -78
Layout.ArchY = 5
Layout.ArchRadii = { 48, 44, 40, 36, 32, 28 } -- outer edge of each stripe, last one is the opening
Layout.ScreenCenter = Vector3.new(0, 20, -74)
Layout.ScreenSize = Vector3.new(30, 20, 9)
Layout.Crate = Vector3.new(0, 0, 33)

-- Audience risers: two curved banks, left and right of the floor.
Layout.Risers = { Inner = 68, Depth = 5, Tiers = 5, Rise = 2.6, From = 38, To = 128 } -- degrees off -Z

export type Station = { id: string, title: string, action: string, pos: Vector3, size: Vector3, yaw: number }
local function station(id: string, title: string, action: string, x: number, z: number, size: Vector3): Station
	-- every booth faces the middle of the floor
	local yaw = math.deg(math.atan2(x, z - 8))
	return { id = id, title = title, action = action, pos = Vector3.new(x, 0, z), size = size, yaw = yaw }
end
Layout.Stations = {
	station("wardrobe", "WARDROBE", "Get dressed", -36, 6, Vector3.new(14, 9, 5)),
	station("cart", "PROP CART", "See the stock", -44, -18, Vector3.new(11, 8, 6)),
	station("workshop", "WORKSHOP", "Start a build", -33, 31, Vector3.new(12, 7, 5)),
	station("director", "CONTROL ROOM", "Take the desk", 40, -18, Vector3.new(15, 8, 6)),
	station("weekly", "RATINGS", "Check the week", 38, 7, Vector3.new(12, 11, 4)),
	station("shop", "GIFT SHOP", "Browse", 34, 31, Vector3.new(12, 8, 5)),
	station("trade", "SWAP DESK", "Swap outfits", -18, 54, Vector3.new(9, 6, 4)),
} :: { Station }

Layout.ArenaRadius = 172
Layout.CycRadius = 214
Layout.Arenas = {
	Backlot = Vector3.new(0, 0, 900),
	Marsh = Vector3.new(900, 0, 900),
} :: { [string]: Vector3 }

-- Set pieces: collider size (x wide, y tall, z deep). The client dresses each kind.
Layout.Props = {
	Diner = Vector3.new(28, 15, 1.6),
	Motel = Vector3.new(26, 18, 1.6),
	Hills = Vector3.new(30, 12, 1.6),
	Record = Vector3.new(20, 17, 1.6),
	Car = Vector3.new(7, 4.6, 15),
	Crate = Vector3.new(4.4, 4.4, 4.4),
	Barrel = Vector3.new(3.2, 4.2, 3.2),
	Palm = Vector3.new(2, 14, 2),
	Spot = Vector3.new(1.6, 12, 1.6),
	Camera = Vector3.new(4, 7, 4),
	LetterC = Vector3.new(8, 10, 3),
	LetterH = Vector3.new(8, 10, 3),
	LetterA = Vector3.new(8, 10, 3),
	LetterO = Vector3.new(8, 10, 3),
	LetterS = Vector3.new(8, 10, 3),
	Donut = Vector3.new(7, 22, 7),
	Shroom = Vector3.new(4, 15, 4),
	ShroomSmall = Vector3.new(2.4, 6, 2.4),
	ShroomGiant = Vector3.new(6, 24, 6),
	Log = Vector3.new(15, 3.4, 3.6),
	Moon = Vector3.new(28, 20, 1.6),
	Reeds = Vector3.new(24, 11, 1.6),
	Count = Vector3.new(7.6, 10, 1.6),
	Disco = Vector3.new(8, 24, 8),
	Snail = Vector3.new(8, 7, 12),
} :: { [string]: Vector3 }

-- twin: a wall painted on both sides, for the rings people fight around on every side
export type Placed = { kind: string, pos: Vector3, yaw: number, seed: number, twin: boolean? }

local function ringOf(
	out: { Placed },
	rng: Random,
	kinds: { string },
	count: number,
	radius: number,
	jitter: number,
	facing: string,
	offset: number,
	twin: boolean?
)
	for i = 1, count do
		local a = (i + offset) / count * math.pi * 2 + rng:NextNumber(-0.12, 0.12)
		local r = radius + rng:NextNumber(-jitter, jitter)
		local yaw = 0
		if facing == "in" then
			yaw = math.deg(math.atan2(math.cos(a), math.sin(a))) + rng:NextNumber(-22, 22)
		elseif facing == "any" then
			yaw = rng:NextNumber(0, 360)
		end
		table.insert(out, {
			kind = kinds[(i - 1) % #kinds + 1],
			pos = Vector3.new(math.cos(a) * r, 0, math.sin(a) * r),
			yaw = yaw,
			seed = rng:NextInteger(1, 9999),
			twin = twin,
		})
	end
end

-- Countdown runs, spread round the set like a pinwheel. The first one starts in front of the player's mark.
local RUNS = {
	Backlot = { { 0, "Record" }, { 120, "Diner" }, { 240, "Motel" } },
	Marsh = { { 0, "Moon" }, { 120, "Reeds" }, { 240, "Moon" } },
} :: { [string]: { { any } } }

local function runs(out: { Placed }, id: string): { Placed }
	local spots: { { at: Domino.Spot, half: number } } = {}
	local added: { Placed } = {}
	for _, r in RUNS[id] do
		for _, s in Domino.run(Domino.Plan, r[1]) do
			local kind = if s.n > 0 then "Count" else r[2]
			table.insert(spots, { at = s, half = Layout.Props[kind].X / 2 })
			table.insert(added, {
				kind = kind,
				pos = Vector3.new(s.x, 0, s.z),
				yaw = s.yaw,
				seed = if s.n > 0 then s.n else 5 + r[1],
				twin = true,
			})
		end
	end
	-- everything else keeps off the runs
	for _, p in out do
		local size = Layout.Props[p.kind]
		local a = math.rad(p.yaw)
		local along = Vector3.new(math.cos(a), 0, -math.sin(a))
		local free = true
		for _, s in spots do
			for u = -1, 1, 0.5 do
				local at = p.pos + along * (u * size.X / 2)
				if Domino.distance(s.at, s.half, at.X, at.Z) < 6.5 then
					free = false
				end
			end
		end
		if free then
			table.insert(added, p)
		end
	end
	return added
end

function Layout.arenaProps(id: string): { Placed }
	local out: { Placed } = {}
	if id == "Backlot" then
		local rng = Random.new(77)
		table.insert(out, { kind = "Donut", pos = Vector3.zero, yaw = 0, seed = 1 })
		ringOf(out, rng, { "Diner", "Record", "Motel" }, 6, 56, 6, "in", 0.3, true)
		ringOf(out, rng, { "Motel", "Hills", "Diner", "Record" }, 8, 104, 8, "in", 0, true)
		ringOf(out, rng, { "Hills", "Diner", "Motel" }, 9, 150, 6, "in", 0.4, true)
		ringOf(out, rng, { "LetterC", "LetterH", "LetterA", "LetterO", "LetterS" }, 5, 30, 3, "in", 0.2)
		ringOf(out, rng, { "Car" }, 4, 44, 5, "any", 0.7)
		ringOf(out, rng, { "Car" }, 7, 84, 8, "any", 0.5)
		ringOf(out, rng, { "Palm" }, 7, 72, 9, "any", 0.1)
		ringOf(out, rng, { "Palm" }, 14, 128, 12, "any", 0.6)
		ringOf(out, rng, { "Crate", "Barrel", "Crate" }, 9, 38, 8, "any", 0)
		ringOf(out, rng, { "Crate", "Barrel" }, 14, 92, 14, "any", 0.3)
		ringOf(out, rng, { "Crate", "Barrel" }, 14, 138, 12, "any", 0.8)
		ringOf(out, rng, { "Spot", "Camera" }, 8, 68, 4, "in", 0.5)
		ringOf(out, rng, { "Spot", "Spot", "Camera" }, 12, 164, 2, "in", 0.2)
	else
		local rng = Random.new(404)
		table.insert(out, { kind = "Disco", pos = Vector3.zero, yaw = 0, seed = 1 })
		-- a few landmarks, a few middling ones, and small ones huddled at their feet; the rest is open lane
		ringOf(out, rng, { "Shroom" }, 3, 36, 4, "any", 0.2)
		ringOf(out, rng, { "ShroomGiant", "Shroom" }, 4, 78, 8, "any", 0.4)
		ringOf(out, rng, { "Shroom", "ShroomGiant" }, 6, 136, 12, "any", 0.2)
		ringOf(out, rng, { "ShroomSmall" }, 4, 46, 4, "any", 0.35)
		ringOf(out, rng, { "ShroomSmall" }, 8, 92, 6, "any", 0.55)
		ringOf(out, rng, { "ShroomSmall" }, 8, 146, 6, "any", 0.4)
		ringOf(out, rng, { "Moon", "Reeds" }, 6, 60, 6, "in", 0.4, true)
		ringOf(out, rng, { "Reeds", "Moon", "Reeds" }, 9, 104, 8, "in", 0, true)
		ringOf(out, rng, { "Reeds", "Moon" }, 10, 152, 6, "in", 0.5, true)
		ringOf(out, rng, { "Log" }, 5, 44, 6, "any", 0.6)
		ringOf(out, rng, { "Log", "Snail" }, 10, 90, 10, "any", 0.1)
		ringOf(out, rng, { "Spot", "Camera" }, 14, 164, 2, "in", 0)
	end
	return runs(out, id)
end

return Layout
