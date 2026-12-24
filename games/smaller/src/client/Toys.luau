--!strict
-- What moves by itself: the toy train with its wagon, the robot vacuum, and the cat. All sculpted in code.
--   Toys.train(parent)  -> { step = (engine pose, wagon pose or nil, dt) }
--   Toys.vacuum(parent) -> { step = (pose, dt) }
--   Toys.cat(parent)    -> { step = (x, y, z, yaw, state, left, notice, dt), head = Part }
local Look = require(script.Parent.Look)
local Things = require(script.Parent.Things)
local Make = require(script.Parent.Kit.Make)

local Toys = {}
local rgb, v2, v3, cf, ang = Color3.fromRGB, Vector2.new, Vector3.new, CFrame.new, CFrame.Angles
local pi, sin, cos = math.pi, math.sin, math.cos
local curve = Make.Mesh.curve
local WHITE, INK = rgb(255, 255, 255), rgb(30, 24, 30)
type Pen = Make.Pen
type Pose = { x: number, z: number, dx: number, dz: number, v: number }

local function place(p: Pose): CFrame
	return CFrame.lookAt(v3(p.x, 0, p.z), v3(p.x + p.dx, 0, p.z + p.dz))
end

-- a thing made of pieces that each move: piece(name, draw) once, then set(i, at) and go() every frame
local function rig(parent: Instance, name: string)
	local model = Look.model(parent, name)
	local parts: { BasePart }, off: { CFrame }, out: { CFrame } = {}, {}, {}
	local first: { number }, last: { number } = {}, {}
	return {
		model = model,
		piece = function(what: string, draw: (Pen) -> ()): (number, Model)
			local m = Make.put(name .. "_" .. what, draw, CFrame.identity, model)
			local i = #first + 1
			first[i] = #parts + 1
			for _, p in m:GetChildren() do
				if p:IsA("BasePart") then
					table.insert(parts, p)
					table.insert(off, p.CFrame)
					table.insert(out, p.CFrame)
				end
			end
			last[i] = #parts
			return i, m
		end,
		set = function(i: number, at: CFrame)
			for k = first[i], last[i] do
				out[k] = at * off[k]
			end
		end,
		go = function()
			workspace:BulkMoveTo(parts, out, Enum.BulkMoveMode.FireCFrameChanged)
		end,
		fade = function(x: number)
			for _, p in parts do
				p.LocalTransparencyModifier = x
			end
		end,
	}
end

-- ------------------------------------------------------------ the train
local function engine(p: Pen)
	local GREEN, RED, IRON = rgb(40, 112, 86), rgb(188, 52, 46), rgb(46, 42, 50)
	p("ink"):box(v3(3.2, 0.7, 8.2), 0.12, cf(0, 1.35, 0), IRON)
	p("ink"):box(v3(3.9, 0.7, 0.5), 0.1, cf(0, 1.3, -4.1), RED)
	p("ink"):box(v3(3.9, 0.7, 0.5), 0.1, cf(0, 1.3, 4.1), RED)
	-- the boiler
	local lies = cf(0, 3.05, 1.4) * ang(-pi / 2, 0, 0)
	p("ink"):lathe({
		v2(1.45, 0),
		v2(1.45, 4.6),
		v2(1.52, 4.7),
		v2(1.52, 5.1),
		v2(1.3, 5.35),
		v2(0.0005, 5.45),
	}, 24, lies, { GREEN, GREEN, IRON, IRON, IRON, IRON })
	for _, y in { 0.5, 2.1, 3.7 } do
		p("brass"):lathe(
			{ v2(1.44, y - 0.12), v2(1.53, y - 0.1), v2(1.53, y + 0.1), v2(1.44, y + 0.12) },
			24,
			lies,
			WHITE
		)
	end
	p("brass"):lathe({ v2(0.3, 5.3), v2(0.3, 5.62), v2(0.0005, 5.7) }, 12, lies, WHITE)
	-- chimney and dome
	p("ink"):lathe({
		v2(0.62, 4.2),
		v2(0.5, 4.6),
		v2(0.48, 5.5),
		v2(0.8, 6.1),
		v2(0.92, 6.35),
		v2(0.6, 6.35),
		v2(0.36, 5.6),
		v2(0.0005, 5.6),
	}, 18, cf(0, 0, -2.6), IRON)
	p("brass"):lathe({ v2(0.84, 6.1), v2(0.9, 6.22), v2(0.84, 6.34) }, 18, cf(0, 0, -2.6), WHITE)
	p("brass"):lathe(
		{ v2(0.9, 4.1), v2(0.74, 4.5), v2(0.7, 4.8), v2(0.4, 5.15), v2(0.0005, 5.25) },
		18,
		cf(0, 0, -0.6),
		WHITE
	)
	-- the cab: four posts of tin, a round roof
	p("ink"):box(v3(3.6, 2.1, 2.7), 0.14, cf(0, 2.75, 2.7), RED)
	for _, x in { -1.6, 1.6 } do
		for _, z in { 1.5, 3.9 } do
			p("ink"):box(v3(0.36, 2, 0.36), 0.05, cf(x, 4.6, z), RED)
		end
		p("ink"):box(v3(0.1, 1.2, 1.7), 0.04, cf(x * 1.13, 2.8, 2.7), rgb(226, 176, 76))
	end
	local roof = {}
	for i = 0, 8 do
		local a = pi * (0.12 + 0.76 * i / 8)
		roof[i + 1] = v3(cos(a) * 2.3, 4.5 + sin(a) * 1.6, 0)
	end
	for _, k in { 0, 0.18 } do
		for i = 1, 8 do
			local a, b = roof[i], roof[i + 1]
			local at = CFrame.lookAt((a + b) / 2 + v3(0, k, 2.7), b + v3(0, k, 2.7), v3(0, 0, 1))
			p("ink"):box(
				v3(0.2, 3.5 - k, (b - a).Magnitude + 0.1),
				0.04,
				at * ang(0, 0, pi / 2) * ang(0, 0, pi / 2),
				IRON
			)
		end
	end
	p("glow"):box(v3(2.6, 1.2, 0.1), 0.02, cf(0, 4.5, 1.6), rgb(150, 70, 24))
	-- the lamp
	p("brass"):lathe(
		{ v2(0.5, 0), v2(0.62, 0.5), v2(0.66, 0.7), v2(0.55, 0.7) },
		16,
		cf(0, 4.7, -3.3) * ang(-pi / 2, 0, 0),
		WHITE
	)
	p("glow"):lathe({ v2(0.54, 0.62), v2(0.0005, 0.76) }, 14, cf(0, 4.7, -3.3) * ang(-pi / 2, 0, 0), rgb(255, 200, 130))
	-- the fender at the front
	for i = -3, 3 do
		p("brass"):tube({ v3(i * 0.28, 1.5, -4.2), v3(i * 0.5, 0.35, -5.1 + math.abs(i) * 0.14) }, 0.09, 5, WHITE)
	end
	p("brass"):tube({ v3(-1.6, 0.34, -4.66), v3(0, 0.34, -5.12), v3(1.6, 0.34, -4.66) }, 0.1, 5, WHITE)
	-- buffers and the hook for the wagon
	p("brass"):tube({ v3(0, 1.2, 4.2), v3(0, 1.2, 5), v3(0, 1.6, 5.2) }, 0.14, 6, WHITE)
end
local function wheel(p: Pen) -- turns around x, radius 1
	local on = ang(0, 0, pi / 2)
	p("brass"):lathe(
		{ v2(0.8, -0.16), v2(0.98, -0.16), v2(0.98, 0.1), v2(1.1, 0.12), v2(1.1, 0.2), v2(0.8, 0.2) },
		22,
		on,
		WHITE
	)
	for i = 0, 4 do
		local a = i / 5 * 2 * pi
		p("ink"):tube({ v3(0, 0, 0), v3(0, cos(a) * 0.86, sin(a) * 0.86) }, 0.1, 5, rgb(188, 52, 46))
	end
	p("ink"):lathe({ v2(0.26, -0.24), v2(0.26, 0.24) }, 10, on, rgb(188, 52, 46))
end

function Toys.train(parent: Instance)
	local r = rig(parent, "Engine")
	local body = r.piece("body", engine)
	local wheels = {}
	for i = 1, 4 do
		wheels[i] = r.piece("wheel", wheel)
	end
	local rods = {}
	for i = 1, 2 do
		rods[i] = r.piece("rod", function(p: Pen)
			p("silver"):box(v3(0.14, 0.24, 4.5), 0.05, nil, WHITE)
			p("silver"):lathe({ v2(0.24, -0.12), v2(0.24, 0.12) }, 10, cf(0, 0, -2.1) * ang(0, 0, pi / 2), WHITE)
			p("silver"):lathe({ v2(0.24, -0.12), v2(0.24, 0.12) }, 10, cf(0, 0, 2.1) * ang(0, 0, pi / 2), WHITE)
		end)
	end
	-- its lamp throws long shadows across the floor
	local eye = Look.part(r.model, "box", v3(0.2, 0.2, 0.2), cf(), WHITE, nil, 1)
	local beam = Instance.new("SpotLight")
	beam.Color, beam.Brightness, beam.Range, beam.Angle, beam.Shadows = rgb(255, 206, 140), 3.4, 54, 58, true
	beam.Parent = eye
	Look.light(eye, rgb(255, 180, 110), 0.7, 14)
	local wagon = Things.make("wagon", nil)
	local turn, last = 0, nil :: CFrame?
	return {
		engine = r.model,
		step = function(p: Pose, w: Pose?)
			local at = place(p)
			if last then
				local go = last:PointToObjectSpace(at.Position)
				if go.Magnitude < 6 then
					turn = (turn - go.Z) % (2 * pi)
				end
			end
			last = at
			r.set(body, at)
			for i, k in wheels do
				local x, z = if i % 2 == 0 then 1.62 else -1.62, if i < 3 then -2.1 else 2.1
				r.set(
					k,
					at * cf(x, 1.1, z) * ang(0, if x > 0 then 0 else pi, 0) * ang(if x > 0 then -turn else turn, 0, 0)
				)
			end
			for i, k in rods do
				r.set(k, at * cf(if i == 1 then 1.92 else -1.92, 1.1 + sin(turn) * 0.5, cos(turn) * 0.5))
			end
			r.go()
			eye.CFrame = at * cf(0, 4.6, -4.4) * ang(-0.16, 0, 0)
			if w then
				if not wagon.Parent then
					wagon.Parent = parent
				end
				wagon:PivotTo(place(w))
			elseif wagon.Parent then
				wagon.Parent = nil
			end
		end,
	}
end

-- ------------------------------------------------------------ the vacuum
function Toys.vacuum(parent: Instance)
	local r = rig(parent, "Vacuum")
	local SHELL, DARK, RING = rgb(196, 198, 206), rgb(38, 40, 50), rgb(120, 124, 138)
	local body = r.piece("body", function(p: Pen)
		p("ink"):lathe({
			v2(5, 0.5),
			v2(5.5, 0.8),
			v2(5.6, 1.3),
			v2(5.6, 2),
			v2(5.4, 2.5),
			v2(5.1, 2.8),
		}, 48, nil, DARK)
		p("china"):lathe({ v2(5.3, 2.4), v2(5.34, 2.7), v2(5.1, 3), v2(4, 3.14), v2(0.0005, 3.2) }, 48, nil, SHELL)
		p("silver"):lathe({ v2(3.5, 3.12), v2(3.5, 3.3), v2(3.2, 3.3), v2(3.2, 3.12) }, 40, nil, WHITE)
		p("ink"):lathe({ v2(1.7, 3.1), v2(1.7, 3.9), v2(1.5, 4.1), v2(0.0005, 4.12) }, 30, cf(0, 0, 1.4), DARK)
		-- a bumper that goes half way round, with two eyes and a mouth full of bristles
		local rail = {}
		for i = 0, 20 do
			local a = pi * (i / 20)
			rail[i + 1] = v3(cos(a) * 5.7, 1.6, -sin(a) * 5.7)
		end
		p("ink"):tube(rail, 0.5, 8, RING)
		for i = 0, 26 do
			local a = pi * (0.16 + 0.68 * i / 26)
			local d = v3(cos(a), 0, -sin(a))
			p("paint"):tube(
				{ d * 5.3 + v3(0, 1, 0), d * 6.2 + v3((i % 3 - 1) * 0.2, 0.08, 0) },
				0.1,
				4,
				rgb(226, 176, 76)
			)
		end
		p("ink"):box(v3(2.6, 0.12, 1.5), 0.05, cf(0, 3.26, -2.3), DARK)
		for _, x in { -0.62, 0.62 } do
			p("glow"):lathe({ v2(0.34, 0), v2(0.0005, 0.1) }, 14, cf(x, 3.3, -2.3), rgb(40, 150, 120))
			p("glow"):blob(
				v3(0.9, 0.34, 0.2),
				1,
				cf(x * 2.1, 2, -5.7 + math.abs(x) * 0.5) * ang(0, x * 0.35, x * 0.3),
				rgb(60, 190, 150)
			)
		end
	end)
	local brush = r.piece("brush", function(p: Pen)
		for i = 0, 2 do
			local a = i / 3 * 2 * pi
			for k = -1, 1 do
				local b = a + k * 0.16
				p("paint"):tube({ v3(0, 0.3, 0), v3(cos(b) * 2.3, 0.1, sin(b) * 2.3) }, 0.08, 4, rgb(226, 176, 76))
			end
		end
		p("ink"):lathe({ v2(0.5, 0.2), v2(0.4, 0.5), v2(0, 0.52) }, 10, nil, DARK)
	end)
	local eye = Look.part(r.model, "box", v3(0.2, 0.2, 0.2), cf(), WHITE, nil, 1)
	local beam = Instance.new("SpotLight")
	beam.Color, beam.Brightness, beam.Range, beam.Angle = rgb(120, 240, 210), 1.6, 26, 80
	beam.Parent = eye
	local spin, time = 0, 0
	return {
		step = function(p: Pose, dt: number)
			time += dt
			local want = math.atan2(-p.dx, -p.dz)
			spin += ((want - spin + pi) % (2 * pi) - pi) * (1 - math.exp(-4 * dt))
			local at = cf(p.x, 0, p.z) * ang(0, spin, 0)
			r.set(body, at * cf(0, sin(time * 40) * 0.02, 0))
			r.set(brush, at * cf(-4.4, 0, -3.8) * ang(0, time * 9, 0))
			r.go()
			eye.CFrame = at * cf(0, 2, -6)
		end,
	}
end

-- ------------------------------------------------------------ the cat
-- Everything is drawn looking along -z; at yaw 0 the cat looks along +x.
local GINGER, STRIPE, CREAM, PINK = rgb(236, 140, 62), rgb(166, 76, 32), rgb(255, 232, 198), rgb(226, 120, 116)
local THIGH, SHANK = 2.6, 2.7

-- a body of fur: ginger, with darker bands and a light belly that come out of the same shape
local function hide(
	p: Pen,
	size: Vector3,
	form: (Vector3) -> number,
	band: (Vector3) -> number,
	light: (Vector3) -> number
)
	p("fur"):blob(size, 3, nil, GINGER, form)
	p("fur#stripe"):blob(size, 4, nil, STRIPE, function(d: Vector3): number
		return form(d) * (0.94 + 0.075 * math.clamp(band(d) * 3, 0, 1))
	end)
	p("fur#light"):blob(size, 4, nil, CREAM, function(d: Vector3): number
		return form(d) * (0.94 + 0.08 * math.clamp(light(d) * 4, 0, 1))
	end)
end
-- a barrel, not an egg: so chest, belly and hips flow into each other
local function round(d: Vector3): number
	return (math.sqrt(d.X * d.X + d.Y * d.Y) ^ 3 + math.abs(d.Z) ^ 3) ^ (-1 / 3)
end
local function bands(n: number, off: number): (Vector3) -> number
	return function(d: Vector3): number
		return sin(d.Z * n + off + math.abs(d.X) * 1.4) - 0.55 - math.max(0, 0.1 - d.Y) * 3
	end
end

local function skull(p: Pen)
	hide(p, v3(6.2, 5, 5), function(d: Vector3): number
		-- cheeks, a flat forehead, a short face
		local cheek = math.exp(-((d.Y + 0.25) ^ 2) * 6) * math.abs(d.X) * 0.12
		return 1 + cheek - math.max(0, -d.Z - 0.6) * 0.16
	end, function(d: Vector3): number
		local top = sin(d.X * 13 + pi / 2) - 0.4 - math.max(0, 0.42 - d.Y) * 6
		local side = sin(d.Y * 15) - 0.6 - math.max(0, 0.72 - math.abs(d.X)) * 8
		return math.max(top, side)
	end, function(d: Vector3): number
		return math.max(
			-0.5 - d.Y + math.max(0, -d.Z) * 0.2,
			0.32 - math.abs(d.X) * 2.6 - math.max(0, d.Y - 0.1) * 0.9 - math.max(0, 0.6 + d.Z) * 4
		)
	end)
	for _, s in { -1, 1 } do
		p("fur#light"):blob(v3(1.9, 1.5, 1.7), 3, cf(s * 0.66, -0.98, -2.35), CREAM)
		for i = -1, 1 do
			p("paint"):tube(
				curve({
					v3(s * 1.2, -0.9 + i * 0.12, -2.7),
					v3(s * 3.4, -0.7 + i * 0.6, -3.1),
					v3(s * 5.2, -1.2 + i * 1.1, -2.7),
				}, 4),
				function(t: number)
					return 0.07 * (1 - t * 0.8)
				end,
				4,
				rgb(250, 240, 226)
			)
		end
		-- the corner of the mouth
		p("ink"):tube(
			curve({ v3(0, -1.2, -3.12), v3(s * 0.34, -1.55, -3.1), v3(s * 0.9, -1.36, -2.98) }, 4),
			0.07,
			5,
			rgb(90, 44, 40)
		)
	end
	p("fur#light"):blob(v3(1.7, 1.1, 1.4), 2, cf(0, -1.75, -2), CREAM)
	p("ink"):blob(v3(1, 0.7, 0.6), 2, cf(0, -0.5, -3), PINK, function(d: Vector3): number
		return 1 - math.max(0, -d.Y) * math.abs(d.X) * 0.7
	end)
	-- a collar of felt under the chin
	local ring = {}
	for i = 0, 26 do
		local a = i / 26 * 2 * pi
		ring[i + 1] = cf(0, -1.7, 1.2) * ang(-0.62, 0, 0) * v3(cos(a) * 2.35, 0, sin(a) * 2.2)
	end
	p("velvet"):tube(ring, 0.42, 8, rgb(52, 112, 176))
end
local function ear(p: Pen)
	local rings = {}
	for i = 0, 5 do
		local t = i / 5
		rings[i + 1] = Make.Mesh.ring(
			cf(0, t * 2.5, t * t * 0.3) * ang(pi / 2, 0, 0),
			2.2 * (1 - t) ^ 0.8 + 0.12,
			1.1 * (1 - t) + 0.1,
			14
		)
	end
	p("fur"):loft(rings, GINGER)
	p("fur#pink"):blob(v3(1.2, 1.9, 0.5), 2, cf(0, 0.8, -0.36) * ang(-0.16, 0, 0), PINK, function(d: Vector3): number
		return 1 - math.max(0, d.Y) * math.abs(d.X) * 1.1
	end)
end
local function limb(long: number, r0: number, r1: number): (Pen) -> ()
	return function(p: Pen)
		p("fur"):tube({ v3(0, 0.2, 0), v3(0, -long * 0.5, 0), v3(0, -long, 0) }, function(t: number)
			return r0 + (r1 - r0) * t ^ 0.8
		end, 14, GINGER)
		p("fur"):blob(v3(2, 2, 2) * r0 * 0.96, 3, nil, GINGER)
		p("fur"):blob(v3(2, 2, 2) * r1 * 0.95, 3, cf(0, -long, 0), GINGER)
	end
end

type Stance = { chest: Vector3, hips: Vector3, head: Vector3, nod: number, side: number, roll: number }
local STANCES: { [string]: Stance } = {
	stand = {
		chest = v3(0, 5.5, -3.1),
		hips = v3(0, 5.5, 3.4),
		head = v3(0, 8.6, -6.2),
		nod = -0.1,
		side = 0,
		roll = 0,
	},
	run = { chest = v3(0, 5.4, -3.8), hips = v3(0, 5.5, 3.8), head = v3(0, 7.3, -7.8), nod = -0.12, side = 0, roll = 0 },
	crouch = { chest = v3(0, 3.1, -3.4), hips = v3(0, 4.4, 3), head = v3(0, 4.6, -7), nod = 0.04, side = 0, roll = 0 },
	leap = { chest = v3(0, 6.6, -4.4), hips = v3(0, 5.4, 3.8), head = v3(0, 8, -8.6), nod = -0.3, side = 0, roll = 0 },
	sit = { chest = v3(0, 6, -1.3), hips = v3(0, 3.1, 2.4), head = v3(0, 10.2, -2.9), nod = -0.2, side = 0, roll = 0 },
	curl = {
		chest = v3(-0.6, 2.5, -2.4),
		hips = v3(0.4, 2.7, 2.6),
		head = v3(2.8, 2.7, -4.8),
		nod = 0.02,
		side = -0.9,
		roll = 0.18,
	},
}

function Toys.cat(parent: Instance)
	local r = rig(parent, "Cat")
	local head = Look.part(r.model, "box", v3(0.4, 0.4, 0.4), cf(), WHITE, nil, 1)
	head.Name = "Head"
	local chest = r.piece("chest", function(p: Pen)
		hide(p, v3(5.8, 6.1, 7.2), round, bands(7, 0.6), function(d: Vector3): number
			return -d.Y * 0.8 - d.Z * 0.75 - 0.62
		end)
	end)
	local belly = r.piece("belly", function(p: Pen)
		hide(p, v3(6, 6, 9), round, bands(9, 2), function(d: Vector3): number
			return -d.Y - 0.74
		end)
	end)
	local hips = r.piece("hips", function(p: Pen)
		hide(p, v3(6.1, 6.2, 7.2), round, bands(7, 1.6), function(d: Vector3): number
			return -d.Y - 0.8
		end)
	end)
	local neck = r.piece("neck", function(p: Pen)
		hide(p, v3(4.8, 4.8, 6.4), round, bands(7, 0), function(d: Vector3): number
			return -d.Y - 0.35
		end)
	end)
	local face = r.piece("head", skull)
	local bell = r.piece("bell", function(p: Pen)
		p("brass"):blob(v3(1.3, 1.3, 1.3), 2, cf(0, -0.7, 0), WHITE)
		p("ink"):box(v3(0.9, 0.12, 1.36), 0.03, cf(0, -0.9, 0), INK)
		p("brass"):lathe({ v2(0.6, -0.7), v2(0.72, -0.62), v2(0.6, -0.54) }, 16, nil, WHITE)
	end)
	local ears, eyes, lids, slits, wides, shines = {}, {}, {}, {}, {}, {}
	for i = 1, 2 do
		ears[i] = r.piece("ear", ear)
	end
	local iris: { BasePart }, wide: { BasePart }, slit: { BasePart } = {}, {}, {}
	for i = 1, 2 do
		local a, am = r.piece("iris", function(p: Pen)
			p("china"):blob(v3(1.7, 1.76, 1.24), 3, nil, rgb(156, 176, 58))
		end)
		local b, bm = r.piece("slit", function(p: Pen)
			p("ink"):blob(v3(0.46, 1.4, 0.4), 2, cf(0, 0, -0.5), INK)
		end)
		local c, cm = r.piece("wide", function(p: Pen)
			p("ink"):blob(v3(1.2, 1.36, 0.5), 2, cf(0, 0, -0.42), INK)
		end)
		local s = r.piece("shine", function(p: Pen)
			p("glow"):blob(v3(0.3, 0.3, 0.12), 1, cf(0.28, 0.4, -0.62), rgb(230, 230, 230))
		end)
		local l = r.piece("lid", function(p: Pen)
			p("fur"):lathe(
				{ v2(0.91, 0), v2(0.88, 0.3), v2(0.7, 0.6), v2(0.38, 0.92), v2(0.0005, 0.9) },
				18,
				nil,
				GINGER
			)
		end)
		eyes[i], slits[i], wides[i], shines[i], lids[i] = a, b, c, s, l
		iris[i] = am:FindFirstChildWhichIsA("BasePart") :: BasePart
		slit[i] = bm:FindFirstChildWhichIsA("BasePart") :: BasePart
		wide[i] = cm:FindFirstChildWhichIsA("BasePart") :: BasePart
	end
	local thigh, shank, paw = {}, {}, {}
	for i = 1, 4 do
		thigh[i] = r.piece(if i < 3 then "arm" else "thigh", limb(THIGH, if i < 3 then 1.35 else 1.9, 1))
		shank[i] = r.piece("shank", limb(SHANK, 1, 0.74))
		paw[i] = r.piece("paw", function(p: Pen)
			p("fur#light"):blob(v3(2.2, 1.5, 2.8), 3, cf(0, 0.7, -0.4), CREAM)
			for k = -1, 1 do
				p("fur#light"):blob(v3(0.86, 0.9, 1), 2, cf(k * 0.62, 0.5, -1.4 + math.abs(k) * 0.16), CREAM)
			end
		end)
	end
	local tail = {}
	for i = 1, 9 do
		tail[i] = r.piece("tail" .. i, function(p: Pen)
			local stuff, c = "fur", GINGER
			if i == 9 then
				stuff, c = "fur#light", CREAM
			elseif i % 2 == 0 then
				stuff, c = "fur#stripe", STRIPE
			end
			p(stuff):blob(v3(1.75, 1.75, 2.5), 2, nil, c)
		end)
	end

	local now = table.clone(STANCES.curl)
	local phase, time, run, blink, open, up, hunt = 0, 0, 0, 3, 0, 0, 0
	local feet = { v3(), v3(), v3(), v3() }
	local fresh = true
	local faded = 0

	-- upper and lower leg between a joint and a foot. bend: which way the knee goes
	local function leg(i: number, root: CFrame, joint: Vector3, foot: Vector3, bend: number)
		local ankle = foot + v3(0, 1, 0.3)
		local d = ankle - joint
		local far = math.clamp(d.Magnitude, 0.6, THIGH + SHANK - 0.05)
		local along = d.Unit
		local a = (THIGH ^ 2 - SHANK ^ 2 + far ^ 2) / (2 * far)
		local h = math.sqrt(math.max(0, THIGH ^ 2 - a ^ 2))
		local side = v3(0, -along.Z, along.Y)
		side = if side.Magnitude > 0.05 then side.Unit else v3(0, 0, 1)
		local knee = joint + along * a + side * h * bend
		ankle = joint + along * far
		local function bone(from: Vector3, to: Vector3): CFrame
			-- drawn hanging down -y
			local down = (to - from).Unit
			local x = v3(1, 0, 0)
			local z = x:Cross(-down)
			z = if z.Magnitude > 0.05 then z.Unit else v3(0, 0, 1)
			return CFrame.fromMatrix(from, (-down):Cross(z).Unit, -down, z)
		end
		r.set(thigh[i], root * bone(joint, knee))
		r.set(shank[i], root * bone(knee, ankle))
		r.set(paw[i], root * cf(ankle - v3(0, 1, 0.3)))
	end

	local function step(
		x: number,
		y: number,
		z: number,
		yaw: number,
		state: string,
		_left: number,
		v: number,
		dt: number
	)
		time += dt
		local lies = state == "sleep" or state == "nap"
		local hunts = state == "run" or state == "crouch" or state == "leap"
		local pose = if lies
			then "curl"
			elseif state == "leap" then "leap"
			elseif state == "crouch" then "crouch"
			elseif (state == "sit" or state == "purr") and v < 6 then "sit"
			elseif v > 26 then "run"
			else "stand"
		local want = STANCES[pose]
		local k = if fresh then 1 else 1 - math.exp(-(if pose == "leap" then 16 else 7) * dt)
		now.chest = now.chest:Lerp(want.chest, k)
		now.hips = now.hips:Lerp(want.hips, k)
		now.head = now.head:Lerp(want.head, k)
		now.nod += (want.nod - now.nod) * k
		now.side += (want.side - now.side) * k
		now.roll += (want.roll - now.roll) * k
		run += (math.clamp((v - 14) / 30, 0, 1) - run) * k
		local walks = math.min(1, v / 7) * (if pose == "stand" or pose == "run" then 1 else 0)
		local pace = 0.54 - 0.27 * run
		phase += v * dt * pace

		local root = cf(x, y, z) * ang(0, -yaw - pi / 2, 0)
		local breath = sin(time * (if lies then 1.5 else 2.4)) * (if lies then 0.16 else 0.06)
		local wag = if state == "crouch" then sin(time * 24) * 0.34 else 0
		local bob = sin(phase * 2) * 0.22 * walks
		local arch = sin(phase) * run * 0.9
		local c = now.chest + v3(0, breath + bob + arch * 0.5, -arch * 0.4)
		local h = now.hips + v3(wag, breath - bob - arch * 0.5, arch * 0.4)
		local spine = (c - h).Unit
		local lie = ang(0, 0, now.roll)
		r.set(chest, root * CFrame.lookAt(c, c + spine:Lerp(v3(0, 0, -1), 0.3)) * lie)
		r.set(hips, root * CFrame.lookAt(h, h + spine:Lerp(v3(0, 0, -1), 0.3)) * lie)
		r.set(belly, root * CFrame.lookAt((c + h) / 2 + v3(0, 0.1 + arch * 0.4, 0), c + v3(0, arch * 0.4, 0)) * lie)

		-- the head looks where it wants, calmly, and does not shake with the steps
		local turnTo = now.side
			+ (if pose == "sit" then sin(time * 0.5) * 0.35 elseif lies then 0 else sin(time * 0.8) * 0.08)
		local hp = now.head + v3(0, breath * 0.8 + bob * 0.4, 0)
		local at = root * cf(hp) * ang(0, turnTo, 0) * ang(now.nod, 0, if lies then -0.24 else 0)
		head.CFrame = at
		r.set(face, at)
		local nape = hp + v3(0, -0.9, 1.5)
		local mid = c:Lerp(nape, 0.6)
		r.set(neck, root * CFrame.lookAt(mid, nape + v3(0, 0.6, -0.4)))
		r.set(
			bell,
			at * cf(0, -2.9, -0.75) * ang(-now.nod + sin(time * 7) * 0.12 * walks, 0, sin(phase * 2) * 0.3 * walks)
		)

		-- ears lie flat when it hunts, and twitch when it listens
		hunt += ((if hunts then 1 else 0) - hunt) * (1 - math.exp(-9 * dt))
		local twitch = if (time * 0.37) % 1 > 0.94 then sin(time * 40) * 0.22 else 0
		for i = 1, 2 do
			local s = if i == 1 then -1 else 1
			r.set(
				ears[i],
				at
					* cf(s * 1.95, 1.62, 0.3)
					* ang(0, -s * 0.35, -s * (0.3 + hunt * 0.42))
					* ang(hunt * 0.5 + (if i == 1 then twitch else 0), 0, 0)
			)
		end
		-- eyes: slits by day, wide and shining when it hunts
		blink -= dt
		if blink < -0.16 then
			blink = 2 + (time * 7.3) % 3
		end
		local shut = lies or state == "purr" or blink < 0
		open += ((if shut then 0 elseif hunts then 0.84 else 0.92) - open) * (1 - math.exp(
			-(if blink < 0 then 40 else 14) * dt
		))
		for i = 1, 2 do
			local s = if i == 1 then -1 else 1
			local e = at * cf(s * 1.42, 0.24, -2.02) * ang(0, -s * 0.34, 0)
			r.set(eyes[i], e)
			r.set(slits[i], e)
			r.set(wides[i], e)
			r.set(shines[i], e)
			r.set(lids[i], e * cf(0, 0, 0.08) * ang(0, 0, s * (hunt * 0.44 - 0.06)) * ang(-1.5 + open * 2.2, 0, 0))
			local shine = hunt > 0.5
			local want2 = if shine then Enum.Material.Neon else Enum.Material.SmoothPlastic
			if iris[i] and iris[i].Material ~= want2 then
				iris[i].Material = want2
			end
			if wide[i] and slit[i] then
				wide[i].Transparency = if shine then 0 else 1
				slit[i].Transparency = if shine then 1 else 0
			end
		end

		-- the feet stay where they are put
		for i = 1, 4 do
			local s = if i % 2 == 0 then 1 else -1
			local front = i < 3
			local body = if front then c else h
			local joint = body + v3(s * 1.75, -0.6, if front then -0.8 else 0.6)
			local foot: Vector3
			if pose == "leap" then
				foot = if front then v3(s * 1.5, 5.4, -9.4) else v3(s * 1.6, 2.6, 9)
			elseif pose == "curl" then
				foot = if front then v3(s * 0.9 + 1.6, 0, -4.6) else v3(s * 1.4 + 1.4, 0, 0.6)
			elseif pose == "sit" then
				foot = if front then v3(s * 1.1, 0, -2.9) else v3(s * 2.3, 0, -0.6)
			else
				local home = v3(s * 1.6, 0, (if front then now.chest.Z - 0.9 else now.hips.Z + 1))
				local a = phase
					+ (if i == 1 or i == 4 then 0 else pi) * (1 - run * 0.8)
					+ (if front then 0 else 2.2 * run)
				a %= 2 * pi
				local long = math.min(4.2, pi / pace / 2)
				local dz, lift
				if a < pi then
					dz, lift = -long + 2 * long * a / pi, 0
				else
					local u = (a - pi) / pi
					dz, lift = long - 2 * long * (u * u * (3 - 2 * u)), sin(u * pi) * (1.3 + run * 1.4)
				end
				foot = home + v3(0, lift, dz) * walks
			end
			feet[i] = if fresh
				then foot
				else feet[i]:Lerp(foot, if walks > 0.9 then 1 - math.exp(-40 * dt) else 1 - math.exp(-14 * dt))
			leg(i, root, joint, feet[i], if front then -1 else 1)
		end

		-- the tail: a slow S, a lash when it hunts, around the paws when it sleeps
		up += ((if pose == "stand" then 1 elseif pose == "leap" then 0.5 elseif pose == "run" then 0.35 else 0) - up) * k
		local from = h + v3(0, 0.9, 3)
		local lash = if hunts then 1 else 0.35
		local before = from
		for i = 1, 9 do
			local u = i / 9
			local sway = sin(time * (if hunts then 5.5 else 1.5) - i * 0.5) * u * 2.6 * lash
			local q
			if pose == "curl" then
				local a = 0.5 + u * 2.6
				q = v3(sin(a) * 4.9 + 0.6, 0.9, 3 + cos(a) * 4.6 - u * 3)
			elseif pose == "sit" then
				local a = 0.2 + u * 1.9
				q = v3(sin(a) * 4, 0.9, 2.4 + cos(a) * 3.4)
			else
				q = from
					+ v3(
						sway,
						up * (u * 5.6 + sin(u * 3) * 0.8) - (1 - up) * u * (from.Y - 1.6) * 0.8,
						u * (8.6 - up * 3.8)
					)
			end
			r.set(tail[i], root * CFrame.lookAt((before + q) / 2, q + v3(0, 0.001, 0)))
			before = q
		end
		fresh = false
		r.go()

		-- when she stands right in front of the lens you look through her
		local eye = workspace.CurrentCamera.CFrame
		local near = 99
		for _, q in { c, h, (c + h) / 2, hp } do
			local d = root * q - eye.Position
			local along = math.clamp(d:Dot(eye.LookVector), 0, 4.5)
			near = math.min(near, (d - eye.LookVector * along).Magnitude)
		end
		local clear = math.clamp((4.4 - near) / 1.2, 0, 1) * 0.92
		if math.abs(clear - faded) > 0.03 or (clear == 0 and faded ~= 0) then
			faded += (clear - faded) * math.min(1, dt * 14)
			if clear == 0 and faded < 0.02 then
				faded = 0
			end
			r.fade(faded)
		end
	end
	return { model = r.model, head = head, bell = head, step = step }
end

-- the red circle on the floor where the cat comes down
function Toys.circle(root: Instance): Part
	local p = Look.part(
		root,
		"tube",
		Vector3.new(1, 0.08, 1),
		CFrame.new(),
		Color3.fromRGB(255, 70, 52),
		Enum.Material.Neon,
		1
	)
	p.Name = "Circle"
	p.CastShadow = false
	p.Parent = nil
	return p
end

return Toys
