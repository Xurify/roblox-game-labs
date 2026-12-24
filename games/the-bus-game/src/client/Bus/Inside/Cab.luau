--!strict
--!native
--[[ Cab: the driver's corner. Dashboard, wheel, the sprung seat, the big lever with its three pictures, the radio, the log book on
its chain, the light switch. ]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local BusPlan = require(ReplicatedStorage.Shared.BusPlan)

local client = script.Parent.Parent.Parent
local Mesh = require(client.Kit.Mesh)
local Carve = require(client.Road.Kit.Carve)
local Art = require(script.Parent.Art)

local Cab = {}
local v2, v3, cf, ang = Vector2.new, Vector3.new, CFrame.new, CFrame.Angles
local pi, sin, cos = math.pi, math.sin, math.cos
local C = Art.colour
local METAL, WOOD = Enum.Material.Metal, Enum.Material.Wood
local D: Vector3 = BusPlan.DRIVER.Position

export type Cab = {
	wheel: (Art.Loose & { home: CFrame })?,
	lever: (Art.Loose & { home: CFrame })?,
	leverK: number,
	leverWant: number,
	needles: { { part: BasePart, home: CFrame } },
	dial: BasePart?, -- of the radio
	radioLight: PointLight?,
	nib: (Art.Loose & { home: CFrame })?, -- of the switch
	lit: number,
	bobs: { { part: BasePart, home: CFrame, off: CFrame, phase: number, loose: number } },
	icons: { BasePart },
}

local function with(l: Art.Loose?, home: CFrame): any
	if not l then
		return nil
	end
	l.part.CFrame = home * l.off;
	(l :: any).home = home
	return l
end

local function dash(model: Model)
	local b = Mesh.new()
	-- one long cupboard under the windscreen, a rounded shelf on it, a deeper bay for the driver
	b:box(v3(16.6, 2.9, 1.7), 0.1, cf(0, 1.5, -22.7), C.oak)
	for i = 0, 6 do
		local x = -7.1 + i * 2.32
		if i > 1 then
			b:box(v3(2.0, 1.9, 0.12), 0.05, cf(x, 1.5, -21.83), C.honey)
			b:box(v3(1.6, 1.5, 0.1), 0.04, cf(x, 1.5, -21.76), C.oak:Lerp(C.honey, 0.35))
			b:lathe(
				{ v2(0.12, 0), v2(0.15, 0.1), v2(0, 0.17) },
				9,
				cf(x + 0.62, 1.6, -21.72) * ang(pi / 2, 0, 0),
				C.brass
			)
		end
	end
	local edge = {}
	for i = 0, 20 do
		local x = -8.5 + i * 0.85
		-- the shelf comes forward in front of the driver
		local bay = math.exp(-((x - D.X) / 2.5) ^ 4)
		edge[i + 1] = { p = v3(x, 3.02, -21.9 + bay * 0.85), u = Vector3.yAxis, v = Vector3.zAxis }
	end
	Carve.sweep(
		b,
		edge,
		{ v2(-0.12, -1.9), v2(-0.12, 0.05), v2(-0.02, 0.18), v2(0.12, 0.18), v2(0.2, 0.05), v2(0.2, -1.9) },
		C.honey
	)
	b:shade({ low = 0.6, high = 1.05, under = 0.3, grain = 0.1 })
	Art.set(b, model, "Dash", { smooth = 45, material = WOOD })
	-- the instrument bay: a painted tin with three dials
	local t = Mesh.new()
	t:extrude({
		v2(-1.9, 0),
		v2(1.9, 0),
		v2(1.75, 0.75),
		v2(1.2, 1.12),
		v2(0.5, 1.28),
		v2(-0.5, 1.28),
		v2(-1.2, 1.12),
		v2(-1.75, 0.75),
	}, 0.9, 0.14, cf(D.X, 3.2, -22.0) * ang(-0.32, 0, 0), C.teal)
	for i, x in { -1.05, 0, 1.05 } do
		local r = if i == 2 then 0.46 else 0.36
		local face = cf(D.X + x, 3.62, -21.6) * ang(-0.32, pi, 0)
		t:lathe(
			{ v2(r + 0.08, 0), v2(r + 0.09, 0.08), v2(r + 0.02, 0.11), v2(r, 0.05), v2(0, 0.05) },
			20,
			face * Art.FACE,
			{ C.brass, C.brass, C.brass, C.cream, C.cream }
		)
		for k = 0, 8 do
			local q = face * cf(0, 0, -0.06) * ang(0, 0, (k - 4) * 0.52)
			t:box(
				v3(0.03, if k % 2 == 0 then 0.1 else 0.06, 0.02),
				0.004,
				q * cf(0, r - 0.09, 0),
				if k == 0 then C.coral else C.iron
			)
		end
	end
	-- a row of toggles, and a star somebody stuck on
	for i = 0, 4 do
		local p = cf(D.X - 0.8 + i * 0.4, 3.28, -21.42) * ang(-0.32, 0, 0)
		t:lathe(
			{ v2(0.09, 0), v2(0.07, 0.05), v2(0.03, 0.06), v2(0.045, 0.2), v2(0, 0.23) },
			8,
			p * ang(pi / 2 - (if i % 2 == 0 then 0.5 else -0.4), 0, 0),
			if i == 2 then C.coral else C.brass
		)
	end
	Art.star(t, cf(D.X + 1.62, 3.55, -21.6) * ang(-0.32, pi, 0.3), 0.16, 5, C.mustard, 0.03)
	-- the column
	t:tube({ v3(D.X, 1.4, -21.9), v3(D.X, 3.9, -20.2) }, 0.15, 9, C.iron)
	t:shade({ low = 0.82, high = 1.1, under = 0.2, grain = 0.05 })
	Art.set(t, model, "Instruments", { smooth = 45 })
end

local function needles(model: Model): { { part: BasePart, home: CFrame } }
	local out = {}
	for i, x in { -1.05, 0, 1.05 } do
		local home = cf(D.X + x, 3.62, -21.6) * ang(-0.32, pi, 0) * cf(0, 0, -0.09)
		local n = Carve.part(model, v3(0.05, if i == 2 then 0.36 else 0.27, 0.03), home, C.coral)
		n.Name = "Needle"
		n.CastShadow = false
		out[i] = { part = n :: BasePart, home = home }
	end
	return out
end

local function chair(model: Model)
	local s = Mesh.new()
	local x, z, top = D.X, D.Z, D.Y
	s:lathe({ v2(0.95, 0), v2(0.85, 0.12), v2(0.3, 0.24), v2(0.22, 0.4) }, 16, cf(x, 0, z + 0.1), C.iron)
	-- a fat spring
	local coil = {}
	for i = 0, 44 do
		local t = i / 44
		coil[i + 1] =
			v3(x + cos(t * 26) * (0.42 + t * 0.2), 0.3 + t * (top - 1.35), z + 0.1 + sin(t * 26) * (0.42 + t * 0.2))
	end
	s:tube(coil, 0.075, 6, C.old)
	s:box(v3(2.5, 0.2, 2.3), 0.07, cf(x, top - 0.9, z), C.oak)
	Carve.cushion(s, v3(2.7, 0.86, 2.5), cf(x, top - 0.42, z), C.coral, 4.6, 26)
	local back = cf(x, top + 1.25, z + 1.28) * ang(-0.12, 0, 0)
	Carve.cushion(s, v3(2.5, 0.62, 2.6), back * ang(pi / 2, 0, 0), C.coral, 4.4, 26)
	-- a knitted cover in stripes, a bit crooked
	for i = 0, 7 do
		s:box(
			v3(2.0, 0.24, 0.05),
			0.02,
			back * cf(sin(i * 1.4) * 0.03, -0.95 + i * 0.27, 0.3),
			({ C.mustard, C.cream, C.teal })[i % 3 + 1]
		)
		s:box(
			v3(2.0, 0.24, 0.05),
			0.02,
			back * cf(sin(i * 1.4) * 0.03, -0.95 + i * 0.27, -0.3),
			({ C.mustard, C.cream, C.teal })[i % 3 + 1]
		)
	end
	Art.patch(
		s,
		cf(x + 0.7, top + 0.03, z - 0.55) * ang(-pi / 2, 0, 0) * ang(0, 0, 0.2),
		0.75,
		0.7,
		C.petrol,
		C.cream,
		2
	)
	s:shade({ low = 0.65, high = 1.06, grain = 0.12 })
	Art.set(s, model, "DriverSeat", { smooth = 55, uv = 1.7, dress = Art.weave() })
end

local function wheel(model: Model): any
	local w = Mesh.new()
	local ring = {}
	for i = 0, 36 do
		local t = i / 36 * 2 * pi
		ring[i + 1] = v3(cos(t) * 1.3, sin(t) * 1.3, 0)
	end
	w:tube(ring, 0.12, 9, C.honey)
	-- string wound around the rim at ten to two
	for _, mid in { pi / 2 - 0.94, pi / 2 + 0.94, -pi / 2 } do
		for k = -4, 4 do
			local t = mid + k * 0.062
			local p = v3(cos(t) * 1.3, sin(t) * 1.3, 0)
			w:lathe({ v2(0.13, -0.04), v2(0.145, 0), v2(0.13, 0.04) }, 8, cf(p) * ang(0, 0, t), C.cream)
		end
	end
	for i = 0, 3 do
		local t = i / 4 * 2 * pi + pi / 4
		w:tube({
			v3(cos(t) * 0.2, sin(t) * 0.2, -0.16),
			v3(cos(t) * 0.8, sin(t) * 0.8, -0.1),
			v3(cos(t) * 1.24, sin(t) * 1.24, 0),
		}, 0.065, 6, C.brass)
	end
	-- the horn: a brass button with a paw print
	w:lathe(
		{ v2(0.4, -0.24), v2(0.42, -0.04), v2(0.32, 0.06), v2(0.27, 0.05), v2(0.24, 0.12), v2(0, 0.16) },
		18,
		ang(pi / 2, 0, 0),
		{ C.brass, C.brass, C.brass, C.old, C.coral, C.coral }
	)
	w:blob(v3(0.15, 0.12, 0.05), 1, cf(0, -0.03, 0.17), C.cream)
	for i = -1, 1 do
		w:blob(v3(0.06, 0.07, 0.04), 1, cf(i * 0.075, 0.075 - math.abs(i) * 0.02, 0.165), C.cream)
	end
	w:shade({ low = 0.86, high = 1.06, under = 0.1 })
	return with(
		Art.loose(w, model, "SteeringWheel", { smooth = 60, material = WOOD }),
		cf(D.X, 4.05, -20.05) * ang(-0.6, 0, 0)
	)
end

-- The lever stands beside the driver. BusPlan.LEVER is its grip in the first notch.
local function lever(model: Model): (any, { BasePart })
	local grip: Vector3 = BusPlan.LEVER.Position
	local pivot = v3(grip.X, 0.9, grip.Z - 0.35)
	local s = Mesh.new()
	-- an iron foot with a brass quarter circle, three pictures on it: wheel, waves, bubbles
	s:box(v3(1.3, 0.24, 2.6), 0.08, cf(pivot.X, 0.12, pivot.Z), C.iron)
	s:box(v3(0.9, 0.9, 1.0), 0.1, cf(pivot.X, 0.6, pivot.Z), C.teal)
	for side = -1, 1, 2 do
		local arc = {}
		for i = 0, 14 do
			local a = 0.25 + i / 14 * (pi - 0.5)
			arc[i + 1] = pivot + v3(side * 0.27, sin(a) * 1.55, cos(a) * 1.55)
		end
		s:tube(arc, 0.1, 6, C.brass)
		for _, i in { 1, 8, 15 } do
			s:blob(Vector3.one * 0.26, 1, cf(arc[i]), C.old)
		end
		s:tube({ arc[1], pivot + v3(side * 0.27, 0.1, 0.5) }, 0.08, 6, C.brass)
		s:tube({ arc[15], pivot + v3(side * 0.27, 0.1, -0.5) }, 0.08, 6, C.brass)
	end
	-- the board with the pictures, beside the lever, to be read from the seat and the aisle
	local at = cf(pivot + v3(0.95, 1.6, 0.1)) * ang(0, pi + 0.45, 0) * ang(-0.35, 0, 0)
	s:box(v3(0.16, 1.7, 0.16), 0.04, cf(pivot + v3(0.95, 0.75, 0.05)), C.iron)
	s:box(v3(0.86, 2.3, 0.12), 0.06, at, C.navy)
	s:box(v3(0.94, 2.38, 0.08), 0.06, at * cf(0, 0, 0.04), C.cream)
	for _, y in { -1.05, 1.05 } do
		Art.screw(s, at * cf(0, y, -0.06), 0.05)
	end
	local ink = C.cream
	local p = at * cf(0, 0.66, -0.07)
	local ring = {}
	for i = 0, 16 do
		ring[i + 1] = p * v3(cos(i / 8 * pi) * 0.24, sin(i / 8 * pi) * 0.24, 0)
	end
	s:tube(ring, 0.05, 5, ink)
	for i = 0, 2 do
		s:box(v3(0.42, 0.05, 0.04), 0.01, p * ang(0, 0, i * pi / 3), ink)
	end
	p = at * cf(0, 0, -0.07)
	for r = 0, 1 do
		local wave = {}
		for i = 0, 14 do
			wave[i + 1] = p * v3((i / 14 - 0.5) * 0.62, 0.1 - r * 0.22 + sin(i / 14 * 4 * pi) * 0.07, 0)
		end
		s:tube(wave, 0.04, 5, ink)
	end
	p = at * cf(0, -0.66, -0.07)
	for _, q in { v3(-0.12, -0.08, 0.17), v3(0.15, 0.03, 0.12), v3(-0.03, 0.21, 0.08) } do
		local o = {}
		for i = 0, 12 do
			o[i + 1] = p * v3(q.X + cos(i / 6 * pi) * q.Z, q.Y + sin(i / 6 * pi) * q.Z, 0)
		end
		s:tube(o, 0.035, 5, ink)
	end
	s:shade({ low = 0.75, high = 1.06, under = 0.2, grain = 0.05 })
	Art.set(s, model, "LeverStand", { smooth = 50 })
	-- a lamp beside each picture
	local icons = {}
	for i, y in { 0.66, 0, -0.66 } do
		local l = Carve.part(model, Vector3.one * 0.13, at * cf(0.34, y, -0.09), C.out, Enum.Material.Neon)
		l.Shape = Enum.PartType.Ball
		l.CastShadow = false
		l.Name = "ModeLamp" .. i
		icons[i] = l :: BasePart
	end
	local l = Mesh.new()
	l:lathe({ v2(0.2, -0.24), v2(0.26, -0.12), v2(0.26, 0.12), v2(0.2, 0.24) }, 12, ang(0, 0, pi / 2), C.brass)
	l:tube({ v3(0, 0, 0), v3(0, 2.25, 0) }, function(t)
		return 0.13 - t * 0.04
	end, 9, C.brass)
	l:lathe(
		{ v2(0.11, 1.95), v2(0.17, 2.05), v2(0.2, 2.3), v2(0.25, 2.52), v2(0.2, 2.78), v2(0, 2.86) },
		14,
		nil,
		C.coral
	)
	l:tube(Mesh.curve({ v3(0, 1.55, 0.1), v3(0, 1.9, 0.26), v3(0, 2.45, 0.32) }, 4), 0.04, 6, C.old)
	l:shade({ low = 0.85, high = 1.08 })
	-- leaning back at first, forward for the water
	local home = cf(pivot) * ang(0.5, 0, 0)
	return with(Art.loose(l, model, "Lever", { smooth = 60 }), home), icons
end

local function radio(model: Model): (BasePart, PointLight)
	local at = cf(BusPlan.RADIO.Position) * ang(0, pi + 0.5, 0) -- its face to the driver
	local b = Mesh.new()
	-- a small cathedral radio on the shelf
	local arch = { v2(-0.95, -1.35), v2(0.95, -1.35), v2(0.95, 0.35) }
	for i = 0, 10 do
		local a = i / 10 * pi
		table.insert(arch, v2(cos(a) * 0.95, 0.4 + sin(a) * 0.95))
	end
	table.insert(arch, v2(-0.95, 0.35))
	b:extrude(arch, 1.05, 0.08, at, C.oak)
	b:box(v3(2.1, 0.16, 1.2), 0.05, at * cf(0, -1.36, 0), C.bark)
	-- cloth behind three wooden arches
	local inner = { v2(-0.7, -0.1), v2(0.7, -0.1) }
	for i = 0, 10 do
		local a = i / 10 * pi
		table.insert(inner, v2(cos(a) * 0.7, 0.4 + sin(a) * 0.68))
	end
	b:extrude(inner, 0.06, 0.01, at * cf(0, 0, -0.53), C.mustard:Lerp(C.oak, 0.35))
	for i = -1, 1 do
		b:tube(
			Mesh.curve(
				{ at * v3(i * 0.36 - 0.2, -0.08, -0.58), at * v3(i * 0.3, 0.55, -0.6), at * v3(i * 0.12, 1.02, -0.58) },
				4
			),
			0.045,
			5,
			C.oak
		)
	end
	for x = -1, 1, 2 do
		b:lathe({ v2(0.17, 0), v2(0.15, 0.14), v2(0, 0.16) }, 12, at * cf(x * 0.62, -0.95, -0.52) * Art.FACE, C.cream)
		b:box(v3(0.035, 0.13, 0.02), 0.005, at * cf(x * 0.62, -0.89, -0.7), C.iron)
	end
	-- a bent wire as aerial with a rag flag, a cable to the microphone
	b:tube(Mesh.curve({ at * v3(0.7, 0.9, 0.2), at * v3(0.95, 1.8, 0.25), at * v3(0.8, 2.6, 0.2) }, 4), 0.03, 5, C.old)
	b:extrude({ v2(0, 0), v2(0.5, -0.12), v2(0, -0.3) }, 0.03, 0.005, at * cf(0.8, 2.6, 0.2), C.coral)
	b:shade({ low = 0.75, high = 1.06, under = 0.3, grain = 0.08 })
	local small, foot = 0.66, at * v3(0, -1.36, 0)
	Art.scale(Art.set(b, model, "Radio", { smooth = 40, material = WOOD }), foot, small)
	local dial = Carve.part(
		model,
		v3(0.86, 0.26, 0.05) * small,
		at * cf(v3(0, -0.5, -0.53):Lerp(v3(0, -1.36, 0), 1 - small)),
		Color3.fromRGB(190, 134, 70),
		Enum.Material.Neon
	)
	dial.Name = "RadioDial"
	dial.CastShadow = false
	local needle = Carve.part(
		model,
		v3(0.03, 0.15, 0.03),
		at * cf(v3(0.12, -0.5, -0.57):Lerp(v3(0, -1.36, 0), 1 - small)),
		C.coral
	)
	needle.Name = "RadioNeedle"
	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(255, 190, 110)
	light.Range = 4
	light.Brightness = 0.5
	light.Parent = dial
	return dial, light
end

local function book(model: Model)
	local at: CFrame = BusPlan.LOG_BOOK
	local b = Mesh.new()
	-- a thick book on a small desk of its own, on a chain
	local desk = at * cf(0, -0.62, -0.42) * ang(0.5, 0, 0)
	b:box(v3(1.9, 0.12, 1.15), 0.04, desk, C.honey)
	b:box(v3(1.9, 0.16, 0.1), 0.03, desk * cf(0, 0.1, -0.55), C.honey)
	b:extrude({ v2(0, 0), v2(0.75, 0), v2(0, -0.7) }, 0.14, 0.03, at * cf(0, -0.72, 0.1) * ang(0, pi / 2, 0), C.oak)
	local p = desk * cf(0, 0.2, 0.02)
	b:box(v3(1.62, 0.26, 1.0), 0.04, p, C.coral)
	b:box(v3(1.56, 0.2, 1.02), 0.03, p * cf(0.05, 0, -0.01), C.cream)
	b:box(v3(1.62, 0.06, 1.02), 0.02, p * cf(0, 0.12, 0), C.coral)
	for x = -1, 1, 2 do
		b:box(v3(0.2, 0.08, 0.2), 0.02, p * cf(x * 0.72, 0.125, -0.42), C.brass)
		b:box(v3(0.2, 0.08, 0.2), 0.02, p * cf(x * 0.72, 0.125, 0.42), C.brass)
	end
	-- a paw on the cover
	b:blob(v3(0.42, 0.06, 0.32), 1, p * cf(0, 0.155, -0.08), C.mustard)
	for i = -1, 1 do
		b:blob(v3(0.15, 0.06, 0.18), 1, p * cf(i * 0.2, 0.155, 0.22 - math.abs(i) * 0.05), C.mustard)
	end
	-- a pencil on a string, a ribbon
	b:tube({ p * v3(0.9, 0.1, -0.4), p * v3(1.0, -0.4, -0.5), p * v3(0.95, -0.9, -0.4) }, 0.02, 4, C.cream)
	b:lathe({ v2(0, -0.28), v2(0.05, -0.18), v2(0.05, 0.3), v2(0, 0.31) }, 6, cf(p * v3(0.95, -1.1, -0.4)), C.mustard)
	b:box(v3(0.12, 0.02, 0.5), 0.005, p * cf(-0.4, 0.0, -0.66), C.teal)
	for i = 0, 6 do
		local ring = p * cf(-0.85, 0.2 + i * 0.13, 0.35 + i * 0.05) * ang(0, i % 2 * pi / 2, 0)
		b:tube({
			ring * v3(-0.04, 0, 0),
			ring * v3(0, 0.08, 0),
			ring * v3(0.04, 0, 0),
			ring * v3(0, -0.08, 0),
			ring * v3(-0.04, 0, 0),
		}, 0.018, 4, C.old)
	end
	b:shade({ low = 0.8, high = 1.06, under = 0.3, grain = 0.06 })
	Art.set(b, model, "LogBook", { smooth = 40 })
end

local function switch(model: Model): any
	local at = cf(BusPlan.LIGHT_SWITCH.Position + v3(0, 0, 0.2)) * ang(0, pi, 0) -- looks to the back, on the post
	local b = Mesh.new()
	b:lathe(
		{ v2(0.34, 0), v2(0.34, 0.06), v2(0.27, 0.12), v2(0.16, 0.13), v2(0, 0.13) },
		18,
		at * Art.FACE,
		{ C.oak, C.oak, C.rose, C.rose, C.rose }
	)
	b:lathe({ v2(0.12, 0.12), v2(0.1, 0.19), v2(0.05, 0.2) }, 12, at * Art.FACE, C.brass)
	for y = -1, 1, 2 do
		Art.screw(b, at * cf(0, y * 0.23, -0.1), 0.03)
	end
	-- the cloth cable that runs up to the ceiling
	b:tube({ at * v3(0, 0.4, 0), at * v3(0.02, 3, 0.02), at * v3(0, 6.9, 0.02) }, 0.045, 5, C.coral)
	Art.set(b, model, "Switch", { smooth = 40 })
	local n = Mesh.new()
	n:lathe({ v2(0.04, 0), v2(0.045, 0.14), v2(0.07, 0.22), v2(0, 0.27) }, 9, Art.FACE, C.brass)
	return with(
		Art.loose(n, model, "SwitchNib", { smooth = 60, material = METAL }),
		at * cf(0, 0, -0.14) * ang(0.5, 0, 0)
	)
end

local function bits(model: Model): { any }
	-- what gathers on a dashboard in many years
	local b = Mesh.new()
	-- a cactus in a mug
	local p = cf(1.3, 3.22, -22.5)
	b:lathe({ v2(0.3, 0), v2(0.38, 0.6), v2(0.42, 0.62), v2(0.34, 0.64), v2(0, 0.58) }, 14, p, C.coral)
	b:lathe({ v2(0.35, 0.28), v2(0.375, 0.45) }, 14, p, C.cream)
	local green = Color3.fromRGB(96, 156, 96)
	b:blob(v3(0.5, 0.95, 0.5), 2, p * cf(0, 1.0, 0), green, function(d)
		return 1 + 0.07 * cos(math.atan2(d.X, d.Z) * 8)
	end)
	b:blob(v3(0.26, 0.42, 0.26), 1, p * cf(0.3, 1.1, 0.02) * ang(0, 0, -0.5), green)
	for i = 0, 4 do
		b:blob(
			v3(0.1, 0.06, 0.14),
			1,
			p * cf(0, 1.48, 0) * ang(0, i * 1.26, 0) * cf(0, 0, 0.09) * ang(-0.5, 0, 0),
			C.rose
		)
	end
	-- a stack of paper tickets, a toy bus, a thermos
	b:box(v3(0.6, 0.16, 0.9), 0.02, cf(-1.4, 3.3, -22.6) * ang(0, 0.3, 0), C.cream)
	b:box(v3(0.56, 0.05, 0.86), 0.01, cf(-1.38, 3.4, -22.62) * ang(0, 0.42, 0), C.mustard)
	local toy = cf(4.2, 3.24, -22.5) * ang(0, -0.5, 0)
	b:box(v3(1.3, 0.6, 0.6), 0.12, toy * cf(0, 0.45, 0), C.mustard)
	b:box(v3(1.32, 0.16, 0.62), 0.03, toy * cf(0, 0.32, 0), C.teal)
	for i = -1, 1 do
		b:box(v3(0.28, 0.2, 0.63), 0.03, toy * cf(i * 0.38, 0.57, 0), C.navy)
	end
	for x = -1, 1, 2 do
		for z = -1, 1, 2 do
			b:lathe(
				{ v2(0.15, -0.05), v2(0.16, 0), v2(0.15, 0.05), v2(0, 0.06) },
				10,
				toy * cf(x * 0.4, 0.15, z * 0.3) * ang(z * pi / 2, 0, 0),
				C.iron
			)
		end
	end
	-- a drawing on the dash, taped down: the bus with a big sun
	local d = cf(6.6, 3.235, -22.3) * ang(-pi / 2, 0, 0) * ang(0, 0, 0.16)
	b:box(v3(1.5, 1.1, 0.03), 0.005, d, C.cream)
	b:lathe({ v2(0.2, 0), v2(0, 0.02) }, 12, d * cf(0.42, 0.28, -0.02) * ang(pi / 2, 0, 0), C.mustard)
	b:box(v3(0.62, 0.3, 0.04), 0.01, d * cf(-0.22, -0.1, 0.01), C.coral)
	b:shade({ low = 0.8, high = 1.08, under = 0.2, grain = 0.06 })
	Art.set(b, model, "DashThings", { smooth = 45 })
	-- a toad with a nodding head, it nods with every bump
	local list = {}
	local q = cf(-3.05, 3.24, -22.2) * ang(0, pi + 0.35, 0)
	local body = Mesh.new()
	local skin = Color3.fromRGB(122, 170, 92)
	body:blob(v3(0.62, 0.42, 0.66), 2, q * cf(0, 0.22, 0), skin)
	body:blob(v3(0.44, 0.3, 0.3), 1, q * cf(0, 0.2, -0.22), C.cream)
	for x = -1, 1, 2 do
		body:blob(v3(0.26, 0.16, 0.42), 1, q * cf(x * 0.3, 0.1, -0.04) * ang(0, x * 0.4, 0), skin)
	end
	Art.set(body, model, "ToyToad", { smooth = 70 })
	local head = Mesh.new()
	head:blob(v3(0.56, 0.38, 0.46), 2, cf(0, 0.12, -0.06), skin)
	head:tube(Mesh.curve({ v3(-0.19, 0.06, -0.205), v3(0, 0.03, -0.275), v3(0.19, 0.06, -0.205) }, 4), 0.02, 4, C.iron)
	for x = -1, 1, 2 do
		head:blob(Vector3.one * 0.2, 1, cf(x * 0.16, 0.3, -0.08), skin)
		head:blob(Vector3.one * 0.13, 1, cf(x * 0.17, 0.32, -0.14), C.cream)
		head:blob(Vector3.one * 0.07, 1, cf(x * 0.17, 0.32, -0.19), C.iron)
	end
	-- a yellow rain hat
	head:lathe(
		{ v2(0.3, 0), v2(0.31, 0.03), v2(0.17, 0.08), v2(0.15, 0.2), v2(0, 0.24) },
		12,
		cf(0, 0.34, 0.03) * ang(0.12, 0, 0),
		C.coat
	)
	local nod = Art.loose(head, model, "ToyHead", { smooth = 70 })
	if nod then
		table.insert(list, { part = nod.part, home = q * cf(0, 0.42, -0.12), off = nod.off, phase = 1, loose = 2 })
	end
	return list
end

function Cab.build(model: Model): Cab
	local out: Cab = {
		wheel = nil,
		lever = nil,
		leverK = 0,
		leverWant = 0,
		needles = needles(model),
		dial = nil,
		radioLight = nil,
		nib = nil,
		lit = 1,
		bobs = {},
		icons = {},
	}
	local jobs: { () -> () } = {
		function()
			dash(model)
		end,
		function()
			chair(model)
		end,
		function()
			out.wheel = wheel(model)
		end,
		function()
			out.lever, out.icons = lever(model)
		end,
		function()
			out.dial, out.radioLight = radio(model)
		end,
		function()
			book(model)
		end,
		function()
			out.nib = switch(model)
		end,
		function()
			out.bobs = bits(model)
		end,
	}
	local left = #jobs
	for _, job in jobs do
		task.spawn(function()
			local ok, err = pcall(job)
			if not ok then
				warn("[Inside] " .. tostring(err))
			end
			left -= 1
		end)
	end
	while left > 0 do
		task.wait()
	end
	return out
end

return Cab
