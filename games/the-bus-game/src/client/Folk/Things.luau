--!strict
--!native
-- Things: what passengers are given, the breath on the window, the small picture above a head, and the long limbs.
-- All are templates, made once and cloned.
local Mesh = require(script.Parent.Kit.Mesh)
local Paint = require(script.Parent.Kit.Paint)
local Carve = require(script.Parent.Carve)
local hex, v2, v3, cf = Carve.hex, Vector2.new, Vector3.new, CFrame.new
local smooth = Paint.smooth

local Things = {}
Things.made = {} :: { [string]: BasePart }
local WHITE = Color3.new(1, 1, 1)
local BRASS = hex("E2AE52")

-- ---------------------------------------------------------------- drawing with a round pen
local function seg(px: number, py: number, ax: number, ay: number, bx: number, by: number): number
	local vx, vy, wx, wy = bx - ax, by - ay, px - ax, py - ay
	local l = vx * vx + vy * vy
	local t = if l > 0 then math.clamp((wx * vx + wy * vy) / l, 0, 1) else 0
	local dx, dy = wx - vx * t, wy - vy * t
	return math.sqrt(dx * dx + dy * dy)
end
local function pen(x: number, y: number, p: { number }): number
	local d: number = 9
	for i = 1, #p - 3, 2 do
		d = math.min(d, seg(x, y, p[i], p[i + 1], p[i + 2], p[i + 3]))
	end
	return d
end

-- What each kind draws on the misty glass with a finger. Square from -1 to 1, y down.
local DRAW: { [string]: { { number } } } = {
	moth = {
		{
			0.3,
			-0.5,
			0,
			-0.55,
			-0.35,
			-0.3,
			-0.45,
			0.05,
			-0.3,
			0.4,
			0.05,
			0.55,
			0.35,
			0.45,
			0.05,
			0.25,
			-0.05,
			0,
			0.05,
			-0.28,
			0.3,
			-0.5,
		},
	},
	hare = {
		{ -0.45, 0.5, -0.2, -0.15, 0.12, -0.25, 0.2, 0.02, -0.45, 0.5 },
		{ 0.1, -0.2, 0.2, -0.55 },
		{ 0.15, -0.12, 0.5, -0.4 },
		{ -0.2, 0.05, -0.05, 0.12 },
	},
	lantern = {
		{ 0, -0.6, 0.3, -0.1, 0.28, 0.25, 0, 0.45, -0.28, 0.25, -0.3, -0.05, -0.12, -0.2, 0, -0.6 },
		{ -0.4, 0.6, 0.4, 0.6 },
	},
	paper = {
		{ -0.55, 0.1, 0.55, 0.1, 0.32, 0.5, -0.32, 0.5, -0.55, 0.1 },
		{ -0.35, 0.1, 0, -0.5, 0.35, 0.1 },
		{ 0, -0.5, 0, 0.1 },
	},
	snowman = {
		{ 0, -0.55, 0, 0.55 },
		{ -0.48, -0.28, 0.48, 0.28 },
		{ -0.48, 0.28, 0.48, -0.28 },
		{ -0.14, -0.5, 0, -0.34, 0.14, -0.5 },
		{ -0.14, 0.5, 0, 0.34, 0.14, 0.5 },
	},
	matchbox = {
		{ -0.4, 0.5, -0.4, -0.05, 0, -0.5, 0.4, -0.05, 0.4, 0.5, -0.4, 0.5 },
		{ -0.1, 0.5, -0.1, 0.18, 0.12, 0.18, 0.12, 0.5 },
		{ 0.24, -0.24, 0.24, -0.52 },
	},
}

local function flat(name: string, picture: Content?, size: Vector3): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Transparency = 1
	for _, face in { Enum.NormalId.Front, Enum.NormalId.Back } do
		local d = Instance.new("Decal")
		d.Face = face
		if picture then
			d.ColorMapContent = picture
		end
		d.Parent = p
	end
	return p
end

-- mist on the glass; the drawing is wiped out of it
local function mist(kind: string?): Content?
	local lines = if kind then DRAW[kind] else nil
	return Paint.image(128, 128, function(px, py)
		local x, y = px / 64 - 1, py / 64 - 1
		local r = math.sqrt(x * x * 0.9 + y * y) + Paint.fbm(x * 2, y * 2, 4, 3) * 0.24
		local a = 0.86 * smooth(0.96, 0.5, r)
		if lines then
			local d: number = 9
			for _, p in lines do
				d = math.min(d, pen(x / 0.8, y / 0.8, p))
			end
			a *= 1 - 0.95 * smooth(0.075, 0.035, d)
			-- a drop runs down
			if math.abs(x - 0.31 - math.sin(y * 9) * 0.01) < 0.018 and y > 0.3 and y < 0.62 then
				a *= 0.3
			end
		end
		return 0.93, 0.97, 1, a
	end)
end

-- the round felt patch with a drawing
local function patch(what: string): Content?
	local ring = ({ cold = hex("E2553F"), thirst = hex("2E8C8A"), dark = hex("E2A12F") } :: any)[what]
	local ink = hex("2A2440")
	return Paint.image(160, 160, function(px, py)
		local x, y = px / 80 - 1, py / 80 - 1
		local r = math.sqrt(x * x + y * y)
		if r > 0.98 then
			return 0, 0, 0, 0
		end
		local a = math.atan2(y, x)
		local k = 1 + Paint.fbm(px * 0.14, py * 0.14, 3, 3) * 0.12 + math.noise(px * 0.7, py * 0.7, 1) * 0.07
		local col = hex("FFF6E2")
		if r > 0.82 or (r > 0.72 and r < 0.765 and (a / (2 * math.pi) * 22) % 1 < 0.6) then
			col = ring
		end
		local function fill(d: number, c: Color3)
			if d < 0.03 then
				col = if d > -0.025 then ink else c
			end
		end
		if what == "cold" then -- a folded patchwork blanket
			fill(Paint.roundBox(x, y - 0.26, 0.5, 0.15, 0.13), hex("4C86C6"))
			fill(Paint.roundBox(x, y - 0.0, 0.47, 0.14, 0.12), hex("F2B632"))
			fill(Paint.roundBox(x + 0.01, y + 0.26, 0.45, 0.14, 0.12), hex("E2553F"))
			if math.abs(y + 0.26) < 0.09 and math.abs((x * 5) % 1 - 0.5) < 0.12 and math.abs(x) < 0.4 then
				col = hex("FFF6E2")
			end
		elseif what == "thirst" then -- a glass of tea
			local d = Paint.roundBox(x + 0.06, y - 0.13, 0.28 - (y - 0.1) * 0.12, 0.3, 0.08)
			local handle = math.abs(math.sqrt((x - 0.3) ^ 2 + (y - 0.12) ^ 2) - 0.15)
			if handle < 0.045 and x > 0.2 then
				col = ink
			end
			fill(d, if y > -0.03 then hex("E0792B") else hex("FBE9C8"))
			for s = -1, 1 do
				local steam = math.abs(x + 0.06 - s * 0.16 - math.sin(y * 16) * 0.035)
				if steam < 0.03 and y > -0.58 and y < -0.27 then
					col = ink:Lerp(col, 0.25)
				end
			end
		else -- a hand lamp and its light
			for i = 0, 7 do
				local t = i / 8 * 2 * math.pi + 0.39
				if
					seg(x, y - 0.08, math.cos(t) * 0.46, math.sin(t) * 0.46, math.cos(t) * 0.58, math.sin(t) * 0.58)
					< 0.028
				then
					col = hex("E2A12F")
				end
			end
			if math.abs(math.sqrt(x * x + (y + 0.3) ^ 2) - 0.14) < 0.03 and y < -0.24 then
				col = ink
			end
			fill(Paint.roundBox(x, y - 0.08, 0.2, 0.22, 0.09), hex("FFD75E"))
			fill(Paint.roundBox(x, y + 0.2, 0.24, 0.06, 0.05), hex("4C86C6"))
			fill(Paint.roundBox(x, y - 0.36, 0.26, 0.06, 0.05), hex("4C86C6"))
			if x * x * 2.4 + (y - 0.12) ^ 2 < 0.012 then
				col = hex("FFFBE8")
			end
		end
		-- raised rim
		local lit = if r > 0.8 then (-x * 0.4 - y * 0.8) * 0.16 else 0
		return col.R * k + lit, col.G * k + lit, col.B * k + lit, smooth(0.98, 0.95, r)
	end)
end

-- a quilt of many cloths
local QUILT =
	{ hex("D9553F"), hex("F2B94A"), hex("3F86A8"), hex("F6E7C6"), hex("7BA05B"), hex("C96F92"), hex("41518F") }
local function quilt(): Content?
	return Carve.picture(256, function(u, v)
		local n = 6
		local gx, gy = u * n, v * n
		local ix, iy = math.floor(gx), math.floor(gy)
		local x, y = gx - ix, gy - iy
		local pick = (ix * 3 + iy * 5 + (ix * iy) % 2) % #QUILT
		local col = QUILT[pick + 1]
		local other = QUILT[(pick + 3) % #QUILT + 1]
		local kind = (ix + iy * 2) % 4
		local dot = ((x * 3) % 1 - 0.5) ^ 2 + ((y * 3) % 1 - 0.5) ^ 2 < 0.05
		if (kind == 0 and (x * 5) % 1 < 0.35) or (kind == 1 and dot) then
			col = other
		elseif kind == 2 and ((x * 4) % 1 < 0.3 or (y * 4) % 1 < 0.3) then
			col = col:Lerp(other, 0.45)
		end
		local e = math.min(x, 1 - x, y, 1 - y)
		local k = 0.72 + 0.34 * smooth(0, 0.16, e) + Paint.fbm(u * 20, v * 20, 2, 2) * 0.12
		if e > 0.07 and e < 0.105 and ((x + y) * 7) % 1 < 0.55 then
			col = hex("FFF6E2")
		end
		if math.min(u, 1 - u, v, 1 - v) < 0.022 then
			col = QUILT[1]
		end
		return Color3.new(math.min(col.R * k, 1), math.min(col.G * k, 1), math.min(col.B * k, 1))
	end)
end

-- A side view of the blanket: { z, y } from the chest down to the hem, for somebody 1 wide, 1 high (chest), 1 deep (lap).
local PUFFED = {
	{ -0.42, 1.02 },
	{ -0.66, 0.94 },
	{ -0.86, 0.72 },
	{ -1.02, 0.6 },
	{ -1.24, 0.56 },
	{ -1.42, 0.42 },
	{ -1.5, 0.16 },
	{ -1.5, -0.14 },
	{ -1.46, -0.4 },
}
-- Nobody is under it: three flat planes with sharp folds, like a sheet of card.
local FLAT = {
	{ -0.66, 1.0 },
	{ -0.7, 0.5 },
	{ -0.74, 0.04 },
	{ -0.98, 0.0 },
	{ -1.26, -0.03 },
	{ -1.29, -0.36 },
	{ -1.32, -0.72 },
}
local function blanket(honest: boolean, picture: Content?): MeshPart?
	local side = if honest then PUFFED else FLAT
	local line = {}
	for i, p in side do
		line[i] = v3(0, p[2], p[1])
	end
	local path = if honest then Mesh.curve(line, 3) else line
	local b = Mesh.new()
	local n = if honest then 22 else 16
	Carve.sheet(b, n, #path - 1, WHITE, function(u, v)
		local i = math.floor(v * (#path - 1) + 1.5)
		local p = path[i]
		local x = (u - 0.5) * 2
		if honest then
			-- a warm loaf: high in the middle, quilted, the sides tucked in
			local drop = math.abs(x) ^ 2.6
			local fat = (1 - x * x) * 0.1 * math.sin(math.pi * math.min(1, v * 1.15))
			local tuft = math.abs(math.sin(u * 6 * math.pi)) * math.abs(math.sin(v * 6 * math.pi)) ^ 0.5 * 0.045
			local y = p.Y + fat + tuft - drop * (0.32 + 0.28 * v)
			return v3(math.sin(x * 1.25) * 0.56 * (1 + 0.08 * math.sin(v * 3)), y, p.Z - fat * 0.6 - tuft + drop * 0.16)
		end
		return v3(x * 0.5, p.Y, p.Z)
	end)
	b:shade({ low = 0.8, high = 1.06, grain = 0.02, under = 0.15 })
	return Carve.wear(
		b:build({ smooth = if honest then 80 else 25, material = Enum.Material.Fabric, name = "Blanket" }),
		picture
	)
end

function Things.load()
	if Things.made.done then
		return
	end
	local pictures: { [string]: Content? } = {}
	local jobs: { [string]: () -> MeshPart? } = {
		blanketReal = function()
			local q = quilt()
			pictures.quilt = q
			local other = blanket(false, q)
			if other then
				Things.made.blanketWrong = other
			end
			return blanket(true, q)
		end,
		glass = function() -- a low brass holder with a big ear, origin at the foot
			local b = Mesh.new()
			b:lathe({
				v2(0.02, 0.0),
				v2(0.34, 0.0),
				v2(0.38, 0.03),
				v2(0.38, 0.07),
				v2(0.33, 0.1),
				v2(0.33, 0.22),
				v2(0.36, 0.25),
				v2(0.32, 0.27),
			}, 22, nil, BRASS)
			b:tube(
				Mesh.curve({ v3(0.32, 0.72, 0), v3(0.62, 0.78, 0), v3(0.66, 0.34, 0), v3(0.32, 0.18, 0) }, 5),
				0.045,
				7,
				BRASS
			)
			b:lathe({ v2(0.335, 0.68), v2(0.36, 0.69), v2(0.36, 0.75), v2(0.335, 0.76) }, 22, nil, BRASS)
			return b:build({ smooth = 40, name = "TeaHolder", reflectance = 0.08 })
		end,
		cup = function()
			local b = Mesh.new()
			b:lathe({ v2(0.3, 0.08), v2(0.315, 0.12), v2(0.345, 1.02) }, 22)
			b:lathe({ v2(0.34, 1.0), v2(0.362, 1.015), v2(0.362, 1.04), v2(0.335, 1.05) }, 22)
			local p = b:build({ smooth = 60, material = Enum.Material.Glass, name = "TeaGlass", color = hex("EAF6FF") })
			if p then
				p.Transparency = 0.7
				p.CastShadow = false
			end
			return p
		end,
		tea = function() -- origin at the bottom of the tea, made to be shrunk from the top
			local b = Mesh.new()
			b:lathe(
				{ v2(0.285, 0), v2(0.318, 0.8), v2(0.3, 0.81) },
				22,
				nil,
				{ hex("8A4A10"), hex("C07C22"), hex("E2A63E") }
			)
			local p = b:build({
				smooth = 40,
				material = Enum.Material.Neon,
				name = "Tea",
				color = Color3.new(0.82, 0.82, 0.82),
			})
			if p then
				p.CastShadow = false
			end
			return p
		end,
		lamp = function() -- origin at the foot
			local b = Mesh.new()
			local blue = hex("3E78B4")
			b:lathe({ v2(0.27, 0), v2(0.32, 0.03), v2(0.32, 0.12), v2(0.24, 0.17), v2(0.1, 0.18) }, 16, nil, blue)
			b:lathe({ v2(0.25, 0.68), v2(0.34, 0.69), v2(0.34, 0.73), v2(0.16, 0.86), v2(0.05, 0.9) }, 16, nil, blue)
			for i = 0, 3 do
				local a = (i + 0.5) / 4 * 2 * math.pi
				b:tube({
					v3(math.cos(a) * 0.27, 0.12, math.sin(a) * 0.27),
					v3(math.cos(a) * 0.29, 0.7, math.sin(a) * 0.29),
				}, 0.022, 5, BRASS)
			end
			b:tube(
				Mesh.curve({ v3(-0.3, 0.68, 0), v3(-0.26, 1.1, 0), v3(0.26, 1.1, 0), v3(0.3, 0.68, 0) }, 5),
				0.026,
				6,
				BRASS
			)
			b:shade({ low = 0.85, high = 1.1, grain = 0.06 })
			return b:build({ smooth = 40, material = Enum.Material.Metal, name = "HandLamp" })
		end,
		bulb = function()
			local b = Mesh.new()
			b:blob(v3(0.4, 0.5, 0.4), 3, cf(0, 0.42, 0), WHITE)
			local p = b:build({ smooth = 60, material = Enum.Material.Neon, name = "LampLight", color = hex("FFC766") })
			if p then
				p.CastShadow = false
			end
			return p
		end,
	}
	-- the long ones: pieces of the night, cut long and thin and sewn at the joints
	local function sky(): Content?
		return Carve.picture(128, function(u, v)
			local gx, gy = u * 9, v * 14
			local ix, iy = math.floor(gx), math.floor(gy)
			local jx, jy = 0.5 + math.noise(ix * 1.7, iy * 2.3, 1) * 0.7, 0.5 + math.noise(ix * 2.9, iy * 1.1, 5) * 0.7
			local d = math.sqrt((gx - ix - jx) ^ 2 + (gy - iy - jy) ^ 2)
			local on = math.noise(ix * 4.1, iy * 3.7, 9)
			local col = hex("151A46"):Lerp(hex("26307A"), math.clamp(0.4 + Paint.fbm(u * 5, v * 5, 2, 3), 0, 1))
			if on > 0.1 and d < 0.05 + on * 0.14 then
				col = hex("FFF3CF"):Lerp(col, smooth(0.02, 0.14, d) * 0.6)
			end
			if math.abs(u - 0.5) < 0.02 and (v * 16) % 1 < 0.55 then
				col = hex("B9C4F2")
			end
			return col
		end)
	end
	local function long(size: number, r: number): () -> MeshPart?
		return function()
			local b = Mesh.new()
			Carve.skin(
				b,
				Carve.flow(
					Carve.slices({
						{ r * 1.5, 0.02 },
						{ r * 0.9, r * 2.4 },
						{ 0, r * 3 },
						{ -r * 1.6, r * 1.9 },
						{ -size * 0.5, r * 1.6 },
						{ -size + r * 1.6, r * 1.8 },
						{ -size, r * 2.8 },
						{ -size - r * 1.2, 0.02 },
					}),
					2
				),
				10,
				WHITE
			)
			while not pictures.sky do
				pictures.sky = sky()
			end
			return Carve.wear(b:build({ smooth = 70, material = Enum.Material.Fabric, name = "Long" }), pictures.sky)
		end
	end
	jobs.long = long(3.5, 0.13)
	jobs.short = long(0.86, 0.1)
	jobs.hand = function()
		local b = Mesh.new()
		b:blob(v3(0.34, 0.62, 0.24), 2, cf(0, -0.3, 0), WHITE)
		for i = -1, 2 do
			local x = (i - 0.5) * 0.13
			b:tube(
				Mesh.curve({
					v3(x * 0.6, -0.45, 0),
					v3(x * 1.7, -0.95, -0.1),
					v3(x * 1.9, -1.4, 0.02),
					v3(x * 1.6, -1.8, 0.14),
				}, 3),
				function(t)
					return 0.055 - 0.035 * t
				end,
				6,
				WHITE
			)
		end
		b:tube(Mesh.curve({ v3(-0.12, -0.25, -0.05), v3(-0.36, -0.6, -0.16), v3(-0.34, -1.0, -0.2) }, 3), function(t)
			return 0.055 - 0.03 * t
		end, 6, WHITE)
		b:paint(function()
			return hex("1B2256")
		end)
		return b:build({ smooth = 70, material = Enum.Material.Fabric, name = "LongHand", uv = 1 })
	end
	jobs.foot = function()
		local b = Mesh.new()
		b:blob(v3(0.3, 0.24, 1.25), 2, cf(0, 0.05, -0.36), hex("1B2256"))
		return b:build({ smooth = 70, material = Enum.Material.Fabric, name = "LongFoot", uv = 1 })
	end
	jobs.pale = function()
		local b = Mesh.new()
		b:blob(Vector3.one, 2, nil, WHITE)
		local p = b:build({ smooth = 80, material = Enum.Material.Neon, name = "PaleEye", color = hex("C9D2EE") })
		if p then
			p.CastShadow = false
		end
		return p
	end
	local left = 0
	local function also(fn: () -> ())
		left += 1
		task.spawn(function()
			fn()
			left -= 1
		end)
	end
	for _, what in { "cold", "thirst", "dark" } do
		jobs["want_" .. what] = function()
			local b = Mesh.new()
			local n = 30
			local mid, rim: { { number } } = {}, { {}, {} }
			for s = 1, 2 do
				local z = if s == 1 then -0.05 else 0.05
				mid[s] = b:vert(v3(0, 0, z * 1.3), WHITE)
				b.u[mid[s]] = v2(0.5, 0.5)
				for i = 1, n do
					local a = i / n * 2 * math.pi
					local id = b:vert(v3(math.cos(a) * 0.76, math.sin(a) * 0.76, z), WHITE)
					-- the same picture on both sides, never mirrored
					b.u[id] = v2(0.5 + math.cos(a) * 0.485 * (if s == 1 then -1 else 1), 0.5 - math.sin(a) * 0.485)
					rim[s][i] = id
				end
			end
			for i = 1, n do
				local j = i % n + 1
				b:tri(mid[1], rim[1][j], rim[1][i])
				b:tri(mid[2], rim[2][i], rim[2][j])
				b:quad(rim[1][i], rim[1][j], rim[2][j], rim[2][i])
			end
			local p = Carve.wear(
				b:build({
					smooth = 30,
					material = Enum.Material.Neon,
					name = "Want",
					color = Color3.new(0.72, 0.72, 0.72),
				}),
				patch(what)
			)
			if p then
				p.CastShadow = false
			end
			return p
		end
	end
	also(function()
		Things.made.mist = flat("Mist", mist(nil), v3(3.1, 2.7, 0.05))
	end)
	for kind in DRAW do
		also(function()
			Things.made["mist_" .. kind] = flat("Mist", mist(kind), v3(3.1, 2.7, 0.05))
		end)
	end
	for name, part in Mesh.all(jobs) do
		Things.made[name] = part
	end
	while left > 0 do
		task.wait()
	end
	Things.made.done = Instance.new("Part")
end

function Things.get(name: string): (BasePart?, CFrame)
	local t = Things.made[name]
	if not t then
		return nil, CFrame.identity
	end
	return t:Clone(), cf((t:GetAttribute("Offset") :: Vector3?) or Vector3.zero)
end

-- soft white breath, dust or steam
function Things.puff(parent: BasePart, at: Vector3, color: Color3, size: number, rise: number): ParticleEmitter
	local a = Instance.new("Attachment")
	a.Position = at
	a.Parent = parent
	local e = Instance.new("ParticleEmitter")
	e.Texture = "rbxasset://textures/particles/smoke_main.dds"
	e.Color = ColorSequence.new(color)
	e.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.15, 0.55),
		NumberSequenceKeypoint.new(1, 1),
	})
	e.Size = NumberSequence.new(size * 0.35, size)
	e.Lifetime = NumberRange.new(0.8, 1.3)
	e.Speed = NumberRange.new(rise * 0.8, rise * 1.2)
	e.SpreadAngle = Vector2.new(12, 12)
	e.Rotation = NumberRange.new(0, 360)
	e.RotSpeed = NumberRange.new(-40, 40)
	e.LightInfluence = 0.6
	e.LightEmission = 0.25
	e.Rate = 0
	e.Parent = a
	return e
end

return Things
