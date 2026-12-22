--!strict
-- The skull gate: the fossil of something far bigger than anything still alive, and the way into the hunt.
local Kit = script.Parent.Parent.Kit
local Mesh = require(Kit.Mesh)
local Look = require(script.Parent.Look)

local Gate = {}
Gate.embers = {} :: { MeshPart }

local hex = Color3.fromHex
local BONE, OLD = hex("E6D9BC"), hex("9C8F78")
local pi, cos, sin = math.pi, math.cos, math.sin

local function mix(a: Color3, b: Color3, t: number): Color3
	return a:Lerp(b, math.clamp(t, 0, 1))
end

-- z, half width, top, bottom. -Z looks at the lodge.
local STATIONS = {
	{ 30, 7, 42, 27 },
	{ 25, 17, 50, 22 },
	{ 16, 25, 56, 19 },
	{ 7, 29, 58, 17 },
	{ 0, 30, 57, 16.5 },
	{ -6, 27, 53, 16.5 },
	{ -12, 20, 46, 17 },
	{ -20, 13.5, 38, 17 },
	{ -30, 11.5, 34, 17 },
	{ -39, 11, 32, 17 },
	{ -46, 8.8, 29.5, 17.6 },
	{ -49.5, 5, 26, 19 },
}
local SOCKETS = {
	{ c = Vector3.new(14.5, 41, -11), r = 9.2, d = Vector3.new(-0.2, -0.12, 1), depth = 15 },
	{ c = Vector3.new(27, 37, 11), r = 8, d = Vector3.new(-1, 0, 0.1), depth = 8 },
	{ c = Vector3.new(4.8, 33, -40), r = 4.2, d = Vector3.new(-0.1, -0.7, 0.7), depth = 6 },
}

local function station(t: number): (number, number, number, number)
	local n = #STATIONS - 1
	local i = math.clamp(math.floor(t * n), 0, n - 1)
	local f = t * n - i
	f = f * f * (3 - 2 * f) * 0.4 + f * 0.6
	local a, b = STATIONS[i + 1], STATIONS[i + 2]
	return a[1] + (b[1] - a[1]) * f, a[2] + (b[2] - a[2]) * f, a[3] + (b[3] - a[3]) * f, a[4] + (b[4] - a[4]) * f
end

local function age(b: Mesh.Builder, moss: number)
	b:paint(function(p: Vector3, c: Color3): Color3
		local n = math.noise(p.X * 0.11, p.Y * 0.11, p.Z * 0.11)
		local fine = math.noise(p.X * 0.42 + 7, p.Y * 0.42, p.Z * 0.42)
		local out = mix(c, OLD, 0.3 + n * 1.1 + fine * 0.35)
		if math.abs(math.noise(p.X * 0.16 + 3, p.Y * 0.2, p.Z * 0.16)) < 0.022 then
			out = mix(out, hex("4F4A40"), 0.6)
		end
		return mix(out, Look.Moss, (n + 0.1) * moss + math.exp(-math.max(p.Y, 0) / 5) * 0.8)
	end)
end

local function skullMesh(): MeshPart?
	local b = Mesh.new()
	local rings, sides = 46, 52
	local loft: { { Vector3 } } = {}
	local colors: { Color3 } = {}
	for r = 0, rings do
		local z, w, top, bot = station(r / rings)
		local cy, hy = (top + bot) / 2, (top - bot) / 2
		local ring = Mesh.ring(CFrame.new(0, cy, z), w * 2, hy * 2, sides, 2.5)
		for i, p in ring do
			-- Brow ridges, a keel down the snout and a flat palate.
			local y = p.Y
			local side = math.abs(p.X)
			local brow = math.exp(-((z + 5) / 6) ^ 2 - ((side - 15) / 9) ^ 2) * (if y > cy + 4 then 1 else 0)
			y += brow * 5
			if z < -10 and y > cy then
				y += math.exp(-(side / 3) ^ 2) * 2.4
			end
			if y < cy - hy * 0.72 then
				y = cy - hy * 0.72 - (cy - hy * 0.72 - y) * 0.35
			end
			local q = Vector3.new(p.X, y, p.Z)
			q *= Vector3.new(1 + math.noise(q.Y * 0.09, q.Z * 0.09, 4) * 0.1, 1, 1)
			for _, s in SOCKETS do
				local mirror = if q.X < 0 then -1 else 1
				local c = Vector3.new(s.c.X * mirror, s.c.Y, s.c.Z)
				local d = (q - c).Magnitude / s.r
				if d < 1 then
					q += Vector3.new(s.d.X * mirror, s.d.Y, s.d.Z) * s.depth * (1 - d * d) ^ 0.7
				elseif d < 1.45 then
					q -= Vector3.new(s.d.X * mirror, s.d.Y, s.d.Z) * 1.7 * sin((d - 1) / 0.45 * pi)
				end
			end
			ring[i] = q
		end
		loft[r + 1] = ring
		colors[r + 1] = BONE
	end
	b:loft(loft, colors)
	age(b, 1.0)
	-- Hollow places: dark, with living light at the bottom.
	b:paint(function(p: Vector3, c: Color3): Color3
		for i, s in SOCKETS do
			local mirror = if p.X < 0 then -1 else 1
			local dir = Vector3.new(s.d.X * mirror, s.d.Y, s.d.Z).Unit
			local rel = p - Vector3.new(s.c.X * mirror, s.c.Y, s.c.Z)
			local into = rel:Dot(dir)
			local off = (rel - dir * into).Magnitude / s.r
			if off < 1.05 and into > 0.5 then
				local k = into / s.depth
				return mix(c, if i == 3 then hex("2A3A34") else hex("0A201F"), k * 4.2 - 0.3)
			end
		end
		return c
	end)
	b:shade({ low = 0.82, high = 1.06, under = 0.42, grain = 0.05, tint = Look.Teal })
	return b:build({ smooth = 48, material = Enum.Material.Concrete, uv = 14, name = "Skull" })
end

local function tooth(b: Mesh.Builder, at: CFrame, len: number, r: number, color: Color3)
	-- grows along -Z of `at`, curling a little
	local path = {}
	for i = 0, 5 do
		local t = i / 5
		local point = at:PointToWorldSpace(Vector3.new(0, t * t * len * 0.16, -t * len))
		table.insert(path, point)
	end
	b:tube(path, function(t: number): number
		return r * (1 - t) ^ 0.75 + 0.05
	end, 9, color)
end

local function jawMesh(): MeshPart?
	local b = Mesh.new()
	local down = CFrame.Angles(-pi / 2, 0, 0)
	for _, side in { -1, 1 } do
		-- Upper teeth follow the jaw line, long at the front.
		for i = 0, 9 do
			local t = i / 9
			local z = -44 + t * 40
			local _, w = 0, 0
			for k = 1, #STATIONS - 1 do
				local a, c = STATIONS[k], STATIONS[k + 1]
				if z <= a[1] and z >= c[1] then
					w = c[2] + (a[2] - c[2]) * (z - c[1]) / (a[1] - c[1])
				end
			end
			local len = if i == 1 then 10 elseif i == 0 then 5 else 5.4 - t * 2.4 + (i % 2) * 2.2
			tooth(
				b,
				CFrame.new(side * (w * 0.84), 19.5, z) * CFrame.Angles(0, 0, side * 0.12) * down,
				len + 2,
				1.55 - t * 0.5,
				BONE
			)
		end
		tooth(b, CFrame.new(side * 3.4, 20.5, -47) * down, 5, 1.1, BONE)
		-- Half of the lower jaw lies in the earth on each side of the trail.
		local ramus = Mesh.curve({
			Vector3.new(side * 26, 30, 14),
			Vector3.new(side * 27, 17, 10),
			Vector3.new(side * 25.5, 6, 0),
			Vector3.new(side * 22, 2.4, -16),
			Vector3.new(side * 18.5, 2.2, -32),
			Vector3.new(side * 16, 4.4, -43),
		}, 5)
		b:tube(ramus, function(t: number): number
			return 5 - sin(t * pi) * 1.4 - t * 2.6 + math.noise(t * 6, side) * 0.8
		end, 14, BONE)
		for i = 0, 6 do
			local p = ramus[12 + i * 2]
			if p then
				local len = 5.4 + (i % 3) * 1.7 + (if i == 6 then 4 else 0)
				tooth(
					b,
					CFrame.new(p + Vector3.new(0, 1.6, 0))
						* CFrame.Angles(pi / 2, 0, 0)
						* CFrame.Angles(0, side * 0.1, 0),
					len + 2,
					1.6,
					BONE
				)
			end
		end
		-- Horns.
		local horn = Mesh.curve({
			Vector3.new(side * 19, 51, 10),
			Vector3.new(side * 35, 62, 17),
			Vector3.new(side * 50, 78, 13),
			Vector3.new(side * 53, 97, -3),
			Vector3.new(side * 45, 111, -20),
		}, 9)
		b:tube(horn, function(t: number): number
			return (6.6 * (1 - t) ^ 0.72 + 0.1) * (1 + sin(t * 74) * 0.045)
		end, 16, mix(BONE, OLD, 0.35))
		b:tube(
			Mesh.curve(
				{ Vector3.new(side * 24, 44, 14), Vector3.new(side * 37, 45, 21), Vector3.new(side * 44, 54, 19) },
				5
			),
			function(t: number): number
				return 3.4 * (1 - t) ^ 0.8 + 0.1
			end,
			11,
			OLD
		)
	end
	age(b, 0.55)
	b:shade({ low = 0.72, high = 1.08, under = 0.4, tint = Look.Teal })
	return b:build({ smooth = 55, material = Enum.Material.Concrete, uv = 14, name = "Jaw" })
end

local function ribMesh(): MeshPart?
	local b = Mesh.new()
	local spine = Mesh.curve({
		Vector3.new(0, 36, 26),
		Vector3.new(0, 43, 40),
		Vector3.new(1, 45, 58),
		Vector3.new(-1, 41, 78),
		Vector3.new(0, 32, 98),
		Vector3.new(2, 20, 116),
	}, 6)
	b:tube(spine, function(t: number): number
		return 3.6 - t * 1.6
	end, 10, BONE)
	for i = 2, #spine - 2, 2 do
		local p = spine[i]
		local k = 1 - i / #spine * 0.5
		b:blob(Vector3.new(9, 8, 5) * k, 2, CFrame.new(p), BONE, Mesh.rough(0.12, 2, i))
		tooth(b, CFrame.new(p + Vector3.new(0, 2, 0)) * CFrame.Angles(pi / 2 - 0.5, 0, 0), 11 * k, 1.8 * k, BONE)
	end
	for i = 0, 5 do
		local p = spine[4 + i * 4]
		if p then
			local k = 1 - i * 0.07
			for _, side in { -1, 1 } do
				local broken = i == 3 and side == 1
				local path = Mesh.curve({
					p,
					p + Vector3.new(side * 13 * k, 3, 2),
					p + Vector3.new(side * 25 * k, -11, 4),
					Vector3.new(side * 27 * k, 12, p.Z + 4),
					Vector3.new(side * 20 * k, -3, p.Z + 1),
				}, 5)
				if broken then
					for _ = 1, 8 do
						table.remove(path)
					end
				end
				b:tube(path, function(t: number): number
					return (2.5 - t * 1.1) * k
				end, 10, BONE)
			end
		end
	end
	age(b, 1.0)
	b:shade({ low = 0.6, high = 1.06, under = 0.4, tint = Look.Teal })
	return b:build({ smooth = 55, material = Enum.Material.Concrete, uv = 14, name = "Ribs" })
end

-- Hanging moss and roots, and a rug of glowing growth inside the mouth.
local function growthMesh(): MeshPart?
	local b = Mesh.new()
	local function vine(x: number, y: number, z: number, len: number, seed: number)
		local path = {}
		for i = 0, 6 do
			local t = i / 6
			table.insert(
				path,
				Vector3.new(x + math.noise(t * 2, seed) * 2.4, y - t * len, z + math.noise(t * 2, seed + 5) * 2.4)
			)
		end
		b:tube(path, function(t: number): number
			return 0.42 * (1 - t * 0.6)
		end, 5, mix(Look.Moss, Look.Teal, 0.4))
		for i = 2, 6 do
			b:blob(
				Vector3.new(1.7, 1.1, 1.7) * (1.3 - i * 0.1),
				1,
				CFrame.new(path[i]) * CFrame.Angles(seed, i, 0),
				if i % 2 == 0 then hex("5BB98A") else Look.Moss
			)
		end
	end
	for i = 1, 15 do
		local side = if i % 2 == 0 then 1 else -1
		vine(side * (5 + (i * 3.7) % 20), 19 + (i % 3), -34 + i * 4.2, 5 + (i * 2.3) % 7, i * 1.3)
	end
	for i = 1, 26 do
		local a = i * 2.39
		local x = cos(a) * (10 + (i * 3.1) % 12)
		local z = -26 + i * 3.4
		if math.abs(x) > 7 then
			b:blob(
				Vector3.new(2.6, 1.2, 2.4) * (0.6 + (i % 4) * 0.25),
				1,
				CFrame.new(x, 0.3, z),
				mix(Look.Glow, hex("48C9A0"), (i % 3) / 2)
			)
		end
	end
	return b:build({ smooth = 60, name = "Growth" })
end

local function emberMesh(): MeshPart?
	local b = Mesh.new()
	b:blob(Vector3.new(4.4, 3.2, 3), 2, nil, hex("B9FFE2"))
	return b:build({ smooth = 60, name = "Ember" })
end

function Gate.sculpt(): { [string]: MeshPart }
	return Mesh.all({ skull = skullMesh, jaw = jawMesh, ribs = ribMesh, growth = growthMesh, ember = emberMesh })
end

function Gate.place(parts: { [string]: MeshPart }, at: CFrame, parent: Instance)
	Gate.embers = {}
	for _, side in { -1, 1 } do
		if parts.ember then
			local e = Mesh.place(
				parts.ember,
				at * CFrame.new(side * 11.6, 38.6, 1.2) * CFrame.Angles(0, 0, side * 0.35),
				parent
			)
			e.Material = Enum.Material.Neon
			e.Color = Look.Glow
			e.CastShadow = false
			table.insert(Gate.embers, e)
		end
	end
	for name, t in parts do
		if name == "ember" then
			continue
		end
		local part = Mesh.place(t, at, nil)
		part.CastShadow = true
		part.Parent = parent
	end
	-- Light that lives in the bone: two eyes, and the throat you walk into.
	for _, spec in
		{
			{ 11.8, 38.6, -2, 13, 3 },
			{ -11.8, 38.6, -2, 13, 3 },
			{ 0, 6, 8, 26, 2.2 },
			{ 0, 8, 48, 34, 1.6 },
			{ 0, 5, -30, 18, 0.9 },
		}
	do
		local anchor = Instance.new("Part")
		anchor.Name = "GateGlow"
		anchor.Anchored = true
		anchor.CanCollide, anchor.CanQuery, anchor.CanTouch = false, false, false
		anchor.Transparency = 1
		anchor.Size = Vector3.one
		anchor.CFrame = at * CFrame.new(spec[1], spec[2], spec[3])
		local light = Instance.new("PointLight")
		light.Color = Look.Glow
		light.Range = spec[4]
		light.Brightness = spec[5]
		light.Parent = anchor
		anchor.Parent = parent
	end
end

return Gate
