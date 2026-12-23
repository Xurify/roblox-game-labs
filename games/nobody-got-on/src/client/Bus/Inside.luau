--!strict
--!native
-- Inside: what makes the bus a home. Seats, rails, curtains, lamps, tea, blankets, the wheel, the map, the bell.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local BusPlan = require(ReplicatedStorage:WaitForChild("Shared", 10):WaitForChild("BusPlan", 10) :: any) :: any

local Road = script.Parent.Parent.Road
local Mesh = require(Road.Kit.Mesh)
local Carve = require(Road.Kit.Carve)
local Paints = require(script.Parent.Paints)

local Inside = {}

local v3, cf, ang, v2 = Vector3.new, CFrame.new, CFrame.Angles, Vector2.new
local pi, cos, sin = math.pi, math.cos, math.sin
local C = Paints.colour
local WHITE = Color3.new(1, 1, 1)
local Mat = Enum.Material
local ROWS: { number } = BusPlan.ROW_Z

export type Lamp = { glass: BasePart, home: Color3 }
export type Inside = {
	model: Model,
	lamps: { { Lamp } }, -- per row, two tulips
	lights: { PointLight }, -- per row
	cab: PointLight,
	seats: { [string]: MeshPart },
	straps: { { part: BasePart, home: CFrame, phase: number } }, -- things that hang and swing
	wheel: { part: BasePart, home: CFrame }?,
	lever: { part: BasePart, home: CFrame }?,
	bell: { part: BasePart, home: CFrame }?,
	needles: { { part: BasePart, home: CFrame } },
	steam: { ParticleEmitter },
	map: BasePart,
	lantern: Model,
	lanternLight: PointLight,
	fire: PointLight,
}

local function swingable(
	list: { { part: BasePart, home: CFrame, phase: number } },
	template: MeshPart?,
	home: CFrame,
	parent: Instance
)
	if template then
		table.insert(list, { part = Mesh.place(template, home, parent), home = home, phase = #list * 1.7 })
	end
end

-- One seat, origin on the floor under the middle of the cushion, looking to -Z. Three kinds, so no two neighbours match.
local function seat(kind: number): MeshPart?
	local b = Mesh.new()
	local top: number = BusPlan.SEAT_Y
	-- a wooden box on short iron feet
	b:box(v3(3.0, 0.8, 2.3), 0.1, cf(0, 0.82, 0.2), C.wood)
	for _, x in { -1.25, 1.25 } do
		for _, z in { -0.7, 1.1 } do
			b:lathe({ v2(0.16, 0), v2(0.1, 0.1), v2(0.12, 0.46) }, 8, cf(x, 0, z), C.iron)
		end
	end
	local base = ({ C.seat, Color3.fromRGB(60, 118, 142), Color3.fromRGB(74, 138, 112) })[kind]
	-- cushion and back, quilted
	Carve.cushion(b, v3(3.3, 0.95, 2.9), cf(0, top - 0.46, -0.05), base, 5, 28)
	-- low backs: whoever stands in the aisle sees every head in the bus
	local back = cf(0, top + 1.14, 1.42) * ang(-0.13, 0, 0)
	Carve.cushion(b, v3(3.3, 0.75, 2.75), back * ang(pi / 2, 0, 0), base, 5, 28)
	-- piping
	local pipe = {}
	for i, q in Carve.rounded(-1.6, 1.6, -1.33, 1.33, 0.7, 5) do
		pipe[i] = (back * cf(q.X, q.Y, -0.24)).Position
	end
	table.insert(pipe, pipe[1])
	b:tube(pipe, 0.055, 6, C.brass)
	-- patches: other cloth, sewn on by hand
	local function patch(at: CFrame, w: number, h: number, color: Color3, second: Color3, turn: number, style: number)
		local face = at * ang(0, 0, turn)
		b:box(v3(w, h, 0.07), 0.03, face, color)
		if style == 1 then
			for i = -1, 1 do
				b:box(v3(w * 0.9, h * 0.13, 0.075), 0.01, face * cf(0, i * h * 0.3, -0.004), second)
			end
		elseif style == 2 then
			for i = -1, 1, 2 do
				for j = -1, 1, 2 do
					b:lathe(
						{ v2(0.1, 0), v2(0.1, 0.02), v2(0, 0.022) },
						8,
						face * cf(i * w * 0.22, j * h * 0.22, -0.034) * ang(-pi / 2, 0, 0),
						second
					)
				end
			end
		end
		local o = 0.02
		local p = {
			v3(-w / 2 - o, -h / 2 - o, -0.03),
			v3(w / 2 + o, -h / 2 - o, -0.03),
			v3(w / 2 + o, h / 2 + o, -0.03),
			v3(-w / 2 - o, h / 2 + o, -0.03),
		}
		for i = 1, 4 do
			local q = p[i % 4 + 1]
			-- short stitches across the edge
			local from, to = p[i], q
			local n = math.floor((to - from).Magnitude / 0.17)
			local dir = (to - from).Unit
			for k = 1, n do
				local m = from + dir * ((k - 0.5) / n * (to - from).Magnitude)
				b:box(
					v3(0.035, 0.14, 0.03),
					0.01,
					face * CFrame.lookAt(m, m + Vector3.zAxis, dir) * ang(0, 0, pi / 2),
					C.cream
				)
			end
		end
	end
	local front = back * cf(0, 0, -0.38)
	if kind == 1 then
		patch(front * cf(0.62, 0.46, 0), 1.05, 0.95, C.coral, C.cream, 0.12, 2)
		patch(front * cf(-0.85, -0.3, 0), 0.8, 0.8, C.mustard, C.dark, -0.2, 1)
	elseif kind == 2 then
		patch(front * cf(-0.6, 0.48, 0), 1.15, 0.85, C.cream, C.coral, -0.1, 1)
		patch(front * cf(0.8, -0.2, 0), 0.75, 1, C.navy, C.mustard, 0.16, 2)
	else
		patch(front * cf(0.35, 0.15, 0), 1.35, 1.15, C.mustard, C.coral, 0.06, 2)
		patch(front * cf(-1.0, 0.72, 0), 0.62, 0.6, C.coral, C.cream, 0.3, 0)
	end
	patch(
		cf(-0.7, top + 0.03, -0.5) * ang(-pi / 2, 0, 0),
		0.9,
		0.8,
		if kind == 2 then C.coral else C.navy,
		C.cream,
		0.25,
		1
	)
	-- buttons in the back
	for _, q in { v2(-0.75, 0.25), v2(0.05, -0.6), v2(0.85, 0.2) } do
		b:lathe(
			{ v2(0.1, 0), v2(0.08, 0.05), v2(0, 0.06) },
			8,
			front * cf(q.X, q.Y, 0.02) * ang(-pi / 2, 0, 0),
			C.brass
		)
	end
	-- brass handle along the top, wooden arm at the aisle
	b:tube(
		Mesh.curve({
			(back * cf(-1.5, 1.05, 0.2)).Position,
			(back * cf(-1.1, 1.6, 0.14)).Position,
			(back * cf(1.1, 1.6, 0.14)).Position,
			(back * cf(1.5, 1.05, 0.2)).Position,
		}, 5),
		0.08,
		8,
		C.brass
	)
	b:shade({ low = 0.6, high = 1.06, under = 0.3, grain = 0.1 })
	return Carve.dress(b:build({ smooth = 50, name = "Seat", uv = 1.6 }), Paints.weave())
end

local function rails(model: Model)
	local b = Mesh.new()
	-- along both sides of the aisle, and a post at every second seat
	for _, x in { -2.35, 2.35 } do
		b:tube(
			Mesh.curve({
				v3(x, 10.55, -13.2),
				v3(x, 9.5, -12.2),
				v3(x, 9.3, -10),
				v3(x, 9.3, 18),
				v3(x, 9.5, 19.8),
				v3(x, 10.6, 20.6),
			}, 5),
			0.1,
			8,
			C.brass
		)
		for i, z in ROWS do
			if (i % 2 == 1) == (x < 0) then
				b:tube({ v3(x, 0, z + 1.7), v3(x, 9.3, z + 1.7) }, 0.1, 8, C.brass)
				b:lathe({ v2(0.3, 0), v2(0.26, 0.1), v2(0.12, 0.2) }, 10, cf(x, 0, z + 1.7), C.brass)
				b:lathe(
					{ v2(0.1, -0.16), v2(0.2, -0.1), v2(0.2, 0.1), v2(0.1, 0.16) },
					10,
					cf(x, 9.3, z + 1.7),
					C.brass
				)
			end
			b:tube({ v3(x, 9.3, z), v3(x, 10.7, z) }, 0.06, 6, C.brass)
		end
	end
	-- posts at the door and behind the driver
	for _, p in { v3(4.4, 0, -13), v3(-1.9, 0, -14.7) } do
		b:tube({ p, p + v3(0, 10.4, 0) }, 0.11, 8, C.brass)
		b:lathe({ v2(0.32, 0), v2(0.26, 0.1), v2(0.12, 0.2) }, 10, cf(p), C.brass)
	end
	b:tube({ v3(4.4, 3, -13), v3(6.4, 3, -13) }, 0.09, 8, C.brass)
	b:tube({ v3(-1.9, 3.4, -14.7), v3(-6.3, 3.4, -14.7) }, 0.09, 8, C.brass)
	-- curtain rods
	for i = 1, 5 do
		for _, x in { -6.1, 6.1 } do
			b:tube({ v3(x, 7.72, ROWS[i] - 2.75), v3(x, 7.72, ROWS[i] + 2.75) }, 0.06, 6, C.brass)
		end
	end
	b:shade({ low = 0.8, high = 1.05, under = 0.2, grain = 0.1 })
	Carve.set(b, model, CFrame.identity, { smooth = 60, name = "Rails", material = Mat.Metal, reflectance = 0.12 })

	-- low wooden wall behind the driver
	local w = Mesh.new()
	w:box(v3(4.4, 3.1, 0.24), 0.08, cf(-4.2, 1.6, -14.7), C.wood)
	w:box(v3(3.6, 2.1, 0.3), 0.06, cf(-4.2, 1.6, -14.7), C.honey)
	w:box(v3(2.0, 2.8, 0.24), 0.08, cf(5.4, 1.45, -13), C.wood)
	w:box(v3(1.4, 1.9, 0.3), 0.06, cf(5.4, 1.45, -13), C.honey)
	w:shade({ low = 0.65, high = 1.05 })
	Carve.set(w, model, CFrame.identity, { smooth = 35, name = "Screens", material = Mat.Wood })
end

-- Two curtains per window, tied back, so the night stays visible.
local function curtains(model: Model)
	local b = Mesh.new()
	for _, z in ROWS do
		for _, x in { -6.08, 6.08 } do
			for _, side in { -1, 1 } do
				local folds = 18
				local rows = 9
				local ids: { { number } } = {}
				for j = 0, rows do
					local t = j / rows
					local y = 7.68 - t * 4.45
					-- wide at the rod, narrow at the tie, a bit wider below it
					local tie = 0.6
					local wide = if t < tie
						then 1.05 - 0.72 * (t / tie) ^ 1.6
						else 0.33 + 0.24 * ((t - tie) / (1 - tie)) ^ 0.7
					ids[j + 1] = {}
					for i = 0, folds do
						local k = i / folds
						local fold = sin(k * pi * 7) * (0.16 - 0.07 * (1 - math.abs(t - tie)))
						local p = v3(
							x - math.sign(x) * (0.06 + fold),
							y - (if t < tie then (1 - k) * 0 + k * 0.5 * math.sin(t / tie * pi) else 0),
							z + side * (2.72 - k * wide)
						)
						local shade = 0.72 + 0.28 * (0.5 + 0.5 * sin(k * pi * 7))
						local color = if j == rows then Color3.fromRGB(255, 220, 150) else WHITE
						ids[j + 1][i + 1] = b:vert(p, Color3.new(color.R * shade, color.G * shade, color.B * shade))
						b.u[ids[j + 1][i + 1]] = v2(k * 1.2, t * 2.4)
					end
				end
				for j = 1, rows do
					for i = 1, folds do
						local a, c, d, e = ids[j][i], ids[j][i + 1], ids[j + 1][i + 1], ids[j + 1][i]
						Carve.face(b, a, c, d, e, v3(-x, 0, 0))
						Carve.face(b, a, c, d, e, v3(x, 0, 0))
					end
				end
				b:tube({
					v3(x + math.sign(x) * 0.2, 5.05, z + side * 2.7),
					v3(x - math.sign(x) * 0.26, 4.98, z + side * 2.5),
					v3(x - math.sign(x) * 0.1, 5.02, z + side * 2.32),
				}, 0.07, 6, C.mustard)
			end
		end
	end
	local part = Carve.set(b, model, CFrame.identity, { smooth = 80, name = "Curtains" })
	Carve.dress(part, Paints.cloth("curtain"))
	if part then
		(part :: any).DoubleSided = true
	end
end

-- A tulip lamp on a brass arm over each window. The glass is its own part, because every row can go dark alone.
local function lamps(model: Model): ({ { Lamp } }, { PointLight })
	local arms = Mesh.new()
	local tulip = Mesh.new()
	-- a glass flower with seven petals: outside from the neck to the rim, then back up inside. Amber at the neck and in the
	-- folds, bright at the rim, because light itself takes no shadows.
	local flower = {
		{ 0.13, 0, 0.5 },
		{ 0.32, -0.1, 0.6 },
		{ 0.46, -0.32, 0.78 },
		{ 0.45, -0.56, 0.92 },
		{ 0.6, -0.82, 1 },
		{ 0.54, -0.8, 1.08 },
		{ 0.36, -0.5, 1.12 },
		{ 0.02, -0.36, 1.15 },
	}
	local rings = {}
	for i, q in flower do
		local ring, wide = {}, math.clamp((i - 1) / 4, 0, 1) * (if i > 6 then 0 else 1)
		for k = 1, 28 do
			local a = k / 28 * 2 * pi
			local petal = math.abs(cos(a * 3.5))
			local r = q[1] * (1 + (petal - 0.6) * 0.2 * wide)
			local h = q[2] - (petal - 0.6) * 0.16 * wide
			local light = q[3] * (1 - (1 - petal) ^ 2 * 0.3 * (if i > 5 then 0.4 else 1))
			ring[k] = tulip:vert(
				v3(cos(a) * r, h, sin(a) * r),
				Color3.new(math.min(1, light), math.min(1, light ^ 1.35), math.min(1, light ^ 1.9))
			)
		end
		rings[i] = ring
	end
	for i = 1, #rings - 1 do
		for k = 1, 28 do
			local n = k % 28 + 1
			tulip:quad(rings[i][k], rings[i][n], rings[i + 1][n], rings[i + 1][k])
		end
	end
	local template = tulip:build({ smooth = 60, name = "Tulip", material = Mat.Neon })
	local out, lights = {}, {}
	for row, z in ROWS do
		out[row] = {}
		for _, x in { -1, 1 } do
			local at = v3(5.15 * x, 8.55, z)
			arms:tube(
				Mesh.curve({ v3(6.35 * x, 8.0, z), v3(6.1 * x, 8.75, z), v3(5.5 * x, 9.05, z), at + v3(0, 0.1, 0) }, 5),
				0.06,
				6,
				C.brass
			)
			arms:lathe(
				{ v2(0.3, 0), v2(0.24, 0.1), v2(0, 0.14) },
				10,
				cf(6.42 * x, 8, z) * ang(0, 0, pi / 2 * x),
				C.brass
			)
			arms:lathe({ v2(0.24, -0.06), v2(0.2, 0.12), v2(0, 0.2) }, 10, cf(at), C.brass)
			if template then
				local p = Mesh.place(template, cf(at), model)
				p.Color = C.burn
				p.CastShadow = false
				table.insert(out[row], { glass = p, home = C.burn })
			end
		end
		local bulb = Carve.part(model, Vector3.one * 0.2, cf(0, 6.4, z), WHITE)
		bulb.Transparency = 1
		bulb.Name = "RowLight"
		local light = Instance.new("PointLight")
		light.Color = Color3.fromRGB(255, 186, 112)
		light.Range = 13
		light.Brightness = 0.5
		light.Shadows = row % 2 == 0 -- two of them reach the whole bus
		light.Parent = bulb
		lights[row] = light
	end
	arms:shade({ low = 0.9, high = 1.05 })
	Carve.set(arms, model, CFrame.identity, { smooth = 60, name = "Arms", material = Mat.Metal, reflectance = 0.12 })
	return out, lights
end

-- The stove with the kettle, cups on hooks, tins.
local function tea(model: Model): ({ ParticleEmitter }, PointLight)
	local at = cf(BusPlan.TEA.Position.X - 0.5, 0, BusPlan.TEA.Position.Z)
	local b = Mesh.new()
	b:box(v3(4.2, 2.8, 2.4), 0.12, at * cf(0, 1.45, 0.1), C.seat)
	b:box(v3(4.5, 0.26, 2.7), 0.1, at * cf(0, 2.95, 0), C.honey)
	-- doors with round knobs
	for _, x in { -1.05, 1.05 } do
		b:box(v3(1.8, 2.1, 0.12), 0.06, at * cf(x, 1.45, -1.13), C.cream)
		b:lathe(
			{ v2(0.12, 0), v2(0.14, 0.12), v2(0, 0.18) },
			8,
			at * cf(x * 0.35, 1.5, -1.19) * ang(-pi / 2, 0, 0),
			C.brass
		)
	end
	-- the little stove
	b:lathe(
		{ v2(0.85, 0), v2(0.85, 0.5), v2(0.95, 0.56), v2(0.95, 0.68), v2(0, 0.7) },
		18,
		at * cf(-0.6, 3.05, 0),
		C.iron
	)
	-- shelf with cups and tins
	b:box(v3(4.2, 0.16, 0.9), 0.05, at * cf(0, 6.1, 1.1), C.honey)
	b:box(v3(4.2, 0.16, 0.9), 0.05, at * cf(0, 4.95, 1.2), C.honey)
	local tins = { C.coral, C.mustard, C.navy, C.cream, C.teal }
	for i, color in tins do
		local h = 0.6 + (i * 0.37) % 0.35
		b:lathe(
			{ v2(0.3, 0), v2(0.3, h), v2(0.33, h + 0.02), v2(0.33, h + 0.16), v2(0, h + 0.2) },
			12,
			at * cf(-2.2 + i * 0.74, 6.18, 1.1),
			color
		)
	end
	for i = 0, 4 do
		local p = at * cf(-1.6 + i * 0.8, 5.5, 0.95) * ang(0, 0.4 + i * 0.8, 0)
		local color = tins[i % 5 + 1]
		b:lathe(
			{ v2(0.18, -0.46), v2(0.27, -0.4), v2(0.3, 0), v2(0.25, -0.02), v2(0.2, -0.36), v2(0, -0.38) },
			12,
			p,
			color
		)
		b:tube(
			Mesh.curve({
				(p * v3(0.27, -0.1, 0)),
				(p * v3(0.48, -0.14, 0)),
				(p * v3(0.44, -0.34, 0)),
				(p * v3(0.25, -0.34, 0)),
			}, 3),
			0.035,
			5,
			color
		)
	end
	-- two cups ready on the counter
	for i, x in { 1.0, 1.6 } do
		local p = at * cf(x, 3.09, -0.5 - i * 0.12)
		b:lathe({
			v2(0.36, 0),
			v2(0.4, 0.05),
			v2(0.2, 0.06),
			v2(0.2, 0.1),
			v2(0.3, 0.5),
			v2(0.25, 0.5),
			v2(0.24, 0.42),
			v2(0, 0.42),
		}, 14, p, if i == 1 then C.cream else C.coral)
	end
	b:shade({ low = 0.62, high = 1.05, under = 0.3, grain = 0.08 })
	Carve.set(b, model, CFrame.identity, { smooth = 45, name = "Stove" })

	local k = Mesh.new()
	local stand = at * cf(-0.6, 3.75, 0)
	k:lathe({
		v2(0.7, 0),
		v2(0.86, 0.12),
		v2(0.9, 0.5),
		v2(0.66, 0.92),
		v2(0.42, 1.02),
		v2(0.4, 1.1),
		v2(0.14, 1.18),
		v2(0.18, 1.3),
		v2(0, 1.36),
	}, 20, stand, Color3.fromRGB(212, 112, 66))
	k:tube(Mesh.curve({ stand * v3(0.7, 0.4, 0), stand * v3(1.15, 0.6, 0), stand * v3(1.3, 1.05, 0) }, 4), function(t)
		return 0.17 - t * 0.08
	end, 8, Color3.fromRGB(212, 112, 66))
	k:tube(
		Mesh.curve({
			stand * v3(-0.66, 0.9, 0),
			stand * v3(-0.6, 1.6, 0),
			stand * v3(0.45, 1.65, 0),
			stand * v3(0.55, 0.95, 0),
		}, 5),
		0.07,
		8,
		C.dark
	)
	k:shade({ low = 0.75, high = 1.15 })
	Carve.set(k, model, CFrame.identity, { smooth = 60, name = "Kettle", material = Mat.Metal, reflectance = 0.15 })

	local spout = Carve.part(model, Vector3.one * 0.1, stand * cf(1.32, 1.12, 0), WHITE)
	spout.Transparency = 1
	spout.Name = "Steam"
	local steam = Instance.new("ParticleEmitter")
	steam.Texture = "rbxasset://textures/particles/smoke_main.dds"
	steam.Rate = 7
	steam.Lifetime = NumberRange.new(1.4, 2.4)
	steam.Speed = NumberRange.new(0.7, 1.2)
	steam.SpreadAngle = Vector2.new(10, 10)
	steam.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.14), NumberSequenceKeypoint.new(1, 1.1) })
	steam.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.15, 0.72),
		NumberSequenceKeypoint.new(1, 1),
	})
	steam.Color = ColorSequence.new(Color3.fromRGB(255, 232, 206))
	steam.RotSpeed = NumberRange.new(-30, 30)
	steam.Rotation = NumberRange.new(0, 360)
	steam.LightEmission = 0.25
	steam.Parent = spout
	local flame =
		Carve.part(model, v3(1.1, 0.12, 0.3), at * cf(-0.6, 3.42, -0.86), Color3.fromRGB(150, 84, 46), Mat.Neon)
	flame.Name = "Fire"
	flame.CastShadow = false
	local fire = Instance.new("PointLight")
	fire.Color = Color3.fromRGB(255, 140, 64)
	fire.Range = 9
	fire.Brightness = 1.3
	fire.Parent = flame
	return { steam }, fire
end

-- Blankets on open shelves, rolled and folded.
local function blankets(model: Model)
	local at = cf(BusPlan.BLANKETS.Position.X + 0.5, 0, BusPlan.BLANKETS.Position.Z)
	local b = Mesh.new()
	for _, x in { -2.1, 2.1 } do
		b:box(v3(0.2, 7, 2.2), 0.06, at * cf(x, 3.5, 0.2), C.wood)
	end
	for _, y in { 0.5, 2.7, 4.9, 6.9 } do
		b:box(v3(4.3, 0.18, 2.3), 0.05, at * cf(0, y, 0.2), C.honey)
	end
	b:shade({ low = 0.65, high = 1.05 })
	Carve.set(b, model, CFrame.identity, { smooth = 35, name = "Shelves", material = Mat.Wood })
	local f = Mesh.new()
	local colors = { C.coral, C.mustard, C.seat, C.navy, C.cream, Color3.fromRGB(150, 92, 140) }
	for i = 0, 2 do
		-- rolled ones on the middle shelf, seen from the end
		local p = at * cf(-1.32 + i * 1.32, 3.42, 0)
		local color, second = colors[i + 1], colors[(i + 3) % 6 + 1]
		f:lathe({ v2(0.5, -0.95), v2(0.62, -0.85), v2(0.62, 0.85), v2(0.5, 0.95) }, 16, p * ang(pi / 2, 0, 0), color)
		for _, z in { -0.55, 0, 0.55 } do
			f:lathe({ v2(0.635, -0.07), v2(0.635, 0.07) }, 16, p * cf(0, 0, z) * ang(pi / 2, 0, 0), second)
		end
		local spiral = {}
		for s = 0, 26 do
			local t = s / 26
			spiral[s + 1] = p * v3(cos(t * 14) * (0.1 + t * 0.42), sin(t * 14) * (0.1 + t * 0.42), -0.96)
		end
		f:tube(spiral, 0.035, 4, second)
	end
	for shelf, y in { 0.6, 5.0 } do
		for side = -1, 1, 2 do
			for i = 0, 2 do
				local color = colors[(shelf * 2 + i + side) % 6 + 1]
				local p = at * cf(side * 1.0, y + 0.3 + i * 0.44, 0.05) * ang(0, (i - 1) * 0.05, 0)
				Carve.cushion(f, v3(1.8, 0.46, 1.9), p, color, 6, 20)
				f:box(v3(0.16, 0.47, 1.92), 0.03, p * cf(0.5, 0.005, 0), colors[(i + shelf) % 6 + 1])
			end
		end
	end
	f:shade({ low = 0.75, high = 1.06, under = 0.4, grain = 0.14 })
	Carve.dress(Carve.set(f, model, CFrame.identity, { smooth = 60, name = "Blankets", uv = 1.6 }), Paints.weave())
end

local function cockpit(model: Model, out: Inside)
	local b = Mesh.new()
	-- the dashboard follows the front
	local dash = {}
	for i = 0, 14 do
		local x = -6.0 + i * 12 / 14
		dash[i + 1] = {
			p = v3(x, 2.5, -23.6 + math.abs(x / 6) ^ 3 * 2.6),
			u = Vector3.yAxis,
			v = v3(math.sign(x) * math.abs(x / 6) ^ 2 * -0.9, 0, 1).Unit,
		}
	end
	Carve.sweep(
		b,
		dash,
		{ v2(-2.5, -0.4), v2(-2.5, 0.5), v2(-0.2, 1.1), v2(0.25, 1.75), v2(0.42, 1.7), v2(0.6, 1), v2(0.6, -0.4) },
		C.wood
	)
	Carve.sweep(b, dash, Carve.bar(0.5, 0.68, -0.4, 1.5, 0.07), C.honey)
	local at = BusPlan.DRIVER
	-- the column, and a hood over the dials
	b:tube({ v3(at.X, 1.2, -22.3), v3(at.X, 3.75, -20.45) }, 0.14, 8, C.iron)
	b:tube(
		Mesh.curve({
			v3(at.X - 1.7, 3.0, -21.9),
			v3(at.X - 1.3, 4.0, -22),
			v3(at.X + 1.3, 4.0, -22),
			v3(at.X + 1.7, 3.0, -21.9),
		}, 6),
		0.2,
		8,
		C.teal
	)
	b:shade({ low = 0.62, high = 1.06, under = 0.3, grain = 0.1 })
	Carve.set(b, model, CFrame.identity, { smooth = 45, name = "Dash", material = Mat.Wood })

	local plant = Mesh.new()
	-- a flower pot that somebody left
	plant:lathe(
		{ v2(0.28, 0), v2(0.4, 0.55), v2(0.46, 0.56), v2(0.46, 0.7), v2(0.36, 0.7), v2(0, 0.62) },
		14,
		cf(1.6, 3.15, -22.2),
		C.coral
	)
	for i = 1, 7 do
		local t = i / 7 * 2 * pi
		local tip = v3(cos(t) * (0.5 + (i % 3) * 0.12), 1.1 + (i % 2) * 0.45, sin(t) * 0.5)
		local root = v3(1.6, 3.8, -22.2)
		plant:tube(Mesh.curve({ root, root + tip * 0.6 + v3(0, 0.2, 0), root + tip }, 4), function(k)
			return 0.03 + sin(k * pi) * 0.09
		end, 5, Color3.fromRGB(84, 148, 92))
	end
	plant:shade({ low = 0.7, high = 1.08 })
	Carve.set(plant, model, CFrame.identity, { smooth = 45, name = "Plant" })

	-- dials that glow a little
	for i, x in { -0.72, 0.72 } do
		local dial = Carve.part(
			model,
			v3(1.12, 0.06, 1.12),
			cf(at.X + x, 3.42, -21.78) * ang(pi / 2 - 0.5, 0, 0),
			Color3.fromRGB(226, 204, 164)
		)
		dial.Shape = Enum.PartType.Cylinder
		dial.Size = v3(0.06, 1.1, 1.1)
		dial.CFrame = cf(at.X + x, 3.42, -21.7) * ang(-0.45, 0, 0) * ang(0, pi / 2, 0)
		dial.Transparency = 0
		dial.CastShadow = false
		dial.Name = "Dial"
		local home = cf(at.X + x, 3.42, -21.62) * ang(-0.45, 0, 0)
		local needle = Carve.part(model, v3(0.06, 0.44, 0.03), home, C.coral)
		needle.Name = "Needle"
		out.needles[i] = { part = needle, home = home }
		local ticks = Mesh.new()
		for k = 0, 8 do
			local turn = home * ang(0, 0, (k - 4) * 0.55)
			ticks:box(
				v3(if k % 2 == 0 then 0.05 else 0.03, if k % 2 == 0 then 0.12 else 0.08, 0.02),
				0.004,
				turn * cf(0, 0.44, 0),
				if k > 6 then C.coral else C.iron
			)
		end
		ticks:lathe({ v2(0.07, 0), v2(0.07, 0.05), v2(0, 0.06) }, 10, home * ang(pi / 2, 0, 0), C.iron)
		Carve.set(ticks, model, CFrame.identity, { smooth = 30, name = "Ticks" })
	end

	-- the driver's seat: the same cloth, higher, with a knitted cover
	local s = Mesh.new()
	local top = at.Y
	s:lathe({ v2(0.7, 0), v2(0.5, 0.12), v2(0.18, 0.2), v2(0.18, top - 0.85) }, 12, cf(at.X, 0, at.Z + 0.1), C.iron)
	Carve.cushion(s, v3(2.7, 0.9, 2.5), cf(at.X, top - 0.42, at.Z), C.coral, 4.5, 24)
	local back = cf(at.X, top + 1.35, at.Z + 1.3) * ang(-0.1, 0, 0)
	Carve.cushion(s, v3(2.6, 0.7, 2.9), back * ang(pi / 2, 0, 0), C.coral, 4.5, 24)
	for i = 0, 6 do
		s:box(
			v3(2.3, 0.22, 0.05),
			0.02,
			back * cf(0, -1.0 + i * 0.33, -0.37),
			if i % 2 == 0 then C.mustard else C.cream
		)
	end
	s:shade({ low = 0.65, high = 1.06, grain = 0.12 })
	Carve.dress(Carve.set(s, model, CFrame.identity, { smooth = 55, name = "DriverSeat", uv = 2.2 }), Paints.weave())

	-- the wheel: thin wood, brass spokes
	local w = Mesh.new()
	local ring = {}
	for i = 0, 28 do
		local t = i / 28 * 2 * pi
		ring[i + 1] = v3(cos(t) * 1.28, sin(t) * 1.28, 0)
	end
	w:tube(ring, 0.105, 8, C.honey)
	for i = 0, 2 do
		local t = i / 3 * 2 * pi + pi / 2
		w:tube({ v3(cos(t) * 0.2, sin(t) * 0.2, -0.12), v3(cos(t) * 1.24, sin(t) * 1.24, 0) }, 0.065, 6, C.brass)
	end
	w:lathe(
		{ v2(0.34, -0.2), v2(0.34, 0), v2(0.24, 0.1), v2(0, 0.14) },
		14,
		cf(0, 0, -0.06) * ang(pi / 2, 0, 0),
		C.brass
	)
	w:shade({ low = 0.85, high = 1.05 })
	local wheel = w:build({ smooth = 60, name = "SteeringWheel", material = Mat.Wood })
	if wheel then
		local home = cf(at.X, 3.95, -20.3) * ang(-0.62, 0, 0)
		wheel.CFrame = home * cf(wheel:GetAttribute("Offset") :: Vector3)
		wheel.Parent = model
		out.wheel = { part = wheel, home = home }
	end
	local l = Mesh.new()
	l:tube({ v3(0, 0, 0), v3(0, 1.9, 0) }, 0.08, 8, C.brass)
	l:blob(Vector3.one * 0.5, 2, cf(0, 2.05, 0), C.coral)
	l:lathe({ v2(0.4, -0.05), v2(0.34, 0.12), v2(0, 0.16) }, 12, nil, C.iron)
	local lever = l:build({ smooth = 60, name = "Lever" })
	if lever then
		local home = cf(at.X + 2.35, 2.1, -20.9) * ang(0.3, 0, 0)
		lever.CFrame = home * cf(lever:GetAttribute("Offset") :: Vector3)
		lever.Parent = model
		out.lever = { part = lever, home = home }
		local stand = Mesh.new()
		stand:lathe(
			{ v2(0.5, 0), v2(0.34, 0.2), v2(0.3, 2.05), v2(0, 2.1) },
			12,
			cf(home.Position.X, 0, home.Position.Z),
			C.wood
		)
		stand:shade({ low = 0.7, high = 1 })
		Carve.set(stand, model, CFrame.identity, { smooth = 50, name = "LeverStand", material = Mat.Wood })
	end
end

local function cords(model: Model): { part: BasePart, home: CFrame }?
	local b = Mesh.new()
	local red = Color3.fromRGB(226, 62, 48)
	for _, x in { -1, 1 } do
		local stops = { -12.25, -5.75, 0.75, 7.25, 13.75, 20.2 }
		local path = {}
		for i = 1, #stops - 1 do
			for k = 0, 5 do
				local t = k / 6
				table.insert(
					path,
					v3(5.78 * x, BusPlan.CORD_Y - sin(t * pi) * 0.22, stops[i] + (stops[i + 1] - stops[i]) * t)
				)
			end
		end
		table.insert(path, v3(5.78 * x, BusPlan.CORD_Y, stops[#stops]))
		-- to the bell at the front
		table.insert(path, 1, v3(5.4 * x, BusPlan.CORD_Y + 0.6, -14.2))
		table.insert(path, 1, v3(2.2, 9.7, -17.4))
		b:tube(path, 0.05, 6, red)
		for _, z in stops do
			b:tube({ v3(6.3 * x, BusPlan.CORD_Y + 0.12, z), v3(5.78 * x, BusPlan.CORD_Y + 0.04, z) }, 0.05, 6, C.brass)
			b:lathe(
				{ v2(0.05, -0.12), v2(0.11, -0.05), v2(0.11, 0.05), v2(0.05, 0.12) },
				8,
				cf(5.78 * x, BusPlan.CORD_Y, z) * ang(pi / 2, 0, 0),
				C.brass
			)
		end
		-- a wooden handle in the middle of every row
		for _, z in ROWS do
			b:tube(
				{ v3(5.78 * x, BusPlan.CORD_Y - 0.2, z - 2.35), v3(5.7 * x, BusPlan.CORD_Y - 0.62, z - 2.35) },
				0.035,
				5,
				red
			)
			b:lathe(
				{ v2(0.07, 0), v2(0.14, 0.12), v2(0.1, 0.34), v2(0, 0.38) },
				10,
				cf(5.7 * x, BusPlan.CORD_Y - 0.96, z - 2.35),
				C.honey
			)
		end
	end
	Carve.set(b, model, CFrame.identity, { smooth = 60, name = "Cord" })
	local bell = Mesh.new()
	bell:lathe(
		{ v2(0.5, -0.95), v2(0.62, -0.92), v2(0.46, -0.6), v2(0.36, -0.2), v2(0.16, -0.02), v2(0.1, 0.12), v2(0, 0.14) },
		18,
		nil,
		C.brass
	)
	bell:blob(Vector3.one * 0.24, 1, cf(0, -0.98, 0), C.dark)
	local part = bell:build({ smooth = 60, name = "Bell", material = Mat.Metal, reflectance = 0.2 })
	if part then
		local home = cf(2.2, 9.7, -17.4)
		part.CFrame = home * cf(part:GetAttribute("Offset") :: Vector3)
		part.Parent = model
		return { part = part, home = home }
	end
	return nil
end

-- Leather loops on the rails: they swing in the bends, that is how you feel them.
local function straps(model: Model, out: Inside)
	local b = Mesh.new()
	b:box(v3(0.16, 1.1, 0.05), 0.02, cf(0, -0.6, 0), Color3.fromRGB(128, 70, 42))
	b:lathe({ v2(0.12, -0.08), v2(0.15, 0), v2(0.12, 0.08) }, 10, ang(pi / 2, 0, 0), Color3.fromRGB(128, 70, 42))
	local ring = {}
	for i = 0, 14 do
		local t = i / 14 * 2 * pi
		ring[i + 1] = v3(cos(t) * 0.36, -1.5 + sin(t) * 0.36, 0)
	end
	b:tube(ring, 0.06, 6, C.cream)
	local template = b:build({ smooth = 60, name = "Strap" })
	for i = 1, 4 do
		for _, x in { -2.35, 2.35 } do
			swingable(out.straps, template, cf(x, 9.3, ROWS[i] + 3.25 + (if x < 0 then 0.7 else -0.5)), model)
		end
	end
	-- bunting with small flags across the ceiling behind the driver, and a paper star on a thread
	local f = Mesh.new()
	local colors = { C.coral, C.mustard, C.cream, C.teal, C.navy }
	for line, z in { -5.75, 7.25 } do
		local pts = {}
		for i = 0, 12 do
			local t = i / 12
			pts[i + 1] = v3(-5.2 + t * 10.4, 9.75 - sin(t * pi) * 0.75 + (t * 2 - 1) ^ 2 * -0.4, z + 0.4)
		end
		f:tube(pts, 0.03, 5, C.cream)
		for i = 1, 11 do
			local p = pts[i + 1]
			local color = colors[(i + line) % 5 + 1]
			f:extrude(
				{ v2(-0.3, 0), v2(0, -0.72), v2(0.3, 0) },
				0.04,
				0.01,
				cf(p) * ang(0.1 * sin(i * 2), 0.2 * cos(i * 3), 0),
				color
			)
		end
	end
	Carve.dress(Carve.set(f, model, CFrame.identity, { smooth = 20, name = "Bunting", uv = 1.6 }), Paints.weave())
end

-- The hand lamp on its hook. It is a model of its own, because somebody may take it away.
local function lantern(model: Model): (Model, PointLight)
	local at = BusPlan.LAMP
	local hook = Mesh.new()
	hook:tube(
		Mesh.curve({
			v3(6.35, at.Y + 1.5, at.Z),
			v3(5.2, at.Y + 1.7, at.Z),
			v3(at.X, at.Y + 1.55, at.Z),
			v3(at.X - 0.1, at.Y + 1.2, at.Z),
			v3(at.X + 0.12, at.Y + 1.1, at.Z),
		}, 4),
		0.07,
		8,
		C.brass
	)
	Carve.set(hook, model, CFrame.identity, { smooth = 60, name = "Hook" })
	local m = Instance.new("Model")
	m.Name = "Lantern"
	local b = Mesh.new()
	b:lathe({ v2(0.5, -0.75), v2(0.52, -0.55), v2(0.36, -0.5) }, 14, nil, C.teal)
	b:lathe({ v2(0.36, 0.3), v2(0.46, 0.36), v2(0.2, 0.7), v2(0, 0.72) }, 14, nil, C.teal)
	for i = 0, 3 do
		local t = i / 4 * 2 * pi + 0.4
		b:tube({ v3(cos(t) * 0.42, -0.5, sin(t) * 0.42), v3(cos(t) * 0.4, 0.34, sin(t) * 0.4) }, 0.04, 5, C.brass)
	end
	b:tube(Mesh.curve({ v3(-0.4, 0.4, 0), v3(-0.3, 1.0, 0), v3(0.3, 1.0, 0), v3(0.4, 0.4, 0) }, 4), 0.04, 6, C.brass)
	b:shade({ low = 0.8, high = 1.1 })
	local home = cf(at.Position)
	Carve.set(b, m, home, { smooth = 50, name = "Frame" })
	local flame = Carve.part(m, v3(0.46, 0.7, 0.46), home * cf(0, -0.1, 0), C.burn, Mat.Neon)
	flame.Shape = Enum.PartType.Ball
	flame.Size = Vector3.one * 0.62
	flame.CastShadow = false
	flame.Name = "Flame"
	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(255, 190, 110)
	light.Range = 9
	light.Brightness = 0.9
	light.Parent = flame
	m.Parent = model
	return m, light
end

local function map(model: Model): BasePart
	local at = cf(-6.36, 5.35, -13.25) * ang(0, -pi / 2, 0)
	local b = Mesh.new()
	Carve.sweep(
		b,
		(function()
			local path = {}
			for i, q in Carve.rounded(-1.42, 1.42, -2.12, 2.12, 0.18, 3) do
				local p = at * v3(q.X, q.Y, 0)
				local u = at:VectorToWorldSpace(v3(-math.sign(q.X) * 0.7, -math.sign(q.Y) * 0.7, 0))
				path[i] = { p = p, u = u, v = at.LookVector }
			end
			return path
		end)(),
		Carve.bar(-0.2, 0.1, -0.05, 0.16, 0.05),
		C.wood,
		true
	)
	Carve.set(b, model, CFrame.identity, { smooth = 35, name = "MapFrame", material = Mat.Wood })
	local sheet = Carve.part(model, v3(2.8, 4.2, 0.06), at * cf(0, 0, -0.05), C.cream)
	sheet.Name = "LineMap"
	return sheet
end

-- Small things on the walls and shelves that make it lived in.
local function clutter(model: Model)
	local b = Mesh.new()
	-- luggage nets over the windows of rows 2 and 4, right side, and 3, left side
	for _, q in { v3(1, 0, ROWS[2]), v3(-1, 0, ROWS[4]) } do
		local x, z = q.X, q.Z
		for _, dx in { 6.1, 4.55 } do
			b:tube(
				{ v3(dx * x, 9.05 + (6.1 - dx) * 0.1, z - 2.4), v3(dx * x, 9.05 + (6.1 - dx) * 0.1, z + 2.4) },
				0.05,
				6,
				C.brass
			)
		end
		for i = 0, 8 do
			b:tube({
				v3(6.1 * x, 9.05, z - 2.4 + i * 0.6),
				v3(5.3 * x, 8.98, z - 2.4 + i * 0.6),
				v3(4.55 * x, 9.2, z - 2.4 + i * 0.6),
			}, 0.03, 4, C.brass)
		end
		b:box(v3(1.3, 0.62, 2), 0.1, cf(5.35 * x, 9.45, z - 0.9) * ang(0, 0.1, 0), if x > 0 then C.coral else C.navy)
		b:box(v3(1.34, 0.66, 0.16), 0.03, cf(5.35 * x, 9.45, z - 1.4) * ang(0, 0.1, 0), C.dark)
		Carve.cushion(b, v3(1.1, 0.66, 1.3), cf(5.3 * x, 9.42, z + 1.2), C.mustard, 3)
	end
	-- small pictures between the windows, a clock over the back window
	for i, z in { -5.75, 0.75, 13.75 } do
		for _, x in { -6.2, 6.2 } do
			if (i % 2 == 0) == (x > 0) then
				local at = cf(x, 5.6 + (i % 2) * 0.3, z) * ang(0, if x > 0 then pi / 2 else -pi / 2, 0.05 * (i - 2))
				b:box(v3(0.72, 0.95, 0.1), 0.04, at, C.brass)
				b:box(v3(0.56, 0.78, 0.12), 0.02, at, ({ C.teal, C.coral, C.navy })[i])
				b:lathe(
					{ v2(0.15, 0), v2(0.15, 0.02), v2(0, 0.025) },
					10,
					at * cf(0.05, 0.12, -0.06) * ang(-pi / 2, 0, 0),
					C.cream
				)
			end
		end
	end
	local clock = cf(0, 8.55, 23.3)
	b:lathe(
		{ v2(0.75, -0.1), v2(0.8, 0.1), v2(0.66, 0.16), v2(0.64, 0.08), v2(0, 0.08) },
		20,
		clock * ang(-pi / 2, 0, 0),
		C.cream
	)
	b:box(v3(0.07, 0.5, 0.04), 0.01, clock * cf(0, 0.2, -0.12), C.dark)
	b:box(v3(0.07, 0.36, 0.04), 0.01, clock * ang(0, 0, 2.1) * cf(0, 0.14, -0.12), C.dark)
	b:shade({ low = 0.85, high = 1.05, under = 0.3 })
	Carve.set(b, model, CFrame.identity, { smooth = 45, name = "Clutter" })

	-- the wooden ladder to the hatch
	local l = Mesh.new()
	for _, x in { -0.85, 0.85 } do
		l:box(v3(0.2, 11.2, 0.34), 0.06, cf(x, 5.6, 22.9), C.wood)
	end
	for i = 0, 9 do
		l:lathe({ v2(0.1, -0.85), v2(0.1, 0.85) }, 8, cf(0, 0.9 + i * 1.05, 22.86) * ang(0, 0, pi / 2), C.honey)
	end
	l:shade({ low = 0.65, high = 1.05 })
	Carve.set(l, model, CFrame.identity, { smooth = 45, name = "Ladder", material = Mat.Wood })
	-- the open hatch: a square of night in the ceiling
	local sky = Carve.part(model, v3(3.2, 0.06, 3.4), cf(0, 10.72, 20.7), Color3.fromRGB(58, 70, 100), Mat.Neon)
	sky.Name = "HatchSky"
	sky.CastShadow = false
	local frame = Mesh.new()
	Carve.sweep(frame, {
		{ p = v3(-1.6, 10.7, 19), u = v3(-0.7, 0, -0.7), v = -Vector3.yAxis },
		{ p = v3(1.6, 10.7, 19), u = v3(0.7, 0, -0.7), v = -Vector3.yAxis },
		{ p = v3(1.6, 10.7, 22.4), u = v3(0.7, 0, 0.7), v = -Vector3.yAxis },
		{ p = v3(-1.6, 10.7, 22.4), u = v3(-0.7, 0, 0.7), v = -Vector3.yAxis },
	}, Carve.bar(0, 0.32, -0.1, 0.16, 0.05), C.wood, true)
	for i, q in { v2(-0.9, 20), v2(0.4, 19.6), v2(1, 21.2), v2(-0.3, 21.6), v2(-1.1, 21.3) } do
		frame:box(
			v3(0.09, 0.02, 0.09) * (1 + i % 2 * 0.6),
			0.01,
			cf(q.X, 10.68, q.Y) * ang(0, i, 0),
			Color3.fromRGB(255, 246, 220)
		)
	end
	Carve.set(frame, model, CFrame.identity, { smooth = 35, name = "HatchFrame" })
end

function Inside.build(parent: Instance): Inside
	local model = Instance.new("Model")
	model.Name = "Inside"
	model.Parent = parent
	local out: Inside = {
		model = model,
		lamps = {},
		lights = {},
		cab = nil :: any,
		seats = {},
		straps = {},
		wheel = nil,
		lever = nil,
		bell = nil,
		needles = {},
		steam = {},
		map = nil :: any,
		lantern = nil :: any,
		lanternLight = nil :: any,
		fire = nil :: any,
	}
	local cab = Carve.part(model, Vector3.one * 0.2, cf(-1.5, 9.4, -18.6), WHITE)
	cab.Transparency = 1
	cab.Name = "CabLight"
	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(255, 176, 100)
	light.Range = 12
	light.Brightness = 0.35
	light.Parent = cab
	out.cab = light
	local jobs: { () -> () } = {
		function()
			local kinds = {}
			local left = 3
			for i = 1, 3 do
				task.spawn(function()
					kinds[i] = seat(i)
					left -= 1
				end)
			end
			while left > 0 do
				task.wait()
			end
			for row, z in ROWS do
				for n, side in { "L", "R" } do
					local template = kinds[(row + n) % 3 + 1]
					if template then
						local x = if side == "L" then -BusPlan.SEAT_X else BusPlan.SEAT_X
						local part = Mesh.place(template, cf(x, 0, z), model)
						part.Name = "Seat" .. row .. side
						out.seats[row .. side] = part
					end
				end
			end
		end,
		function()
			rails(model)
		end,
		function()
			curtains(model)
		end,
		function()
			out.lamps, out.lights = lamps(model)
		end,
		function()
			out.steam, out.fire = tea(model)
		end,
		function()
			blankets(model)
		end,
		function()
			cockpit(model, out)
		end,
		function()
			out.bell = cords(model)
		end,
		function()
			straps(model, out)
		end,
		function()
			out.lantern, out.lanternLight = lantern(model)
		end,
		function()
			out.map = map(model)
		end,
		function()
			clutter(model)
		end,
	}
	local left = #jobs
	for _, job in jobs do
		task.spawn(function()
			local ok, err = pcall(job)
			if not ok then
				warn("[Bus] " .. tostring(err))
			end
			left -= 1
		end)
	end
	while left > 0 do
		task.wait()
	end
	-- seats and cupboards stop you
	local solid = Instance.new("Folder")
	solid.Name = "Solids"
	solid.Parent = model
	for _, z in ROWS do
		for _, x in { -BusPlan.SEAT_X, BusPlan.SEAT_X } do
			Carve.solid(solid, v3(3.2, BusPlan.SEAT_Y, 2.7), cf(x, BusPlan.SEAT_Y / 2, z))
			Carve.solid(solid, v3(3.2, 2.6, 0.6), cf(x, BusPlan.SEAT_Y + 1.3, z + 1.45))
		end
	end
	Carve.solid(solid, v3(4.4, 3, 2.6), cf(-4.1, 1.5, 22.1))
	Carve.solid(solid, v3(4.4, 7, 2.4), cf(4.1, 3.5, 22.2))
	Carve.solid(solid, v3(4.4, 3.2, 0.3), cf(-4.2, 1.6, -14.7))
	Carve.solid(solid, v3(2, 2.9, 0.3), cf(5.4, 1.45, -13))
	Carve.solid(solid, v3(12.4, 3.2, 2), cf(0, 1.6, -23))
	return out
end

return Inside
