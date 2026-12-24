--!strict
--!native
-- A lady folded from one old letter: paper hat, pleated collar, a skirt that folds when she sits.
local Folk = script.Parent.Parent.Parent
local Mesh = require(Folk.Kit.Mesh)
local Paint = require(Folk.Kit.Paint)
local Carve = require(Folk.Carve)
local hex, v2, v3, cf = Carve.hex, Vector2.new, Vector3.new, CFrame.new

local Paper = {}
Paper.kind = "paper"
Paper.voice = "paper"
Paper.wants = { "cold", "thirst", "dark" }
Paper.versions = {
	{
		name = "Paper lady",
		odds = 1,
		sheet = hex("D9CCAE"),
		ink = hex("35529E"),
		edge = hex("D9452F"),
		sash = hex("D9452F"),
		face = hex("E6D9C2"),
		bag = hex("E9C98F"),
	},
	{
		name = "Map lady",
		odds = 12,
		sheet = hex("D3BE8A"),
		ink = hex("B5673A"),
		edge = hex("2F7E86"),
		sash = hex("C4552F"),
		face = hex("E6D8B8"),
		bag = hex("7DA58A"),
		map = true,
	},
	{
		name = "Night letter",
		odds = 60,
		sheet = hex("28306E"),
		ink = hex("F3CE6E"),
		edge = hex("F3CE6E"),
		sash = hex("F3CE6E"),
		face = hex("E4D7B2"),
		bag = hex("F3CE6E"),
	},
}
Paper.rig = {
	hip = 1.75,
	neck = v3(0, 1.62, -0.02),
	shoulder = v3(0.46, 1.24, -0.04),
	armA = 0.72,
	armB = 0.72,
	leg = { x = 0, a = 0.92, b = 0.83, one = true },
	sitUp = 0.34,
	sitBack = 0.4,
	eyes = v3(0, 0.56, -0.36),
	eyeX = 0.2,
	swap = true,
	lap = v3(0.26, 0.4, -0.95),
	mouth = v3(0, 0.26, -0.62),
	top = 2.15,
	speed = 4.6,
	stride = 1.7,
	bounce = 0.05,
	waddle = 0.03,
	dangle = {
		fan = { parent = "torso", at = cf(0, 1.5, 0), stiff = 80, damp = 5, gain = 0.8, droop = 0.35, side = 0 },
		hat = { parent = "head", at = cf(0, 0.98, 0.02), stiff = 70, damp = 6, gain = 0.6, droop = 0.18, side = 0 },
	},
}

local WHITE = Color3.new(1, 1, 1)

-- The written side of the paper. edge: coloured band at the bottom of the picture.
local function sheet(c: any, seed: number, edge: number?, folds: number?): Content?
	local band = edge or 0
	return Carve.picture(192, function(u, v)
		local grain = Paint.fbm(u * 30, v * 30, seed, 2) * 0.05 + Paint.fbm(u * 4, v * 4, seed + 3, 3) * 0.1
		local col: Color3 = c.sheet
		if c.map then
			local h = Paint.fbm(u * 5, v * 5, seed + 7, 4)
			if h < -0.12 then
				col = hex("8FC2C4")
			elseif h > 0.2 then
				col = hex("B7C07C")
			end
			if math.abs((h * 9) % 1 - 0.5) > 0.46 then
				col = col:Lerp(c.ink, 0.4)
			end
			local road = math.abs(v - 0.45 - math.sin(u * 9 + seed) * 0.12)
			if road < 0.012 and (u * 26) % 1 < 0.62 then
				col = c.edge
			end
		else
			-- lines of handwriting that say nothing
			local row = v * 11
			local y = row % 1
			local word = math.noise(math.floor(u * 9) * 1.7, math.floor(row) * 3.1, seed)
			if u > 0.06 and u < 0.94 and word > -0.28 then
				local wave = 0.5
					+ 0.2 * math.sin(u * 150 + math.floor(row) * 2) * (0.6 + math.noise(u * 40, math.floor(row), seed))
					+ 0.12 * math.sin(u * 61)
				if math.abs(y - wave) < 0.1 then
					col = col:Lerp(c.ink, 0.62)
				end
			end
		end
		if v > 1 - band or (v > 1 - band * 1.35 and v < 1 - band * 1.18) then
			col = c.edge
		end
		local crease = if folds then math.abs((u * folds) % 1 - 0.5) else 0.3
		local k = 1 + grain - (if crease > 0.47 then 0.12 else 0)
		return Color3.new(math.min(col.R * k, 1), math.min(col.G * k, 1), math.min(col.B * k, 1))
	end)
end

local function pleats(
	b: Mesh.Builder,
	y0: number,
	y1: number,
	w0: number,
	w1: number,
	d0: number,
	d1: number,
	n: number
)
	Carve.sheet(b, n * 2, 3, WHITE, function(u, v)
		local a = u * 2 * math.pi
		local k = if math.floor(u * n * 2 + 0.5) % 2 == 0 then 1 else 0.82
		local w, d = w0 + (w1 - w0) * v, d0 + (d1 - d0) * v
		return v3(-math.sin(a) * w * 0.5 * k, y0 + (y1 - y0) * v, math.cos(a) * d * 0.5 * k)
	end)
end

local function facet(b: Mesh.Builder, p: { Vector3 }, c: Color3)
	for i = 2, #p - 1 do
		local n = (p[i] - p[1]):Cross(p[i + 1] - p[1])
		n = if n.Magnitude > 0 then n.Unit * 0.012 else Vector3.zero
		local ids = {}
		for s = 1, 2 do
			for _, q in { p[1], p[i], p[i + 1] } do
				local id = b:vert(q + n * (if s == 1 then 1 else -1), c)
				b.u[id] = v2(0.5 + q.X * 0.36, 0.95 - q.Y * 0.8)
				table.insert(ids, id)
			end
		end
		b:tri(ids[1], ids[2], ids[3])
		b:tri(ids[4], ids[6], ids[5])
	end
end

function Paper.jobs(c: any): { [string]: () -> MeshPart? }
	local PLAIN = Enum.Material.SmoothPlastic
	return {
		torso = function()
			local b = Mesh.new()
			Carve.skin(
				b,
				Carve.slices({
					{ 1.72, 0.26, 0.26 },
					{ 1.42, 0.34, 0.3 },
					{ 1.3, 1.02, 0.56 },
					{ 0.86, 1.06, 0.74, -0.04 },
					{ 0.22, 0.6, 0.52 },
					{ -0.05, 0.74, 0.66 },
				}),
				6,
				WHITE
			)
			b:shade({ low = 0.88, high = 1.03, grain = 0 })
			return Carve.wear(b:build({ smooth = 4, material = PLAIN, name = "Bodice" }), sheet(c, 3))
		end,
		torso_sash = function()
			local b = Mesh.new()
			Carve.skin(
				b,
				Carve.slices({ { 0.44, 0.7, 0.62, -0.01 }, { 0.24, 0.66, 0.58 }, { 0.06, 0.76, 0.68 } }),
				6,
				c.sash
			)
			-- a folded bow at the back
			for s = -1, 1, 2 do
				facet(
					b,
					{ v3(0, 0.26, 0.32), v3(s * 0.62, 0.56, 0.5), v3(s * 0.7, 0.2, 0.56), v3(s * 0.5, 0.02, 0.48) },
					c.sash
				)
				facet(
					b,
					{ v3(0, 0.22, 0.33), v3(s * 0.36, -0.5, 0.62), v3(s * 0.1, -0.56, 0.6) },
					c.sash:Lerp(Color3.new(), 0.14)
				)
			end
			return b:build({ smooth = 4, material = PLAIN, name = "Sash" })
		end,
		fan = function() -- the pleated collar
			local b = Mesh.new()
			local n = 22
			Carve.sheet(b, n * 2, 3, WHITE, function(u, v)
				local a = u * 2 * math.pi
				local up = if math.floor(u * n * 2 + 0.5) % 2 == 0 then 0.09 else -0.09
				local r = 0.18 + v * 0.8
				return v3(-math.sin(a) * r, up * v + 0.1 * v * v + math.cos(a) * v * 0.3, math.cos(a) * r * 0.92)
			end)
			return Carve.wear(b:build({ smooth = 4, material = PLAIN, name = "Collar" }), sheet(c, 5, 0.13, 44))
		end,
		head = function()
			local b = Mesh.new()
			Carve.skin(
				b,
				Carve.slices({
					{ 1.18, 0.5, 0.4 },
					{ 0.95, 0.98, 0.84 },
					{ 0.56, 1.06, 0.94 },
					{ 0.2, 0.66, 0.78 },
					{ -0.02, 0.18, 0.34, -0.08 },
				}),
				6,
				c.face
			)
			for i in b.p do
				b.u[i] = nil :: any
			end
			for s = -1, 1, 2 do
				local at = CFrame.lookAt(v3(s * 0.3, 0.38, -0.335), v3(s * 0.3 + s * 0.45, 0.32, -1.25))
				b:blob(v3(0.21, 0.21, 0.02), 2, at, c.sash:Lerp(c.face, 0.42))
				-- brows
				b:tube(
					{ v3(s * 0.12, 0.84, -0.4), v3(s * 0.24, 0.87, -0.35), v3(s * 0.35, 0.82, -0.28) },
					0.014,
					4,
					Carve.INK
				)
			end
			-- lips, folded small
			facet(
				b,
				{ v3(-0.085, 0.215, -0.375), v3(0, 0.165, -0.4), v3(0.085, 0.215, -0.375), v3(0, 0.25, -0.415) },
				c.sash
			)
			facet(
				b,
				{ v3(-0.085, 0.215, -0.39), v3(0, 0.165, -0.42), v3(0.085, 0.215, -0.39), v3(0, 0.25, -0.43) },
				c.sash
			)
			b:shade({ low = 0.9, high = 1.02, grain = 0 })
			return b:build({ smooth = 4, material = PLAIN, name = "PaperHead" })
		end,
		hat = function()
			local b = Mesh.new()
			for s = -1, 1, 2 do
				local z = s
				facet(b, {
					v3(0, 0.46, z * 0.3),
					v3(-1.02, 0.66, 0),
					v3(-0.62, -0.06, z * 0.38),
					v3(0.62, -0.06, z * 0.38),
					v3(1.02, 0.66, 0),
				}, WHITE)
				facet(
					b,
					{ v3(0, 1.02, 0), v3(-0.56, 0.38, z * 0.2), v3(0, 0.3, z * 0.27), v3(0.56, 0.38, z * 0.2) },
					WHITE:Lerp(c.edge, 0.06)
				)
			end
			b:shade({ low = 0.86, high = 1.03, grain = 0 })
			return Carve.wear(b:build({ smooth = 4, material = PLAIN, name = "PaperHat" }), sheet(c, 9, 0.11))
		end,
		eyes = function()
			local b = Mesh.new()
			for s = -1, 1, 2 do
				local at = cf(s * 0.21, 0, 0) * CFrame.Angles(0, -s * 0.46, 0)
				b:blob(v3(0.17, 0.24, 0.05), 2, at, Carve.INK)
				b:blob(v3(0.05, 0.06, 0.03), 1, at * cf(-0.025, 0.05, -0.025), WHITE)
				for k = 0, 2 do
					b:tube(
						{ at * v3(s * 0.05, 0.09 - k * 0.03, 0), at * v3(s * (0.15 + k * 0.01), 0.15 - k * 0.07, 0) },
						0.012,
						4,
						Carve.INK
					)
				end
			end
			return b:build({ smooth = 60, name = "InkEyes" })
		end,
		lids = function()
			local b = Mesh.new()
			for s = -1, 1, 2 do
				local at = cf(s * 0.21, -0.03, -0.012) * CFrame.Angles(0, -s * 0.46, 0)
				Carve.smile(b, at, 0.2, 0.07, 0.016, Carve.INK)
				for k = -1, 1 do
					b:tube({ at * v3(k * 0.06, -0.06, 0), at * v3(k * 0.09, -0.13, 0) }, 0.01, 4, Carve.INK)
				end
			end
			return b:build({ smooth = 60, name = "InkLids" })
		end,
		armA = function()
			local b = Mesh.new()
			Carve.skin(
				b,
				Carve.slices({ { 0.1, 0.12 }, { -0.02, 0.32, 0.3 }, { -0.72, 0.24, 0.22 }, { -0.8, 0.1 } }),
				4,
				WHITE
			)
			return Carve.wear(b:build({ smooth = 4, material = PLAIN, name = "Arm" }), sheet(c, 13))
		end,
		armB = function()
			local b = Mesh.new()
			Carve.skin(
				b,
				Carve.slices({ { 0.1, 0.1 }, { 0, 0.24, 0.22 }, { -0.42, 0.5, 0.44 }, { -0.4, 0.2 } }),
				4,
				WHITE
			)
			local cuff = #b.p
			facet(b, {
				v3(-0.1, -0.4, 0),
				v3(0, -0.4, -0.12),
				v3(0.1, -0.4, 0),
				v3(0.09, -0.7, 0),
				v3(0, -0.86, -0.02),
				v3(-0.09, -0.7, 0),
			}, c.face)
			facet(b, { v3(0, -0.5, -0.05), v3(0.02, -0.52, -0.2), v3(0, -0.7, -0.2) }, c.face)
			for i = cuff + 1, #b.p do
				b.u[i] = v2(0.02, 0.02)
			end
			return Carve.wear(b:build({ smooth = 4, material = PLAIN, name = "Sleeve" }), sheet(c, 14, 0.2))
		end,
		legA = function()
			local b = Mesh.new()
			pleats(b, 0.12, -1.0, 0.72, 1.42, 0.66, 1.1, 12)
			return Carve.wear(b:build({ smooth = 4, material = PLAIN, name = "SkirtTop" }), sheet(c, 21, nil, 24))
		end,
		legB = function()
			local b = Mesh.new()
			pleats(b, 0.1, -0.78, 1.3, 1.86, 1.0, 1.5, 12)
			return Carve.wear(b:build({ smooth = 4, material = PLAIN, name = "SkirtHem" }), sheet(c, 22, 0.16, 24))
		end,
		bag = function() -- an envelope with a wax seal
			local b = Mesh.new()
			b:box(v3(1.0, 0.68, 0.16), 0.04, nil, c.bag)
			facet(b, { v3(-0.49, 0.33, -0.09), v3(0, -0.06, -0.12), v3(0.49, 0.33, -0.09) }, c.bag:Lerp(WHITE, 0.3))
			facet(b, { v3(-0.49, 0.33, 0.09), v3(0, -0.06, 0.12), v3(0.49, 0.33, 0.09) }, c.bag:Lerp(WHITE, 0.3))
			for s = -1, 1, 2 do
				b:blob(v3(0.2, 0.2, 0.06), 2, cf(0, -0.03, s * 0.12), c.sash)
			end
			b:tube(
				Mesh.curve({ v3(-0.3, 0.32, 0), v3(-0.2, 0.6, 0), v3(0.2, 0.6, 0), v3(0.3, 0.32, 0) }, 4),
				0.025,
				5,
				c.sash
			)
			for i in b.p do
				b.u[i] = nil :: any
			end
			b:shade({ low = 0.85, high = 1.04, grain = 0 })
			return b:build({ smooth = 20, material = PLAIN, name = "Envelope" })
		end,
	}
end

return Paper
