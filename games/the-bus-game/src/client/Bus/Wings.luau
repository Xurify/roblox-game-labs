--!strict
--!native
--[[ Wings: what makes the bus fly on trips 16 to 20. Lou built them from what stood about in the workshop: ladders for the bones,
the ribs of old umbrellas, raincoats and a tablecloth for the skin, gate hinges, two bicycle wheels with paddles that turn in the wind,
and the lower half of a stable door as a rudder. Folded they stand on the edges of the roof and stay inside CLEAR_WIDE x CLEAR_HIGH.
  local w = Wings.build(model)       yields for a moment
  w:show(on)                         there or not
  w:set(k)                           0 folded, 1 spread. Each wing opens in two steps, first up and out, then the tips
  w:step(dt, time, steer, speed)     they flex, the wheels turn, the rudder steers ]]
local Road = script.Parent.Parent.Road
local Carve = require(Road.Kit.Carve)
local Mesh = require(Road.Kit.Mesh)
local Paints = require(script.Parent.Paints)

local Wings = {}
Wings.__index = Wings

local v3, v2, cf, ang = Vector3.new, Vector2.new, CFrame.new, CFrame.Angles
local c = Color3.fromRGB
local pi, sin, cos, clamp = math.pi, math.sin, math.cos, math.clamp

local HINGE = v3(9.35, 11.5, 0)
local LONG = 13 -- each half of a wing
local OUTER = 12.4
local WOOD, WOOD2 = c(206, 146, 84), c(176, 116, 66)
local IRON = c(70, 74, 92)
local ROPE = c(232, 206, 156)
local YELLOW, CREAM, RED, TEAL, BLUE =
	c(246, 190, 62), c(250, 236, 206), c(214, 84, 64), c(58, 142, 142), c(92, 122, 178)

type Side = {
	s: number,
	inner: { BasePart },
	outer: { BasePart },
	wheel: BasePart?,
	rope: BasePart,
	rope2: BasePart,
}
export type Wings = typeof(setmetatable(
	{} :: {
		folder: Folder,
		model: Model,
		sides: { Side },
		door: BasePart?,
		k: number,
		turn: number,
		rate: number,
		shown: boolean,
		steer: number,
	},
	Wings
))

local function tone(col: Color3, k: number): Color3
	return Color3.new(math.min(col.R * k, 1), math.min(col.G * k, 1), math.min(col.B * k, 1))
end

-- a ladder that lies along x
local function ladder(b: Carve.Builder, x0: number, x1: number, z: number, wide: number, y: number, shrink: number)
	local function w(x: number): number
		return (wide - shrink * (x - x0) / (x1 - x0)) / 2
	end
	for _, s in { -1, 1 } do
		local a, e = v3(x0, y, z + s * w(x0)), v3(x1, y, z + s * w(x1))
		b:box(
			v3(0.46, 0.62, (e - a).Magnitude),
			0.1,
			CFrame.lookAt((a + e) / 2, e),
			if s < 0 then WOOD else tone(WOOD, 0.94)
		)
	end
	local n = math.floor((x1 - x0) / 1.45)
	for i = 1, n do
		local x = x0 + (i - 0.5) * (x1 - x0) / n
		b:tube({ v3(x, y, z - w(x)), v3(x, y, z + w(x)) }, 0.17, 7, WOOD2)
	end
end

-- how long the skin is at x of a half, front and back
local function chord(outer: boolean, x: number): (number, number)
	if not outer then
		return -6.6, 7.4 - 0.9 * (x / LONG)
	end
	local t = x / OUTER
	return -6.6 + 3.4 * t * t, 6.5 - 5.2 * t ^ 1.6
end

-- one cloth between two ribs, seen from both sides. It hangs a little between them, and is cut round at the back like an umbrella
local function cloth(b: Carve.Builder, outer: boolean, x0: number, x1: number, col: (u: number, v: number) -> Color3)
	local nx, nz = 6, 14
	for _, face in { 1, -1 } do
		local ids: { { number } } = {}
		for i = 0, nx do
			ids[i] = {}
		end
		local function at(i: number, j: number): Vector3
			local u, v = i / nx, j / nz
			local x = x0 + (x1 - x0) * u
			local a, e = chord(outer, x)
			e -= sin(u * pi) * 0.95
			local y = 0.62 + sin(v * pi) * 0.75 - sin(u * pi) * sin(v * pi) * 0.42 - v * v * 0.35
			return v3(x, y + face * 0.05, a + (e - a) * v)
		end
		for i = 0, nx - 1 do
			for j = 0, nz - 1 do
				local k = col((i + 0.5) / nx, (j + 0.5) / nz)
				if face < 0 then
					k = tone(k, 0.9)
				end
				local p, q = b:vert(at(i, j), k), b:vert(at(i + 1, j), k)
				local r, s = b:vert(at(i + 1, j + 1), k), b:vert(at(i, j + 1), k)
				Carve.face(b, p, q, r, s, v3(0, face, 0))
			end
		end
	end
end

local function rib(b: Carve.Builder, outer: boolean, x: number)
	local a, e = chord(outer, x)
	local pts = {}
	for j = 0, 9 do
		local v = j / 9
		pts[j + 1] = v3(x, 0.55 + sin(v * pi) * 0.72 - v * v * 0.35, a + (e - a) * v)
	end
	b:tube(pts, 0.11, 6, IRON)
	-- the little knob at the end of an umbrella's rib
	b:blob(v3(0.42, 0.42, 0.6), 1, cf(x, 0.22, e + 0.12), CREAM)
end

-- the same thing for the other side of the bus
local function flip(b: Carve.Builder)
	for i, p in b.p do
		b.p[i] = v3(-p.X, p.Y, p.Z)
	end
	for i = 1, #b.f, 3 do
		b.f[i], b.f[i + 1] = b.f[i + 1], b.f[i]
	end
end

local function hinge(b: Carve.Builder, x: number, y: number, z: number, long: number)
	b:tube({ v3(x, y, z - 0.75), v3(x, y, z + 0.75) }, 0.3, 9, IRON)
	b:box(v3(long, 0.16, 0.8), 0.05, cf(x + long / 2, y + 0.3, z), IRON)
	for i = 1, 2 do
		b:blob(v3(0.3, 0.22, 0.3), 1, cf(x + long * i / 2.6, y + 0.42, z), tone(IRON, 1.5))
	end
end

local function patch(b: Carve.Builder, at: CFrame, w: number, col: Color3)
	b:box(v3(w, 0.08, w * 0.86), 0.02, at, col)
end

local function inner(): Carve.Builder
	local b = Mesh.new()
	ladder(b, 0, LONG, -4.6, 2.3, 0, 0)
	ladder(b, 0, LONG, 3.5, 2.3, 0, 0)
	hinge(b, 0, 0, -4.6, 2.4)
	hinge(b, 0, 0, 3.5, 2.4)
	-- the first cloth is a raincoat, the second a tablecloth
	cloth(b, false, 0.5, 6.7, function(u, v)
		return if v > 0.93 or (math.abs(u - 0.5) < 0.09 and v > 0.1) then tone(YELLOW, 0.88) else YELLOW
	end)
	for i = 0, 3 do
		b:lathe(
			{ v2(0.3, 0), v2(0.3, 0.12), v2(0, 0.14) },
			10,
			cf(3.6, 1.36 - math.abs(i - 1.3) * 0.13, -3 + i * 2.1),
			c(74, 62, 66)
		)
	end
	cloth(b, false, 6.7, LONG, function(u, v)
		local i, j = math.floor(u * 6), math.floor(v * 14)
		return if i % 2 == 0 and j % 2 == 0 then RED elseif i % 2 == 0 or j % 2 == 0 then c(236, 158, 134) else CREAM
	end)
	for _, x in { 0.5, 6.7, LONG } do
		rib(b, false, x)
	end
	b:tube(
		Mesh.curve({ v3(0.5, 0.56, -6.6), v3(4, 0.5, -6.72), v3(9, 0.5, -6.72), v3(LONG, 0.56, -6.6) }, 5),
		0.16,
		6,
		ROPE
	)
	-- the fork of a bicycle holds the wheel out in front
	for _, x in { 10.4, 11.6 } do
		b:tube({ v3(x, 0, -5.4), v3(x, 0.1, -7.6), v3(11, 0.1, -8.5) }, 0.15, 7, TEAL)
	end
	b:tube({ v3(11, 0.1, -8.3), v3(11, 0.1, -9.3) }, 0.2, 8, IRON)
	b:shade({ low = 0.86, high = 1.05, under = 0.16, grain = 0.03 })
	return b
end

local function outer(): Carve.Builder
	-- it folds back under the first half: its bones lie half a stud over the pin
	local b = Mesh.new()
	ladder(b, 0, OUTER - 0.6, -4, 2.2, 0, 0.9)
	ladder(b, 0, OUTER - 3.4, 2.6, 2.1, 0, 0.9)
	hinge(b, 0, -0.5, -4, 2)
	hinge(b, 0, -0.5, 2.6, 2)
	cloth(b, true, 0.2, 4.4, function(u)
		return if math.floor(u * 6) % 2 == 0 then TEAL else CREAM
	end)
	cloth(b, true, 4.4, 8.6, function(_, v)
		return if v > 0.93 then tone(YELLOW, 0.88) else YELLOW
	end)
	cloth(b, true, 8.6, OUTER, function(u, v)
		return if (u - 0.5) ^ 2 + ((v * 3) % 1 - 0.5) ^ 2 < 0.07 then CREAM else BLUE
	end)
	patch(b, cf(6.2, 1.3, -1.6) * ang(0.05, 0.3, 0), 1.7, RED)
	patch(b, cf(7.2, 1.02, 2.1) * ang(0.16, -0.2, 0), 1.2, CREAM)
	for _, x in { 0.2, 4.4, 8.6, OUTER } do
		rib(b, true, x)
	end
	local edge = {}
	for i = 0, 8 do
		local x = 0.2 + (OUTER - 0.2) * i / 8
		edge[i + 1] = v3(x, 0.55, (chord(true, x)))
	end
	b:tube(edge, 0.16, 6, ROPE)
	b:shade({ low = 0.86, high = 1.05, under = 0.16, grain = 0.03 })
	return b
end

-- a bicycle wheel whose spokes carry four canoe paddles
local function wheel(): Carve.Builder
	local b = Mesh.new()
	local rim = {}
	for i = 0, 28 do
		local a = i / 28 * pi * 2
		rim[i + 1] = v3(cos(a) * 1.7, sin(a) * 1.7, 0)
	end
	b:tube(rim, 0.17, 7, c(58, 52, 62))
	for i = 0, 11 do
		local a = i / 12 * pi * 2
		b:tube(
			{ v3(cos(a) * 0.2, sin(a) * 0.2, if i % 2 == 0 then 0.18 else -0.18), v3(cos(a) * 1.62, sin(a) * 1.62, 0) },
			0.035,
			4,
			CREAM
		)
	end
	b:tube({ v3(0, 0, 0.35), v3(0, 0, -0.5) }, 0.3, 10, RED)
	for i = 0, 3 do
		local at = ang(0, 0, i * pi / 2)
		b:tube({ at * v3(0, 0.3, -0.26), at * v3(0, 2, -0.26) }, 0.12, 6, WOOD2)
		local blade = {}
		for j = 0, 9 do
			local t = j / 10 * 2 * pi
			blade[j + 1] = v2(-sin(t) * 0.5, 2.25 + cos(t) * 0.92)
		end
		b:extrude(blade, 0.14, 0.04, at * cf(0, 0, -0.26) * ang(0, 0.42, 0), if i % 2 == 0 then RED else CREAM)
	end
	b:shade({ low = 0.95, high = 1.03, under = 0.1, grain = 0.03 })
	return b
end

-- beams along both edges of the roof with the other half of the hinges, and a broomstick on each side that holds the ropes
local function frame(): Carve.Builder
	local b = Mesh.new()
	for _, s in { -1, 1 } do
		b:box(v3(0.7, 0.9, 13), 0.14, cf(s * 9.05, 11.5, -0.5), WOOD2)
		for _, z in { -4.6, 3.5 } do
			b:box(v3(0.18, 1.5, 1), 0.05, cf(s * 9.46, 11.3, z), IRON)
		end
		b:tube({ v3(s * 8.6, 11.6, -0.5), v3(s * 8, 18.2, -0.5) }, 0.2, 8, WOOD)
		b:blob(v3(0.7, 0.7, 0.7), 2, cf(s * 7.98, 18.4, -0.5), RED)
		b:tube({ v3(s * 8.3, 14.6, -0.5), v3(s * 8.7, 12, 3.6) }, 0.12, 6, WOOD)
	end
	-- posts of the rudder
	b:box(v3(0.5, 5.4, 0.5), 0.1, cf(0, 15.2, 19.2), WOOD2)
	b:box(v3(0.4, 0.4, 3.2), 0.08, cf(0, 13.4, 20.4), WOOD2)
	b:shade({ low = 0.86, high = 1.05 })
	return b
end

-- the lower half of a stable door: planks, a cross, a heart cut out by somebody who had time
local function rudder(): Carve.Builder
	local b = Mesh.new()
	for i = 0, 3 do
		b:box(
			v3(0.34, 4.4 - i * 0.28, 1.12),
			0.08,
			cf(0, 2.2 - i * 0.14, 0.9 + i * 1.14),
			tone(if i % 2 == 0 then TEAL else c(66, 152, 150), 1 - i * 0.02)
		)
	end
	for _, s in { -1, 1 } do
		b:box(v3(0.16, 0.6, 4.5), 0.04, cf(s * 0.24, 0.6, 2.6), CREAM)
		b:box(v3(0.16, 0.6, 4.3), 0.04, cf(s * 0.24, 3.4, 2.5) * ang(0.05, 0, 0), CREAM)
		b:box(v3(0.15, 0.55, 4.9), 0.04, cf(s * 0.235, 2, 2.55) * ang(-0.56, 0, 0), CREAM)
		for _, y in { 0.6, 3.4 } do
			b:box(v3(0.12, 0.4, 1.9), 0.04, cf(s * 0.36, y, 0.9), IRON)
		end
	end
	b:shade({ low = 0.86, high = 1.05 })
	return b
end

local function line(parent: Instance): BasePart
	local p = Carve.part(parent, v3(1, 0.14, 0.14), CFrame.identity, ROPE, Enum.Material.Fabric)
	p.Shape = Enum.PartType.Cylinder
	p.CastShadow = false
	return p
end
local function span(p: BasePart, a: Vector3, b: Vector3)
	p.Size = v3((b - a).Magnitude, 0.14, 0.14)
	p.CFrame = CFrame.lookAt((a + b) / 2, b) * ang(0, pi / 2, 0)
end

function Wings.build(model: Model): Wings
	local folder = Instance.new("Folder")
	folder.Name = "Wings"
	local weave = Paints.weave()
	local function build(b: Carve.Builder, name: string): MeshPart?
		return Carve.dress(b:build({ smooth = 40, uv = 3, name = name }), weave)
	end
	local sides: { Side } = {}
	for _, s in { 1, -1 } do
		local side: Side = { s = s, inner = {}, outer = {}, wheel = nil, rope = line(folder), rope2 = line(folder) }
		for name, make in { inner = inner, outer = outer } :: { [string]: () -> Carve.Builder } do
			local b = make()
			if s < 0 then
				flip(b)
			end
			local part = build(b, name .. s)
			if part then
				part.Parent = folder
				table.insert(if name == "inner" then side.inner else side.outer, part)
			end
		end
		local w = build(wheel(), "Wheel" .. s)
		if w then
			w.Parent = folder
			side.wheel = w
		end
		table.insert(sides, side)
	end
	local f = build(frame(), "Frame")
	if f then
		f.CFrame = cf(f:GetAttribute("Offset") :: Vector3)
		f.Parent = folder
	end
	local door = build(rudder(), "Rudder")
	if door then
		door.Parent = folder
	end
	local self: Wings = setmetatable({
		folder = folder,
		model = model,
		sides = sides,
		door = door,
		k = 0,
		turn = 0,
		rate = 0,
		shown = false,
		steer = 0,
	}, Wings)
	self:step(0, 0, 0, 0)
	return self
end

function Wings.show(self: Wings, on: boolean)
	if on ~= self.shown then
		self.shown = on
		self.folder.Parent = if on then self.model else nil
	end
end

function Wings.set(self: Wings, k: number)
	self.k = clamp(k, 0, 1)
end

local function soft(x: number): number
	x = clamp(x, 0, 1)
	return x * x * (3 - 2 * x)
end
-- comes a little too far and settles
local function snap(x: number): number
	x = clamp(x, 0, 1)
	return if x >= 1 then 1 else 1 - (1 - x) ^ 2 * cos(x * 7.5)
end

function Wings.step(self: Wings, dt: number, time: number, steer: number, speed: number)
	if not self.shown and dt > 0 then
		return
	end
	local k = self.k
	self.steer += (steer - self.steer) * (1 - math.exp(-dt * 3))
	self.rate += (k * (7 + clamp(speed / 46, 0, 1) * 9) - self.rate) * (1 - math.exp(-dt * 1.6))
	self.turn += self.rate * dt
	local up, out = soft(k / 0.62), snap((k - 0.4) / 0.6)
	local air = clamp(speed / 46, 0.2, 1) * k
	for _, side in self.sides do
		local s = side.s
		-- the air holds them up: slow and heavy, the tips later than the roots; in a bend one side carries more
		local flex = (sin(time * 1.9) * 0.018 + sin(time * 0.83 + s) * 0.014) * air
		local tip = (sin(time * 1.9 - 0.9) * 0.05 + sin(time * 5.3 + s * 2) * 0.006) * air
		local a = (1 - up) * (pi / 2 - 0.03) + up * (0.05 + flex - self.steer * s * 0.05)
		local b = (1 - out) * -pi + out * (-0.13 + tip)
		local root = cf(HINGE.X * s, HINGE.Y, HINGE.Z) * ang(0, 0, a * s)
		local elbow = root * cf(LONG * s, -0.5, 0) * ang(0, 0, b * s)
		for _, p in side.inner do
			p.CFrame = root * cf(p:GetAttribute("Offset") :: Vector3)
		end
		for _, p in side.outer do
			p.CFrame = elbow * cf(0, 0.5, 0) * cf(p:GetAttribute("Offset") :: Vector3)
		end
		local w = side.wheel
		if w then
			w.CFrame = root * cf(11 * s, 0.1, -9) * ang(0, 0, self.turn * s) * cf(w:GetAttribute("Offset") :: Vector3)
		end
		local top = v3(7.98 * s, 18.2, -0.5)
		span(side.rope, top, root * v3(12.6 * s, 0.7, -4.6))
		span(side.rope2, top, root * v3(12.6 * s, 0.7, 3.5))
	end
	local door = self.door
	if door then
		door.CFrame = cf(0, 13.6, 19.3)
			* ang(0, -self.steer * 0.5 + sin(time * 2.7) * 0.03 * air, 0)
			* cf(door:GetAttribute("Offset") :: Vector3)
	end
end

return Wings
