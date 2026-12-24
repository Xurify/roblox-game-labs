--!strict
-- The tiny town behind the wall: a street of buttons between hills of books, under one string of lights.
--   local t = TownLook.new(parent)     yields while it is built
--   t:show(town, except?)        everything that stands there. except = this one still comes (see bring)
--   t:bring(what, k, from, scale, done)   the thing goes from your hands to its place, and windows light up around it
--   TownLook.place(what, k)      where it stands (y: the ground there)
--   t:welcome(on, at?)           they come running to the gate
--   t:step(dt, me)
-- The first houses are lit from the start. Every thing that comes brings light to a few more.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Look = require(script.Parent.Look)
local Figure = require(script.Parent.Figure)
local Things = require(script.Parent.Things)
local Make = require(script.Parent.Kit.Make)
local Homes = require(script.Parent.Tiny.Homes)
local Street = require(script.Parent.Tiny.Street)
local Town = require(ReplicatedStorage:WaitForChild("Shared", 10).Sim.Town)

local TownLook = {}
TownLook.__index = TownLook
local rgb, v3, cf, ang = Color3.fromRGB, Vector3.new, CFrame.new, CFrame.Angles
local M = Enum.Material
local pi, sin, cos = math.pi, math.sin, math.cos
local WARM = rgb(255, 184, 110)
local DARK = rgb(44, 50, 84)

local TALL = {
	clock = 17,
	globe = 16,
	lamp = 14,
	cake = 8,
	music = 9,
	teacup = 7,
	candle = 11,
	boat = 12,
	plant = 12,
	drum = 8,
} :: { [string]: number }

-- the hill: a valley open towards the gate. Distance from the middle line -> step
local MID, BEND = 150, 546
local STEPS = { { 26, 3 }, { 35.5, 9 }, { 45, 15 }, { 54.5, 21 } } -- from this far out, this high
local WALL, BACK, HIGH = 68, 614, 104
local function away(x: number, z: number): number
	return if x <= BEND then math.abs(z - MID) else math.sqrt((x - BEND) ^ 2 + (z - MID) ^ 2)
end
local function ground(x: number, z: number): number
	local r, y = away(x, z), 0
	for _, s in STEPS do
		if r >= s[1] then
			y = s[2]
		end
	end
	return y
end
-- a point on the valley side: s studs along, r out. Returns a frame whose look goes to the middle
local LINE = BEND - 478
local function along(s: number, r: number): CFrame
	local arc = pi * r
	local x, z, dx, dz
	if s < LINE then
		x, z, dx, dz = 478 + s, MID + r, 0, -1
	elseif s < LINE + arc then
		local a = (s - LINE) / r
		x, z = BEND + sin(a) * r, MID + cos(a) * r
		dx, dz = -sin(a), -cos(a)
	else
		x, z, dx, dz = BEND - (s - LINE - arc), MID - r, 0, 1
	end
	return CFrame.lookAt(v3(x, 0, z), v3(x + dx, 0, z + dz))
end
local function total(r: number): number
	return LINE * 2 + pi * r
end

type Folk = { f: Figure.Figure, home: Vector3, at: Vector3, yaw: number, h: number, hop: number, k: number }
type Home = {
	glow: BasePart?,
	at: Vector3,
	light: PointLight?,
	smoke: ParticleEmitter?,
	on: number,
	want: number,
	wait: number,
}
export type TownLook = typeof(setmetatable(
	{} :: {
		folder: Folder,
		live: Folder,
		folk: { Folk },
		homes: { Home },
		come: boolean,
		far: boolean,
		around: Vector3?, -- what they run to
		wide: number, -- and how close they stand
		flying: { model: Model, from: CFrame, to: CFrame, s0: number, s1: number, t: number, done: (() -> ())? }?,
		clock: number,
		lit: number,
	},
	TownLook
))

local function lightHome(h: Home, on: number)
	h.on = on
	local g = h.glow
	if g then
		g.Color = DARK:Lerp(rgb(255, 255, 255), on)
		g.Material = if on > 0.3 then M.Neon else M.SmoothPlastic
	end
	if h.light then
		h.light.Brightness = 0.8 * on
		h.light.Enabled = on > 0.02
	end
	if h.smoke then
		h.smoke.Enabled = on > 0.5
	end
end

local function smoke(at: Vector3, parent: Instance): ParticleEmitter
	local e = Instance.new("ParticleEmitter")
	e.Texture = "rbxasset://textures/particles/smoke_main.dds"
	e.Rate, e.Lifetime = 2.2, NumberRange.new(5, 7)
	e.Speed = NumberRange.new(1.1, 1.6)
	e.SpreadAngle = Vector2.new(7, 7)
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(1, 3.4) })
	e.Color = ColorSequence.new(rgb(255, 206, 170), rgb(140, 140, 200))
	e.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.15, 0.74),
		NumberSequenceKeypoint.new(1, 1),
	})
	e.RotSpeed = NumberRange.new(-14, 14)
	e.Rotation = NumberRange.new(0, 360)
	e.Acceleration = v3(0.12, 0.1, 0)
	e.LightInfluence = 0.4
	e.Enabled = false
	local p = Look.part(parent, "box", v3(0.4, 0.2, 0.4), cf(at), WARM, nil, 1)
	e.Parent = p
	return e
end

function TownLook.new(parent: Instance): TownLook
	local folder = Instance.new("Folder")
	folder.Name = "Town"
	folder.Parent = parent
	local live = Instance.new("Folder")
	live.Name = "Live"
	live.Parent = folder
	local self = setmetatable({
		folder = folder,
		live = live,
		folk = {},
		homes = {},
		come = false,
		far = false,
		around = nil,
		wide = 5,
		flying = nil,
		clock = 0,
		lit = 0,
	}, TownLook) :: TownLook
	local rng = Random.new(7)
	local jobs: { () -> () } = {}
	local function job(fn: () -> ())
		table.insert(jobs, fn)
	end
	local function free(x: number, z: number, r: number): boolean
		for _, t in Town.Things do
			if (x - t.x) ^ 2 + (z - t.z) ^ 2 < (r + 5.4) ^ 2 then
				return false
			end
		end
		return true
	end
	Look.box(folder, "townfloor", v3(456, -4, MID - WALL), v3(BACK, 0, MID + WALL)).Color = rgb(70, 132, 132);
	(folder:FindFirstChild("townfloor") :: Part).Material = M.Fabric

	-- ---------------------------------------------------------- the hill
	for k, st in STEPS do
		local r, y = st[1], st[2]
		local base = if k == 1 then 0 else STEPS[k - 1][2]
		local s = 5
		while s < total(r) do
			local at = along(s, r + 5.9)
			at = along(s * total(r + 5.9) / total(r), r + 5.9) * cf(0, base, 0)
			local pick = rng:NextInteger(1, 10)
			local turn = ang(0, rng:NextNumber(-0.03, 0.03), 0)
			if y - base >= 6 and pick <= 2 then
				job(function()
					Make.put("tdrawers", Street.drawers, at * turn, folder)
				end)
			elseif y - base >= 6 and pick <= 4 then
				local cell = if pick == 3 then 3 else 6
				local c = if pick == 3 then rgb(190, 58, 48) else rgb(52, 98, 140)
				job(function()
					Make.put("tblock" .. cell, Street.block(cell, c), at * turn, folder)
				end)
			else
				for i = 0, (y - base) / 3 - 1 do
					local c = rng:NextInteger(1, 7)
					local off = cf(rng:NextNumber(-0.3, 0.3), i * 3, rng:NextNumber(-0.7, 0.1))
						* ang(0, rng:NextNumber(-0.04, 0.04), 0)
					job(function()
						Make.put("tstep" .. c, Street.step(c), at * off, folder)
					end)
				end
			end
			s += 10.3
		end
		-- fence along the edge
		local f = 6
		while f < total(r) do
			local at = along(f, r + 0.6)
			if rng:NextNumber() < 0.5 then
				job(function()
					Make.put("fence", Street.fence, at * cf(0, y, 0), folder)
				end)
			end
			f += 6.6
		end
	end

	-- ---------------------------------------------------------- houses
	local n = 0
	for k, st in STEPS do
		local r, y = st[1] + 5.2, st[2]
		local s = 10 + k * 1.5
		while s < total(r) - 6 do
			n += 1
			local kind = Homes.kinds[(n * 5 + k * 3) % #Homes.kinds + 1]
			local wide = kind.wide + rng:NextNumber(0.6, 2)
			local at = along(s + wide / 2, r)
			local p = at.Position
			if free(p.X, p.Z, wide * 0.42) then
				local grow = rng:NextNumber(0.86, 1.06) * (if k == 4 then 1.1 else 1)
				local turn = rng:NextNumber(-0.12, 0.12)
				local h: Home =
					{ glow = nil, at = p + v3(0, y, 0), light = nil, smoke = nil, on = 0, want = 0, wait = 0 }
				table.insert(self.homes, h)
				local puffs, lights = n % 3 == 0, k < 3 and n % 3 == 1
				job(function()
					local m = Make.put(kind.name, kind.draw, at * cf(0, y, 0) * ang(0, turn, 0), folder, grow)
					h.glow = m:FindFirstChild("glow") :: BasePart?
					if lights then
						local bulb = Look.part(folder, "box", v3(0.2, 0.2, 0.2), at * cf(0, y + 3.4, -6), WARM, nil, 1)
						h.light = Look.light(bulb, WARM, 0, 15)
					end
					if puffs then
						h.smoke = smoke(p + v3(0, y + 11 * grow, 0), folder)
					end
				end)
				s += wide
			else
				s += 4
			end
		end
	end
	-- the nearest to the square light up first, a few high up among them
	table.sort(self.homes, function(a: Home, b: Home)
		return (a.at - v3(528, 0, 150)).Magnitude < (b.at - v3(528, 0, 150)).Magnitude
	end)

	-- ---------------------------------------------------------- square and street
	job(function()
		local cream, red = rgb(180, 154, 118), rgb(164, 50, 48)
		local list = { cream, red, rgb(70, 112, 128), rgb(196, 138, 62), rgb(120, 80, 62), rgb(150, 126, 140) }
		local spots: { { number } } = {}
		for _ = 1, 2600 do
			local x, z = rng:NextNumber(474, 574), rng:NextNumber(125, 175)
			local r = rng:NextNumber(0.7, 1.7) * (if #spots < 130 then 1.25 else 0.8)
			local street = math.abs(z - MID) < 5 and x < 505
			local ok = away(x, z) < 25 - r
				and (street or (x - 524) ^ 2 + (z - MID) ^ 2 < 30 ^ 2 or rng:NextNumber() < 0.2)
			if ok then
				for _, q in spots do
					if (q[1] - x) ^ 2 + (q[2] - z) ^ 2 < (q[3] + r + 0.08) ^ 2 then
						ok = false
						break
					end
				end
			end
			if ok then
				table.insert(spots, { x, z, r })
			end
		end
		for i, q in spots do
			local c = if (q[1] - 520) ^ 2 + (q[2] - MID) ^ 2 < 100 then (i % 2) + 1 else i % #list + 1
			Make.put(
				"button" .. c,
				Street.button(list[c], if c % 2 == 0 then 4 else 2),
				cf(q[1], -0.02, q[2]) * ang(0, i, 0),
				folder,
				q[3]
			)
		end
	end)
	for _, t in Town.Things do
		job(function()
			Make.put("plinth", Street.plinth, cf(t.x, ground(t.x, t.z), t.z) * ang(0, t.x, 0), folder)
		end)
	end
	job(function()
		Make.put("fountain", Street.fountain, cf(534, 0, 150), folder)
	end)
	for _, q in
		{
			{ 490, 140 },
			{ 490, 160 },
			{ 512, 163 },
			{ 512, 137 },
			{ 533, 163 },
			{ 533, 137 },
			{ 558, 166 },
			{ 558, 134 },
		}
	do
		job(function()
			local at = cf(q[1], 0, q[2]) * ang(0, if q[2] > MID then 0 else pi, 0)
			local m = Make.put("lamp", Street.lamp, at, folder)
			local glow = m:FindFirstChild("glow")
			if glow then
				Look.light(glow, WARM, 0.42, 22)
			end
		end)
	end
	for _, q in
		{
			{ 498, 122.6 },
			{ 540, 112 },
			{ 556, 186 },
			{ 497, 187 },
			{ 576, 168 },
			{ 582, 132 },
			{ 562, 108 },
			{ 494, 177.5 },
			{ 534, 194 },
			{ 548, 124.4 },
		}
	do
		job(function()
			local s = rng:NextNumber(0.75, 1.15)
			Make.put("twig", Street.twig, cf(q[1], ground(q[1], q[2]), q[2]) * ang(0, q[1], 0), folder, s)
		end)
	end
	for _, q in { { 484, 128 }, { 512, 125.6 }, { 526, 174 }, { 545, 172 }, { 484, 171 }, { 566, 139 } } do
		job(function()
			Make.put("moss", Street.moss, cf(q[1], 0, q[2]) * ang(0, q[1], 0), folder, 0.9)
		end)
	end
	for _, q in
		{ { 14, 1 }, { 58, 1 }, { 100, 1 }, { 150, 1 }, { 40, 2 }, { 110, 2 }, { 180, 2 }, { 80, 3 }, { 160, 3 } }
	do
		job(function()
			local st = STEPS[q[2]]
			local at = along(q[1], st[1] - 1.4) * cf(0, if q[2] == 1 then 0 else STEPS[q[2] - 1][2], 0)
			Make.put("ladder", Street.ladder, at * ang(-0.24, 0, 0), folder, if q[2] == 1 then 0.55 else 0.86)
		end)
	end
	for i, q in { { 520, 14, 124, 2.4 }, { 536, 13, 178, 2.0 }, { 500, 15, 178, 1.9 }, { 556, 19, 118, 2.2 } } do
		job(function()
			Make.put("washing", Street.washing, cf(q[1], q[2], q[3]) * ang(0, (i % 2 - 0.5) * 0.3, 0), folder, 0.95)
		end)
	end

	-- ---------------------------------------------------------- the gate
	job(function()
		local a, b = rgb(230, 168, 58), rgb(190, 58, 48)
		Make.put("pencil1", Street.pencil(a), cf(479, 0, 143.5) * ang(0, 0, 0.05), folder)
		Make.put("pencil2", Street.pencil(b), cf(479, 0, 156.5) * ang(0, 0, -0.04), folder)
		Make.put("gate", function(p: Make.Pen)
			p("wood"):box(v3(0.5, 2.2, 14.6), 0.1, cf(0, 0, 0), rgb(240, 200, 120))
			for i = -13, 13 do
				p("paint"):box(
					v3(0.04, if i % 5 == 0 then 1 else 0.55, 0.1),
					0.01,
					cf(-0.26, 1.05 - (if i % 5 == 0 then 0.5 else 0.28), i * 0.5),
					rgb(70, 46, 36)
				)
			end
			for _, s in { -1, 1 } do
				p("cloth"):tube(
					{ v3(-0.5, -1, s * 6.4), v3(0.5, 1, s * 6.7), v3(-0.5, 1, s * 6.2), v3(0.5, -1, s * 6.5) },
					0.12,
					5,
					rgb(190, 58, 48)
				)
			end
		end, cf(479, 9.4, 150), folder)
	end)

	-- ---------------------------------------------------------- lights from wall to wall
	job(function()
		local wires: { { Vector3 } } = {}
		local bulbs: { { any } } = {}
		local hues = { rgb(232, 96, 40), rgb(232, 110, 56), rgb(220, 44, 32), rgb(232, 96, 40), rgb(50, 120, 150) }
		local ends = {
			{ v3(484, 25, 96), v3(520, 30, 204), 9 },
			{ v3(520, 30, 204), v3(540, 31, 94), 9 },
			{ v3(540, 31, 94), v3(568, 34, 206), 10 },
			{ v3(568, 34, 206), v3(590, 36, 110), 9 },
			{ v3(500, 36, 90), v3(592, 40, 190), 9 },
		}
		for i, e in ends do
			local line = Make.hang(e[1] :: any, e[2] :: any, e[3] :: any, 26)
			table.insert(wires, line)
			for j = 2, 25, 2 do
				table.insert(bulbs, { line[j], hues[(i * 3 + j // 2) % #hues + 1] })
			end
		end
		Make.put("strings", function(p: Make.Pen)
			for _, w in wires do
				p("paint"):tube(w, 0.12, 5, rgb(34, 60, 52))
			end
			for _, b in bulbs do
				local at = cf(b[1])
				p("paint"):lathe(
					{ Vector2.new(0.3, 0), Vector2.new(0.34, -0.5), Vector2.new(0.24, -0.6) },
					8,
					at,
					rgb(34, 60, 52)
				)
				p("glow"):blob(v3(0.95, 1.6, 0.95), 1, at * cf(0, -1.2, 0), b[2])
			end
		end, CFrame.identity, folder)
	end)
	for i, at in { v3(524, 27, 150), v3(560, 30, 150), v3(496, 24, 150) } do
		Look.light(
			Look.part(folder, "box", v3(0.2, 0.2, 0.2), cf(at), WARM, nil, 1),
			rgb(255, 178, 104),
			if i == 1 then 1.15 else 0.7,
			60,
			i == 1
		)
	end

	-- ---------------------------------------------------------- the inside of the wall
	local side = BACK - 456
	for i, s in { -1, 1 } do
		job(function()
			Make.put(
				"laths" .. i,
				Street.laths(side, HIGH, i * 3),
				cf(456 + side / 2, 0, MID + s * WALL) * ang(0, if s > 0 then 0 else pi, 0),
				folder
			)
		end)
	end
	job(function()
		Make.put("laths3", Street.laths(WALL * 2, HIGH, 11), cf(BACK, 0, MID) * ang(0, -pi / 2, 0), folder)
	end)
	job(function()
		local list =
			{ { 606, 108 }, { 606, 192 }, { 566, 214.6 }, { 516, 214.6 }, { 566, 85.4 }, { 516, 85.4 }, { 606, 150 } }
		for _, q in list do
			Make.put("beam", Street.beam(HIGH), cf(q[1], 0, q[2]), folder)
		end
		-- across, far up
		for i, x in { 500, 548, 596 } do
			Make.put("beam", Street.beam(HIGH), cf(x, 66 + i * 4, MID - 52) * ang(pi / 2, 0, 0), folder)
		end
	end)
	job(function()
		Make.put("nail", Street.nail, cf(601, 42, 150) * ang(0, pi / 2, 0), folder, 1.1)
	end)
	-- the wall towards the hall, left and right of the gate
	for _, q in { { MID - WALL, 147, 0 }, { 153, MID + WALL, 0 }, { 147, 153, 6 } } do
		local p = Look.box(folder, "townwall", v3(464, q[3], q[1]), v3(472, HIGH, q[2]))
		p.Color, p.Material = rgb(74, 58, 72), M.WoodPlanks
	end
	Look.box(folder, "ceiling", v3(456, HIGH, MID - WALL), v3(BACK, HIGH + 4, MID + WALL)).Color = rgb(20, 18, 36)

	-- nail holes: the stars of this sky. And cold light on the wood up there
	job(function()
		Make.put("holes", function(p: Make.Pen)
			for i = 0, 190 do
				local y = 44 + (i * 0.618 % 1) ^ 1.3 * 56
				local z = (i * 0.7548 % 1 - 0.5) * WALL * 1.9
				local s = 0.2 + (i * 0.371 % 1) ^ 4 * 0.7
				p("glow"):blob(v3(0.2, s, s), 0, cf(BACK - 0.9, y, MID + z), rgb(170, 196, 255))
				local x = 480 + (i * 0.7548 % 1) * 130
				p("glow"):blob(
					v3(s, s, 0.2),
					0,
					cf(x, y, MID + (if i % 2 == 0 then 1 else -1) * (WALL - 0.9)),
					rgb(170, 196, 255)
				)
			end
		end, CFrame.identity, folder)
	end)
	for _, at in
		{ v3(592, 62, 112), v3(592, 62, 188), v3(550, 60, 206), v3(550, 60, 94), v3(504, 56, 206), v3(504, 56, 94) }
	do
		Look.light(Look.part(folder, "box", v3(0.2, 0.2, 0.2), cf(at), WARM, nil, 1), rgb(116, 106, 216), 1.3, 60)
	end

	-- moonlight through a crack, high up
	local crack = v3(590, 86, MID - WALL + 1.4)
	Look.part(folder, "box", v3(20, 2.2, 0.4), cf(crack) * ang(0, 0, 0.16), rgb(190, 212, 255), M.Neon)
	local moon =
		Look.part(folder, "box", v3(0.2, 0.2, 0.2), CFrame.lookAt(crack + v3(0, 0, 2), v3(556, 6, 164)), WARM, nil, 1)
	local spot = Instance.new("SpotLight")
	spot.Color, spot.Brightness, spot.Range, spot.Angle = rgb(128, 160, 255), 5, 60, 70
	spot.Shadows = false
	spot.Parent = moon
	for i = 1, 3 do
		local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
		a0.Parent, a1.Parent = folder:FindFirstChild("townfloor"), folder:FindFirstChild("townfloor")
		a0.WorldPosition = crack + v3(i * 5 - 10, 0, 1)
		a1.WorldPosition = v3(552 + i * 9, 4, 162 + i * 5)
		local b = Instance.new("Beam")
		b.Attachment0, b.Attachment1 = a0, a1
		b.Width0, b.Width1 = 3, 17
		b.FaceCamera = true
		b.LightEmission, b.LightInfluence = 1, 0
		b.Color = ColorSequence.new(rgb(140, 168, 255))
		b.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.86),
			NumberSequenceKeypoint.new(0.6, 0.94),
			NumberSequenceKeypoint.new(1, 1),
		})
		b.Segments = 1
		b.Parent = folder
	end
	Make.all(jobs)
	return self
end

local function spot(what: string, k: number): CFrame
	local t = Town.Of[what]
	local a = k * 2.4 + t.x
	local off = if k <= 1 then v3() else v3(cos(a) * 7.6, 0, sin(a) * 7.6)
	local at = v3(t.x, 0, t.z) + off
	return cf(at + v3(0, ground(at.X, at.Z) + (if k <= 1 then 0.85 else 0), 0))
		* ang(0, if t.z > 150 then 0 elseif t.z < 150 then pi else pi / 2, 0)
end
local function scaleOf(what: string, k: number): number
	return (TALL[what] or 9) / Things.tall[what] * (if k > 1 then 0.45 else 1)
end

-- where the k-th one of a thing stands
function TownLook.place(what: string, k: number): Vector3
	return spot(what, k).Position
end
TownLook.ground = ground

local BASE, EACH = 22, 5 -- houses with light at the start, and more for every thing
function TownLook.show(self: TownLook, data: any, except: string?)
	self.live:ClearAllChildren()
	for _, p in self.folk do
		p.f:destroy()
	end
	table.clear(self.folk)
	self.flying, self.around, self.wide = nil, nil, 5
	local n = 0
	for what, count in data.things do
		for k = 1, math.min(count, 5) do
			if not (what == except and k == count) then
				local m = Things.make(what, self.live)
				Things.scale(m, scaleOf(what, k))
				m:PivotTo(spot(what, k))
				n += 1
			end
		end
	end
	-- every little bulb you ever picked up hangs here, up to 48: along the edge of the second step
	local hues = { rgb(255, 206, 110), rgb(255, 112, 92), rgb(120, 190, 255), rgb(140, 230, 150) }
	for i = 1, math.min(48, data.bulbs or 0) do
		local k = (i * 7 - 1) % 48
		local at = along(20 + k / 47 * (total(35) - 40), 35) * cf(0, 9 + 2.6 - 0.7 * sin(k * pi / 4) ^ 2, 0)
		Look.part(self.live, "egg", v3(0.8, 1.2, 0.8), at, hues[i % 4 + 1], M.Neon)
	end
	self.lit = math.min(#self.homes, BASE + n * EACH)
	for i, h in self.homes do
		-- a few of the first ones stand high up
		h.want = if i <= self.lit or (i * 7) % 5 == 0 then 1 else 0
		h.wait = 0
		lightHome(h, h.want)
	end
	for i = 1, math.min(16, 11 + n) do
		local a = i * 2.4
		local home = v3(518 + cos(a) * (9 + i % 3 * 4), 0, 150 + sin(a) * (8 + i % 4 * 3))
		table.insert(self.folk, {
			f = Figure.new(self.live, i + 4),
			home = home,
			at = home,
			yaw = i,
			h = 1.6 + (i * 0.37) % 0.5,
			hop = 0,
			k = i,
		})
	end
end

function TownLook.bring(self: TownLook, what: string, k: number, from: CFrame, s0: number, done: (() -> ())?)
	local m = Things.make(what, self.live)
	Things.scale(m, s0)
	self.flying = { model = m, from = from, to = spot(what, k), s0 = s0, s1 = scaleOf(what, k), t = 0, done = done }
	self.around, self.wide = spot(what, k).Position, 3 + Things.tall[what] * scaleOf(what, k) * 0.32
end

-- everybody comes. With a place: nothing was brought in, they stand on the far side of it and look towards the gate
function TownLook.welcome(self: TownLook, on: boolean, at: Vector3?)
	self.come, self.far = on, at ~= nil
	self.around = at or self.around
end

function TownLook.step(self: TownLook, dt: number, me: Vector3?)
	self.clock += dt
	local fly = self.flying
	if fly then
		fly.t = math.min(1, fly.t + dt / 2.2)
		local u = fly.t
		local e = u * u * (3 - 2 * u)
		local at = fly.from.Position:Lerp(fly.to.Position, e) + v3(0, sin(u * pi) * 9, 0)
		Things.scale(fly.model, fly.s0 * (fly.s1 / fly.s0) ^ e)
		fly.model:PivotTo(cf(at) * ang(0, e * pi * 2, 0) * fly.to.Rotation)
		if u >= 1 then
			self.flying = nil
			-- light goes on in more houses, one after the other
			for i = 1, #self.homes do
				local h = self.homes[i]
				if h.want == 0 and i <= self.lit + EACH then
					h.want, h.wait = 1, (i - self.lit) * 0.22
				end
			end
			self.lit = math.min(#self.homes, self.lit + EACH)
			for _, p in self.folk do
				p.hop = 3.4
			end
			if fly.done then
				fly.done()
			end
		end
	end
	if not me or me.X < 380 then
		return
	end
	for _, h in self.homes do
		if h.on < h.want then
			h.wait -= dt
			if h.wait <= 0 then
				lightHome(h, math.min(h.want, h.on + dt * 3))
			end
		end
	end
	for _, p in self.folk do
		local goal = p.home
		local mid = self.around or v3(486, 0, me.Z)
		if self.come then
			-- a half circle around what came in, on the side of the gate; with empty hands around you
			local a = (if self.far then 0 else pi) + ((p.k - 0.5) / math.max(1, #self.folk) - 0.5) * 3
			goal = v3(mid.X, 0, mid.Z) + v3(cos(a), 0, sin(a)) * (self.wide + (p.k % 3) * 1.4)
		else
			goal += v3(cos(self.clock * 0.13 + p.k * 2), 0, sin(self.clock * 0.17 + p.k)) * 4
		end
		local d = v3(goal.X - p.at.X, 0, goal.Z - p.at.Z)
		local v = 0
		if d.Magnitude > 0.6 then
			v = math.min(if self.come then 15 + p.k % 4 else 3, d.Magnitude * 4)
			p.at += d.Unit * v * dt
		end
		local face = if d.Magnitude > 0.9 then d elseif self.come then v3(mid.X - p.at.X, 0, mid.Z - p.at.Z) else nil
		if face and face.Magnitude > 0.1 then
			local want = math.atan2(-face.X, -face.Z)
			p.yaw += ((want - p.yaw + pi) % (2 * pi) - pi) * (1 - math.exp(-9 * dt))
		end
		p.hop = math.max(0, p.hop - dt)
		local y = if p.hop > 0 then math.abs(sin(self.clock * 7 + p.k)) * 0.9 else 0
		local floor = ground(p.at.X, p.at.Z)
		p.f:pose(cf(p.at + v3(0, y + floor + 0.12, 0)) * ang(0, p.yaw, 0), p.h, dt, {
			speed = v / p.h,
			air = y > 0.2,
			wave = self.come and v < 1 and (p.k + math.floor(self.clock)) % 3 == 0,
		})
	end
end

return TownLook
