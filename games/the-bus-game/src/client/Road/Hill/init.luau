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
local Brush = require(script.Parent.Parent.Kit.Brush)
local Paint = require(Kit.Paint)
local Homes = require(Kit.Homes)
local Lane = require(Kit.Lane)
local House = require(Kit.House)
local Weave = require(Kit.Weave)
local Look = require(script.Parent.Look)
local Types = require(script.Parent.Types)
local Green = require(script.Green)
local Valley = require(script.Valley)
local Street = require(script.Street)
local Scenes = require(script.Scenes)
local Far = require(script.Far)
local Solid = require(script.Parent.Parent.Solid)

local v3, cf, ang, v2 = Vector3.new, CFrame.new, CFrame.Angles, Vector2.new
local c = Color3.fromRGB
local pi, sin, clamp = math.pi, math.sin, math.clamp
local WHITE = Color3.new(1, 1, 1)
local tone = Homes.tone
local GLOW = c(168, 116, 62)
local TILE = 16
local THEME = 240 -- studs, about five seconds
local WALK = -1.44 -- everybody steps on -1.5
local LOW = -2.1
local RAIL = Scenes.DECK
local SUN = v3(-0.88, 0.27, -0.46).Unit

local kit: { [string]: MeshPart } = {}
local worn: Content?, field: Content?, leaf: Content? = nil, nil, nil

-- what people bump into where the bus stands beside it
local SOLID: { [string]: boolean } = {
	home = true,
	post = true,
	bench = true,
	letterbox = true,
	churns = true,
	crates = true,
	cart = true,
	scooter = true,
	ladder = true,
	lighter = true,
	lime = true,
	oak = true,
	tree = true,
	poplar = true,
	bush = true,
	border = true,
	verge = true,
	mill = true,
	pond = true,
}
-- flat ground planes, emissive window glows, and distant horizon rings never cast visible shadows
local NO_SHADOW_PREFIX: { [string]: boolean } = {
	street = true,
	walk = true,
	banks = true,
	meadow = true,
	land = true,
	river = true,
	shore = true,
	paving = true,
	field = true,
	leaves = true,
	chalk = true,
	hole = true,
	pool = true,
	pondWater = true,
	ring = true,
	puff = true,
	birds = true,
}
local function finish(name: string, b: Carve.Builder, o: Mesh.BuildOptions?, behind: number?): MeshPart?
	if #b.f == 0 then
		return nil -- a hill where no window is lit
	end
	if #b.f // 3 > 19000 then
		warn("[Road] too many triangles in " .. name .. ": " .. #b.f // 3)
	end
	local q: Mesh.BuildOptions = table.clone(o or { smooth = 30 } :: Mesh.BuildOptions)
	q.name = name
	if q.material == nil and q.of ~= "leaf" and not string.find(name, "^cat") then
		Brush.paint(b, { strokes = (behind == nil or behind < 300) and not string.find(name, "^bell") }) -- what is far away only gets its light and shade
	end
	local part = b:build(q)
	if part then
		part.Name = name
		part:SetAttribute("Behind", behind)
		local prefix = string.match(name, "^%a+") or name
		if
			NO_SHADOW_PREFIX[name]
			or NO_SHADOW_PREFIX[prefix]
			or q.material == Enum.Material.Neon
			or string.find(name, "Lit$")
			or string.find(name, "Dusk$")
		then
			part.CastShadow = false
		end
		if SOLID[prefix] and not string.find(name, "Lit") then
			Solid.mark(part, b)
		end
		kit[name] = part
	end
	return part
end
local NEON: Mesh.BuildOptions = { material = Enum.Material.Neon, color = GLOW }

local LEAF: Mesh.BuildOptions = { smooth = 60, of = "leaf", uv = 8 }
local FLOWERS = {
	{ c(250, 240, 220), c(250, 214, 120) },
	{ c(214, 88, 74), c(240, 150, 96) },
	{ c(186, 140, 200), c(236, 206, 226) },
	{ c(250, 196, 74), c(232, 120, 70) },
}

local PATH, KERB = c(222, 208, 194), c(240, 228, 210)
-- a cool pale grey: brown was lost beside fences, walls and carts
local CLAY = c(244, 232, 232)
local ROAD = {
	{ -14.6, LOW, c(150, 140, 70) },
	{ -13.9, WALK - 0.1, c(168, 160, 76) },
	{ -13, WALK, KERB },
	{ -12.9, -1.8, CLAY },
	{ -7, -1.62, CLAY },
	{ 0, -1.5, CLAY },
	{ 7, -1.62, CLAY },
	{ 12.9, -1.8, CLAY },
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

local function walk(seed: number): Carve.Builder
	local b = Mesh.new()
	local rng = Random.new(seed)
	for i = 0, 5 do
		local z = -TILE / 2 + 1.34 + i * 2.67
		for _, s in { -1, 1 } do
			b:box(
				v3(1, 0.9, 2.72),
				0.15,
				cf(s * 13.4, WALK - 0.41, z) * ang(0, rng:NextNumber(-0.02, 0.02), 0),
				tone(KERB, rng:NextNumber(0.93, 1.02))
			)
		end
		-- one broad flagstone or two, hardly different in colour: brown ones side by side looked like planks
		local tilt = rng:NextNumber(-0.015, 0.02)
		if rng:NextNumber() < 0.4 then
			b:box(v3(5.3, 0.5, 2.62), 0.12, cf(16.6, WALK - 0.27 + tilt, z), tone(PATH, rng:NextNumber(0.95, 1.03)))
		else
			local cut = rng:NextNumber(-0.8, 0.8)
			b:box(
				v3(2.6 + cut, 0.5, 2.62),
				0.12,
				cf(15.25 + cut / 2, WALK - 0.27 + tilt, z),
				tone(PATH, rng:NextNumber(0.95, 1.03))
			)
			b:box(
				v3(2.62 - cut, 0.5, 2.62),
				0.12,
				cf(17.94 + cut / 2, WALK - 0.27 - tilt, z),
				tone(PATH, rng:NextNumber(0.92, 1))
			)
		end
	end
	return b
end

-- The ground on both sides, along the road: down into the valley on the left, a strip of garden on the right that falls away
-- behind the hills. A piece is a flat plate and the road is not: where it goes over a hill, the ends of a long plate stand up
-- through the kerb. So beside the road a piece is hardly longer than its step, and it gets longer the further out it is, that
-- nothing opens where the road bends. `from`: which part of the picture lies on it, so that it runs on from piece to piece
local STEP, FIELD = 20, Weave.FIELD
local function plate(b: Carve.Builder, from: number, near: number, wider: number): Carve.Builder
	for i, p in b.p do
		local z = p.Z * (near + math.abs(p.X) * wider)
		b.p[i] = v3(p.X, p.Y, z)
		b.u[i] = v2(p.X / FIELD, (from - z) / FIELD)
	end
	return b
end
local function banks(n: number): Carve.Builder
	local b = Mesh.new()
	local G = Green.GRASS
	Carve.ribbon(b, straight(2, 2), {
		{ -176, -96, tone(G, 0.6) },
		{ -128, -52, tone(G, 0.8) },
		{ -92, -29, tone(Green.STRAW, 0.86) },
		{ -62, -14, G },
		{ -40, -5, tone(Green.STRAW, 0.95) },
		{ -27, LOW - 0.2, tone(G, 1.05) },
		{ -13.4, LOW + 0.35, G },
	}, 0)
	return plate(b, n * STEP, STEP / 2 + 0.6, 0.055)
end
-- the right one is short: where a lake is, whole pieces of it are left out (Road, `bank`)
local function garden(n: number): Carve.Builder
	local b = Mesh.new()
	local G = Green.GRASS
	Carve.ribbon(b, straight(2, 2), {
		{ 13.4, LOW, G },
		{ 28, LOW, tone(G, 1.04) },
		{ 60, LOW - 0.1, tone(Green.STRAW, 0.9) },
		{ 108, LOW - 0.4, G },
		{ 124, -12, tone(G, 0.8) },
		{ 170, -80, tone(G, 0.6) },
	}, 0)
	return plate(b, n * STEP, STEP / 2 + 0.6, 0.055)
end
-- where the road is straight a place may stand on the right: there the ground goes on
local function meadow(n: number): Carve.Builder
	local b = Mesh.new()
	local G = Green.GRASS
	Carve.ribbon(b, straight(2, 2), {
		{ 100, LOW - 0.3, G },
		{ 190, LOW + 1, tone(Green.STRAW, 0.92) },
		{ 300, LOW - 0.4, tone(G, 0.94) },
		{ 430, LOW + 3, tone(Green.STRAW, 0.84) },
		{ 640, LOW - 2, tone(G, 0.8) },
	}, 0)
	return plate(b, n * STEP * 2, STEP + 1, 0)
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

-- the houses, carved: how wide, and where their shutters hang
type Home = { wide: number, hinges: { House.Hinge } }
local homes: { [string]: Home } = {}

-- What the road leads past, in this order, starting anywhere: the town, its edge, open country, and slowly back. One big thing
-- at a time, with something quiet before and after it. The number: how many houses it needs.
local PROGRAM: { { any } } = {
	{ "row", 8 },
	{ "square", 3 },
	{ "row", 8 },
	{ "homes", 4 },
	{ "avenue", 0 },
	{ "orchard", 1 },
	{ "viaduct", 0 },
	{ "avenue", 0 },
	{ "mill", 2 },
	{ "pond", 1 },
	{ "homes", 4 },
}
local COUNT: { number } = {}
do
	local n = 0
	for i, q in PROGRAM do
		COUNT[i] = n
		n += q[2]
	end
	COUNT[#PROGRAM + 1] = n
end
local function theme(i: number): (string, number)
	local k = i % #PROGRAM + 1
	return PROGRAM[k][1], COUNT[k] + (i // #PROGRAM) * COUNT[#PROGRAM + 1]
end
-- The bridge needs its whole length: no stop, no fork and no petrol station near it
local function bridge(t: Types.Context, i: number): boolean
	if theme(t.seed % #PROGRAM + i) ~= "viaduct" then
		return false
	end
	local s = i * THEME
	for _, p in t.path.pieces do
		if math.abs(p.from - s) < 230 or math.abs(p.from + p.length - s) < 230 then
			return false
		end
		for _, h in p.halts do
			if math.abs(p.from + h - s) < 230 then
				return false
			end
		end
	end
	return true
end
-- the n-th house of a road: every one of the twelve comes before one comes again
local decks: { [number]: { number } } = {}
local function deck(seed: number, n: number): number
	local d = decks[seed]
	if not d then
		d = {}
		local rng = Random.new(seed)
		for i = 1, #Street.ALL do
			table.insert(d, rng:NextInteger(1, #d + 1), i)
		end
		decks[seed] = d
	end
	return d[n % #d + 1]
end

local GLOWS = { 0.24, 0.32, 0.4, 0.48, 0.56, 0.64 }
type Put = Types.Context

-- The fields of the valley do not follow the road: they lie on the map like a sheet of squares, so that no gap opens between
-- them however the road bends. Every square is laid once, by the first place of the road that comes near it.
local CELL = Valley.TILE
local LAND = 540 -- the painted fields under everything repeat after this
local RIVER = -374
local laid: { [any]: { [number]: boolean } } = setmetatable({} :: any, { __mode = "k" }) :: any
local function flat(p: Vector3): Vector3
	return v3(p.X, 0, p.Z)
end
local function fields(t: Put)
	local path = t.path
	local seen = laid[path]
	if not seen then
		seen = {}
		laid[path] = seen
	end
	local here = path:stand(t.s)
	local bed = if math.abs(t.near) < 1e5 then flat((path:axis(t.s - t.near) * cf(-500, 0, 20)).Position) else nil
	for x = 70, 850, 60 do
		for _, along in { 0, 60 } do
			local p = here * v3(-x, 0, -along)
			local far = x > 520
			local size = if far then CELL * 2 else CELL
			local i, j = math.round(p.X / size), math.round(p.Z / size)
			local key = (i + 500) * 1000 + j + 500 + (if far then 1e6 else 0)
			if seen[key] then
				continue
			end
			seen[key] = true
			local mid = v3(i * size, 0, j * size)
			local good = not (bed and (bed - mid).Magnitude < size / 2 + 190)
			for s = t.s - 700, t.s + 700, 70 do
				if not good then
					break
				end
				-- not under the road, not in the river
				local off = path:stand(s):PointToObjectSpace(mid)
				good = (flat(path:stand(s).Position) - mid).Magnitude > size * 0.5 + 62
					and (flat((path:axis(s) * cf(RIVER, 0, 0)).Position) - mid).Magnitude > size * 0.5 + 34
					and not (math.abs(off.Z) < 80 and off.X > 0)
				-- the large ones do not lie on the small ones
				if far and good then
					good = (flat(path:stand(s).Position) - mid).Magnitude > 520
				end
			end
			if good then
				local k = "quilt" .. t.rng:NextInteger(1, 5)
				local o: Types.Options = { ground = true, map = cf(mid.X, if far then 1 else 0, mid.Z) }
				local scale: any = if far then v3(2, 1, 2) else 1
				t.put(kit[k], CFrame.identity, scale, nil, o)
				t.put(kit[k .. "Lit"], CFrame.identity, scale, nil, o)
			end
		end
	end
end

-- One house with everything that hangs on it. x = its front wall
local function home(t: Put, n: number, along: number, x: number, turn: number?): number
	local rng = t.rng
	local name = "home" .. deck(t.seed, n)
	local plan = homes[name]
	if not plan then
		return 0
	end
	local at = cf(x + 7, WALK - 0.2, 0) * ang(0, -pi / 2 + (turn or 0), 0)
	local wide = plan.wide / 2
	local o: Types.Options = { wide = wide * 0.8, along = along }
	if t.put(kit[name], at, nil, nil, o) then
		t.put(kit[name .. "More"], at, nil, nil, o)
		t.put(kit[name .. "Lit"], at, nil, nil, o)
		t.put(kit[name .. "Dusk"], at, nil, nil, {
			wide = wide * 0.8,
			along = along,
			glow = { from = GLOWS[rng:NextInteger(1, #GLOWS)], near = 420 },
		})
		-- shutters bang shut one after the other in front of the bus when the storm is near
		for i, h in plan.hinges do
			if i > 6 then
				break
			end
			local open = h.open * (2.75 + rng:NextNumber(0, 0.2))
			local when, since = 100 - ((i + 1) // 2) * 17 + rng:NextNumber(-5, 5), 0.34 + rng:NextNumber(0, 0.2)
			local phase = rng:NextNumber(0, 6)
			t.put(kit.shutter, at * h.at, v3(h.w, h.h, 1), h.color, {
				wide = wide * 0.8,
				along = along,
				move = function(ahead: number, time: number): CFrame
					local storm = Look.gloom
					if storm < since then
						return ang(0, open, 0)
					end
					local k = clamp((when - ahead) / 13, 0, 1)
					local wild = (1 - k) * clamp((storm - since) * 3, 0, 1)
					local bounce = if k > 0.7 then sin((k - 0.7) / 0.3 * pi) * 0.22 else 0
					return ang(0, open * (1 - k * k + bounce) - h.open * wild * (0.3 + sin(time * 7 + phase) * 0.26), 0)
				end,
			})
		end
	end
	return plan.wide
end

local function washing(t: Put, along: number)
	local phase = t.rng:NextNumber(0, 6)
	local since = t.rng:NextNumber(0.18, 0.34)
	t.put(kit["wash" .. t.rng:NextInteger(1, 3)], cf(3, 30, 0), nil, nil, {
		wide = 20,
		along = along,
		move = function(ahead: number, time: number): CFrame
			local wild = Look.gloom
			-- somebody pulls it in
			local pull = clamp((wild - since) / 0.14, 0, 1)
			local rush = math.exp(-((ahead + 6) / 22) ^ 2) * 0.3
			return cf(pull * pull * 52, pull * 2 + math.abs(sin(pull * 16)) * 0.8 * (1 - pull), 0)
				* ang(sin(time * (1.1 + wild * 5) + phase) * (0.07 + wild * 0.4) + rush, 0, 0)
		end,
	})
	t.put(kit.poplar1, cf(-22, LOW, 0), 1.06, nil, { wide = 4, along = along })
end
local function plant(t: Put, name: string, x: number, along: number, scale: number?, wide: number?)
	t.put(kit[name], cf(x, LOW, 0) * ang(0, t.rng:NextNumber(0, 6), 0), scale, nil, { wide = wide or 6, along = along })
end

local function program(t: Put)
	local what, n = theme(t.seed % #PROGRAM + t.i)
	if what == "viaduct" and not bridge(t, t.i) then
		what = "orchard"
	end
	local rng = t.rng
	local function trees(from: number, to: number, x: number)
		for along = from, to, 27 do
			if rng:NextNumber() < 0.8 then
				plant(
					t,
					"tree" .. rng:NextInteger(1, 4),
					x + rng:NextNumber(-5, 5),
					along + rng:NextNumber(-6, 6),
					rng:NextNumber(0.95, 1.3)
				)
			end
		end
	end
	if what == "row" then
		-- they stand close together and look at the road
		local along = -112
		for i = 0, 7 do
			local wide = homes["home" .. deck(t.seed, n + i)]
			local w = if wide then wide.wide else 18
			if along + w > 120 then
				break
			end
			home(t, n + i, along + w / 2, 26.6 + (i % 3) * 1.6, rng:NextNumber(-0.07, 0.07))
			along += w + rng:NextNumber(4, 7)
		end
		washing(t, -40)
		washing(t, 60)
		trees(-110, 110, 66)
	elseif what == "homes" then
		for i = 0, 3 do
			local along = -88 + i * 58
			home(t, n + i, along, 31 + rng:NextNumber(0, 7), rng:NextNumber(-0.2, 0.2))
			plant(t, "tree" .. rng:NextInteger(1, 4), 31, along + 29, rng:NextNumber(0.8, 1.05))
			plant(t, "bush" .. rng:NextInteger(1, 2), 25, along + 20, nil, 4)
		end
		washing(t, 20)
		trees(-110, 110, 68)
	elseif what == "square" then
		t.put(kit.paving, cf(46, WALK - 0.24, 0), nil, nil, { wide = 22 })
		t.put(kit.oak, cf(46, WALK - 0.2, 0), nil, nil, { wide = 20 })
		t.put(
			kit.oakLit,
			cf(46, WALK - 0.2, 0),
			nil,
			nil,
			{ wide = 20, lamp = v3(-8, 14, 0), lampColor = c(255, 180, 96) }
		)
		home(t, n, -46, 30, 0.35)
		home(t, n + 1, 0, 74, 0)
		home(t, n + 2, 46, 30, -0.35)
		t.put(kit.cart, cf(33, WALK, 0) * ang(0, 0.7, 0), nil, nil, { wide = 4, along = -24 })
		washing(t, 20)
		plant(t, "poplar2", 27, -80)
		plant(t, "poplar1", 27, 80)
		trees(-108, -70, 40)
		trees(70, 108, 40)
	elseif what == "avenue" then
		for i = 0, 8 do
			for _, s in { -1, 1 } do
				t.put(
					kit["lime" .. rng:NextInteger(1, 3)],
					cf(s * 21.6, LOW, 0) * ang(0, if s > 0 then 0 else pi, 0),
					rng:NextNumber(0.92, 1.08),
					nil,
					{ wide = 9, along = -104 + i * 26 + (if s > 0 then 0 else 11) }
				)
			end
		end
	elseif what == "viaduct" then
		local o: Types.Options = { wide = 6 }
		if t.put(kit.arch, cf(0, 0, 0), nil, nil, o) then
			-- from hill to hill: it comes out of one tunnel and goes into the other
			for i = 1, 13 do
				t.put(kit.span, cf(-4 - i * 34, 0, 0), nil, nil, o)
			end
			for i = 1, 5 do
				t.put(kit.span, cf(4 + i * 34, 0, 0), nil, nil, o)
			end
			t.put(kit.knoll4, cf(250, LOW - 1, 0), nil, nil, o)
			t.put(kit.knoll4Wood, cf(250, LOW - 1, 0), nil, nil, o)
			t.put(kit.portal, cf(170, 0, 0), nil, nil, o)
			t.put(kit.knoll4, cf(-560, Valley.FLOOR - 2, 0), 1.5, nil, o)
			t.put(kit.knoll4Wood, cf(-560, Valley.FLOOR - 2, 0), 1.5, nil, o)
			t.put(kit.portal, cf(-446, 0, 0) * ang(0, pi, 0), nil, nil, o)
			-- It runs by the clock, not by the bus: whoever stands at a stop sees it come, cross and go. Between two
			-- crossings it waits inside the hill
			local began: number? = nil
			local function where(ahead: number, time: number): number
				if not began and ahead < 330 then
					began = time
				end
				return if began then math.max(214 - (time - began) % 48 * 34, -570) else 214
			end
			for _, name in { "train", "trainLit" } do
				t.put(kit[name], cf(0, RAIL + 0.4, 0) * ang(0, pi / 2, 0), 1.05, nil, {
					wide = 6,
					move = function(ahead: number, time: number): CFrame
						return cf(0, 0, where(ahead, time))
					end,
				})
			end
			for i = 0, 4 do
				t.put(kit.puff, cf(0, RAIL + 20, 0) * ang(0, pi / 2, 0), 0.5 + i * 0.2, c(255, 238, 224), {
					wide = 6,
					move = function(ahead: number, time: number): CFrame
						local x = where(ahead, time) - 10 + i * 9
						local gone = x > 158 or x < -436
						return cf(sin(time + i) * 0.8, if gone then -500 else i * 2.6, x) * ang(0, i + time * 0.3, 0)
					end,
				})
			end
		end
		plant(t, "poplar2", -30, 40)
		plant(t, "poplar1", -34, 54, 0.9)
	elseif what == "orchard" then
		for row = 0, 2 do
			for i = 0, 7 do
				if not (row == 0 and i == 4) then
					plant(t, "tree4", 34 + row * 19, -104 + i * 25 + (row % 2) * 12, rng:NextNumber(0.86, 1.05))
				end
			end
		end
		t.put(kit.ladder, cf(31, LOW, 0) * ang(0, 0.3, 0), 1.1, nil, { wide = 3, along = -2 })
		t.put(kit.cart, cf(27.4, LOW, 0) * ang(0, 0.5, 0), nil, nil, { wide = 4, along = -8 })
		for i = 0, 3 do
			t.put(
				kit["crates" .. (i % 2 + 1)],
				cf(25 + i % 2 * 3, LOW, 0) * ang(0, i, 0),
				1.1,
				nil,
				{ wide = 3, along = -30 + i * 17 }
			)
		end
		home(t, n, 106, 30, 0)
	elseif what == "mill" then
		local at = cf(50, LOW, 0) * ang(0, -pi / 2, 0)
		if t.put(kit.mill, at, 1.12, nil, { wide = 14 }) then
			t.put(kit.millLit, at, 1.12, nil, { wide = 14 })
			local phase = rng:NextNumber(0, 6)
			t.put(kit.bigSails, cf(41, LOW + 37, 0), 1.05, nil, {
				wide = 14,
				move = function(_: number, time: number): CFrame
					return ang(phase + time * (0.45 + Look.gloom * 2), 0, 0)
				end,
			})
		end
		home(t, n, -74, 30, 0.12)
		home(t, n + 1, 76, 32, -0.1)
		t.put(kit.cart, cf(30, LOW, 0) * ang(0, -0.6, 0), nil, nil, { wide = 4, along = 26 })
		for i = 0, 3 do
			plant(t, "bush" .. (i % 2 + 1), 26, -34 + i * 22, nil, 4)
		end
		trees(-110, -50, 58)
		trees(50, 110, 58)
	elseif what == "pond" then
		local o: Types.Options = { wide = 18 }
		t.put(kit.pond, cf(45, LOW + 0.1, 0), nil, nil, o)
		t.put(kit.pondWater, cf(45, LOW + 0.34, 0), nil, nil, o)
		t.put(
			kit.pondLit,
			cf(45, LOW + 0.1, 0),
			nil,
			nil,
			{ wide = 18, lamp = v3(-6, 7, 5), lampColor = c(255, 180, 96) }
		)
		home(t, n, 70, 36, -0.35)
		plant(t, "tree2", 66, -20, 1.4)
		plant(t, "tree1", 68, 16, 1.2)
		plant(t, "poplar1", 40, -42)
		plant(t, "poplar2", 47, -52, 1.15)
		trees(-108, -70, 36)
		trees(96, 110, 40)
	end
end

local function edge(t: Put)
	local rng = t.rng
	local what = theme(t.seed % #PROGRAM + math.floor(t.s / THEME + 0.5))
	local o: Types.Options = { wide = 8, slope = true }
	local kind = if what == "row"
		then "border2"
		elseif what == "homes" then "border1"
		elseif what == "orchard" then "border3"
		elseif what == "avenue" or what == "mill" then "border4"
		else nil
	if kind and t.i % 5 ~= 4 then
		t.put(kit[kind], cf(20.6, WALK - 0.2, 0), nil, nil, o)
	end
	t.put(
		kit[if t.i % 7 == 0 then "verge4" else "verge" .. rng:NextInteger(1, 3)],
		cf(-17.4, LOW, 0),
		nil,
		nil,
		{ wide = 6, slope = true }
	)
	-- the ground between the houses is never bare
	for i = 0, 1 do
		t.put(
			kit["field" .. rng:NextInteger(1, 4)],
			cf(34 + i * 25 + rng:NextNumber(-3, 3), LOW, 0) * ang(0, rng:NextInteger(0, 3) * pi / 2, 0),
			nil,
			nil,
			{ wide = 9, along = rng:NextNumber(-4, 4) }
		)
	end
	-- sheep on the slope
	if t.i % 4 == 0 and what ~= "avenue" then
		for _ = 1, rng:NextInteger(1, 3) do
			local x = rng:NextNumber(30, 58)
			t.put(
				kit["sheep" .. rng:NextInteger(1, 2)],
				cf(-x, -2.4 - (x - 27) * 0.34, 0) * ang(0, rng:NextNumber(0, 6), 0),
				1,
				nil,
				{ wide = 3, along = rng:NextNumber(-12, 12) }
			)
		end
	end
end

-- trees at the edge: never a hedge, the valley is behind them
local function slope(t: Put)
	local rng = t.rng
	local what = theme(t.seed % #PROGRAM + math.floor(t.s / THEME + 0.5))
	if t.near > -260 and t.near < 150 or what == "avenue" then
		return
	end
	if rng:NextNumber() < 0.45 then
		plant(
			t,
			"poplar" .. rng:NextInteger(1, 2),
			-rng:NextNumber(34, 52),
			rng:NextNumber(-20, 20),
			rng:NextNumber(0.9, 1.2),
			4
		)
	end
	for _ = 1, 2 do
		t.put(
			kit["tree" .. rng:NextInteger(1, 4)],
			cf(-rng:NextNumber(66, 96), -22, 0) * ang(0, rng:NextNumber(0, 6), 0),
			rng:NextNumber(0.8, 1.2),
			nil,
			{ wide = 6, along = rng:NextNumber(-38, 38) }
		)
	end
end

local function pavement(t: Put)
	local rng = t.rng
	local at = cf(19, WALK, 0) * ang(0, pi, 0)
	if t.put(kit.post, at, 1.1, nil, { wide = 1 }) then
		-- they are lit one after the other when the light goes
		t.put(kit.postLit, at, 1.1, nil, {
			wide = 1,
			lamp = v3(2.9, 10.8, 0),
			lampColor = c(255, 176, 92),
			glow = { from = 0.22 + (t.i % 3) * 0.04, near = if t.i % 6 == 2 then 74 else 210 },
		})
		if t.i % 6 == 2 then
			local l = cf(15.4, WALK, 0) * ang(0, pi / 2, 0)
			t.put(kit.lighter, l, nil, nil, { wide = 1 })
			t.put(kit.lighterLit, l, nil, nil, { wide = 1 })
		end
	end
	local k = (t.i * 5 + t.seed) % 8
	local o: Types.Options = { wide = 2, along = 26 }
	if k == 0 then
		t.put(kit.letterbox, cf(18.2, WALK, 0) * ang(0, pi / 2, 0), nil, nil, o)
	elseif k == 1 or k == 4 then
		t.put(kit.bench, cf(18.4, WALK, 0), nil, nil, o)
	elseif k == 2 then
		t.put(kit.churns, cf(18, WALK, 0), nil, nil, o)
	elseif k == 3 then
		t.put(kit.scooter, cf(16, WALK, 0) * ang(0, rng:NextNumber(0, 6), 0), nil, nil, o)
	elseif k == 5 or k == 7 then
		t.put(kit["crates" .. rng:NextInteger(1, 2)], cf(17.6, WALK, 0) * ang(0, pi / 2, 0), nil, nil, o)
	end
	if t.i % 3 == 1 then
		t.put(kit["chalk" .. (t.i % 2 + 1)], cf(16.4, WALK + 0.02, 0), nil, nil, { wide = 2, along = -20 })
	end
end

local KNOLLS: { Green.Knoll } = {
	{ rx = 92, rz = 92, h = 62, seed = 3, homes = 9, trees = 16 },
	{ rx = 84, rz = 78, h = 46, seed = 5, homes = 7, trees = 18 },
	{ rx = 80, rz = 84, h = 54, seed = 8, homes = 10, trees = 22 },
	-- the one the railway goes through
	{ rx = 125, rz = 95, h = 96, seed = 11, homes = 0, trees = 21 },
}

local RIDGES: { Far.Ridge } = {
	{ r = 1640, base = 150, wave = 130, top = c(214, 176, 200), foot = c(250, 216, 200), rough = 1.7 },
	{ r = 1420, base = 88, wave = 110, top = c(186, 142, 172), foot = c(240, 200, 186), rough = 2.6 },
	{
		r = 1200,
		base = 34,
		wave = 74,
		top = c(166, 134, 130),
		foot = c(232, 192, 164),
		rough = 3.8,
		cloth = 0.7,
		trees = c(150, 108, 124),
	},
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
		ground = c(172, 156, 196), -- also the colour in which everything far away is lost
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
		sun = SUN,
		clock = 16.7,
		latitude = 24,
		moon = 3.4,
		moonColor = c(255, 196, 120),
		ambient = c(96, 86, 116),
		-- clear air and real shadows: chosen from four lights at the same spots (docs/look.md)
		-- the light of the sky on whatever looks away from the sun: with less of it the evening was brown and heavy
		outdoor = c(204, 190, 204),
		exposure = 0.12,
		density = 0.19,
		haze = 0.55,
		air = c(246, 200, 176),
		decay = c(214, 140, 140),
		mist = c(255, 226, 184),
		contrast = 0.09,
		saturation = 0.14,
		tint = c(255, 250, 242),
		bloom = 0.34,
		shine = 0.4,
		storm = {
			sun = v3(-0.5, 0.8, 0.3).Unit,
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
	-- the hour after the low streets: the sun has just gone, every window is lit
	late = {
		after = { LOW = true },
		sky = {
			zenith = c(44, 50, 112),
			mid = c(136, 88, 142),
			horizon = c(255, 176, 128),
			ground = c(120, 84, 110),
			stars = 420,
			clouds = 0.5,
			cloudLight = c(250, 160, 140),
			cloudDark = c(96, 70, 128),
			glowAt = v3(-0.7, 0, -0.7),
			glow = c(255, 206, 132),
			seed = 31,
		},
		light = {
			sun = v3(-0.8, 0.34, -0.5).Unit,
			clock = 16.7,
			latitude = 24,
			moon = 1.25,
			moonColor = c(255, 158, 128),
			ambient = c(84, 72, 112),
			outdoor = c(100, 87, 136),
			exposure = 0.1,
			density = 0.22,
			haze = 0.7,
			air = c(196, 136, 156),
			decay = c(112, 88, 142),
			mist = c(150, 134, 178),
			contrast = 0.1,
			saturation = 0.12,
			tint = c(255, 246, 250),
			bloom = 0.42,
			shine = 0.4,
			storm = {
				sun = v3(-0.5, 0.8, 0.3).Unit,
				moon = 0.7,
				moonColor = c(150, 190, 160),
				ambient = c(54, 62, 74),
				outdoor = c(84, 102, 108),
				exposure = 0.1,
				density = 0.33,
				haze = 1.6,
				air = c(66, 88, 90),
				decay = c(50, 68, 76),
				contrast = 0.14,
				saturation = -0.16,
				tint = c(232, 248, 240),
			},
		},
	},
	-- once in a run the storm has a hole, and it is an ordinary afternoon
	day = {
		sky = {
			zenith = c(92, 156, 218),
			mid = c(158, 204, 236),
			horizon = c(232, 240, 236),
			ground = c(182, 198, 178),
			stars = 0,
			clouds = 0.36,
			cloudLight = c(255, 253, 246),
			cloudDark = c(208, 222, 236),
			glowAt = v3(-0.5, 0.2, -0.4),
			glow = c(255, 246, 214),
			seed = 47,
		},
		light = {
			sun = v3(-0.56, 0.78, -0.3).Unit,
			clock = 12,
			latitude = 24,
			moon = 3,
			moonColor = c(255, 243, 218),
			ambient = c(122, 124, 136),
			outdoor = c(146, 156, 176),
			exposure = 0.08,
			density = 0.2,
			haze = 0.4,
			air = c(200, 222, 236),
			decay = c(176, 204, 228),
			mist = c(234, 242, 246),
			contrast = 0.07,
			saturation = 0.1,
			tint = c(255, 253, 248),
			bloom = 0.28,
			shine = 0.4,
			storm = {
				sun = v3(-0.5, 0.8, 0.3).Unit,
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
	},
	style = function(before: string)
		return { sharp = 0.0046, steep = 0.135, climb = if before == "LOW" then 34 else 0 }
	end,
	rain = c(190, 214, 206),
	moon = { dir = v3(-1, 0.3, -0.3), size = 0 },
	road = ROAD,
	post = c(120, 80, 66),
	dress = function()
		return worn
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
		worn = Weave.stone()
		field, leaf = Weave.meadow(), Weave.leaves()
		local jobs: { () -> () } = {}
		local function job(f: () -> ())
			table.insert(jobs, f)
		end
		job(function()
			Lane.pieces(finish, table.move(ROAD, 4, #ROAD - 3, 1, {}), 1.6, { smooth = 80, of = "matt" })
			Carve.dress(finish("walk1", walk(3), { smooth = 30, uv = 15 }), Weave.stone())
			for i = 0, FIELD / STEP - 1 do
				Carve.dress(finish("garden" .. i, garden(i), { smooth = 60, of = "matt" }, 240), field)
				Carve.dress(finish("banks" .. i, banks(i), { smooth = 60, of = "matt" }, 240), field)
			end
			for i = 0, FIELD / STEP / 2 - 1 do
				Carve.dress(finish("meadow" .. i, meadow(i), { smooth = 60, of = "matt" }, 420), field)
			end
		end)
		for i = 1, math.min(2, #Street.ALL) do
			local make = Street.ALL[i]
			job(function()
				local h = make()
				local name = "home" .. i
				homes[name] = { wide = h.wide, hinges = h.hinges }
				if #h.b.f // 3 > 14000 then
					local one, two = Carve.halves(h.b)
					finish(name, one)
					finish(name .. "More", two)
				else
					finish(name, h.b)
				end
				finish(name .. "Lit", h.lit, NEON)
				finish(name .. "Dusk", h.dusk, NEON)
			end)
		end
		job(function()
			local b, g = Homes.lampPost()
			finish("post", b)
			finish("postLit", g, NEON)
		end)
		job(function()
			Carve.dress(finish("tree1", Green.tree(1, Green.LEAVES[1], false), LEAF), leaf)
			finish("border1", Green.border(5, "white"))
		end)
		-- Title camera neighbourhood (seed 14, d = 480): apple/autumn trees, stone wall + fences,
		-- rolling hills with houses, cat on the wall, orchard ladder, flowers, and fallen leaves.
		for i = 2, 4 do
			job(function()
				Carve.dress(finish("tree" .. i, Green.tree(i, Green.LEAVES[i], i == 4), LEAF), leaf)
				if i <= 3 then
					finish("border" .. i, Green.border(i * 5, ({ "white", "wall", "brown", "hedge" })[i]))
				end
			end)
		end
		for i = 1, 3 do
			job(function()
				Carve.dress(finish("lime" .. i, Scenes.lime(i, Green.LEAVES[({ 2, 1, 4 })[i]]), LEAF, 200), leaf)
			end)
		end
		for i = 1, 4 do
			job(function()
				finish("field" .. i, Green.field(i, FLOWERS[i]), { smooth = 0 })
				finish("verge" .. i, Green.verge(i * 3, i == 4))
			end)
		end
		for i, o in KNOLLS do
			job(function()
				local b, g, wood = Green.knoll(o)
				Carve.dress(finish("knoll" .. i, b, { smooth = 50, of = "matt", uv = FIELD / 2 }, 330), field)
				finish("knoll" .. i .. "Wood", wood, LEAF, 330)
				finish("knoll" .. i .. "Lit", g, NEON, 330)
			end)
		end
		job(function()
			finish("ladder", Scenes.ladder())
			finish("leaves1", Green.leaves(1), { smooth = 0 })
			finish("leaves2", Green.leaves(2), { smooth = 0 })
			for i = 1, 3 do
				local k, e = Homes.cat(i)
				finish("cat" .. i, k, { smooth = 60 })
				finish("cat" .. i .. "Lit", e, { material = Enum.Material.Neon, color = c(140, 132, 74) })
			end
		end)
		job(function()
			local ground = Mesh.new()
			local n, half = 8, 1020
			local ids: { { number } } = {}
			for i = 0, n do
				ids[i] = {}
				for j = 0, n do
					ids[i][j] = ground:vert(v3((i / n * 2 - 1) * half, 0, (j / n * 2 - 1) * half), c(214, 214, 206))
				end
			end
			for i = 0, n - 1 do
				for j = 0, n - 1 do
					Carve.face(ground, ids[i][j], ids[i][j + 1], ids[i + 1][j + 1], ids[i + 1][j], Vector3.yAxis)
				end
			end
			Carve.dress(
				finish("land", ground, { smooth = 180, uv = LAND, of = "turf" }),
				Weave.land(Valley.CLOTH, c(96, 112, 62))
			)
		end)
		Types.all(jobs)
	end,
	loadMore = function()
		local jobs: { () -> () } = {}
		local function job(f: () -> ())
			table.insert(jobs, f)
		end
		job(function()
			finish("walk2", walk(8))
			for i = 1, 2 do
				local rim, water = hole(i)
				finish("hole" .. i, rim)
				finish("pool" .. i, water, { color = c(255, 214, 150), reflectance = 0.45 })
			end
		end)
		for i = 3, #Street.ALL do
			local make = Street.ALL[i]
			job(function()
				local h = make()
				local name = "home" .. i
				homes[name] = { wide = h.wide, hinges = h.hinges }
				if #h.b.f // 3 > 14000 then
					local one, two = Carve.halves(h.b)
					finish(name, one)
					finish(name .. "More", two)
				else
					finish(name, h.b)
				end
				finish(name .. "Lit", h.lit, NEON)
				finish(name .. "Dusk", h.dusk, NEON)
			end)
		end
		job(function()
			finish("shutter", House.shutter())
			finish("arch", Scenes.arch(42, 17, 17, -9, 3), { smooth = 20 }, 420)
			finish("portal", Scenes.portal(), { smooth = 20 }, 420)
			finish("span", Scenes.arch(34, 14, 20, -110, 5), { smooth = 20 }, 420)
			local l, g = Scenes.lighter()
			finish("lighter", l, { smooth = 40 })
			finish("lighterLit", g, NEON)
		end)
		job(function()
			local b, g = Scenes.mill()
			finish("mill", b, nil, 260)
			finish("millLit", g, NEON, 260)
			finish("bigSails", Scenes.sails(), nil, 260)
			local o, l = Scenes.oak()
			Carve.dress(finish("oak", o, LEAF, 220), leaf)
			finish("oakLit", l, NEON, 220)
			finish("paving", Scenes.paving(), nil, 200)
		end)
		job(function()
			local b, w, g = Scenes.pond()
			finish("pond", b, { smooth = 40 })
			finish("pondWater", w, { color = c(236, 196, 160), reflectance = 0.62 })
			finish("pondLit", g, NEON)
			finish("crates1", Scenes.crates(1), { smooth = 40 })
			finish("crates2", Scenes.crates(2), { smooth = 40 })
			finish("cart", Scenes.cart(), { smooth = 40 })
			finish("scooter", Scenes.scooter())
			finish("chalk1", Scenes.chalk(1), { smooth = 0 })
			finish("chalk2", Scenes.chalk(2), { smooth = 0 })
		end)
		for i = 0, Far.SECTORS - 1 do
			job(function()
				finish("ring" .. i, Far.ring(i, RIDGES), { smooth = 60 }, 900)
			end)
		end
		job(function()
			local b, g, d, h = Far.bell()
			Carve.dress(finish("bellHill", h, { of = "matt", uv = FIELD }), field)
			finish("bell", b)
			finish("bellLit", g, NEON)
			finish("bellDusk", d, NEON)
		end)
		job(function()
			finish("letterbox", letterbox())
			finish("churns", churns())
			finish("bench", bench())
			finish("birds", birds(), nil, 300)
		end)
		job(function()
			finish("border4", Green.border(20, "hedge"))
			finish("sheep1", Green.sheep(1), { smooth = 60 })
			finish("sheep2", Green.sheep(2), { smooth = 60 })
		end)
		job(function()
			Carve.dress(finish("poplar1", Green.poplar(1, Green.LEAVES[2]), LEAF, 200), leaf)
			Carve.dress(finish("poplar2", Green.poplar(2, Green.LEAVES[4]), LEAF, 200), leaf)
			Carve.dress(finish("bush1", Green.bush(1, c(120, 142, 66), c(230, 92, 80)), LEAF), leaf)
			Carve.dress(finish("bush2", Green.bush(2, c(150, 156, 72), c(250, 226, 160)), LEAF), leaf)
		end)
		job(function()
			for i = 1, 3 do
				finish("wash" .. i, Homes.washing(i))
			end
		end)
		for i = 1, 5 do
			job(function()
				local b, g = Valley.quilt(i * 11, -CELL / 2, CELL / 2, 3, 1 + i % 2)
				-- 60: twice in one piece of the valley, so that it runs on
				Carve.dress(finish("quilt" .. i, b, { smooth = 60, of = "matt", uv = Valley.TILE / 2 }, 520), field)
				finish("quilt" .. i .. "Lit", g, NEON, 520)
			end)
		end
		job(function()
			local water, bank = Valley.river()
			finish("river", water, { smooth = 180, color = c(255, 206, 128), reflectance = 0.6 }, 420)
			Carve.dress(finish("shore", bank, { smooth = 60, of = "matt", uv = Valley.TILE / 2 }, 420), field)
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
			ahead = 620,
			behind = 240,
			slot = function(t)
				t.put(kit[Lane.name(t.i)], CFrame.identity, nil, nil, { ground = true })
				t.put(kit["walk" .. t.rng:NextInteger(1, 2)], CFrame.identity, nil, nil, { ground = true })
				local s = if t.i % 2 == 0 then 1 else -1
				t.put(
					kit["leaves" .. t.rng:NextInteger(1, 2)],
					cf(s * 12.8, -1.74, 0) * ang(0, if s > 0 then 0 else pi, -0.02),
					nil,
					nil,
					{ ground = true }
				)
			end,
		},
		{
			every = STEP,
			ahead = 900,
			behind = 300,
			slot = function(t)
				local n = t.i % (FIELD / STEP)
				t.put(kit["banks" .. n], CFrame.identity, nil, nil, { ground = true })
				t.put(kit["garden" .. n], CFrame.identity, nil, nil, { ground = true, bank = STEP })
			end,
		},
		{
			every = STEP * 2,
			ahead = 900,
			behind = 420,
			slot = function(t)
				if t.calm then
					t.put(kit["meadow" .. t.i % (FIELD / STEP / 2)], CFrame.identity, nil, nil, { ground = true })
				end
			end,
		},
		{
			every = Valley.TILE,
			ahead = 1400,
			behind = 560,
			slot = function(t)
				local o: Types.Options = { ground = true, axis = true }
				t.put(kit.river, cf(RIVER, Valley.FLOOR + 0.6, 0), v3(1, 1, 1.35), nil, o)
				t.put(kit.shore, cf(RIVER, Valley.FLOOR + 0.6, 0), v3(1, 1, 1.35), nil, o)
				fields(t)
			end,
		},
		{
			-- hills behind everything, on both sides
			every = 260,
			far = true,
			ahead = 1500,
			behind = 700,
			slot = function(t)
				local o: Types.Options = { ground = true, axis = true }
				local k = t.rng:NextInteger(1, 3)
				local size = t.rng:NextNumber(1.9, 2.7)
				local at = cf(t.rng:NextNumber(500, 640), LOW - 12, t.rng:NextNumber(-60, 60))
				for _, part in { "", "Wood" } do
					t.put(kit["knoll" .. k .. part], at, size, c(232, 212, 226), o)
				end
				if math.abs(t.near) > 420 then
					k = t.rng:NextInteger(1, 3)
					at = cf(-t.rng:NextNumber(860, 1000), Valley.FLOOR - 6, t.rng:NextNumber(-60, 60)) * ang(0, pi, 0)
					for _, part in { "", "Wood" } do
						t.put(kit["knoll" .. k .. part], at, size * 0.9, c(236, 206, 212), o)
					end
				end
			end,
		},
		{
			-- the hill above the houses
			every = 118,
			ahead = 760,
			behind = 300,
			slot = function(t)
				-- the railway has a hill of its own
				local i = math.round(t.s / THEME)
				for q = i - 1, i + 1 do
					if math.abs(t.s - q * THEME) < 200 and bridge(t, q) then
						return
					end
				end
				local k = t.i % 3 + 1
				local at = cf(154 + t.rng:NextNumber(-6, 18), LOW - 1, 0)
				local o: Types.Options = { wide = 78 }
				if t.put(kit["knoll" .. k], at, nil, nil, o) then
					t.put(kit["knoll" .. k .. "Lit"], at, nil, nil, o)
					t.put(kit["knoll" .. k .. "Wood"], at, nil, nil, o)
				end
			end,
		},
		{
			-- what the road leads past
			every = THEME,
			ahead = 760,
			behind = 240,
			slot = program,
		},
		{
			-- what stands between the pavement and the gardens, and along the edge of the valley
			every = 24,
			ahead = 460,
			behind = 100,
			slot = edge,
		},
		{
			every = 78,
			ahead = 560,
			behind = 220,
			slot = slope,
		},
		{
			every = 72,
			ahead = 560,
			behind = 160,
			slot = pavement,
		},
		{
			-- a cat sits on the wall and watches the bus go by. It used to slide along beside it, sitting
			every = 168,
			ahead = 260,
			behind = 110,
			slot = function(t)
				local k = t.rng:NextInteger(1, 3)
				-- between two gates of the wall (Green.wall capstones sit at LOW + 2.915 = 0.815)
				local at, first = cf(-17.4, 0.80, 0) * ang(0, -1.9 + t.rng:NextNumber(-0.3, 0.3), 0), t.s + 18
				-- where the bus stops, or a hall stands across the road, there is no wall to sit on
				for _, p in t.path.pieces do
					for _, e in { p.from, p.from + p.length } do
						if e > first - 60 and e < first + 160 then
							return
						end
					end
				end
				if t.put(kit["cat" .. k], at, 0.72, nil, { wide = 1, along = 18, slope = true }) then
					t.put(kit["cat" .. k .. "Lit"], at, 0.72, nil, { wide = 1, along = 18, slope = true })
				end
			end,
		},
		{
			every = 840,
			ahead = 1300,
			behind = 420,
			slot = function(t)
				local phase = t.rng:NextNumber(0, 6)
				t.put(kit.birds, cf(-90, 58, 0), 0.8, nil, {
					ground = true,
					axis = true,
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
		-- the ground under everything is painted with fields too, and lies on the map: it is moved on by whole repeats of its picture
		local painted: MeshPart? = kit.land
		local sheet: BasePart
		if painted then
			sheet = painted:Clone()
		else
			sheet = Carve.part(folder, v3(2048, 0.1, 2048), CFrame.identity, tone(Green.GRASS, 0.86))
		end
		sheet.CastShadow = false
		sheet.Name = "Valley"
		sheet.Parent = folder
		local rings: { MeshPart } = {}
		for i = 0, Far.SECTORS - 1 do
			local t = kit["ring" .. i]
			if t then
				local p = t:Clone()
				p.CastShadow = false
				p.Parent = folder
				table.insert(rings, p)
			end
		end
		local tower: { MeshPart } = {}
		for _, name in { "bellHill", "bell", "bellLit", "bellDusk" } do
			local t = kit[name]
			if t then
				local p = t:Clone()
				p.CastShadow = false
				p.Parent = folder
				table.insert(tower, p)
			end
		end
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
		local faded, glow = -1, -1
		return {
			folder = folder,
			step = function(frame: CFrame, _: number, _: number, _: number, axis: CFrame)
				local still = cf(0, axis.Y, 0) * axis.Rotation
				sun.CFrame = cf(still * (SUN * 1700))
				local map = frame:Inverse()
				local at0 = map.Position
				local x, z = math.round(at0.X / LAND) * LAND, math.round(at0.Z / LAND) * LAND
				local put0 = frame * v3(x, at0.Y, z)
				local ahead0 = frame.LookVector
				sheet.CFrame = cf(put0.X, axis.Y + Valley.FLOOR - 3, put0.Z)
					* ang(0, math.atan2(-ahead0.X, -ahead0.Z), 0)
				for _, p in rings do
					p.CFrame = still * cf(p:GetAttribute("Offset") :: Vector3)
				end
				-- so far away that it goes along with the bus. After the low streets it stands straight ahead
				local at = still
					* (
						if Look.late > 0
							then cf(-90, -34, -700) * ang(0, 0.13, 0)
							else cf(-430, -52, -880) * ang(0, 0.45, 0)
					)
				for _, p in tower do
					p.CFrame = at * cf(p:GetAttribute("Offset") :: Vector3)
				end
				local f = math.floor(clamp(math.max(Look.gloom * 1.7, Look.late), 0, 1) * 40) / 40
				if f ~= faded then
					faded = f
					image.ImageTransparency = f
				end
				local g = clamp((math.max(Look.gloom, Look.late) - 0.25) * 3, 0, 1)
				if math.abs(g - glow) > 0.02 then
					glow = g
					if tower[4] then
						tower[4].Transparency = 1 - g
					end
				end
			end,
		}
	end,
}

return land
