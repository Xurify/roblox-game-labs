--!strict
--!native
--[[ The eye of the storm (kind "wreck", trip 20): a round meadow where no wind blows, and in it the second bus (docs/kyuti-story.md,
"Trip 20"). It is one of ours, the same model, with our old number on it, and it has stood in the rain for a year: moss on the roof, a
bird's nest, faded paint. Behind its windows still hang caps in the right colors and cards with faces on them.
Three things are broken: a lamp that hangs out, a wheel that has come off, a hole in the side. Each is seen from the street, and each is
fixed for everybody to see. Then everybody decides (Sim/Fakes): the kids get on our bus, or they go up to the ship (Stories/Kyuti).
What is fixed: kit.state().wreck (Sim/Air). BusPlan.MEND has the three places. ]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Places = script.Parent.Parent
local Client = Places.Parent
local BusPlan = require(ReplicatedStorage.Shared.BusPlan)
local Mesh = require(Client.Kit.Mesh)
local Carve = require(Client.Road.Kit.Carve)
local Craft = require(Places.Kit.Craft)
local House = require(Places.Kit.House)
local Live = require(Places.Kit.Live)
local Yard = require(Places.Kit.Yard)

local Spot = {}
local v3, v2, cf, ang = Vector3.new, Vector2.new, CFrame.new, CFrame.Angles
local c = Color3.fromRGB
local pi, sin, cos, clamp = math.pi, math.sin, math.cos, math.clamp
local vary, hash = Craft.vary, House.hash
type Set = Craft.Set

local CREAM, GOLD, TEAL, BROWN, MOSS, DARK, BRASS =
	c(226, 216, 196), c(222, 172, 84), c(64, 112, 118), c(126, 86, 72), c(122, 142, 84), c(58, 52, 62), c(196, 150, 84)
local LONG, WIDE, HIGH, LOW = 37, 14.6, 13.4, 1.5 -- a little smaller than ours: it stands further away
-- where it stands, in the world while our bus stands: beside the street, its nose where ours is. It leans on the wheel it lacks
local LIES = cf(34.2, -1.9, -19.6) * ang(-0.035, 0.03, 0.06)
local STANDS = cf(34.2, -1.5, -19.6)
local UNDER = v3(5, -1.5, -76) -- under the ship, beside the road

local function soft(x: number): number
	x = clamp(x, 0, 1)
	return x * x * (3 - 2 * x)
end

function Spot.carve(s: Set, _: Color3, _: string)
	-- the meadow itself is the ground of the sky. Here only what tells how it came down, and that no wind blows
	local flat = function(_: number, _: number): number
		return 0
	end
	s:put("turf", function(b)
		-- it slid a little: two rows of pushed-up earth lead to where it lies
		for _, e in { -4.6, 4.4 } do
			for i = 0, 9 do
				local x = 13 + i * 2.1
				b:blob(
					v3(3, 1.1 + hash(i, 1) * 0.5, 1.9),
					1,
					cf(x, -0.05, -4.6 + e * (1 - i * 0.03)) * ang(0, hash(i, 2), 0),
					vary(c(152, 112, 86), 0.86 + hash(i, 3) * 0.24),
					Mesh.rough(0.16, 1.6, i)
				)
			end
		end
	end)
	Yard.grass(s, flat, {
		{ -20, 5, 4 },
		{ -14, -6, 4 },
		{ 24, 4, 3 },
		{ 18, -15, 4 },
		{ 4, -16, 4 },
		{ -8, -17, 4 },
		{ 30, -8, 4 },
	}, 7, { c(250, 244, 220), c(250, 214, 150), c(172, 144, 204) })
	s:put("stone", function(b)
		-- a ring of round stones: whoever looks from above sees a landing place
		for i = 0, 13 do
			local a = pi + 0.35 + i / 13 * (pi - 0.7)
			b:blob(
				v3(2.4, 1.5, 2) * (0.8 + hash(i, 4) * 0.5),
				2,
				cf(-3.6 + cos(a) * 25, 0.3, -2 + sin(a) * 19),
				vary(c(206, 198, 206), 0.86 + hash(i, 5) * 0.22),
				Mesh.rough(0.14, 1.6, i + 3)
			)
		end
	end)
	s:put("wood", function(b)
		-- somebody has sat here for a while: a box with tools, a bench of a plank
		local at = cf(8.6, 0, 6.4) * ang(0, 0.4, 0)
		b:box(v3(2.6, 1, 1.4), 0.1, at * cf(0, 0.5, 0), c(196, 130, 82))
		b:tube(
			{ at * v3(-1.1, 1, 0), at * v3(-1, 1.9, 0), at * v3(1, 1.9, 0), at * v3(1.1, 1, 0) },
			0.1,
			6,
			c(150, 100, 70)
		)
	end)
end

-- the same body as ours: tall, round shoulders, a face in front. washed: it is in service again (Nine), without the moss of a year
local function hull(b: Carve.Builder, washed: boolean?)
	local rings, cols = {}, {}
	local n = 46
	for i = 0, n do
		local t = i / n * 2 - 1
		local k = math.max((1 - math.abs(t) ^ 9) ^ 0.5, 0.06)
		rings[i + 1] = Mesh.ring(
			cf(0, (HIGH + LOW) / 2 - (1 - k) * 0.4, -t * LONG / 2),
			WIDE * (0.8 + 0.2 * k) * k ^ 0.16,
			(HIGH - LOW) * (0.82 + 0.18 * k) * k ^ 0.16,
			36,
			5.4
		)
		cols[i + 1] = CREAM
	end
	b:loft(rings, cols)
	b:paint(function(p: Vector3): Color3
		local rain = math.noise(p.X * 0.3, p.Y * 0.12, p.Z * 0.5)
		if p.Y > HIGH - 1.7 and p.Y < HIGH - 1.1 then
			return vary(TEAL, 0.9)
		elseif p.Y > HIGH - 1.1 then
			return if washed
				then TEAL
				else TEAL:Lerp(MOSS, clamp(0.45 + math.noise(p.X * 0.22, p.Z * 0.2, 5) * 1.6, 0, 0.9))
		elseif p.Y < 4.5 + sin(p.Z * 0.42) * 0.5 then
			-- the yellow wave, and the dirt of a year below it
			return GOLD:Lerp(BROWN, clamp((3.6 - p.Y) * 0.3 + rain * 0.8, 0, 0.7) * (if washed then 0.4 else 1))
		end
		return if washed then CREAM else CREAM:Lerp(c(188, 172, 146), clamp(rain * 1.7, 0, 0.8))
	end)
end

local SIDE = -WIDE / 2 + 0.06 -- the side that looks to the street
local WINDOWS = { -10.4, -4.6, 1.2, 7 }
local FURS = {
	c(226, 192, 148),
	c(196, 132, 90),
	c(170, 150, 140),
	c(250, 236, 220),
	c(120, 160, 104),
	c(230, 170, 96),
	c(200, 160, 200),
	c(160, 120, 96),
}
-- a cap on a peg. Its colors are the right ones
local function cap(b: Carve.Builder, at: CFrame, col: Color3)
	b:lathe({ v2(0.44, -0.12), v2(0.46, 0.05), v2(0.6, 0.18), v2(0.55, 0.32), v2(0, 0.38) }, 16, at, col)
	b:lathe({ v2(0.47, -0.08), v2(0.49, 0), v2(0.47, 0.07) }, 16, at, c(250, 240, 220))
	b:box(v3(0.24, 0.08, 0.68), 0.03, at * cf(-0.5, -0.1, 0) * ang(0, 0, 0.3), vary(col, 0.8))
end
local function windows(b: Carve.Builder, washed: boolean?)
	for i, z in WINDOWS do
		for _, e in { 1, -1 } do
			local x = SIDE * e
			-- a thick wooden frame like in our bus
			for _, q in
				{ { 0, 2.05, 4.6, 0.42 }, { 0, -2.05, 4.6, 0.42 }, { 2.2, 0, 0.42, 4.2 }, { -2.2, 0, 0.42, 4.2 } }
			do
				b:box(v3(0.62, q[4], q[3]), 0.14, cf(x - 0.06 * e, 8 + q[2], z + q[1]), BROWN)
			end
		end
		-- what hangs behind the glass
		local x = SIDE - 0.18
		b:box(v3(0.16, 0.22, 3.7), 0.05, cf(x, 9.2, z), BROWN)
		for k = -1, 1 do
			local n = (i * 3 + k) % #FURS + 1
			b:blob(Vector3.one * 0.2, 1, cf(x - 0.12, 9.2, z + k * 1.18), BRASS)
			if (i + k) % 3 ~= 0 then
				cap(
					b,
					cf(x - 0.12, 8.72, z + k * 1.18) * ang(0, 0, 0.5),
					if n % 2 == 0 then c(196, 72, 62) else c(48, 66, 104)
				)
			end
			if washed then
				continue
			end
			-- a real card, on a string: a face and a line
			local card = cf(x - 0.1, 7.2 + (k % 2) * 0.16, z + k * 1.18) * ang(k * 0.08, 0, 0)
			b:tube({ v3(x - 0.05, 9.1, z + k * 1.18), (card * cf(0, 0.6, 0)).Position }, 0.03, 4, c(240, 226, 196))
			b:box(v3(0.08, 1.12, 0.84), 0.03, card, c(255, 250, 236))
			b:box(v3(0.1, 0.16, 0.84), 0.03, card * cf(-0.01, 0.46, 0), TEAL)
			b:blob(v3(0.08, 0.46, 0.5), 2, card * cf(-0.05, 0.06, 0), FURS[n])
			for _, e in { -1, 1 } do
				b:blob(v3(0.05, 0.1, 0.08), 1, card * cf(-0.09, 0.08, e * 0.11), DARK)
			end
			b:box(v3(0.1, 0.07, 0.56), 0.02, card * cf(-0.01, -0.36, 0), c(150, 146, 160))
		end
	end
end
local function wheel(b: Carve.Builder)
	b:lathe(
		{ v2(0, -0.6), v2(1.5, -0.62), v2(2.15, -0.5), v2(2.3, 0), v2(2.15, 0.5), v2(1.5, 0.62), v2(0, 0.6) },
		28,
		ang(0, 0, pi / 2),
		{
			DARK,
			DARK,
			DARK,
			DARK,
			DARK,
			DARK,
			DARK,
		}
	)
	for _, e in { -1, 1 } do
		b:lathe(
			{ v2(1.3, 0), v2(1.3, 0.12), v2(0.9, 0.2), v2(0.4, 0.34), v2(0, 0.36) },
			20,
			cf(e * 0.58, 0, 0) * ang(0, 0, -e * pi / 2),
			c(214, 96, 78)
		)
		for i = 0, 4 do
			local a = i / 5 * 2 * pi
			b:blob(Vector3.one * 0.26, 1, cf(e * 0.84, cos(a) * 0.72, sin(a) * 0.72), BRASS)
		end
	end
end
-- our number, painted on: a nine
local function nine(b: Carve.Builder, at: CFrame, k: number)
	local path = {}
	for i = 0, 14 do
		local a = -i / 14 * 2 * pi
		path[i + 1] = (at * cf(cos(a) * 0.5 * k, 0.45 * k + sin(a) * 0.5 * k, 0)).Position
	end
	b:tube(path, 0.13 * k, 7, c(196, 72, 62))
	b:tube(
		Mesh.curve({
			(at * cf(0.5 * k, 0.45 * k, 0)).Position,
			(at * cf(0.44 * k, -0.3 * k, 0)).Position,
			(at * cf(-0.2 * k, -0.85 * k, 0)).Position,
		}, 5),
		0.13 * k,
		7,
		c(196, 72, 62)
	)
end

local function trim(b: Carve.Builder, washed: boolean?)
	local front = -LONG / 2
	-- the windscreen, the smile, the roll over it with our number
	for _, q in
		{
			{ 0, 2.3, 11, 0.6 },
			{ 0, -2.3, 11, 0.6 },
			{ 5.3, 0, 0.6, 4.6 },
			{ -5.3, 0, 0.6, 4.6 },
			{ 0, 0, 0.4, 4.6 },
		}
	do
		b:box(v3(q[3], q[4], 0.8), 0.16, cf(q[1], 8 + q[2], front + 0.32), BROWN)
	end
	b:box(v3(6.4, 1.9, 0.8), 0.24, cf(0, 11.75, front + 0.5), TEAL)
	b:box(v3(5.7, 1.3, 0.3), 0.1, cf(0, 11.75, front + 0.06), c(250, 238, 206))
	nine(b, cf(0, 11.75, front - 0.16) * ang(0, pi, 0), 0.62)
	local mouth = {}
	for i = 0, 12 do
		local t = i / 6 - 1
		mouth[i + 1] = v3(t * 3, 3.7 + t * t * 0.8, front - 0.1 + math.abs(t) * 0.12)
	end
	b:tube(mouth, 0.2, 7, BRASS)
	b:box(v3(WIDE - 0.6, 0.8, 1), 0.3, cf(0, 2, front + 0.1), c(214, 204, 186))
	for _, e in { -1, 1 } do
		b:lathe(
			{ v2(1.75, 0), v2(1.75, 0.5), v2(1.4, 0.62), v2(0, 0.55) },
			20,
			cf(e * 4.8, 4.6, front + 0.42) * ang(-pi / 2, 0, 0),
			BRASS
		)
	end
	-- the door on this side stands open a hand's breadth; three steps of dust
	local door = cf(SIDE - 0.1, 5.9, -15.1)
	b:box(v3(0.5, 8.4, 4), 0.14, door, BROWN)
	b:box(v3(0.4, 7.7, 1.6), 0.1, door * cf(-0.2, 0, -0.92) * ang(0, 0.24, 0), TEAL)
	b:box(v3(0.4, 7.7, 1.6), 0.1, door * cf(-0.2, 0, 0.92) * ang(0, -0.24, 0), TEAL)
	for _, e in { -1, 1 } do
		b:box(v3(0.2, 3, 1), 0.06, door * cf(-0.42, 1.4, e * 0.92) * ang(0, -e * 0.24, 0), c(170, 196, 196))
	end
	b:lathe({ v2(1.3, 0), v2(1.3, 0.16), v2(0, 0.2) }, 24, cf(SIDE, 5.4, 12.4) * ang(0, 0, pi / 2), c(250, 238, 206))
	nine(b, cf(SIDE - 0.24, 5.4, 12.4) * ang(0, -pi / 2, 0), 0.86)
	-- a rack on the roof with one suitcase, a nest in it; moss hangs over the edge
	for _, x in { -3.4, 3.4 } do
		b:tube({ v3(x, HIGH + 0.7, -6), v3(x, HIGH + 0.7, 7) }, 0.14, 6, BRASS)
	end
	for i = 0, 4 do
		b:tube({ v3(-3.4, HIGH + 0.7, -6 + i * 3.25), v3(3.4, HIGH + 0.7, -6 + i * 3.25) }, 0.11, 6, BRASS)
		for _, x in { -3.4, 3.4 } do
			b:tube({ v3(x, HIGH - 0.3, -6 + i * 3.25), v3(x, HIGH + 0.7, -6 + i * 3.25) }, 0.11, 6, BRASS)
		end
	end
	if washed then
		return
	end
	-- the hole: the skin is torn, wires look out
	b:lathe(
		{ v2(0, 0), v2(1.75, 0.02), v2(2.05, 0.22), v2(2.15, 0) },
		11,
		cf(SIDE + 0.04, 3.6, 14.6) * ang(0, 0, pi / 2),
		DARK
	)
	for i = 0, 4 do
		local a = i * 1.3
		local at = v3(SIDE, 3.6 + cos(a) * 0.8, 14.6 + sin(a) * 0.8)
		b:tube(
			Mesh.curve({ at, at + v3(-0.8, 0.2, sin(a) * 0.3), at + v3(-1.1, -0.8 - i * 0.12, sin(a) * 0.7) }, 3),
			0.09,
			5,
			if i % 2 == 0 then c(210, 84, 66) else c(70, 140, 170)
		)
	end
	b:box(v3(3.4, 1.4, 2.4), 0.3, cf(0.8, HIGH + 1.5, -2.4) * ang(0, 0.2, 0), c(150, 96, 74))
	b:lathe(
		{ v2(0, 0), v2(1, 0.05), v2(1.35, 0.5), v2(1.1, 0.6), v2(0.8, 0.25), v2(0, 0.2) },
		14,
		cf(0.9, HIGH + 2.2, -2.4),
		c(166, 130, 92)
	)
	for i = -1, 1 do
		b:blob(v3(0.42, 0.52, 0.42), 2, cf(0.9 + i * 0.4, HIGH + 2.66, -2.4 + (i % 2) * 0.3), c(206, 226, 232))
	end
	for i = 1, 22 do
		local z = -LONG / 2 + 2.6 + hash(i, 21) * (LONG - 5)
		local e = if i % 3 == 0 then -1 else 1
		b:blob(
			v3(1.3 + hash(i, 22) * 1.6, 0.6 + hash(i, 23) * 0.9, 1.6 + hash(i, 24) * 2),
			2,
			cf(SIDE * e * 0.95, HIGH - 0.9 - hash(i, 25) * 0.7, z),
			vary(MOSS, 0.84 + hash(i, 26) * 0.34)
		)
	end
end

-- the same bus on a better day, for the stop where it has broken down (Nine)
function Spot.washed(): { [string]: () -> MeshPart? }
	local list = Spot.pieces(CREAM, "")
	list.Body = function()
		return Craft.piece("Body", "soft", function(b)
			hull(b, true)
		end, { low = 0.84, high = 1.05, under = 0.22, grain = 0.04 })
	end
	list.Trim = function()
		return Craft.piece("Trim", "soft", function(b)
			trim(b, true)
		end, { low = 0.84, high = 1.05, under = 0.2, grain = 0.03 })
	end
	list.Frames = function()
		return Craft.piece("Frames", "soft", function(b)
			windows(b, true)
		end, { low = 0.84, high = 1.05, under = 0.2, grain = 0.03 })
	end
	list.Patch = nil :: any
	return list
end

function Spot.pieces(_: Color3, _: string): { [string]: () -> MeshPart? }
	return {
		Body = function()
			return Craft.piece("Body", "soft", function(b)
				hull(b)
			end, { low = 0.84, high = 1.05, under = 0.22, grain = 0.04 })
		end,
		Trim = function()
			return Craft.piece("Trim", "soft", function(b)
				trim(b)
			end, { low = 0.84, high = 1.05, under = 0.2, grain = 0.03 })
		end,
		-- by itself: with the trim in one mesh it was too much for the engine, and the bus stood there bare
		Frames = function()
			return Craft.piece("Frames", "soft", function(b)
				windows(b)
			end, { low = 0.84, high = 1.05, under = 0.2, grain = 0.03 })
		end,
		Panes = function()
			return Craft.piece("Panes", "glow", function(b)
				for _, z in WINDOWS do
					for _, e in { -1, 1 } do
						b:box(v3(0.2, 4, 4.2), 0.05, cf(SIDE * e, 8, z), c(196, 158, 108))
					end
				end
				b:box(v3(10.4, 4.3, 0.3), 0.08, cf(0, 8, -LONG / 2 + 0.24), c(196, 158, 108))
			end)
		end,
		Lamp = function()
			return Craft.piece("Lamp", "soft", function(b)
				b:lathe(
					{ v2(0.4, 0), v2(1.25, 0.5), v2(1.5, 1), v2(1.5, 1.25), v2(1.25, 1.3) },
					18,
					ang(-pi / 2, 0, 0),
					BRASS
				)
			end)
		end,
		Bulb = function()
			return Craft.piece("Bulb", "glow", function(b)
				b:blob(v3(2.4, 2.4, 0.9), 2, cf(0, 0, -1.15), c(255, 222, 150))
			end)
		end,
		Wheel = function()
			return Craft.piece("Wheel", "soft", wheel)
		end,
		Patch = function()
			return Craft.piece("Patch", "soft", function(b)
				-- one of our cushion covers, with a cross of tape
				b:box(v3(0.36, 4.7, 4.9), 0.16, CFrame.identity, c(214, 92, 72))
				for _, e in { -1, 1 } do
					b:box(v3(0.2, 0.7, 5.6), 0.06, cf(-0.24, 0, 0) * ang(e * 0.76, 0, 0), c(250, 240, 214))
				end
			end)
		end,
	}
end

function Spot.live(l: Live.Live)
	local kit: any = l.kit
	local parts: { [string]: BasePart } = {}
	for _, name in { "Body", "Trim", "Frames", "Panes", "Patch" } do
		parts[name] = l:set(name, CFrame.identity) :: any
	end
	for i = 1, 2 do
		parts["Lamp" .. i] = l:set("Lamp", CFrame.identity) :: any
		parts["Bulb" .. i] = l:set("Bulb", CFrame.identity) :: any
	end
	for i = 1, 4 do
		parts["Wheel" .. i] = l:set("Wheel", CFrame.identity) :: any
	end
	local bulb = parts.Bulb1
	local shine: PointLight? = nil
	if bulb then
		local p = Instance.new("PointLight")
		p.Color, p.Range, p.Brightness = c(255, 226, 170), 28, 0
		p.Parent = bulb
		shine = p
	end
	-- the sun stands behind it, so the side everybody looks at would be brown: its own warm light on it
	local side = Instance.new("Part")
	side.Anchored, side.CanCollide, side.CanQuery, side.CanTouch, side.CastShadow = true, false, false, false, false
	side.Transparency, side.Size = 1, Vector3.one * 0.2
	side.Parent = l.model
	local warm: { PointLight } = {}
	for _, z in { -10, 1, 12 } do
		local a = Instance.new("Attachment")
		a.Position = v3(0, 0, z)
		a.Parent = side
		local p = Instance.new("PointLight")
		p.Color, p.Range, p.Brightness, p.Shadows = c(255, 236, 190), 24, 0, false
		p.Parent = a
		table.insert(warm, p)
	end
	-- the fakes: they wait beside what is broken, and one of them reads the plan upside down
	local crew: { any } = {}
	for i = 1, 3 do
		local f = l:figure("alien", i * 3 + 1)
		if f then
			crew[i] = {
				f = f,
				home = BusPlan.MEND[i] + v3(1.2 + (i % 2) * 0.6, 0, if i == 1 then 3 else -3),
				at = 0,
				gone = false,
			}
		end
	end
	local function world(at: CFrame): CFrame
		return l.model:GetPivot() * at
	end
	for _, m in crew do
		m.f:place(world(CFrame.lookAt(m.home, v3(14, m.home.Y, -14))))
	end
	local done = { 0, 0, 0 }
	local up, since = 0, 0
	local step = "broken"
	table.insert(l.steps, function(self: any, dt: number)
		local t = self.t
		local w = kit.state().wreck
		local now = if w and l.here then w.step else step
		if now ~= step then
			step, since = now, 0
			if now == "boards" then
				-- to the ship. They wave to it as to an old friend
				for i, m in crew do
					m.at = 1.4 + i * 1
					m.rises = true
					m.f:walk({ UNDER + v3((i - 2) * 2.4, 0, i % 2 * 2) }, function()
						m.f:wave(3)
					end, 13)
				end
			elseif now == "stays" then
				-- into our bus, with cards of their own
				for i, m in crew do
					m.f:walk({ BusPlan.STEP_OUT.Position + v3(1, 0, i - 2), BusPlan.IN }, function()
						m.gone = true
						m.f:place(cf(0, -400, 0))
					end, 9)
				end
			end
		end
		since += dt
		for n = 1, 3 do
			local want = if step ~= "broken" then 1 elseif w and l.here then w.done[n] or 0 else 0
			done[n] += (want - done[n]) * (1 - math.exp(-dt * 5))
		end
		local whole = (done[1] + done[2] + done[3]) / 3
		up += (soft(done[2]) - up) * (1 - math.exp(-dt * 4))
		-- without its wheel it leans; with it, it stands and purrs
		local base = LIES:Lerp(STANDS, up)
		if step ~= "broken" then
			base *= cf(0, sin(t * 23) * 0.02, 0)
		end
		local at = world(base)
		local function put(name: string, where: CFrame)
			local p = parts[name]
			if p then
				p.CFrame = at * where * cf(p:GetAttribute("Offset") :: Vector3)
			end
		end
		put("Body", CFrame.identity)
		put("Trim", CFrame.identity)
		put("Frames", CFrame.identity)
		put("Panes", CFrame.identity)
		side.CFrame = at * cf(-WIDE / 2 - 8, 7.5, 0)
		for _, p in warm do
			p.Brightness = 0.95 + 0.5 * whole
		end
		-- the lamp on the street side hangs on its wire
		local d = soft(done[1])
		local swing = sin(t * 2.1) * 0.16 * (1 - d)
		local nose = -LONG / 2 + 0.2
		put("Lamp1", cf(-4.8, 4.6 - 2 * (1 - d), nose - 0.7 * (1 - d)) * ang(-1.2 * (1 - d), swing, swing))
		put("Bulb1", cf(-4.8, 4.6 - 2 * (1 - d), nose - 0.7 * (1 - d)) * ang(-1.2 * (1 - d), swing, swing))
		put("Lamp2", cf(4.8, 4.6, nose))
		put("Bulb2", cf(4.8, 4.6, nose))
		-- the wheel leans against the side until somebody holds it in its place
		d = soft(done[2])
		put(
			"Wheel1",
			cf(-WIDE / 2 + 0.2 - 1.7 * (1 - d), 2.2, -9.6 + 8.2 * (1 - d))
				* ang(d * 6, 0, 0)
				* ang(0, 0, -0.26 * (1 - d))
		)
		put("Wheel2", cf(WIDE / 2 - 0.2, 2.2, -9.6))
		put("Wheel3", cf(-WIDE / 2 + 0.2, 2.2, 10.4))
		put("Wheel4", cf(WIDE / 2 - 0.2, 2.2, 10.4))
		d = soft(done[3])
		put(
			"Patch",
			cf(SIDE - 0.2 - 1.6 * (1 - d), 3.6 - 2 * (1 - d), 14.6 + 2.6 * (1 - d))
				* ang(0.1 * (1 - d), 0, (1 - d) * 1.45)
		)
		-- light comes on with every repair
		local on = 0.2 + 0.8 * whole
		if step == "broken" then
			on *= if math.noise(t * 7, 3) > 0.12 + whole * 0.4 then 0.5 else 1
		end
		for i = 1, 2 do
			local p = parts["Bulb" .. i]
			if p then
				p.Color = c(84, 78, 62):Lerp(c(255, 255, 255), clamp(on, 0, 1))
			end
		end
		if parts.Panes then
			parts.Panes.Color = c(120, 110, 96):Lerp(c(255, 255, 255), clamp(0.3 + 0.7 * whole, 0, 1))
		end
		if shine then
			shine.Brightness = on * 1.5
		end
		for i, m in crew do
			if m.rises and not m.gone and since > m.at + 1.4 then
				-- in the light, up and gone, one after the other
				local k = since - m.at - 1.4
				local p = UNDER + v3((i - 2) * 2.4 * (1 - math.min(1, k / 2)), k * k * 4.5, i % 2 * 2)
				m.f:place(world(cf(p) * ang(0, k * 2, 0)))
				if k > 2.2 then
					m.gone = true
					m.f:place(cf(0, -400, 0))
				end
			elseif step == "broken" and (t + i * 1.3) % 4 < dt then
				m.f:hop(
					world(cf(m.home + v3(hash(i, math.floor(t)) - 0.5, 0, hash(math.floor(t), i) - 0.5))).Position,
					0.45
				)
			end
		end
	end)
	l.inside = STANDS.Position
end

return Spot
