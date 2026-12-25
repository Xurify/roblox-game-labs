--!strict
--!native
--[[ Rack: the drying rack over the first bench on the left, with its heater under the window.
Blankets hang over wooden rungs like washing: heavy and dark while they are wet, they drip on the heater, steam, and flutter when
they are dry. They swing when the bus brakes and lean in its bends. Pushed aside they slide to the wall like curtains.

  local r = Rack.build(model)                 r.hung = what the mirror has to show
  Rack.set(r, hang, damp, level, aside)       hang = how dry each one is, 0 to 1; damp = seats with a wet one on them
  Rack.step(r, dt, t, swing, sway, bob)       swing: forward and back, sway: to the sides
  Rack.bundle() -> Model?                     a wet blanket in an armful, foot at the pivot ]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local BusPlan = require(ReplicatedStorage.Shared.BusPlan)
local client = script.Parent.Parent.Parent
local Mesh = require(client.Kit.Mesh)
local Carve = require(client.Road.Kit.Carve)
local Art = require(script.Parent.Art)
local Surface = require(script.Parent.Parent.Parent.Kit.Surface)

local Rack = {}
local v2, v3, cf, ang = Vector2.new, Vector3.new, CFrame.new, CFrame.Angles
local pi, sin, cos, abs, exp = math.pi, math.sin, math.cos, math.abs, math.exp
local C = Art.colour
local X, TOP = -6.62, 8.72 -- the middle of the rungs and how high they are
local WIDE, LONG = 2.16, 2.46 -- one blanket; its lower edge hangs at 6.26
local PIECE = LONG / 3
local LIFT = 2.1 -- so far a rack on a pulley goes up
-- three rungs for the first rack, two more for the bigger one
local RUNGS = { -10.7, -9.35, -8, -12, -6.7 }
local CLOTH = {
	{ C.coral, C.cream, C.mustard },
	{ C.teal, C.mustard, C.cream },
	{ C.mustard, C.plum, C.cream },
	{ C.petrol, C.cream, C.coral },
	{ C.plum, C.rose, C.cream },
}

-- what is knitted into them: a moon, a fish, a heart, a house, a star. Each blanket is easy to tell from the others
local KNIT = {
	{ ".......", "..xxx..", ".xxx...", ".xx....", ".xx....", ".xxx..x", "..xxxx.", "......." },
	{ ".......", ".......", ".xxx..x", "xxxxxxx", "x.xxxxx", "xxxxxxx", ".xxx..x", "......." },
	{ ".......", ".xx.xx.", "xxxxxxx", "xxxxxxx", ".xxxxx.", "..xxx..", "...x...", "......." },
	{ ".......", "...x...", "..xxx..", ".xxxxx.", "xxxxxxx", ".xx.xx.", ".xx.xx.", ".xxxxx." },
	{ ".......", "...x...", ".x.x.x.", "..xxx..", "xxxxxxx", "..xxx..", ".x.x.x.", "...x..." },
}

type Loose = { part: BasePart, off: CFrame, size: Vector3 }
type Sheet = {
	pieces: { Loose },
	z: number,
	wet: number, -- shown
	want: number?, -- how dry it is; nil = nothing hangs here
	a: { number },
	v: { number },
	push: number,
	drip: number,
	seed: number,
}
type Drop = { part: BasePart, v: number, floor: number, on: boolean }
export type Rack = {
	hung: Model,
	sheets: { Sheet },
	small: Loose?,
	big: Loose?,
	fan: Loose?,
	guard: BasePart?,
	light: PointLight,
	rods: BasePart?,
	steam: ParticleEmitter,
	puff: ParticleEmitter,
	drops: { Drop },
	damp: { [number]: Model },
	aside: number,
	asideWant: number,
	up: number,
	upWant: number,
	five: boolean,
	windy: boolean,
	spin: number,
	model: Model,
}

-- one blanket in three pieces that overlap at the seams, so that it can bend. Piece 1 goes over the rung
local function sheet(kind: number, n: number): Mesh.Builder
	local b = Mesh.new()
	local col = CLOTH[kind]
	local nx, ny = 18, 6
	local function wave(x: number, down: number): number
		return sin(x * 3.4 + kind * 1.7) * 0.055 * (0.35 + down)
			+ sin(x * 7.3 + kind) * 0.018
			+ sin(down * 5 + x * 2) * 0.02
	end
	-- knitted: every stitch has one colour. i = 1 to 18 across, j = 1 to 18 down the whole blanket
	local motif = KNIT[kind]
	local function paint(i: number, j: number): Color3
		if i == 1 or i == nx or j >= 18 then
			return col[2]
		elseif i == 2 or i == nx - 1 or j == 17 then
			return col[3]
		end
		local u, v = (i - 3) % 7 + 1, (j - 1) % 8 + 1
		local on = string.sub(motif[v], u, u) == "x"
		return if not on then col[1] elseif (i // 10 + j // 9) % 2 == 0 then col[2] else col[3]
	end
	local function stitch(a: Vector3, b_: Vector3, c_: Vector3, d: Vector3, color: Color3, out: Vector3)
		Carve.face(b, b:vert(a, color), b:vert(b_, color), b:vert(c_, color), b:vert(d, color), out)
	end
	local ids: { { { Vector3 } } } = { {}, {} }
	local from, to = -0.03, PIECE + 0.03
	for f = 1, 2 do
		local side = if f == 1 then -1 else 1
		for j = 0, ny do
			ids[f][j] = {}
			local y = from + (to - from) * j / ny
			local down = ((n - 1) * PIECE + y) / LONG
			for i = 0, nx do
				local x = (i / nx - 0.5) * WIDE
				local edge = if i == 0 or i == nx then 0 else 1
				ids[f][j][i] = v3(x, -y, wave(x, down) + side * 0.045 * edge)
			end
		end
	end
	for f = 1, 2 do
		local out = v3(0, 0, if f == 1 then -1 else 1)
		for j = 1, ny do
			for i = 1, nx do
				local r, q = ids[f][j - 1], ids[f][j]
				stitch(r[i - 1], r[i], q[i], q[i - 1], paint(i, (n - 1) * ny + j), out)
			end
		end
	end
	if n == 1 then
		-- over the rung, and a short end behind it
		local rows: { { Vector3 } } = {}
		for j = 0, 9 do
			rows[j] = {}
			local a = j / 5 * pi
			for i = 0, nx do
				local x = (i / nx - 0.5) * WIDE
				local z, y
				if j <= 5 then
					z, y = 0.08 - cos(a) * 0.12, sin(a) * 0.13
				else
					z, y = 0.2 + wave(x + 0.4, 0.3), -(j - 5) * 0.22
				end
				rows[j][i] = v3(x, y, z)
			end
		end
		for j = 1, 9 do
			for i = 1, nx do
				local p: Vector3 = rows[j][i]
				stitch(
					rows[j - 1][i - 1],
					rows[j - 1][i],
					rows[j][i],
					rows[j][i - 1],
					paint(i, if j == 9 then 18 elseif j == 8 then 17 else 8),
					if j <= 5 then v3(0, p.Y + 0.02, p.Z - 0.08) else Vector3.zAxis
				)
			end
		end
	elseif n == 3 then
		-- fringes
		for i = 0, 15 do
			local x = (i / 15 - 0.5) * (WIDE - 0.08)
			local z = wave(x, 1)
			b:tube(
				{ v3(x, -PIECE, z), v3(x + sin(i * 2.3) * 0.03, -PIECE - 0.14, z) },
				0.026,
				4,
				if i % 2 == 0 then col[3] else col[2]
			)
		end
	end
	-- a darn, because children
	if n == 2 then
		local x = if kind % 2 == 0 then 0.5 else -0.42
		Art.patch(b, cf(x, -0.42, wave(x, 0.5) - 0.06), 0.42, 0.38, col[2], col[3], kind % 3 + 1)
	end
	b:shade({ low = 0.88, high = 1.05, under = 0.1, grain = 0.1 })
	return b
end

local function frame(list: { number }, z0: number, z1: number): Mesh.Builder
	-- its origin is where it hangs: X, TOP, 0
	local b = Mesh.new()
	for _, s in { -1, 1 } do
		local x = s * 1.2
		b:box(v3(0.2, 0.22, z1 - z0), 0.05, cf(x, 0.02, (z0 + z1) / 2), C.honey)
		for _, z in { z0, z1 } do
			b:blob(v3(0.24, 0.24, 0.2), 1, cf(x, 0.02, z), C.brass)
		end
		-- two cords with a brass ring, tied to the rails above
		for _, z in { z0 + 0.35, z1 - 0.35 } do
			local up = if s < 0 then v3(-0.48 + 1.2, 1.5, z) else v3(1.27 - 1.2, 1.28, z)
			b:tube(
				{ v3(x, 0.1, z), v3(x + (up.X - 0) * 0 + (if s < 0 then -0.0 else 0.07), 1.3, z) },
				0.035,
				5,
				C.cream
			)
			b:lathe({ v2(0.13, -0.05), v2(0.17, 0), v2(0.13, 0.05) }, 10, cf(x, 0.16, z), C.brass)
		end
	end
	for _, z in list do
		b:tube({ v3(-1.24, 0, z), v3(1.24, 0, z) }, 0.085, 8, C.oak)
	end
	b:shade({ low = 0.86, high = 1.06, under = 0.2, grain = 0.08 })
	return b
end

-- the heater: a copper trough on the wall under the window, three rods that glow, a brass grille, a pipe down beside the bench
local HEAT = v3(-8.34, 4.34, -9.35)
local function heater(): (Mesh.Builder, Mesh.Builder)
	local b, hot = Mesh.new(), Mesh.new()
	local long = 4.5
	local path = {}
	for i = 0, 8 do
		local a = pi * 0.5 + i / 8 * pi * 0.92
		path[i + 1] = v2(cos(a) * 0.3 + 0.02, sin(a) * 0.27)
	end
	local rings: { { Vector3 } } = {}
	for i, z in { -long / 2, -long / 2 + 0.02, long / 2 - 0.02, long / 2 } do
		local ring = {}
		for _, p in path do
			table.insert(ring, v3(p.X, p.Y, z))
		end
		for k = #path, 1, -1 do
			table.insert(ring, v3(path[k].X * 0.86 + 0.03, path[k].Y * 0.86, z))
		end
		rings[i] = ring
	end
	b:loft(rings, C.copper)
	for _, z in { -long / 2, long / 2 } do
		b:lathe(
			{ v2(0.3, -0.05), v2(0.32, 0), v2(0.3, 0.05), v2(0, 0.05) },
			16,
			cf(0.04, 0, z) * ang(if z < 0 then -pi / 2 else pi / 2, 0, 0),
			C.old
		)
	end
	for i = 0, 10 do
		local z = -long / 2 + 0.3 + i * (long - 0.6) / 10
		b:tube(
			Mesh.curve({ v3(0.02, 0.29, z), v3(0.27, 0.2, z), v3(0.33, 0, z), v3(0.2, -0.2, z) }, 3),
			0.022,
			5,
			C.brass
		)
	end
	b:tube({ v3(0.27, 0.2, -long / 2), v3(0.27, 0.2, long / 2) }, 0.03, 6, C.brass)
	-- the tap: a red wheel, and the pipe
	b:tube(
		Mesh.curve({ v3(0.04, 0, -long / 2 - 0.05), v3(0.04, 0, -long / 2 - 0.4), v3(0.04, -0.6, -long / 2 - 0.44) }, 4),
		0.07,
		7,
		C.copper
	)
	Art.star(b, cf(0.22, 0.0, -long / 2 - 0.4) * ang(0, pi / 2, 0), 0.17, 6, C.coral, 0.05)
	b:shade({ low = 0.8, high = 1.06, grain = 0.05 })
	for i = -1, 1 do
		hot:tube({
			v3(0.1 + abs(i) * -0.05, i * 0.11, -long / 2 + 0.06),
			v3(0.1 + abs(i) * -0.05, i * 0.11, long / 2 - 0.06),
		}, 0.045, 6, Color3.new(1, 1, 1))
	end
	return b, hot
end

local function fan(): (Mesh.Builder, Mesh.Builder)
	local b, w = Mesh.new(), Mesh.new()
	for _, r in { 0.28, 0.5 } do
		local ring = {}
		for i = 0, 22 do
			local a = i / 22 * 2 * pi
			ring[i + 1] = v3(cos(a) * r, sin(a) * r, 0.2)
		end
		b:tube(ring, 0.022, 5, C.brass)
	end
	for i = 0, 7 do
		local a = i / 8 * 2 * pi
		b:tube(
			Mesh.curve({
				v3(cos(a) * 0.05, sin(a) * 0.05, 0.24),
				v3(cos(a) * 0.46, sin(a) * 0.46, 0.21),
				v3(cos(a) * 0.52, sin(a) * 0.52, 0),
				v3(cos(a) * 0.2, sin(a) * 0.2, -0.24),
			}, 3),
			0.016,
			4,
			C.brass
		)
	end
	b:blob(v3(0.36, 0.36, 0.46), 2, cf(0, 0, -0.26), C.teal)
	b:tube(Mesh.curve({ v3(0, -0.12, -0.26), v3(0, -0.5, -0.3), v3(-0.42, -0.56, -0.3) }, 4), 0.06, 7, C.brass)
	for i = 0, 3 do
		w:blob(v3(0.2, 0.42, 0.05), 1, ang(0, 0, i * pi / 2) * cf(0, 0.23, 0) * ang(0, 0.5, 0), C.coral)
	end
	w:blob(Vector3.one * 0.14, 1, nil, C.brass)
	b:shade({ grain = 0.04 })
	return b, w
end

-- a wet blanket over both arms, or over the edge of a seat: a flat top, a long end in front, a short one behind. Its front is -Z
local heap: MeshPart? = nil
local function heapPart(): MeshPart?
	if not heap then
		local b = Mesh.new()
		local red, cream, gold =
			Color3.fromRGB(150, 62, 52), Color3.fromRGB(190, 172, 142), Color3.fromRGB(176, 124, 52)
		-- the line of the cloth from its hem in front over the top to its hem behind
		local line = {
			v2(-0.5, -0.92),
			v2(-0.53, -0.7),
			v2(-0.52, -0.45),
			v2(-0.5, -0.2),
			v2(-0.46, 0.02),
			v2(-0.3, 0.13),
			v2(-0.05, 0.1),
			v2(0.2, 0.12),
			v2(0.38, 0.03),
			v2(0.42, -0.14),
			v2(0.44, -0.34),
		}
		local nx = 20
		local ids: { { { Vector3 } } } = { {}, {} }
		for f = 1, 2 do
			for j, q in line do
				ids[f][j] = {}
				local free = if q.Y < 0 then math.min(1, -q.Y * 1.6) else 0.25
				local before, after = line[math.max(1, j - 1)], line[math.min(#line, j + 1)]
				local along = (after - before).Unit
				local n = v2(-along.Y, along.X) -- outward
				for i = 0, nx do
					local x = (i / nx - 0.5) * 1.5
					local wave = sin(x * 7 + 0.8) * 0.075 * free + sin(x * 15) * 0.02 * free
					local edge = if i == 0 or i == nx or j == 1 or j == #line then 0 else 1
					local o = wave + (if f == 1 then 0.05 else -0.05) * edge
					local side = if q.Y < 0 then -q.Y * 0.05 * math.sign(x) else 0
					ids[f][j][i] = v3(x + side, q.Y + n.Y * o, q.X + n.X * o)
				end
			end
		end
		for f = 1, 2 do
			for j = 2, #line do
				local along = (line[j] - line[j - 1]).Unit
				local out = v3(0, along.X, -along.Y) * (if f == 1 then 1 else -1)
				for i = 1, nx do
					local color = red
					local rim = i == 1 or i == nx or j == 2 or j == #line
					if not rim and (j == 3 or j == 10) then
						color = gold
					elseif rim or ((i // 2) % 3 == 1 and j % 2 == 0) then
						color = cream
					end
					local r, t = ids[f][j - 1], ids[f][j]
					Carve.face(
						b,
						b:vert(r[i - 1], color),
						b:vert(r[i], color),
						b:vert(t[i], color),
						b:vert(t[i - 1], color),
						out
					)
				end
			end
		end
		for i = 0, 12 do
			local x = (i / 12 - 0.5) * 1.42
			b:tube({ v3(x * 1.05, -0.9, -0.5 - sin(x * 7 + 0.8) * 0.07), v3(x * 1.05, -1.05, -0.5) }, 0.024, 4, cream)
		end
		b:shade({ low = 0.78, high = 1.04, under = 0.2, grain = 0.1 })
		heap = b:build({ smooth = 70, name = "WetBlanket" })
	end
	return heap
end
function Rack.bundle(): Model?
	local t = heapPart()
	if not t then
		return nil
	end
	local m = Instance.new("Model")
	m.Name = "wet"
	local p = Mesh.place(t, CFrame.identity, m)
	p.PivotOffset = p.CFrame:Inverse()
	-- Visible water droplets falling off a kicked-off soggy blanket so it reads as wet at a glance
	local drip = Instance.new("ParticleEmitter")
	drip.Name = "WetDrip"
	drip.Rate = 4.5
	drip.Lifetime = NumberRange.new(0.45, 0.7)
	drip.Speed = NumberRange.new(0.2, 0.6)
	drip.Acceleration = v3(0, -14, 0)
	drip.SpreadAngle = Vector2.new(12, 12)
	drip.EmissionDirection = Enum.NormalId.Bottom
	drip.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.14), NumberSequenceKeypoint.new(1, 0.07) })
	drip.Color = ColorSequence.new(Color3.fromRGB(145, 212, 255))
	drip.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.15),
		NumberSequenceKeypoint.new(0.8, 0.25),
		NumberSequenceKeypoint.new(1, 1),
	})
	drip.LightEmission = 0.25
	drip.Parent = p
	m.PrimaryPart = p
	return m
end

local WARM = Color3.fromRGB(255, 128, 52)
local FAR = cf(0, -300, 0)
local function show(l: { part: BasePart }?, on: boolean)
	if l then
		l.part.Transparency = if on then 0 else 1
	end
end
function Rack.build(model: Model): Rack
	local hung = Instance.new("Model")
	hung.Name = "Drying"
	hung.Parent = model
	local r: Rack = {
		hung = hung,
		sheets = {},
		small = nil,
		big = nil,
		fan = nil,
		guard = nil,
		light = Instance.new("PointLight"),
		rods = nil,
		steam = nil :: any,
		puff = nil :: any,
		drops = {},
		damp = {},
		aside = 0,
		asideWant = 0,
		up = 0,
		upWant = 0,
		five = false,
		windy = false,
		spin = 0,
		model = model,
	}
	local jobs: { () -> () } = {
		function()
			r.small = Art.loose(
				frame({ RUNGS[1], RUNGS[2], RUNGS[3] }, -11.4, -7.3),
				hung,
				"RackSmall",
				{ smooth = 40 }
			) :: any
		end,
		function()
			local b, hot = heater()
			Carve.set(b, model, cf(HEAT), { smooth = 50, name = "Heater", reflectance = 0.06 })
			r.rods = Carve.set(hot, model, cf(HEAT), {
				smooth = 60,
				name = "HeaterRods",
				material = Enum.Material.Neon,
				color = Color3.fromRGB(196, 74, 26),
			})
		end,
	}
	local laterJobs: { () -> () } = {
		function()
			r.big = Art.loose(frame(RUNGS, -12.5, -6.1), hung, "RackBig", { smooth = 40 }) :: any
			show(r.big, r.five)
		end,
		function()
			local b, w = fan()
			r.guard =
				Carve.set(b, model, cf(-7.7, 5.6, -11.9) * ang(-0.12, pi + 0.16, 0), { smooth = 50, name = "Fan" })
			r.fan = Art.loose(w, model, "FanBlades", { smooth = 50 }) :: any
			show(r.fan, r.windy)
			if r.guard then
				r.guard.Transparency = if r.windy then 0 else 1
			end
		end,
		function()
			heapPart()
		end,
	}
	for i = 1, 5 do
		r.sheets[i] = {
			pieces = {},
			z = RUNGS[i],
			wet = 1,
			want = nil,
			a = { 0, 0, 0 },
			v = { 0, 0, 0 },
			push = 0,
			drip = math.random() * 2,
			seed = i * 1.9,
		}
		for n = 1, 3 do
			table.insert(laterJobs, function()
				local l = Art.loose(sheet(i, n), hung, "Hung" .. i, { smooth = 70 })
				if l then
					(l.part :: any).DoubleSided = true
					l.part.CFrame = FAR
					r.sheets[i].pieces[n] = l
				end
			end)
		end
	end
	local left = #jobs
	for _, job in jobs do
		task.spawn(function()
			local ok, err = pcall(job)
			if not ok then
				warn("[Inside] rack: " .. tostring(err))
			end
			left -= 1
		end)
	end
	while left > 0 do
		task.wait()
	end
	-- optional upgrades and hanging wet blankets are unused on trip 1; build them when Bus.stream() runs
	local streamed = false
	(r :: any).stream = function()
		if streamed then
			return
		end
		streamed = true
		for _, job in laterJobs do
			task.spawn(function()
				local ok, err = pcall(job)
				if not ok then
					warn("[Inside] rack later: " .. tostring(err))
				end
			end)
		end
	end
	-- warm light from below
	local lamp = Carve.part(model, Vector3.one * 0.1, cf(HEAT + v3(0.9, 0.7, 0)), Color3.new(1, 1, 1))
	lamp.Transparency, lamp.Name = 1, "HeaterLight"
	r.light.Color, r.light.Range, r.light.Brightness, r.light.Shadows = WARM, 7.5, 0.9, false
	r.light.Parent = lamp
	local function cloud(size: Vector3, at: Vector3, name: string): ParticleEmitter
		local p = Carve.part(model, size, cf(at), Color3.new(1, 1, 1))
		p.Transparency, p.Name = 1, name
		local e = Instance.new("ParticleEmitter")
		e.Texture = "rbxasset://textures/particles/smoke_main.dds"
		e.Shape = Enum.ParticleEmitterShape.Box
		e.ShapeInOut = Enum.ParticleEmitterShapeInOut.Outward
		e.Rate = 0
		e.Lifetime = NumberRange.new(1.6, 2.8)
		e.Speed = NumberRange.new(0.5, 1.1)
		e.SpreadAngle = Vector2.new(14, 14)
		e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 2.0) })
		e.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.2, 0.48),
			NumberSequenceKeypoint.new(1, 1),
		})
		e.Color = ColorSequence.new(Color3.fromRGB(244, 246, 255))
		e.RotSpeed = NumberRange.new(-24, 24)
		e.Rotation = NumberRange.new(0, 360)
		e.LightEmission = 0.25
		e.Parent = p
		return e
	end
	r.steam = cloud(v3(2, 1.4, 3.6), v3(X, 7.6, -9.35), "RackSteam")
	r.puff = cloud(v3(0.3, 0.1, 4), HEAT + v3(0.25, 0.3, 0), "HeaterHiss")
	for i = 1, 16 do
		local p = Instance.new("Part")
		p.Shape = Enum.PartType.Ball
		p.Name = "Drip"
		p.Size = v3(0.12, 0.22, 0.12)
		p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = true, false, false, false, false
		Surface.put(p, "glow")
		p.Color = Color3.fromRGB(152, 214, 255)
		p.Transparency = 0.18
		p.CFrame = FAR
		p.Parent = model
		r.drops[i] = { part = p, v = 0, floor = 0, on = false }
	end
	Rack.set(r, {}, {}, { five = false, fan = false, up = false }, false)
	return r
end

function Rack.set(r: Rack, hang: { number }, damp: { number }, level: any, aside: boolean?)
	r.five, r.windy = level.five == true, level.fan == true
	show(r.small, not r.five)
	show(r.big, r.five)
	show(r.fan, r.windy)
	if r.guard then
		r.guard.Transparency = if r.windy then 0 else 1
	end
	r.asideWant = if aside then 1 else 0
	r.upWant = if level.up then 1 else 0
	for i, s in r.sheets do
		local k: number? = hang[i]
		if k and not s.want then
			-- just thrown over the rung: it swings and drips
			s.wet = 1 - k
			s.v = { 5, 7, 9 }
			s.drip = 0.2
		end
		s.want = k
	end
	local now: { [number]: boolean } = {}
	for _, n in damp do
		now[n] = true
		if not r.damp[n] then
			local m = Rack.bundle()
			if m then
				if n <= #BusPlan.SEATS then
					-- over the front edge of the seat
					local at: CFrame = BusPlan.SEATS[n].at
					m:PivotTo(at * cf((n % 2) * 0.2 - 0.1, 0.02, -0.86) * ang(0, (n % 3 - 1) * 0.16, 0))
				else
					-- as the kid kicked it off: on the floor beside the bench
					m:PivotTo(cf(BusPlan.damp(n) + v3(0, 0.12, 0)) * ang(0, n * 1.7, 0))
				end
				m.Parent = r.model
				r.damp[n] = m
			end
		end
	end
	for n, m in r.damp do
		if not now[n] then
			m:Destroy()
			r.damp[n] = nil
		end
	end
end

function Rack.step(
	r: Rack,
	dt: number,
	t: number,
	swing: number,
	sway: number,
	bob: number,
	parts: { BasePart },
	frames: { CFrame }
)
	r.aside += (r.asideWant - r.aside) * (1 - exp(-dt * 7))
	r.up += (r.upWant - r.up) * (1 - exp(-dt * 2.2))
	-- the frame hangs on cords, so it gives a little
	local home = cf(X, TOP + r.up * LIFT * 0.8 + bob * 0.06, 0)
		* cf(0, 1.3, -9.35)
		* ang(swing * 0.22, 0, sway * 0.3)
		* cf(0, -1.3, 9.35)
	for _, l in { r.small, r.big } :: { any } do
		if l and l.part.Transparency < 1 then
			table.insert(parts, l.part)
			table.insert(frames, home * l.off)
		end
	end
	local wetNow = 0
	for _, s in r.sheets do
		local want = s.want
		if not want then
			for _, l in s.pieces do
				if l.part.CFrame.Position.Y > -200 then
					l.part.CFrame = FAR
				end
			end
			continue
		end
		s.wet += (1 - want - s.wet) * (1 - exp(-dt * 1.5))
		local wet = s.wet
		wetNow += wet
		local heavy = 0.55 + 0.45 * wet
		-- three pieces, each one follows the one above it a little later
		local above = swing * 1.5
		local gust = (1 - wet) * (if r.windy then 0.16 else 0.05) * (0.6 + 0.4 * sin(t * 1.3 + s.seed))
		local at = home * cf(-0.44 * r.aside, 0, s.z)
		local thin = 1 - 0.62 * r.aside
		for n, l in s.pieces do
			local to = above
				+ sin(t * (2.3 + n * 0.5) + s.seed + n * 0.8) * gust
				+ (if r.windy then 0.07 * (1 - wet) else 0)
			s.v[n] += ((to - s.a[n]) * (46 - n * 9) - s.v[n] * (2.2 + heavy * 1.6)) * dt
			s.a[n] = math.clamp(s.a[n] + s.v[n] * dt, -0.7, 0.7)
			local bend = s.a[n] - (if n > 1 then s.a[n - 1] else 0)
			at = at * (if n == 1 then ang(s.a[1], 0, sway * 0.5) else cf(0, -PIECE, 0) * ang(bend, 0, sway * 0.18))
			local fluff = 1 + (1 - wet) * 0.28
			local size = l.size * v3(thin, 1, (1 + r.aside * 1.6) * fluff)
			if (l.part.Size - size).Magnitude > 0.01 then
				l.part.Size = size
			end
			table.insert(parts, l.part)
			table.insert(frames, at * cf(l.off.Position * v3(thin, 1, (1 + r.aside * 1.6) * fluff)))
			local col = Color3.new(1 - wet * 0.5, 1 - wet * 0.45, 1 - wet * 0.28)
			if abs(l.part.Color.R - col.R) > 0.01 then
				l.part.Color = col
			end
		end
		-- it drips visibly while wet, then stops and puffs up when dry
		s.drip -= dt
		if s.drip <= 0 and wet > 0.18 then
			s.drip = 0.1 + (1 - wet) * 0.75 + math.random() * 0.2
			for _, d in r.drops do
				if not d.on then
					local p = at * v3((math.random() - 0.5) * WIDE * 0.9 * thin, -PIECE - 0.16, 0)
					d.on, d.v = true, 0
					local bench = p.Z - BusPlan.ROW_Z[1]
					d.floor = if p.X < -7.7
						then HEAT.Y + 0.25
						elseif bench > BusPlan.BENCH.FRONT and bench < BusPlan.BENCH.BACK then BusPlan.SEAT_Y + 0.05
						else 0.05
					d.part.CFrame = cf(p)
					break
				end
			end
		end
	end
	for _, d in r.drops do
		if d.on then
			d.v += 26 * dt
			local p = d.part.Position - v3(0, d.v * dt, 0)
			if p.Y < d.floor then
				d.on = false
				d.part.CFrame = FAR
				if d.floor > 3 then
					r.puff:Emit(3)
				end
			else
				d.part.CFrame = cf(p)
			end
		end
	end
	r.steam.Rate = wetNow * 7.5 + (if r.windy then wetNow * 4 else 0)
	r.light.Brightness = 0.8 + math.noise(t * 2.2, 4) * 0.25
	local f = r.fan
	if f and r.windy then
		r.spin = (r.spin + dt * 26) % (2 * pi)
		table.insert(parts, f.part)
		table.insert(frames, cf(-7.7, 5.6, -11.9) * ang(-0.12, pi + 0.16, 0) * ang(0, 0, r.spin) * f.off)
	end
end

return Rack
