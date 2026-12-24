--!strict
--!native
--[[ HILL: a small town on the side of a hill, in the last gold of the evening. On the right crooked houses, gardens, and
behind them hills sewn from cloth with cottages on them. On the left a dry stone wall, apple trees, and below it a valley
like a quilt, with a river, a train and a balloon. The road is 26 wide between its kerbs.
The big quiet thing: one of the hills over there is not a hill. He opens one eye when the bus goes by.
Storm and Road.setLight eat the colours: light.storm and `dark` are what is left. ]]
local Kit = script.Parent.Kit
local Mesh = require(Kit.Mesh)
local Carve = require(Kit.Carve)
local Paint = require(Kit.Paint)
local Homes = require(Kit.Homes)
local Stones = require(Kit.Stones)
local Look = require(script.Parent.Look)
local Types = require(script.Parent.Types)
local Green = require(script.Green)
local Valley = require(script.Valley)

local v3, cf, ang, v2 = Vector3.new, CFrame.new, CFrame.Angles, Vector2.new
local c = Color3.fromRGB
local pi, sin, clamp = math.pi, math.sin, math.clamp
local WHITE = Color3.new(1, 1, 1)
local tone = Homes.tone
local GLOW = c(168, 116, 62)
local TILE = 24
local WALK = -1.44 -- everybody steps on -1.5
local LOW = -2.1
local BIG = 1.3 -- the sleeper

local kit: { [string]: MeshPart } = {}
local cobbles: Content? = nil

local function finish(name: string, b: Carve.Builder, o: Mesh.BuildOptions?, behind: number?): MeshPart?
	local part = b:build(o or { smooth = 30 })
	if part then
		part.Name = name
		part:SetAttribute("Behind", behind)
		kit[name] = part
	end
	return part
end
local NEON: Mesh.BuildOptions = { material = Enum.Material.Neon, color = GLOW }

local PATH, KERB = c(214, 186, 166), c(244, 222, 196)
local ROAD = {
	{ -14.6, LOW, c(150, 140, 70) },
	{ -13.9, WALK - 0.1, c(168, 160, 76) },
	{ -13, WALK, KERB },
	{ -12.9, -1.8, c(142, 110, 112) },
	{ -7, -1.6, c(226, 190, 166) },
	{ 0, -1.52, c(236, 204, 178) },
	{ 7, -1.6, c(226, 190, 166) },
	{ 12.9, -1.8, c(142, 110, 112) },
	{ 13, WALK, KERB },
	{ 19, WALK, PATH },
	{ 19.4, LOW, c(150, 140, 70) },
}

local function straight(long: number, n: number): { CFrame }
	local poses = {}
	for i = 0, n do
		poses[i + 1] = cf(0, 0, (0.5 - i / n) * long)
	end
	return poses
end

local function street(): Carve.Builder
	local b = Mesh.new()
	Carve.ribbon(b, straight(TILE, 4), { ROAD[4], ROAD[5], ROAD[6], ROAD[7], ROAD[8] }, 0.07)
	return b
end

local function walk(seed: number): Carve.Builder
	local b = Mesh.new()
	local rng = Random.new(seed)
	for i = 0, 7 do
		local z = -TILE / 2 + 1.5 + i * 3
		for _, s in { -1, 1 } do
			b:box(
				v3(1, 0.9, 2.92),
				0.15,
				cf(s * 13.4, WALK - 0.41, z) * ang(0, rng:NextNumber(-0.02, 0.02), 0),
				tone(KERB, rng:NextNumber(0.84, 1.04))
			)
		end
		local cut = rng:NextNumber(-0.4, 0.4)
		b:box(
			v3(2.6 + cut, 0.5, 2.9),
			0.08,
			cf(15.2 + cut / 2, WALK - 0.27 + rng:NextNumber(-0.02, 0.03), z),
			tone(PATH, rng:NextNumber(0.82, 1.04))
		)
		b:box(
			v3(2.6 - cut, 0.5, 2.9),
			0.08,
			cf(17.9 + cut / 2, WALK - 0.27 + rng:NextNumber(-0.02, 0.03), z),
			tone(PATH, rng:NextNumber(0.76, 1))
		)
	end
	return b
end

-- the ground on both sides: down into the valley on the left, meadow on the right
local function banks(): Carve.Builder
	local b = Mesh.new()
	local G = Green.GRASS
	Carve.ribbon(b, straight(62, 6), {
		{ -190, Valley.FLOOR - 2, tone(G, 0.7) },
		{ -140, Valley.FLOOR + 4, tone(G, 0.86) },
		{ -96, -30, tone(Green.STRAW, 0.9) },
		{ -62, -14, G },
		{ -40, -5, tone(Green.STRAW, 0.95) },
		{ -27, LOW - 0.2, tone(G, 1.05) },
		{ -13.4, LOW + 0.35, G },
	}, 0.14)
	Carve.ribbon(b, straight(62, 6), {
		{ 13.4, LOW, G },
		{ 28, LOW, tone(G, 1.04) },
		{ 60, LOW - 0.1, tone(Green.STRAW, 0.9) },
		{ 120, LOW - 0.2, G },
		{ 300, LOW - 0.4, tone(G, 0.9) },
		{ 640, LOW - 2, tone(G, 0.8) },
	}, 0.14)
	return b
end

local function letterbox(): Carve.Builder
	local b = Mesh.new()
	b:lathe(
		{ v2(1, 0), v2(1, 0.4), v2(0.8, 0.5), v2(0.8, 3.6), v2(1, 3.7), v2(1, 4), v2(0.7, 4.5), v2(0, 4.7) },
		16,
		nil,
		c(206, 58, 50)
	)
	b:box(v3(0.9, 0.2, 0.1), 0.02, cf(0, 3, -0.8), c(50, 32, 46))
	b:box(v3(0.8, 1, 0.08), 0.02, cf(0, 1.9, -0.8), c(250, 232, 200))
	b:shade({ low = 0.72, high = 1.08 })
	return b
end

local function churns(): Carve.Builder
	local b = Mesh.new()
	for i, q in { { 0, 0, 1 }, { 1.7, 0.4, 0.86 }, { 0.7, -1.4, 0.92 } } do
		b:lathe(
			{ v2(0.8, 0), v2(0.84, 1.6), v2(0.44, 2.2), v2(0.44, 2.6), v2(0.6, 2.7), v2(0.56, 2.9), v2(0, 3) },
			12,
			cf(q[1], 0, q[2]) * ang(0, i, 0) * CFrame.new(0, 0, 0),
			tone(c(196, 190, 200), q[3])
		)
	end
	b:shade({ low = 0.6, high = 1.1 })
	return b
end

local function bench(): Carve.Builder
	local b = Mesh.new()
	local wood = c(188, 116, 72)
	for i = 0, 2 do
		b:box(v3(0.7, 0.24, 6), 0.06, cf(-0.75 + i * 0.78, 1.7, 0), tone(wood, 1 - i * 0.05))
		b:box(v3(0.24, 0.62, 6), 0.06, cf(1.4 + i * 0.12, 2.4 + i * 0.75, 0), tone(wood, 1.05 - i * 0.05))
	end
	for _, z in { -2.4, 2.4 } do
		b:tube(
			Mesh.curve({ v3(-1.1, 0, z), v3(-0.9, 1.5, z), v3(1.1, 1.5, z), v3(1.7, 4.2, z) }, 4),
			0.17,
			6,
			c(70, 62, 84)
		)
		b:tube({ v3(1.1, 1.5, z), v3(1.5, 0, z) }, 0.17, 6, c(70, 62, 84))
	end
	b:shade({ low = 0.7, high = 1.06 })
	return b
end

-- little flags from house to lamp
local function flags(): Carve.Builder
	local b = Mesh.new()
	local cols = { c(222, 82, 62), c(250, 228, 186), c(240, 180, 72), c(94, 152, 156), c(214, 132, 152) }
	local function rope(x: number): number
		return -3 * (1 - (x / 23) ^ 2)
	end
	local pts = {}
	for i = 0, 16 do
		local x = -23 + i / 16 * 46
		pts[i + 1] = v3(x, rope(x), 0)
	end
	b:tube(pts, 0.07, 4, c(240, 220, 190))
	for i = 0, 20 do
		local x = -21.5 + i * 2.15
		local y, col = rope(x), cols[i % 5 + 1]
		local z = sin(i * 1.7) * 0.25
		local p, q, r =
			b:vert(v3(x - 0.85, y, 0), col), b:vert(v3(x + 0.85, y, 0), col), b:vert(v3(x, y - 2, z), tone(col, 1.1))
		b:tri(p, r, q)
		b:tri(p, q, r)
	end
	return b
end

local function birds(): Carve.Builder
	local b = Mesh.new()
	for i = -4, 4 do
		local at = v3(i * 5.5, sin(i * 2.2) * 1.5, math.abs(i) * 5)
		for _, s in { -1, 1 } do
			local col = c(96, 62, 84)
			local p, q, r =
				b:vert(at + v3(0, 0, -0.8), col), b:vert(at + v3(0, 0, 0.8), col), b:vert(at + v3(s * 3, 1.3, 0.7), col)
			b:tri(p, q, r)
			b:tri(q, p, r)
		end
	end
	return b
end

-- a hole on each side of the bus, with a raised rim and evening in the water
local function hole(seed: number): (Carve.Builder, Carve.Builder)
	local rim, water = Mesh.new(), Mesh.new()
	local rng = Random.new(seed)
	local function edge(a: number): number
		return 1 + 0.16 * sin(a * 3 + seed) + 0.09 * sin(a * 5 + seed * 2)
	end
	local n = 20
	local rows: { { number } } = {}
	local prof = {
		{ 0.86, -1.62, c(92, 64, 74) },
		{ 1, -1.33, c(150, 112, 100) },
		{ 1.16, -1.3, c(196, 156, 130) },
		{ 1.5, -1.66, c(176, 140, 124) },
	}
	for q, r in prof do
		rows[q] = {}
		for i = 0, n - 1 do
			local a = i / n * pi * 2
			local k = edge(a) * (r[1] :: number)
			rows[q][i] = rim:vert(v3(math.cos(a) * 1.75 * k, r[2] :: number, sin(a) * 3.1 * k), r[3] :: Color3)
		end
	end
	for q = 1, #prof - 1 do
		for i = 0, n - 1 do
			local j = (i + 1) % n
			Carve.face(rim, rows[q][i], rows[q][j], rows[q + 1][j], rows[q + 1][i], Vector3.yAxis)
		end
	end
	-- cobbles that were pushed out
	for i = 1, 11 do
		local a = i / 11 * pi * 2 + rng:NextNumber(-0.2, 0.2)
		local k = edge(a) * rng:NextNumber(1.12, 1.5)
		rim:box(
			v3(rng:NextNumber(0.7, 1.1), 0.5, rng:NextNumber(0.8, 1.2)),
			0.16,
			cf(math.cos(a) * 1.75 * k, -1.36, sin(a) * 3.1 * k)
				* ang(rng:NextNumber(-0.3, 0.3), a, rng:NextNumber(-0.3, 0.3)),
			tone(c(226, 186, 160), rng:NextNumber(0.7, 1.05))
		)
	end
	-- the road is wet and dark round it: that is what you see from far away
	local wet = {}
	for q, r in { { 1.45, -1.55, c(128, 92, 92) }, { 2, -1.6, c(96, 66, 78) }, { 2.5, -1.64, c(170, 134, 122) } } do
		wet[q] = {}
		for i = 0, n - 1 do
			local a = i / n * pi * 2
			local k = edge(a + 1) * (r[1] :: number)
			wet[q][i] = rim:vert(v3(math.cos(a) * 1.6 * k, r[2] :: number, sin(a) * 3 * k), r[3] :: Color3)
		end
	end
	for q = 1, 2 do
		for i = 0, n - 1 do
			local j = (i + 1) % n
			Carve.face(rim, wet[q][i], wet[q][j], wet[q + 1][j], wet[q + 1][i], Vector3.yAxis)
		end
	end
	local mid = water:vert(v3(0, -1.42, 0), WHITE)
	local ring = {}
	for i = 0, n - 1 do
		local a = i / n * pi * 2
		ring[i] = water:vert(v3(math.cos(a) * 1.75 * edge(a) * 0.98, -1.42, sin(a) * 3.1 * edge(a) * 0.98), WHITE)
	end
	for i = 0, n - 1 do
		Carve.tri(water, mid, ring[i], ring[(i + 1) % n], Vector3.yAxis)
	end
	return rim, water
end

local HOUSES = {} :: { Homes.Plan }
do
	local walls =
		{ c(246, 206, 160), c(250, 232, 196), c(206, 214, 190), c(240, 180, 140), c(250, 214, 124), c(224, 184, 188) }
	local roofs = { c(190, 88, 62), c(150, 78, 74), c(104, 92, 128), c(204, 110, 62), c(120, 86, 116), c(96, 116, 136) }
	for i, p in Homes.PLANS do
		local q = table.clone(p)
		q.wall, q.roof = walls[i], roofs[i]
		q.seed = p.seed + 6
		q.free = true
		-- a village, not a city: no more than two floors and the roof
		q.floors = { 9.5, 8 }
		if i % 3 == 0 then
			q.floors = { 9.5 }
		end
		HOUSES[i] = q
	end
end
local KNOLLS: { Green.Knoll } = {
	{ rx = 92, rz = 92, h = 62, seed = 3, homes = 9, trees = 16, kind = "church" },
	{ rx = 84, rz = 78, h = 46, seed = 5, homes = 7, trees = 18, kind = "mill" },
	{ rx = 80, rz = 84, h = 54, seed = 8, homes = 10, trees = 22 },
}

local function sunImage(): Content?
	return Paint.image(256, 256, function(px: number, py: number)
		local x, y = px / 128 - 1, py / 128 - 1
		local d = math.sqrt(x * x + y * y)
		local a = math.atan2(y, x)
		local wob = 0.012 * sin(a * 7) + 0.008 * sin(a * 13 + 1)
		local disc = clamp((0.36 + wob - d) * 60, 0, 1)
		local ring = clamp((0.47 + wob * 1.4 - d) * 40, 0, 1) * 0.5
		local halo = math.max(0, 1 - d) ^ 2.6 * 0.62
		local grain = 1 + Paint.fbm(x * 5 + 3, y * 5, 4, 3) * 0.06
		local g = 0.86 - d * 0.34
		return 1,
			(if disc > 0.5 then 0.93 - d * 0.35 else g) * grain,
			(if disc > 0.5 then 0.7 - d * 0.6 else 0.46) * grain,
			math.max(disc, math.max(ring, halo))
	end)
end

local land: Types.Land = {
	name = "HILL",
	sky = {
		zenith = c(84, 104, 184),
		mid = c(226, 158, 148),
		horizon = c(255, 212, 140),
		ground = c(186, 146, 104),
		stars = 60,
		clouds = 0.52,
		cloudLight = c(255, 226, 184),
		cloudDark = c(206, 118, 130),
		glowAt = v3(-0.95, 0, -0.35),
		glow = c(255, 226, 140),
		seed = 23,
	},
	dark = {
		zenith = c(58, 76, 86),
		mid = c(112, 138, 126),
		horizon = c(214, 222, 160),
		ground = c(44, 56, 56),
		stars = 0,
		clouds = 0.9,
		cloudLight = c(158, 180, 158),
		cloudDark = c(52, 68, 78),
		glowAt = v3(0, 0, -1),
		glow = c(226, 214, 130),
		seed = 29,
	},
	light = {
		clock = 16.7,
		latitude = 24,
		moon = 2.7,
		moonColor = c(255, 196, 120),
		ambient = c(104, 84, 96),
		outdoor = c(150, 122, 134),
		exposure = 0.12,
		density = 0.27,
		haze = 0.9,
		air = c(246, 200, 176),
		decay = c(214, 140, 140),
		mist = c(255, 226, 184),
		contrast = 0.09,
		saturation = 0.14,
		tint = c(255, 250, 242),
		bloom = 0.34,
		shine = 0.4,
		storm = {
			clock = 14.4,
			moon = 0.75,
			moonColor = c(150, 190, 160),
			ambient = c(58, 68, 74),
			outdoor = c(92, 112, 108),
			exposure = 0.1,
			density = 0.33,
			haze = 1.6,
			air = c(70, 92, 88),
			decay = c(54, 74, 76),
			contrast = 0.14,
			saturation = -0.2,
			tint = c(232, 248, 236),
		},
	},
	moon = { dir = v3(-1, 0.3, -0.3), size = 0 },
	road = ROAD,
	post = c(120, 80, 66),
	dress = function()
		return cobbles
	end,
	deep = -3,
	bump = function(n: number): Model
		local model = Instance.new("Model")
		model.Name = "Bump"
		for _, s in { -1, 1 } do
			local k = (n + (if s > 0 then 1 else 0)) % 2 + 1
			for _, name in { "hole", "pool" } do
				if kit[name .. k] then
					Mesh.place(kit[name .. k], cf(s * 7, 0, 0) * ang(0, if s > 0 then 0 else pi, 0), model)
				end
			end
		end
		model.WorldPivot = CFrame.identity
		return model
	end,
	load = function()
		cobbles = Stones.paint(9, 7, 0.58, 0.94)
		local jobs: { () -> () } = {}
		local function job(f: () -> ())
			table.insert(jobs, f)
		end
		job(function()
			Carve.dress(finish("street", street(), { smooth = 80, uv = 14 }), cobbles)
			finish("walk1", walk(3))
			finish("walk2", walk(8))
			finish("banks", banks(), { smooth = 60 }, 200)
			for i = 1, 2 do
				local rim, water = hole(i)
				finish("hole" .. i, rim)
				finish("pool" .. i, water, { color = c(255, 214, 150), reflectance = 0.45 })
			end
		end)
		for i, plan in HOUSES do
			job(function()
				local b, g = Homes.house(plan)
				finish("house" .. i, b)
				finish("house" .. i .. "Lit", g, NEON)
			end)
		end
		for i, o in KNOLLS do
			job(function()
				local b, g = Green.knoll(o)
				finish("knoll" .. i, b, { smooth = 50 }, 330)
				finish("knoll" .. i .. "Lit", g, NEON, 330)
			end)
		end
		job(function()
			finish("sails", Green.sails(), nil, 330)
			finish("letterbox", letterbox())
			finish("churns", churns())
			finish("bench", bench())
			finish("flags", flags())
			finish("birds", birds(), nil, 300)
		end)
		for i = 1, 4 do
			job(function()
				finish("tree" .. i, Green.tree(i, Green.LEAVES[i], i == 4), { smooth = 60 })
				finish("verge" .. i, Green.verge(i * 3, i == 4))
				finish("border" .. i, Green.border(i * 5, ({ "white", "wall", "brown", "hedge" })[i]))
				if i < 3 then
					finish("sheep" .. i, Green.sheep(i), { smooth = 60 })
				end
			end)
		end
		job(function()
			finish("poplar1", Green.poplar(1, Green.LEAVES[2]), { smooth = 60 }, 200)
			finish("poplar2", Green.poplar(2, Green.LEAVES[4]), { smooth = 60 }, 200)
			finish("bush1", Green.bush(1, c(120, 142, 66), c(230, 92, 80)), { smooth = 60 })
			finish("bush2", Green.bush(2, c(150, 156, 72), c(250, 226, 160)), { smooth = 60 })
			finish("tuft1", Green.tuft(1, { c(226, 82, 62), c(250, 236, 214) }), { smooth = 0 })
			finish("tuft2", Green.tuft(2, { c(250, 190, 70), c(196, 120, 170) }), { smooth = 0 })
		end)
		job(function()
			local b, g = Homes.lampPost()
			finish("post", b)
			finish("postLit", g, NEON)
			for i = 1, 3 do
				finish("wash" .. i, Homes.washing(i))
				local k, e = Homes.cat(i)
				finish("cat" .. i, k, { smooth = 60 })
				finish("cat" .. i .. "Lit", e, { material = Enum.Material.Neon, color = c(140, 132, 74) })
			end
		end)
		for i = 1, 3 do
			job(function()
				local b, g = Valley.quilt(i * 11, -118, -330, 6, 2)
				finish("quilt" .. i, b, { smooth = 60 }, 400)
				finish("quilt" .. i .. "Lit", g, NEON, 400)
			end)
			job(function()
				local b, g = Valley.quilt(i * 17, -418, -760, 6, 1)
				finish("over" .. i, b, { smooth = 60 }, 520)
				finish("over" .. i .. "Lit", g, NEON, 520)
			end)
		end
		job(function()
			local water, bank = Valley.river()
			finish("river", water, { smooth = 180, color = c(255, 206, 128), reflectance = 0.6 }, 420)
			finish("shore", bank, { smooth = 60 }, 420)
			local b, g = Valley.train()
			finish("train", b, { smooth = 40 }, 600)
			finish("trainLit", g, NEON, 600)
			finish("puff", Valley.puff(), { smooth = 180 }, 600)
			local e, f = Valley.balloon()
			finish("balloon", e, { smooth = 50 }, 300)
			finish("balloonLit", f, NEON, 300)
		end)
		Types.all(jobs)
	end,
	layers = {
		{
			every = TILE,
			ahead = 760,
			behind = 330,
			slot = function(t)
				t.put(kit.street, CFrame.identity, nil, nil, { ground = true })
				t.put(kit["walk" .. t.rng:NextInteger(1, 2)], CFrame.identity, nil, nil, { ground = true })
			end,
		},
		{
			every = 60,
			ahead = 1000,
			behind = 420,
			slot = function(t)
				t.put(kit.banks, cf(0, (t.i % 2) * 0.03, 0), nil, nil, { ground = true })
			end,
		},
		{
			every = Valley.TILE,
			ahead = 1500,
			behind = 560,
			slot = function(t)
				local o: Types.Options = { ground = true }
				local k = t.rng:NextInteger(1, 3)
				t.put(kit["quilt" .. k], CFrame.identity, nil, nil, o)
				t.put(kit["quilt" .. k .. "Lit"], CFrame.identity, nil, nil, o)
				t.put(kit.river, cf(-374, Valley.FLOOR + 0.6, 0), nil, nil, o)
				t.put(kit.shore, cf(-374, Valley.FLOOR + 0.6, 0), nil, nil, o)
				-- the sleeper has this place for himself
				if t.near < -330 or t.near > 220 then
					local q = t.rng:NextInteger(1, 3)
					t.put(kit["over" .. q], CFrame.identity, nil, nil, o)
					t.put(kit["over" .. q .. "Lit"], CFrame.identity, nil, nil, o)
				end
			end,
		},
		{
			-- hills behind everything, on both sides
			every = 260,
			far = true,
			ahead = 2100,
			behind = 700,
			slot = function(t)
				local o: Types.Options = { ground = true }
				local k = t.rng:NextInteger(1, 3)
				local size = t.rng:NextNumber(1.9, 2.7)
				t.put(
					kit["knoll" .. k],
					cf(t.rng:NextNumber(470, 600), LOW - 4, t.rng:NextNumber(-60, 60)),
					size,
					c(226, 206, 222),
					o
				)
				if math.abs(t.near) > 420 then
					k = t.rng:NextInteger(1, 3)
					t.put(
						kit["knoll" .. k],
						cf(-t.rng:NextNumber(860, 1000), Valley.FLOOR - 6, t.rng:NextNumber(-60, 60)) * ang(0, pi, 0),
						size * 1.15,
						c(236, 200, 206),
						o
					)
				end
			end,
		},
		{
			-- the hill above the houses
			every = 118,
			ahead = 900,
			behind = 340,
			slot = function(t)
				local k = t.i % 3 + 1
				local at = cf(150 + t.rng:NextNumber(-8, 16), LOW - 1, 0)
				local o: Types.Options = { wide = 78 }
				if t.put(kit["knoll" .. k], at, nil, nil, o) then
					t.put(kit["knoll" .. k .. "Lit"], at, nil, nil, o)
					if KNOLLS[k].kind == "mill" then
						local phase = t.rng:NextNumber(0, 6)
						t.put(kit.sails, at * cf(-8, KNOLLS[k].h + 14, 0), 1.1, nil, {
							wide = 78,
							move = function(_: number, time: number): CFrame
								return ang(phase + time * (0.5 + Look.gloom * 2.2), 0, 0)
							end,
						})
					end
				end
			end,
		},
		{
			every = 25,
			ahead = 640,
			behind = 220,
			slot = function(t)
				local rng = t.rng
				local k = rng:NextInteger(1, #HOUSES)
				if rng:NextNumber() < 0.62 then
					local at = cf(34 + rng:NextNumber(0, 5), WALK - 0.2, 0)
						* ang(0, -pi / 2 + rng:NextNumber(-0.09, 0.09), 0)
					local o: Types.Options = { wide = 10 }
					if t.put(kit["house" .. k], at, nil, nil, o) then
						t.put(kit["house" .. k .. "Lit"], at, nil, nil, o)
					end
				else
					t.put(
						kit["tree" .. rng:NextInteger(1, 4)],
						cf(33, LOW, 5) * ang(0, rng:NextNumber(0, 6), 0),
						nil,
						nil,
						{ wide = 6 }
					)
					t.put(
						kit["bush" .. rng:NextInteger(1, 2)],
						cf(26, LOW, -6) * ang(0, pi / 2, 0),
						nil,
						nil,
						{ wide = 4 }
					)
				end
				t.put(
					kit["tree" .. rng:NextInteger(1, 4)],
					cf(62, LOW, 6) * ang(0, rng:NextNumber(0, 6), 0),
					1.15,
					nil,
					{ wide = 7 }
				)
			end,
		},
		{
			-- what stands between the pavement and the gardens, and along the edge of the valley
			every = 24,
			ahead = 460,
			behind = 100,
			slot = function(t)
				local rng = t.rng
				local what = math.floor(clamp((math.noise(t.i * 0.31, 3.7) + 0.5) * 4, 0, 3)) + 1
				if t.i % 6 ~= 5 then
					t.put(kit["border" .. what], cf(20.6, WALK - 0.2, 0), nil, nil, { wide = 8 })
				end
				t.put(
					kit[if t.i % 7 == 3 then "verge4" else "verge" .. rng:NextInteger(1, 3)],
					cf(-17.4, LOW, 0),
					nil,
					nil,
					{ wide = 6 }
				)
				-- sheep on the slope
				if t.i % 3 == 0 then
					for _ = 1, rng:NextInteger(1, 3) do
						local x = rng:NextNumber(30, 58)
						t.put(
							kit["sheep" .. rng:NextInteger(1, 2)],
							cf(-x, -2.4 - (x - 27) * 0.34, rng:NextNumber(-12, 12)) * ang(0, rng:NextNumber(0, 6), 0),
							1,
							nil,
							{ wide = 3 }
						)
					end
				end
			end,
		},
		{
			-- trees at the edge: never a hedge, the valley is behind them
			every = 78,
			ahead = 640,
			behind = 220,
			slot = function(t)
				local rng = t.rng
				if t.near > -260 and t.near < 150 then
					return
				end
				if rng:NextNumber() < 0.5 then
					t.put(
						kit["poplar" .. rng:NextInteger(1, 2)],
						cf(-rng:NextNumber(30, 52), -9, rng:NextNumber(-20, 20)),
						rng:NextNumber(0.9, 1.2),
						nil,
						{ wide = 4 }
					)
				else
					t.put(
						kit["tree" .. rng:NextInteger(1, 4)],
						cf(-rng:NextNumber(24, 31), -3, rng:NextNumber(-20, 20)),
						rng:NextNumber(0.8, 1.05),
						nil,
						{ wide = 6 }
					)
				end
				for _ = 1, 2 do
					t.put(
						kit["tree" .. rng:NextInteger(1, 4)],
						cf(-rng:NextNumber(74, 104), -27, rng:NextNumber(-38, 38)) * ang(0, rng:NextNumber(0, 6), 0),
						rng:NextNumber(0.8, 1.2),
						nil,
						{ wide = 6 }
					)
				end
			end,
		},
		{
			every = 84,
			ahead = 640,
			behind = 220,
			slot = function(t)
				local at = cf(19, WALK, 0) * ang(0, pi, 0)
				if
					t.put(kit.post, at, 1.1, nil, { lamp = v3(2.9, 10.8, 0), lampColor = c(255, 176, 92), wide = 1 })
				then
					t.put(kit.postLit, at, 1.1, nil, { wide = 1 })
				end
				local rng = t.rng
				local k = rng:NextInteger(1, 3)
				local name = if k == 1 then "letterbox" elseif k == 2 then "churns" else "bench"
				t.put(kit[name], cf(18.2, WALK, 26) * ang(0, if k == 1 then pi / 2 else 0, 0), nil, nil, { wide = 2 })
			end,
		},
		{
			-- flags across the road, high enough for a second floor and what stands on it
			every = 210,
			ahead = 560,
			behind = 220,
			slot = function(t)
				local phase = t.rng:NextNumber(0, 6)
				t.put(
					kit[if t.i % 2 == 0 then "flags" else "wash" .. t.rng:NextInteger(1, 3)],
					cf(2, 30, 0),
					nil,
					nil,
					{
						wide = 22,
						move = function(ahead: number, time: number): CFrame
							local wild = Look.gloom
							local rush = math.exp(-((ahead + 6) / 22) ^ 2) * 0.3
							return ang(
								sin(time * (1.1 + wild * 5) + phase) * (0.06 + wild * 0.3) + rush - wild * 0.5,
								0,
								0
							)
						end,
					}
				)
				-- what they hang on
				t.put(kit.poplar1, cf(-22, LOW, 0), 1.06, nil, { wide = 24 })
			end,
		},
		{
			every = 52,
			ahead = 260,
			behind = 110,
			slot = function(t)
				if t.rng:NextNumber() < 0.6 then
					local left = t.rng:NextNumber() < 0.5
					local at = if left
						then cf(-17.4, 1.35, 0) * ang(0, -pi / 2, 0)
						else cf(17.6, WALK, 3) * ang(0, pi / 2, 0)
					local k = t.rng:NextInteger(1, 3)
					local side = if left then -1 else 1
					local function move(ahead: number, _: number): CFrame
						return ang(0, side * clamp(ahead / 30, -1, 1) * -0.9, 0)
					end
					if t.put(kit["cat" .. k], at, 1.15, nil, { move = move, wide = 1 }) then
						t.put(kit["cat" .. k .. "Lit"], at, 1.15, nil, { move = move, wide = 1 })
					end
				end
			end,
		},
		{
			-- the train runs down the valley, faster than you think
			every = 900,
			ahead = 1500,
			behind = 700,
			slot = function(t)
				local start = t.rng:NextNumber(0, 40)
				local function way(time: number): number
					return ((time + start) * 34) % 1500 - 750
				end
				for _, name in { "train", "trainLit" } do
					t.put(kit[name], cf(-250, Valley.FLOOR + 6, 0), 1.35, nil, {
						ground = true,
						move = function(_: number, time: number): CFrame
							return cf(0, 0, -way(time))
						end,
					})
				end
				for i = 0, 5 do
					t.put(kit.puff, cf(-250, Valley.FLOOR + 24, 0), 0.7 + i * 0.28, c(255, 232, 214), {
						ground = true,
						move = function(_: number, time: number): CFrame
							local age = (time * 0.6 + i / 6) % 1
							local late = (i + age) * 9
							return cf(late * 0.25, late * 0.42, -way(time) - 14 + late) * ang(0, i + time * 0.3, 0)
						end,
					})
				end
			end,
		},
		{
			every = 840,
			ahead = 1300,
			behind = 420,
			slot = function(t)
				local phase = t.rng:NextNumber(0, 6)
				local x, y = -t.rng:NextNumber(120, 190), t.rng:NextNumber(26, 52)
				local function move(_: number, time: number): CFrame
					-- when the storm comes they are clever enough to land
					local down = -Look.gloom * 90
					return cf(sin(time * 0.13 + phase) * 14, sin(time * 0.4 + phase) * 2.4 + down, 0)
						* ang(sin(time * 0.7) * 0.03, phase, sin(time * 0.5 + 1) * 0.04)
				end
				t.put(kit.balloon, cf(x, y, 340), 1.25, nil, { ground = true, move = move })
				t.put(kit.balloonLit, cf(x, y, 340), 1.25, nil, { ground = true, move = move })
				t.put(kit.birds, cf(-90, 58, 90), 0.8, nil, {
					ground = true,
					move = function(_: number, time: number): CFrame
						local s = (time * 11 + phase * 60) % 520 - 260
						return cf(s, sin(time * 0.6) * 5, -s * 0.4) * ang(0, -1.2, sin(time * 6) * 0.07)
					end,
				})
			end,
		},
	},
	statics = function()
		local folder = Instance.new("Folder")
		folder.Name = "Ground"
		local sheet = Carve.part(folder, v3(2048, 0.1, 2048), cf(0, Valley.FLOOR - 3, 0), tone(Green.GRASS, 0.86))
		sheet.CastShadow = false
		sheet.Name = "Valley"
		local sun = Carve.part(folder, Vector3.one, cf(0, 0, 0), WHITE)
		sun.Transparency = 1
		sun.CastShadow = false
		sun.Name = "Sun"
		local gui = Instance.new("BillboardGui")
		gui.Size = UDim2.fromScale(760, 760)
		gui.LightInfluence = 0
		gui.Brightness = 1.6
		gui.MaxDistance = math.huge
		gui.ResetOnSpawn = false
		gui.Adornee = sun
		gui.Parent = sun
		local image = Instance.new("ImageLabel")
		image.BackgroundTransparency = 1
		image.Size = UDim2.fromScale(1, 1)
		image.Parent = gui
		task.spawn(function()
			local content = sunImage()
			if content then
				(image :: any).ImageContent = content
			end
		end)
		local dir = v3(-0.93, 0.19, -0.42).Unit
		local faded = -1
		return {
			folder = folder,
			step = function(frame: CFrame, _: number)
				local look = frame.LookVector
				local yaw = math.atan2(-look.X, -look.Z)
				sun.CFrame = cf(ang(0, yaw, 0) * dir * 1700 + v3(0, frame.Y, 0))
				sheet.CFrame = cf(0, Valley.FLOOR - 3 + frame.Y, 0)
				local f = math.floor(clamp(Look.gloom * 1.7, 0, 1) * 40) / 40
				if f ~= faded then
					faded = f
					image.ImageTransparency = f
				end
			end,
		}
	end,
	moment = {
		at = 0.5,
		before = 420,
		after = 230,
		build = function()
			local model = Instance.new("Model")
			model.Name = "Sleeper"
			local parts: { [string]: MeshPart } = {}
			local jobs = {}
			for name, b in Valley.sleeper() do
				table.insert(jobs, function()
					local p = b:build({ smooth = 60, name = name })
					if p then
						p.CastShadow = false
						p.Size *= BIG
						p.Parent = model
						parts[name] = p
					end
				end)
			end
			Types.all(jobs)
			return { model = model, parts = parts }
		end,
		step = function(big, p, at, time, _, past)
			local parts = big.parts :: { [string]: MeshPart }
			local function set(name: string, pose: CFrame)
				local part = parts[name]
				if part then
					part.CFrame = pose * cf((part:GetAttribute("Offset") :: Vector3) * BIG)
				end
			end
			local function ease(a: number, b: number): number
				local t = clamp((p - a) / (b - a), 0, 1)
				return t * t * (3 - 2 * t)
			end
			-- his feet lie ahead, his head looks back at the road: z of the bus is x of the bed
			local bed = at * cf(-500, Valley.FLOOR - 2, 20) * ang(0, -pi / 2 + 0.18, 0)
			local breath = sin(time * 0.9)
			set("pillow", bed)
			-- in the storm he pulls the blanket up to his nose
			local hide = Look.gloom
			set("quilt", bed * cf(hide * 34, breath * 2 + hide * 6, 0) * ang(0, 0, breath * 0.006))
			set("hem", bed * cf(hide * 34, breath * 2.6 + hide * 7, 0))
			local awake = ease(0.4, 0.46) * (1 - ease(0.84, 0.9)) * (1 - hide)
			local follow = clamp(past / 260, -1, 1) * 0.16 * awake
			local head = bed
				* cf(136 * BIG, 66 * BIG + breath * 1.5, -8 * BIG)
				* ang(-0.12 + awake * 0.06, follow, -0.36 + awake * 0.1 + breath * 0.008)
			set("head", head)
			set("cap", head * ang(0, 0, sin(time * 0.9 - 0.6) * 0.012))
			-- one eye: the lid slides up behind the brow
			set("lids", head)
			set("eye", head * cf(0, 0, if awake > 0.35 then -4.6 else 14))
			local wave = ease(0.5, 0.56) * (1 - ease(0.76, 0.84)) * (1 - hide)
			local hand = bed
				* cf(72 * BIG + hide * 30, 62 * BIG + breath * 2.6 + wave * 34 + hide * 10, -62 * BIG - wave * 10)
				* ang(0, 0, wave * (0.5 + sin(time * 5) * 0.22))
			set("paw", hand)
		end,
	},
}

return land
