--!strict
-- The grand hall's showpieces: the bronze colossus and her globe, the three-tier chandelier, the great
-- window with the night city behind it, columns, drapes and searchlights.
local RunService = game:GetService("RunService")
local Kit = script.Parent.Parent.Kit
local Dress = require(Kit.Dress)
local Mesh = require(Kit.Mesh)
local P = require(script.Parent.Parent.Palette)
local Paints = require(script.Parent.Paints)
local Shell = require(script.Parent.Shell)

local Hall = {}
local C = Color3.fromRGB
local V2, V3, CF = Vector2.new, Vector3.new, CFrame.new
local pi, sin, cos = math.pi, math.sin, math.cos
local M: { [string]: MeshPart } = {}

local BRONZE = C(150, 98, 56)
local PATINA = C(58, 104, 94)

local function colossus(): MeshPart?
	local b = Mesh.new()
	-- Pleated robe: an ellipse whose edge ripples more toward the hem.
	local rings, cols = {}, {}
	local sides = 56
	local robe = {
		{ 0, 2.5, 1.9, 0.2 },
		{ 0.5, 2.35, 1.8, 0.2 },
		{ 2.2, 1.95, 1.55, 0.17 },
		{ 4.4, 1.66, 1.35, 0.12 },
		{ 5.8, 1.6, 1.2, 0.07 },
		{ 6.7, 1.42, 1.02, 0.03 },
		{ 7.3, 1.16, 0.84, 0.01 },
		{ 7.9, 1.24, 0.84, 0 },
		{ 8.7, 1.52, 0.98, 0 },
		{ 9.4, 1.72, 0.98, 0 },
		{ 9.95, 1.7, 0.8, 0 },
		{ 10.3, 1.1, 0.62, 0 },
		{ 10.55, 0.52, 0.5, 0 },
	}
	for i, r in robe do
		local ring = {}
		for k = 0, sides - 1 do
			local a = -k / sides * 2 * pi
			local ripple = 1 + math.abs(sin(a * 9)) * r[4] - r[4] * 0.5
			ring[k + 1] = V3(cos(a) * r[2] * ripple, r[1], sin(a) * r[3] * ripple)
		end
		rings[i] = ring
		cols[i] = BRONZE
	end
	b:loft(rings, cols)
	-- Neck, head, swept deco hair and a sunburst diadem.
	b:lathe({ V2(0.46, 10.4), V2(0.4, 10.9), V2(0.46, 11.3) }, 16, nil, BRONZE)
	b:blob(V3(1.24, 1.62, 1.4), 3, CF(0, 11.85, 0.04), BRONZE, function(d)
		return if d.Y < 0 then 1 - math.abs(d.Y) * 0.12 else 1
	end)
	b:blob(V3(1.5, 1.4, 1.6), 2, CF(0, 12.1, -0.22), C(112, 70, 42))
	b:blob(V3(0.26, 0.5, 0.36), 2, CF(0, 11.78, 0.76), BRONZE)
	for i = -4, 4 do
		local a = i * 0.24
		b:box(
			V3(0.16, 1.5 - math.abs(i) * 0.13, 0.12),
			0.03,
			CF(sin(a) * 1.02, 12.35 + cos(a) * 0.85, 0) * CFrame.Angles(0, 0, -a),
			P.brass
		)
	end
	-- Belt and sash.
	b:lathe({ V2(1.2, 7.1), V2(1.32, 7.2), V2(1.32, 7.5), V2(1.2, 7.6) }, 24, CFrame.new(0, 0, 0), P.brass)
	-- Arms raised to carry the globe, with falling sleeves behind like wings.
	for s = -1, 1, 2 do
		b:tube(
			Mesh.curve({
				V3(s * 1.45, 9.55, 0),
				V3(s * 2.35, 10.4, 0.15),
				V3(s * 2.75, 11.8, 0.1),
				V3(s * 2.35, 13.2, 0),
				V3(s * 1.75, 14.15, 0),
			}, 5),
			function(t)
				return 0.5 - t * 0.24
			end,
			12,
			BRONZE
		)
		b:blob(V3(0.7, 0.34, 0.75), 2, CF(s * 1.55, 14.3, 0) * CFrame.Angles(0, 0, s * 0.5), BRONZE)
		for f = 0, 6 do
			local t = f / 6
			local x0, y0 = 1.5 + t * 1.25, 9.6 + t * 2.3
			b:tube(
				Mesh.curve({
					V3(s * x0, y0, -0.25),
					V3(s * (x0 + 1.1 + t * 0.7), y0 - 1.5, -0.6),
					V3(s * (x0 + 1.5 + t * 1.2), y0 - 4.6 + t * 1.1, -0.8),
				}, 4),
				function(q)
					return 0.24 + q * 0.12
				end,
				7,
				BRONZE:Lerp(PATINA, 0.25 + t * 0.35)
			)
		end
	end
	b:paint(function(pos, color)
		local n = math.noise(pos.X * 0.8, pos.Y * 0.35, pos.Z * 0.8)
		return color:Lerp(PATINA, math.clamp(n * 1.1, 0, 0.55))
	end)
	b:shade({ low = 0.62, high = 1.25, under = 0.45, grain = 0.02, tint = C(40, 50, 90) })
	return b:build({ smooth = 48, material = Enum.Material.Metal, reflectance = 0.06, name = "colossus" })
end

local function globe(): MeshPart?
	local b = Mesh.new()
	b:blob(V3(5, 5, 5), 3, nil, C(34, 104, 106))
	b:paint(function(pos)
		local d = pos.Unit
		local n = math.noise(d.X * 1.7 + 3, d.Y * 1.7, d.Z * 1.7) + math.noise(d.X * 4, d.Y * 4, d.Z * 4 + 9) * 0.35
		return if n > 0.08 then P.brass else C(26, 88, 94)
	end)
	b:build() -- keeps the ball smooth when the rings are added below
	local ring: { Vector3 } = {}
	for k = 0, 40 do
		local a = k / 40 * 2 * pi
		ring[k + 1] = V3(cos(a) * 2.95, sin(a) * 2.95, 0)
	end
	b:tube(ring, 0.13, 8, P.ochre)
	local tilt = CFrame.Angles(0, 0, 0.4)
	local eq: { Vector3 } = {}
	for k = 0, 40 do
		local a = k / 40 * 2 * pi
		eq[k + 1] = tilt * V3(cos(a) * 2.8, 0, sin(a) * 2.8)
	end
	b:tube(eq, 0.1, 8, P.ochre)
	b:shade({ low = 0.7, high = 1.15, grain = 0 })
	return b:build({ smooth = 60, material = Enum.Material.Metal, reflectance = 0.08, name = "globe" })
end

-- The Observatory's centrepiece: nested brass rings and planets.
local function orrery(): (MeshPart?, MeshPart?)
	local b = Mesh.new()
	b:lathe(
		{ V2(2.6, 0), V2(2.7, 0.5), V2(1.4, 1), V2(0.7, 2), V2(0.5, 5), V2(0.9, 5.4), V2(0.4, 6), V2(0, 6) },
		24,
		nil,
		P.brass
	)
	b:shade({ low = 0.6, high = 1.15 })
	local r = Mesh.new()
	for i, rad in { 2.6, 3.9, 5.2, 6.4 } do
		local tilt = CFrame.Angles(0.35 * i - 0.6, 0, 0.3 * (i % 2 * 2 - 1))
		local pts: { Vector3 } = {}
		for k = 0, 48 do
			local a = k / 48 * 2 * pi
			pts[k + 1] = tilt * V3(cos(a) * rad, 0, sin(a) * rad)
		end
		r:tube(pts, 0.12, 7, P.brass)
		local a = i * 1.9
		r:blob(
			Vector3.one * (0.9 + (i * 37 % 5) * 0.22),
			2,
			CF(tilt * V3(cos(a) * rad, 0, sin(a) * rad)),
			({ P.red, P.teal, P.ochre, P.ivory })[i]
		)
	end
	r:blob(V3(2.6, 2.6, 2.6), 3, nil, P.ochre)
	r:shade({ low = 0.8, high = 1.15, grain = 0 })
	return b:build({ smooth = 45, material = Enum.Material.Metal }),
		r:build({ smooth = 50, material = Enum.Material.Metal })
end

local function chandelier(): MeshPart?
	local b = Mesh.new()
	local tiers = { { 0, 5.4, 16 }, { 2.7, 3.7, 12 }, { 5, 2, 8 } }
	for _, t in tiers do
		local y, r, n = t[1], t[2], t[3]
		local ring: { Vector3 } = {}
		for k = 0, 40 do
			local a = k / 40 * 2 * pi
			ring[k + 1] = V3(cos(a) * r, y, sin(a) * r)
		end
		b:tube(ring, 0.17, 8, P.brass)
		b:lathe(
			{ V2(r - 0.28, y - 0.5), V2(r - 0.02, y - 0.55), V2(r + 0.06, y - 0.2), V2(r - 0.1, y - 0.15) },
			40,
			nil,
			P.ochre
		)
		for k = 1, n do
			local a = k / n * 2 * pi
			local at = V3(cos(a) * r, y, sin(a) * r)
			-- Candle cup and stem.
			b:lathe(
				{ V2(0.05, 0), V2(0.3, 0.2), V2(0.32, 0.3), V2(0.13, 0.32), V2(0.13, 0.95), V2(0, 0.95) },
				8,
				CF(at),
				P.ivory
			)
			-- Crystal drops.
			for d = 0, 1 do
				local a2 = a + d * pi / n
				local q = V3(cos(a2) * r, y - 0.55, sin(a2) * r)
				b:lathe(
					{ V2(0, -1.1 - d * 0.5), V2(0.17, -0.75 - d * 0.5), V2(0.05, 0), V2(0, 0) },
					4,
					CF(q),
					C(255, 240, 210)
				)
			end
		end
		for k = 1, 6 do
			local a = k / 6 * 2 * pi
			b:tube(
				Mesh.curve({
					V3(cos(a) * r, y, sin(a) * r),
					V3(cos(a) * r * 0.45, y - 0.5, sin(a) * r * 0.45),
					V3(0, y + 1.5, 0),
				}, 5),
				0.1,
				6,
				P.brass
			)
		end
	end
	b:lathe({
		V2(0, -2.6),
		V2(0.35, -2.2),
		V2(0.9, -1.4),
		V2(0.5, -0.7),
		V2(0.3, 1),
		V2(0.7, 1.7),
		V2(0.3, 2.6),
		V2(0.25, 4),
		V2(0.6, 5),
		V2(0.2, 6.6),
		V2(0.12, 6.8),
		V2(0.12, 13),
		V2(0, 13),
	}, 16, nil, P.brass)
	b:shade({ low = 0.95, high = 1.15, under = 0.12, grain = 0.02 })
	return b:build({ smooth = 45, material = Enum.Material.Metal, name = "chandelier" })
end

local function column(height: number, name: string): MeshPart?
	local b = Mesh.new()
	local stone = C(222, 204, 168)
	-- Fluted shaft.
	local rings = {}
	for i, y in { 1.5, height - 2.2 } do
		local ring = {}
		for k = 0, 47 do
			local a = -k / 48 * 2 * pi
			local r = 1.02 - (if k % 4 == 0 then 0.12 else 0) - i * 0.04
			ring[k + 1] = V3(cos(a) * r, y, sin(a) * r)
		end
		rings[i] = ring
	end
	b:loft(rings, stone)
	b:box(V3(2.9, 0.8, 2.9), 0.1, CF(0, 0.4, 0), P.wine)
	b:lathe({ V2(1.36, 0.8), V2(1.42, 1.05), V2(1.2, 1.2), V2(1.26, 1.4), V2(1, 1.55) }, 28, nil, P.brass)
	-- Papyrus capital.
	b:lathe({
		V2(0.98, height - 2.4),
		V2(1.1, height - 2.3),
		V2(1.0, height - 2.1),
		V2(1.15, height - 1.4),
		V2(1.65, height - 0.7),
		V2(1.5, height - 0.6),
	}, 28, nil, P.brass)
	b:box(V3(3, 0.65, 3), 0.1, CF(0, height - 0.32, 0), stone)
	b:shade({ low = 0.75, high = 1.05, grain = 0.02, tint = C(110, 60, 50) })
	return b:build({ smooth = 24, name = name })
end

local function windowFrame(): MeshPart?
	-- 29 x 24 opening, origin at its bottom centre.
	local b = Mesh.new()
	local m = P.darkBrass
	for i = -3, 3 do
		b:box(V3(if math.abs(i) == 3 then 0.9 else 0.42, 24, 0.5), 0.08, CF(i * 4.7, 12, 0), m)
	end
	for _, y in { 0.2, 5.5, 16.5, 23.8 } do
		b:box(V3(29, 0.45, 0.55), 0.08, CF(0, y, 0), m)
	end
	-- Sunburst fan in the top panel.
	for i = -5, 5 do
		local a = i * 0.255
		local len = math.min(7 / math.max(cos(a), 0.05), 14 / math.max(math.abs(sin(a)), 0.05))
		b:box(
			V3(0.24, len, 0.36),
			0.05,
			CF(sin(a) * len / 2, 16.7 + cos(a) * len / 2, 0) * CFrame.Angles(0, 0, -a),
			P.brass
		)
	end
	for _, r in { 2.4, 4.6 } do
		local pts: { Vector3 } = {}
		for k = 0, 18 do
			local a = pi * k / 18
			pts[k + 1] = V3(cos(a) * r, 16.6 + sin(a) * r, 0)
		end
		b:tube(pts, 0.18, 6, P.brass)
	end
	b:shade({ low = 0.8, high = 1.05, grain = 0 })
	return b:build({ smooth = 25, material = Enum.Material.Metal, name = "window" })
end

local function drape(): MeshPart?
	-- A tall curtain gathered by a tie at a third of its height. Origin: floor, outer edge at x=0.
	local b = Mesh.new()
	local h = 25
	b:sheet(1, 1, 44, 22, function()
		return 0, P.burgundy
	end)
	for i, p in b.p do
		local u, v = p.X + 0.5, p.Z + 0.5
		local y = h * (1 - v)
		local tie = math.exp(-((v - 0.66) / 0.11) ^ 2)
		local spread = 5.2 - tie * 3.3 - (if v > 0.66 then 0.7 else 0)
		local fold = sin(u * pi * 11) * (0.5 - tie * 0.22) + sin(u * 23 + 2) * 0.12
		b.p[i] = V3(u * spread, y, fold)
		local k = 0.62 + (fold + 0.6) * 0.5
		local base = if v > 0.975 or (u > 0.965) then P.ochre else P.burgundy
		b.c[i] = Color3.new(base.R * k, base.G * k, base.B * k)
	end
	b:tube({ V3(-0.1, 8.7, 0.6), V3(0.9, 8.4, 0.75), V3(2.1, 8.2, 0.5) }, 0.22, 8, P.ochre)
	b:lathe({ V2(0, 5.6), V2(0.42, 5.8), V2(0.3, 7.6), V2(0.45, 8), V2(0, 8.4) }, 10, CF(1.3, 0, 0.8), P.ochre)
	return b:build({ smooth = 60, name = "drape" })
end

function Hall.jobs(): { [string]: () -> MeshPart? }
	return {
		colossus = colossus,
		globe = globe,
		chandelier = chandelier,
		columnLow = function()
			return column(14.9, "columnLow")
		end,
		columnHigh = function()
			return column(19.4, "columnHigh")
		end,
		window = windowFrame,
		drape = drape,
		orreryBase = function()
			local a = orrery()
			return a
		end,
		orreryRings = function()
			local _, r = orrery()
			return r
		end,
		plinth = function()
			local b = Mesh.new()
			b:box(V3(15, 1, 11.4), 0.15, CF(0, 0.5, 0), P.wine)
			b:box(V3(14.3, 6, 10.9), 0.1, CF(0, 3.6, 0), C(196, 180, 154))
			b:box(V3(15.2, 0.9, 11.6), 0.15, CF(0, 7.2, 0), P.brass)
			b:box(V3(11, 0.5, 8.4), 0.12, CF(0, 7.9, 0), P.wine)
			for s = -1, 1, 2 do
				for i = 0, 2 do
					b:box(V3(0.4, 5, 0.3), 0.06, CF(s * (4.6 + i * 0.9), 3.6, 5.5), P.brass)
				end
			end
			b:shade({ low = 0.8, high = 1.1, grain = 0.03 })
			return b:build({ smooth = 25 })
		end,
	}
end

function Hall.prepare()
	for name, part in Mesh.all(Hall.jobs()) do
		M[name] = part
	end
end

local function bulb(cf: CFrame, size: number): Part
	local p = Shell.deco(Vector3.one * size, cf, C(255, 224, 160), Enum.Material.Neon)
	p.Shape = Enum.PartType.Ball
	return p
end

function Hall.install()
	Dress.on("DA_Hall", function(inst, keep)
		local origin = CF((inst :: BasePart).Position)
		local back = inst:GetAttribute("Back") :: number
		local night = inst:GetAttribute("Theme") == "nighthall"
		local root = Shell.root
		local function place(name: string, cf: CFrame, scale: number?): MeshPart?
			local t = M[name]
			return if t then keep(Mesh.place(t, origin * cf, root, scale)) else nil
		end
		local hall = inst.Parent
		local plinth = if hall then hall:FindFirstChild("Plinth") else nil
		if plinth then
			Dress.hide(plinth)
		end
		local pz = back + 7
		place("plinth", CF(0, 8, pz))
		local spin: { { any } } = {}
		if night then
			place("orreryBase", CF(0, 16, pz), 1.1)
			local rings = place("orreryRings", CF(0, 23, pz), 1.05)
			if rings then
				table.insert(spin, { rings, rings.CFrame, 0.12 })
			end
		else
			local statue = place("colossus", CF(0, 16.1, pz), 1.02)
			if statue then
				statue.CastShadow = true
			end
			local ball = place("globe", CF(0, 16.1 + 16.6, pz), 0.94)
			if ball then
				table.insert(spin, { ball, ball.CFrame, 0.16 })
			end
		end
		-- Great window, drapes and the city.
		place("window", CF(0, 9, back + 0.5))
		for s = -1, 1, 2 do
			local d = place("drape", CF(s * 19.2, 8.4, back + 1.7) * CFrame.Angles(0, if s > 0 then pi else 0, 0))
			if d and s > 0 then
				d.CFrame = origin
					* CF(s * 19.2, 8.4, back + 1.7)
					* CFrame.Angles(0, pi, 0)
					* CF(d:GetAttribute("Offset") :: Vector3)
			end
		end
		keep(Shell.deco(V3(39, 0.5, 0.5), origin * CF(0, 33.6, back + 1.7), P.brass, Enum.Material.Metal))
		local city = keep(Shell.deco(V3(190, 95, 1), origin * CF(0, 22, back - 78), C(16, 18, 40))) :: Part
		local gui = Instance.new("SurfaceGui")
		gui.Face = Enum.NormalId.Back
		gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		gui.PixelsPerStud = 5
		gui.LightInfluence = 0
		gui.Brightness = 1.25
		gui.MaxDistance = 2000
		gui.Parent = city
		local picture = Paints.city(not night)
		if picture then
			local image = Instance.new("ImageLabel")
			image.Size = UDim2.fromScale(1, 1)
			image.BackgroundTransparency = 1
			image.ImageContent = picture
			image.Parent = gui
		end
		-- Searchlights sweep behind the glass.
		local beams: { { any } } = {}
		for i, x in { -46, -8, 38 } do
			local foot = keep(Shell.deco(V3(1, 1, 1), origin * CF(x, -16, back - 70 + i * 3), P.ink)) :: Part
			local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
			a0.Parent, a1.Parent = foot, foot
			local beam = Instance.new("Beam")
			beam.Attachment0, beam.Attachment1 = a0, a1
			beam.Width0, beam.Width1 = 1.5, 15
			beam.FaceCamera = true
			beam.LightEmission = 1
			beam.LightInfluence = 0
			beam.Segments = 1
			beam.Color = ColorSequence.new(C(255, 236, 190))
			beam.Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 0.55),
				NumberSequenceKeypoint.new(0.6, 0.8),
				NumberSequenceKeypoint.new(1, 1),
			})
			beam.Parent = foot
			table.insert(beams, { a1, i })
		end
		-- Chandelier.
		local ch = place("chandelier", CF(0, 21, -3))
		if ch then
			ch.CastShadow = false
		end
		for _, t in { { 0, 5.4, 16 }, { 2.7, 3.7, 12 }, { 5, 2, 8 } } do
			for k = 1, t[3] do
				local a = k / t[3] * 2 * pi
				keep(bulb(origin * CF(cos(a) * t[2], 21 + t[1] + 1.2, -3 + sin(a) * t[2]), 0.42))
			end
		end
		-- Columns along both balcony edges, and lamps on their capitals.
		for s = -1, 1, 2 do
			for _, z in { -5.4, 8, 18.6 } do
				for _, c in { place("columnLow", CF(s * 12.6, 0, z)), place("columnHigh", CF(s * 12.6, 16, z)) } do
					if c then
						c:AddTag("Column")
					end
				end
			end
		end
		-- Inlaid compass at the foot of the stairs.
		local rose = keep(Shell.deco(V3(17, 0.06, 17), origin * CF(0, 0.04, 6), P.marble)) :: Part
		rose.Transparency = 1
		rose.Reflectance = 0.05
		Shell.picture(
			rose,
			Enum.NormalId.Top,
			if night
				then Paints.medallion("night", P.ivory, C(24, 28, 58), P.brass, C(74, 88, 140))
				else Paints.medallion("day", P.ivory, P.wine, P.brass, C(176, 132, 96))
		)
		-- Landing carpet.
		local steps = keep(
			Shell.deco(V3(26, 0.08, 8), origin * CF(0, 8.05, -27.5), if night then P.night else P.burgundy)
		) :: Part
		Shell.picture(
			steps,
			Enum.NormalId.Top,
			if night
				then Paints.rug("landingnight", P.night, P.burgundy, P.brass, 2.6)
				else Paints.rug("landing", P.burgundy, P.wine, P.ochre, 2.6)
		)
		-- Front of the landing.
		local flight = Shell.flight(16, 8, 14, C(206, 188, 156), if night then P.night else P.burgundy, false)
		for _, p in flight do
			local q = keep(Mesh.place(p, origin * CF(0, 0, -6), root)) :: MeshPart
			q.CastShadow = p.Name == "steps"
		end
		local upper = Shell.flight(16, 8, 7.4, C(206, 188, 156), if night then P.night else P.burgundy, true)
		for s = -1, 1, 2 do
			for _, p in upper do
				keep(Mesh.place(p, origin * CF(s * 16.25, 8, -22) * CFrame.Angles(0, pi, 0), root))
			end
		end

		keep(RunService.Heartbeat:Connect(function()
			local cam = workspace.CurrentCamera
			if cam then
				local delta = cam.CFrame.Position - origin.Position
				if delta.X * delta.X + delta.Y * delta.Y + delta.Z * delta.Z > 19600 then
					return
				end
			end
			local t = os.clock()
			for _, s in spin do
				local part, home, speed = s[1] :: MeshPart, s[2] :: CFrame, s[3] :: number
				part.CFrame = home * CFrame.Angles(0, t * speed, 0)
			end
			for _, s in beams do
				local a1, i = s[1] :: Attachment, s[2] :: number
				local a = sin(t * (0.16 + i * 0.03) + i * 2) * 0.55
				a1.Position = V3(sin(a) * 100, cos(a) * 100, 0)
			end
		end))
	end)
	Dress.on("DA_HallRamp", function(inst)
		Dress.hide(inst)
	end)
end

return Hall
