--!strict
--!native
--[[ Toys: the low wooden chest beside the driver with the big lever in it. Small carved toys stand on it, one for each thing the bus
can be. The lever leans towards the one that is on, and a small lamp in front of it shines. Until the water comes for the first
time a cloth lies over all of it (Sim/Cloth).
**A new vehicle is one more line in Toys.LIST**: `modes` = the values of state.water that mean it, `carve` draws it on a round plate
at the origin, about 0.8 long, its nose to -Z. The plates, the lamps and the lean of the lever move together by themselves. ]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local BusPlan = require(ReplicatedStorage.Shared.BusPlan)

local client = script.Parent.Parent.Parent
local Mesh = require(client.Kit.Mesh)
local Carve = require(client.Road.Kit.Carve)
local Art = require(script.Parent.Art)

local Toys = {}
local v2, v3, cf, ang = Vector2.new, Vector3.new, CFrame.new, CFrame.Angles
local pi = math.pi
local C = Art.colour

export type Toy = { id: string, modes: { [string]: boolean }, carve: (Mesh.Builder) -> () }
Toys.LIST = {
	{
		id = "bus",
		modes = { dry = true },
		carve = function(s)
			s:box(v3(0.38, 0.22, 0.78), 0.06, cf(0, 0.21, 0), C.coat)
			s:box(v3(0.36, 0.22, 0.7), 0.07, cf(0, 0.41, 0.02), C.cream)
			for k = -1, 1 do
				s:box(v3(0.385, 0.12, 0.15), 0.02, cf(0, 0.41, k * 0.21 + 0.02), C.navy)
			end
			for _, x in { -0.18, 0.18 } do
				for _, z in { -0.22, 0.22 } do
					s:lathe(
						{ v2(0, -0.04), v2(0.11, -0.04), v2(0.11, 0.04), v2(0, 0.04) },
						14,
						cf(x, 0.11, z) * ang(0, 0, pi / 2),
						C.bark
					)
				end
			end
		end,
	},
	{
		id = "boat",
		modes = { boat = true, roofs = true },
		carve = function(s)
			local side = ang(0, pi / 2, 0)
			s:extrude({ v2(-0.36, 0.3), v2(-0.24, 0.03), v2(0.26, 0.03), v2(0.42, 0.34) }, 0.34, 0.06, side, C.coral)
			s:tube({ v3(0, 0.24, 0), v3(0, 0.98, 0) }, 0.03, 6, C.oak)
			s:extrude({ v2(0.05, 0.38), v2(0.36, 0.4), v2(0.05, 0.93) }, 0.04, 0.01, side, C.cream)
			s:extrude({ v2(-0.05, 0.42), v2(-0.05, 0.82), v2(-0.27, 0.42) }, 0.04, 0.01, side, C.cream)
		end,
	},
	{
		id = "submarine",
		modes = { dive = true },
		carve = function(s)
			s:blob(v3(0.38, 0.38, 0.86), 2, cf(0, 0.22, 0), C.teal)
			s:lathe({ v2(0.12, 0), v2(0.11, 0.16), v2(0, 0.18) }, 12, cf(0, 0.36, 0.03), C.teal)
			s:tube({ v3(0, 0.5, 0.03), v3(0, 0.72, 0.03), v3(0, 0.72, -0.1) }, 0.03, 6, C.coat)
			for k = -1, 1 do
				s:blob(v3(0.42, 0.12, 0.12), 1, cf(0, 0.25, k * 0.2), C.cream)
			end
			s:box(v3(0.4, 0.05, 0.12), 0.02, cf(0, 0.22, 0.38), C.coral)
		end,
	},
	{
		id = "blimp",
		modes = { air = true },
		carve = function(s)
			-- the bus hangs small under a patched balloon
			s:box(v3(0.2, 0.17, 0.38), 0.05, cf(0, 0.12, 0), C.coat)
			s:box(v3(0.21, 0.06, 0.3), 0.02, cf(0, 0.15, 0), C.navy)
			for _, z in { -0.14, 0.14 } do
				s:tube({ v3(-0.08, 0.18, z), v3(-0.16, 0.46, z * 1.3) }, 0.016, 5, C.oak)
				s:tube({ v3(0.08, 0.18, z), v3(0.16, 0.46, z * 1.3) }, 0.016, 5, C.oak)
			end
			s:blob(v3(0.52, 0.5, 0.94), 2, cf(0, 0.62, 0), C.cream)
			s:blob(v3(0.535, 0.515, 0.3), 2, cf(0, 0.62, 0), C.coral)
			s:box(v3(0.05, 0.42, 0.18), 0.02, cf(0, 0.64, 0.44), C.teal)
			s:box(v3(0.46, 0.05, 0.18), 0.02, cf(0, 0.62, 0.44), C.teal)
		end,
	},
} :: { Toy }

-- the chest: its middle, how long it is. The lever stands in its slot at PIVOT
local GRIP: Vector3 = BusPlan.LEVER.Position
local BOX = BusPlan.CHEST
local LONG: number, TOP: number = BOX.z1 - BOX.z0, BOX.high
local MID = v3((BOX.x0 + BOX.x1) / 2, 0.9, (BOX.z0 + BOX.z1) / 2)
local PIVOT = v3(GRIP.X, 0.9, MID.Z)
local SHELF_X = PIVOT.X + 0.6 -- the row of plates, on the side of the aisle
local REACH = 0.86 -- half the way from the first plate to the last

-- so far from the middle stands plate i of n: the first one is the nearest to the aisle
function Toys.place(i: number, n: number): number
	return if n < 2 then 0 else REACH - (i - 1) / (n - 1) * REACH * 2
end
-- the toy that is this water, or nil: then no lamp shines and the lever stands upright
function Toys.index(water: string): number?
	for i, toy in Toys.LIST do
		if toy.modes[water] then
			return i
		end
	end
	return nil
end
-- how far the lever leans then
function Toys.lean(i: number?): number
	return if i then Toys.place(i, #Toys.LIST) / REACH * 0.42 else 0
end

local function cloth(): Mesh.Builder
	-- what lies under it shows: the lever in front, the toys behind, soft edges down to the floor
	local b = Mesh.new()
	local n = #Toys.LIST
	local first = PIVOT + v3(0, math.cos(Toys.lean(1)) * 2.75, math.sin(Toys.lean(1)) * 2.75)
	local function high(x: number, z: number): number
		local y = TOP + 0.14
		local d = math.max(math.sqrt((x - first.X) ^ 2 + (z - first.Z) ^ 2) - 0.36, 0)
		y = math.max(y, first.Y + 0.34 - d * 1.5)
		for i = 1, n do
			local e = math.max(math.sqrt((x - SHELF_X) ^ 2 + (z - MID.Z - Toys.place(i, n)) ^ 2) - 0.34, 0)
			y = math.max(y, TOP + 1.2 - e * 1.6)
		end
		return y
	end
	local across, along = 24, 36
	local ids: { { number } } = {}
	local half, long, drop = 0.98, LONG / 2 + 0.12, 0.9
	local HEM = 0.34
	for j = 0, along do
		ids[j] = {}
		for i = 0, across do
			local u, v = (i / across * 2 - 1) * (half + drop), (j / along * 2 - 1) * (long + drop)
			local x, z = math.clamp(u, -half, half), math.clamp(v, -long, long)
			local out = v2(u - x, v - z)
			local over = math.min(out.Magnitude / drop, 1)
			local y = high(MID.X + x, MID.Z + z)
			local tone = 1
			if over > 0 then
				-- what hangs falls in folds, all of it down to the same hem
				local fold = math.sin((u - v) * 6.5) * over
				local way = out.Unit * (0.05 + 0.1 * over + 0.06 * fold)
				x, z = x + way.X, z + way.Y
				y += (HEM + 0.03 * fold - y) * over
				tone += fold * 0.12
			end
			-- a checked tea towel. In plain blue the two humps looked like the knees of whoever stood there
			local checks = (if i // 3 % 2 == 0 then 1 else 0) + (if j // 3 % 2 == 0 then 1 else 0)
			local col = if over > 0.8 then C.cream else C.cream:Lerp(C.coral, checks * 0.42)
			ids[j][i] = b:vert(v3(MID.X + x, y, MID.Z + z), Color3.new(col.R * tone, col.G * tone, col.B * tone))
		end
	end
	for j = 1, along do
		for i = 1, across do
			b:quad(ids[j - 1][i - 1], ids[j][i - 1], ids[j][i], ids[j - 1][i])
		end
	end
	return b
end

export type Chest = {
	lever: any, -- Art.Loose with its home: PIVOT, upright
	lamps: { BasePart },
	cloth: Art.Loose?, -- not there until somebody asks for it
	model: Model,
	k: number, -- how far the lever leans now
	want: number,
	on: number?, -- the toy that is lit
	away: number?, -- 0 to 1: the cloth is being pulled off
	to: Vector3, -- by whom
}

function Toys.build(model: Model): Chest
	local s = Mesh.new()
	s:box(v3(1.7, 0.16, LONG), 0.06, cf(MID.X, 0.08, MID.Z), C.bark)
	s:box(v3(1.58, 1, LONG - 0.12), 0.14, cf(MID.X, 0.62, MID.Z), C.oak)
	s:box(v3(1.74, 0.14, LONG + 0.04), 0.06, cf(MID.X, TOP - 0.07, MID.Z), C.honey)
	-- a handle for whoever wants to look inside, and the slot
	s:box(v3(0.7, 0.1, 0.1), 0.04, cf(MID.X, 0.78, MID.Z + LONG / 2 - 0.03), C.honey)
	s:box(v3(0.24, 0.04, 1.4), 0.015, cf(PIVOT.X, TOP + 0.005, PIVOT.Z), C.bark)
	local n = #Toys.LIST
	-- as many as there are: with four they stand closer and are a little smaller
	local size = math.min(1, REACH * 2 / math.max(n - 1, 1) / 0.86)
	local lamps: { BasePart } = {}
	for i, toy in Toys.LIST do
		local z = MID.Z + Toys.place(i, n)
		s:lathe(
			{ v2(0.43 * size, 0), v2(0.43 * size, 0.05), v2(0.38 * size, 0.08), v2(0, 0.08) },
			24,
			cf(SHELF_X, TOP, z),
			C.cream
		)
		local b = Mesh.new()
		toy.carve(b)
		for k, p in b.p do
			b.p[k] = p * size
		end
		-- the nose to the aisle and a little to whoever sits at the wheel
		s:add(b, cf(SHELF_X, TOP + 0.08, z) * ang(0, -pi / 2 - 0.5, 0))
		local lamp = Carve.part(
			model,
			v3(0.08, 0.2, 0.2),
			cf(PIVOT.X + 0.16, TOP + 0.03, z) * ang(0, 0, pi / 2),
			C.out,
			Enum.Material.Neon
		)
		lamp.Shape = Enum.PartType.Cylinder
		lamp.CastShadow = false
		lamp.Name = "ModeLamp" .. i
		lamps[i] = lamp :: BasePart
	end
	s:shade({ low = 0.8, high = 1.06, under = 0.2, grain = 0.03 })
	Art.set(s, model, "LeverStand", { smooth = 50 })

	local l = Mesh.new()
	l:lathe({ v2(0.2, -0.24), v2(0.26, -0.12), v2(0.26, 0.12), v2(0.2, 0.24) }, 12, ang(0, 0, pi / 2), C.honey)
	l:tube({ v3(0, 0, 0), v3(0, 2.25, 0) }, function(t)
		return 0.13 - t * 0.04
	end, 9, C.honey)
	l:lathe(
		{ v2(0.11, 1.95), v2(0.17, 2.05), v2(0.2, 2.3), v2(0.25, 2.52), v2(0.2, 2.78), v2(0, 2.86) },
		14,
		nil,
		C.coral
	)
	l:shade({ low = 0.85, high = 1.08 })
	local lever: any = Art.loose(l, model, "Lever", { smooth = 60 })
	local lean = Toys.lean(1)
	if lever then
		lever.home = cf(PIVOT)
		lever.part.CFrame = lever.home * ang(lean, 0, 0) * lever.off
	end
	return {
		lever = lever,
		lamps = lamps,
		cloth = nil,
		model = model,
		k = lean,
		want = lean,
		on = 1,
		away = nil,
		to = PIVOT,
	}
end

-- The bus is this now. progress: somebody is pulling the lever, so far towards `to`
function Toys.set(chest: Chest, water: string, progress: number?, to: string?)
	local here = Toys.index(water)
	chest.on = here
	chest.want = Toys.lean(here)
	if progress and to then
		chest.want += (Toys.lean(Toys.index(to)) - chest.want) * math.clamp(progress, 0, 1)
	end
end

-- on: it lies there. Off: from = who pulls it, or nobody and it slides down
function Toys.cover(chest: Chest, on: boolean, from: Vector3?)
	if on then
		if not chest.cloth then
			local made = Art.loose(cloth(), chest.model, "LeverCloth", { smooth = 70, uv = 1.5, dress = Art.weave() })
			chest.cloth = made
			if made then
				(made.part :: any).DoubleSided = true
			end
		end
		local c = chest.cloth
		if c then
			chest.away = nil
			c.part.Size, c.part.CFrame, c.part.Transparency = c.size, c.off, 0
		end
	elseif chest.cloth and not chest.away then
		chest.away = 0
		chest.to = from or MID + v3(1.6, 0, 1.4)
	end
end

function Toys.step(chest: Chest, dt: number, shiver: number, parts: { BasePart }, frames: { CFrame })
	chest.k += (chest.want - chest.k) * (1 - math.exp(-dt * 8))
	if chest.lever then
		table.insert(parts, chest.lever.part)
		table.insert(frames, chest.lever.home * ang(chest.k, 0, shiver * 2) * chest.lever.off)
	end
	for i, p in chest.lamps do
		local col = if chest.on == i then C.burn else C.out
		if p.Color ~= col then
			p.Color = col
		end
	end
	local c, away = chest.cloth, chest.away
	if c and away then
		-- up over the grip, then into the paws of whoever pulls
		away += dt / 0.75
		chest.away = away
		if away >= 1 then
			c.part:Destroy()
			chest.cloth, chest.away = nil, nil
			return
		end
		local k = away * away * (3 - 2 * away)
		local from = c.off.Position
		local to = chest.to + v3(0, 2.2, 0)
		c.part.Size = c.size * v3(1 - 0.8 * k, 1 - 0.7 * k, 1 - 0.85 * k)
		table.insert(parts, c.part)
		table.insert(frames, cf(from:Lerp(to, k) + v3(0, math.sin(k * pi) * 1.7, 0)) * ang(0.5 * k, 0.6 * k, 0))
	end
end

return Toys
