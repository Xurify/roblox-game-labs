--!strict
--!native
--[[ Houses: the tall ones on the wrong side of town. One window wide, three floors high, doors as high as two children, and they
bow over the street like people who want to see who is coming. Every one has a reason: a hatter, somebody who mends clocks,
somebody who wants no visitors, one very tall child in a family of short ones.
A house is modelled with its front in the plane z = 0, looking towards +Z, standing on y = 0. Skins: brick (painted with a
picture), trim, and what glows. ]]
local Kit = script.Parent.Parent.Kit
local Mesh = require(Kit.Mesh)
local Carve = require(Kit.Carve)
local House = require(Kit.House)

local Houses = {}
local v3, cf, ang, v2 = Vector3.new, CFrame.new, CFrame.Angles, Vector2.new
local c = Color3.fromRGB
local pi, cos, sin, clamp = math.pi, math.cos, math.sin, math.clamp
local WHITE = Color3.new(1, 1, 1)
local tone, card = House.tone, House.card
type B = Carve.Builder

export type Tall = { wall: B, b: B, lit: B, wide: number, warp: (Vector3) -> Vector3 }
local STONE, WOOD, IRON = c(158, 156, 184), c(70, 60, 82), c(38, 40, 62)
local PANE_LOW, PANE_HIGH = c(24, 28, 54), c(112, 120, 168) -- the last of the sky stands in the glass
Houses.STONE, Houses.WOOD, Houses.IRON = STONE, WOOD, IRON

type Plan = {
	seed: number,
	wide: number,
	high: number, -- to the eaves
	rise: number, -- of the roof
	lean: number, -- how far it bows over the street, 50 up
	tip: number, -- to the side
	brick: Color3,
	roof: Color3,
	hip: boolean?, -- a roof like a hat instead of a gable
}

-- the four walls, cut across often enough to bow
local function shell(b: B, w: number, d: number, high: number, col: Color3)
	local n = 11
	local corner = { v3(-w / 2, 0, 0), v3(w / 2, 0, 0), v3(w / 2, 0, -d), v3(-w / 2, 0, -d) }
	local out = { v3(0, 0, 1), v3(1, 0, 0), v3(0, 0, -1), v3(-1, 0, 0) }
	for s = 1, 4 do
		local p, q = corner[s], corner[s % 4 + 1]
		local row: { { number } } = {}
		for i = 0, n do
			local y = i / n * high
			local k = 0.8 + 0.3 * (i / n) -- a darker foot, but never black: that is what stands beside the bus
			row[i] = { b:vert(p + v3(0, y, 0), tone(col, k)), b:vert(q + v3(0, y, 0), tone(col, k * 0.97)) }
		end
		for i = 0, n - 1 do
			Carve.face(b, row[i][1], row[i][2], row[i + 1][2], row[i + 1][1], out[s])
		end
	end
end

-- slates in rows, one quad each, every row a little proud of the next
local function slates(
	b: B,
	a: Vector3,
	e: Vector3,
	topA: Vector3,
	topE: Vector3,
	col: Color3,
	rng: Random,
	rows: number
)
	local up = ((topA + topE) / 2 - (a + e) / 2).Unit
	local along = (e - a).Unit
	local out = along:Cross(up).Unit
	if out.Y < 0 then
		out = -out
	end
	for i = 0, rows - 1 do
		local y0, y1 = i / rows, (i + 1.35) / rows
		y1 = math.min(y1, 1)
		local p0, p1 = a:Lerp(topA, y0), e:Lerp(topE, y0)
		local q0, q1 = a:Lerp(topA, y1), e:Lerp(topE, y1)
		local n = math.max(2, math.floor((p1 - p0).Magnitude / 1.7 + 0.5))
		for k = 0, n - 1 do
			local s0, s1 = k / n + (i % 2) * 0.012, (k + 0.95) / n
			local drop = up * -rng:NextNumber(0, 0.28)
			local shade = tone(col, rng:NextNumber(0.74, 1.16))
			local lift = out * (0.34 + rng:NextNumber(0, 0.1))
			local w, x = p0:Lerp(p1, s0) + drop + lift, p0:Lerp(p1, s1) + drop + lift
			local y, z = q0:Lerp(q1, s1) + out * 0.04, q0:Lerp(q1, s0) + out * 0.04
			Carve.face(
				b,
				b:vert(w, shade),
				b:vert(x, shade),
				b:vert(y, tone(shade, 0.86)),
				b:vert(z, tone(shade, 0.86)),
				out
			)
			-- its thickness, seen from below
			Carve.face(
				b,
				b:vert(w, tone(shade, 0.5)),
				b:vert(x, tone(shade, 0.5)),
				b:vert(x - lift, tone(shade, 0.4)),
				b:vert(w - lift, tone(shade, 0.4)),
				-up
			)
		end
	end
end

local DEEP = 13
local function start(o: Plan): Tall
	local wall, b, lit = Mesh.new(), Mesh.new(), Mesh.new()
	local rng = Random.new(o.seed)
	local w, high = o.wide, o.high
	shell(wall, w, DEEP, high, o.brick)
	b:box(v3(w + 0.8, 1.6, 0.9), 0.2, cf(0, 0.8, 0.1), tone(STONE, 0.72))
	for i = 1, 3 do
		local y = i * (high - 1) / 3 + (if i == 3 then 0.6 else 0)
		b:box(v3(w + 0.7, 0.7, 0.8), 0.12, cf(0, y, 0.1), tone(STONE, 0.86))
	end
	-- corner stones, long and short
	for i = 0, math.floor(high / 2.4) - 1 do
		for _, s in { -1, 1 } do
			local l = if i % 2 == 0 then 1.7 else 1.1
			b:box(
				v3(l, 1.8, 0.34),
				0.05,
				cf(s * (w / 2 - l / 2 + 0.12), 2.4 + i * 2.4, 0.1),
				tone(STONE, 0.66 + rng:NextNumber(0, 0.2))
			)
		end
	end
	local over = 1.5
	local top = high + o.rise
	if o.hip then
		-- a hat: four slopes that swing up to a point
		local r0, r1 = w / 2 + over, 0.35
		for q = 0, 3 do
			local prev: { Vector3 }? = nil
			for i = 0, 5 do
				local t = i / 5
				local r = r1 + (r0 - r1) * (1 - t) ^ 1.7
				local z = r1 + (DEEP / 2 + over - r1) * (1 - t) ^ 1.7
				local y = high + o.rise * t
				local at = {
					v3(-r, y, z - DEEP / 2),
					v3(r, y, z - DEEP / 2),
					v3(r, y, -z - DEEP / 2),
					v3(-r, y, -z - DEEP / 2),
				}
				local e = { at[q % 4 + 1], at[(q + 1) % 4 + 1] }
				if prev then
					slates(b, prev[1], prev[2], e[1], e[2], tone(o.roof, 0.9 + t * 0.2), rng, 2)
				end
				prev = e
			end
		end
		b:lathe(
			{ v2(0.5, 0), v2(0.7, 0.8), v2(0.2, 1.6), v2(0.16, 4.4), v2(0, 5) },
			6,
			cf(0, top - 0.6, -DEEP / 2),
			IRON
		)
	else
		-- a steep gable towards the street
		for _, s in { -1, 1 } do
			slates(
				b,
				v3(s * (w / 2 + over), high - 1.4, 1.5),
				v3(s * (w / 2 + over), high - 1.4, -DEEP - 0.6),
				v3(0, top, 1.5),
				v3(0, top, -DEEP - 0.6),
				o.roof,
				rng,
				9
			)
			for _, z in { 0, -DEEP } do
				Carve.tri(
					wall,
					wall:vert(v3(-w / 2, high, z), tone(o.brick, 1.08)),
					wall:vert(v3(w / 2, high, z), tone(o.brick, 1.08)),
					wall:vert(v3(0, top - 0.6, z), tone(o.brick, 1.14)),
					v3(0, 0, if z == 0 then 1 else -1)
				)
			end
			-- a cut board along the edge
			local a, e = v3(s * (w / 2 + over), high - 1.7, 1.7), v3(0, top - 0.2, 1.7)
			for k = 0, 6 do
				local p = a:Lerp(e, (k + 0.5) / 7)
				b:box(
					v3((e - a).Magnitude / 7 + 0.1, 1, 0.3),
					0.05,
					CFrame.fromMatrix(p, (e - a).Unit, (v3(0, 0, 1):Cross((e - a).Unit)).Unit),
					tone(WOOD, 1.1 + (k % 2) * 0.14)
				)
			end
		end
		b:box(v3(0.7, 0.5, DEEP + 2.4), 0.05, cf(0, top + 0.1, -DEEP / 2), tone(o.roof, 0.8))
		b:lathe({ v2(0.3, 0), v2(0.44, 0.7), v2(0.14, 1.3), v2(0, 4) }, 6, cf(0, top, 1.5), IRON)
	end
	local seed = o.seed * 1.7
	local function warp(p: Vector3): Vector3
		local t = clamp(p.Y / 50, 0, 1.6)
		return p
			+ v3(
				o.tip * t * t * 6 + sin(p.Y * 0.13 + seed) * 0.7 * t,
				sin(p.X * 0.35 + seed) * 0.3 * t,
				o.lean * t ^ 1.7 + sin(p.Y * 0.21 + seed * 2) * 0.24 * t
			)
	end
	return { wall = wall, b = b, lit = lit, wide = w, warp = warp }
end

-- the light of a window on the wet stones before it: warm at the wall, and gone before the kerb
local STONES, WARM = c(112, 110, 142), c(238, 176, 118)
local function spill(h: Tall, x: number, w: number, glow: number)
	local b = h.b
	local rows: { { number } } = {}
	for i = 0, 3 do
		local t = i / 3
		rows[i + 1] = {}
		for k, u in { -1, -0.55, 0.55, 1 } do
			local soft = (if math.abs(u) == 1 then 0 else 1) * (1 - t) ^ 1.4
			rows[i + 1][k] = b:vert(
				v3(x + u * w * (0.56 + t * 0.4), 0.2 - 0.03 * t, 0.95 + t * 4.6),
				STONES:Lerp(WARM, soft * clamp(glow * 1.1, 0, 0.8))
			)
		end
	end
	for i = 1, 3 do
		for k = 1, 3 do
			Carve.face(b, rows[i][k], rows[i][k + 1], rows[i + 1][k + 1], rows[i + 1][k], Vector3.yAxis)
		end
	end
end

type Win = { w: number?, h: number?, glow: number?, shut: Color3?, arch: boolean?, bars: number? }
-- a tall thin window. glow: how bright, nil = nobody home
local function window(h: Tall, x: number, y: number, o: Win?)
	local q: Win = o or {}
	local w, tall = q.w or 2.7, q.h or 6.4
	local b = h.b
	local at = cf(x, y, 0.06)
	b:box(v3(w + 0.8, tall + 0.7, 0.36), 0.05, at, tone(STONE, 0.74))
	card(b, at * cf(0, 0, 0.2), w, tall, PANE_LOW, PANE_HIGH)
	local glow = q.glow
	if glow then
		card(h.lit, at * cf(0, 0, 0.23), w, tall, tone(WHITE, glow), tone(WHITE, glow * 0.62))
		if y < 8 then
			spill(h, x, w, glow)
		end
	end
	for i = 1, q.bars or 1 do
		b:box(v3(0.16, tall, 0.16), 0.02, at * cf((i / ((q.bars or 1) + 1) - 0.5) * w, 0, 0.28), WOOD)
	end
	for _, k in { 0.18, -0.16 } do
		b:box(v3(w, 0.16, 0.16), 0.02, at * cf(0, tall * k, 0.28), WOOD)
	end
	-- a brow of stone, a little too heavy, and a sill
	for i = -2, 2 do
		b:box(
			v3(w * 0.26, 1.1 - math.abs(i) * 0.1, 0.6),
			0.05,
			at * cf(i * w * 0.25, tall / 2 + 0.75 - i * i * 0.09, 0.18) * ang(0, 0, -i * 0.12),
			tone(STONE, 0.9 + (i % 2) * 0.12)
		)
	end
	b:box(v3(w + 1.3, 0.4, 1), 0.05, at * cf(0, -tall / 2 - 0.45, 0.3), STONE)
	local shut = q.shut
	if shut then
		for _, s in { -1, 1 } do
			local p = at * cf(s * (w / 4 + 0.05), 0, 0.42)
			b:box(v3(w / 2 + 0.1, tall + 0.3, 0.2), 0.03, p, shut)
			for i = 0, 5 do
				b:box(v3(w / 2 - 0.4, 0.34, 0.12), 0.02, p * cf(0, (i - 2.5) * tall / 6.6, 0.13), tone(shut, 0.7))
			end
		end
		b:box(v3(w + 1, 0.5, 0.24), 0.04, at * cf(0, 0.4, 0.68), tone(WOOD, 1.2))
	end
end

-- a door as high as two children, its handle where a child can reach it
local function door(h: Tall, x: number, w: number, col: Color3, tall: number?)
	local b = h.b
	local high = tall or 9
	local at = cf(x, 0.5, 0.1)
	b:box(v3(w + 1.2, high + 0.7, 0.5), 0.1, at * cf(0, high / 2, 0), tone(STONE, 0.84))
	b:box(v3(w, high, 0.4), 0.05, at * cf(0, high / 2, 0.14), col)
	for i = 0, 1 do
		for _, y in { 0.2, 0.52, 0.82 } do
			local p = at * cf((i - 0.5) * w * 0.46, high * y, 0.36)
			b:box(v3(w * 0.34, high * 0.22, 0.12), 0.04, p, tone(col, 0.7))
			b:box(v3(w * 0.24, high * 0.17, 0.1), 0.03, p * cf(0, 0, 0.06), tone(col, 1.14))
		end
	end
	-- a pointed hood
	for _, s in { -1, 1 } do
		b:box(
			v3(w * 0.72, 0.4, 2),
			0.05,
			at * cf(s * w * 0.3, high + 1.3, 0.8) * ang(0, 0, -s * 0.72),
			tone(WOOD, 1.15)
		)
	end
	b:blob(Vector3.one * 0.46, 1, at * cf(w * 0.34, 1.9, 0.56), c(214, 176, 104))
	b:box(v3(1.1, 0.22, 0.1), 0.02, at * cf(-w * 0.1, 1.5, 0.4), c(172, 140, 90))
	b:box(v3(w + 1.8, 0.5, 1.7), 0.08, at * cf(0, -0.25, 0.9), STONE)
end

-- a chimney that has grown too long and cannot stand straight
local function chimney(h: Tall, at: Vector3, long: number, bow: number)
	local b = h.b
	local path = Mesh.curve(
		{ at, at + v3(bow * 0.1, long * 0.4, 0), at + v3(bow * 0.55, long * 0.75, 0.4), at + v3(bow, long, 0) },
		4
	)
	b:tube(path, function(t)
		return 1.15 - t * 0.25
	end, 6, c(96, 88, 114))
	for i = 2, #path - 1, 3 do
		b:lathe({ v2(1.24, -0.2), v2(1.3, 0), v2(1.24, 0.2) }, 6, cf(path[i]), c(74, 68, 96))
	end
	local top = cf(path[#path]) * ang(0, 0, -bow * 0.03)
	b:lathe(
		{ v2(1, -0.2), v2(1.5, 0.1), v2(1.4, 0.6), v2(0.8, 0.7), v2(0.7, 2.2), v2(0.95, 2.4), v2(0, 2.3) },
		7,
		top,
		c(120, 104, 120)
	)
end

local function finish(h: Tall): Tall
	for _, b in { h.wall, h.b, h.lit } do
		Carve.warp(b, h.warp)
	end
	h.b:paint(function(p, col)
		return tone(col, 0.86 + 0.2 * clamp(p.Y / 30, 0, 1))
	end)
	return h
end

local function iron(h: Tall, y: number, x: number, long: number)
	h.b:tube({ v3(x, y, 0.2), v3(x, y + 0.5, long * 0.5), v3(x, y, long) }, 0.14, 5, IRON)
	h.b:tube({ v3(x, y - 2, 0.2), v3(x, y - 0.4, long * 0.4), v3(x, y + 0.3, long * 0.5) }, 0.1, 5, IRON)
end

local HATS = { "top", "bowler", "cone", "cap", "bonnet", "top", "beret", "straw", "bowler" }
local TINTS = {
	c(60, 52, 78),
	c(122, 78, 84),
	c(84, 96, 140),
	c(166, 140, 96),
	c(198, 178, 190),
	c(92, 76, 112),
	c(74, 92, 104),
	c(214, 188, 132),
	c(52, 56, 84),
}
-- a wooden head without a face, and what it wears
function Houses.head(b: B, at: CFrame, i: number)
	local kind, col = HATS[(i - 1) % 9 + 1], TINTS[(i - 1) % 9 + 1]
	b:lathe({ v2(0.5, 0), v2(0.18, 0.2), v2(0.16, 0.6), v2(0, 0.7) }, 7, at, WOOD)
	b:blob(v3(0.95, 1.25, 1), 2, at * cf(0, 1.15, 0), c(196, 164, 142))
	local top = at * cf(0, 1.45, 0) * ang(0, 0, sin(i * 2.3) * 0.16)
	if kind == "top" then
		b:lathe({ v2(0.95, 0), v2(0.95, 0.1), v2(0.56, 0.14), v2(0.62, 1.2), v2(0, 1.24) }, 12, top, col)
	elseif kind == "bowler" then
		b:lathe(
			{ v2(0.86, 0.06), v2(0.84, 0.14), v2(0.56, 0.12), v2(0.54, 0.46), v2(0.3, 0.7), v2(0, 0.74) },
			12,
			top,
			col
		)
	elseif kind == "cone" then
		b:lathe({ v2(1, 0), v2(0.6, 0.16), v2(0.2, 1.2), v2(0, 1.6) }, 10, top, col)
	elseif kind == "cap" then
		b:blob(v3(1.15, 0.7, 1.15), 1, top * cf(0, 0.22, 0), col)
		b:box(v3(0.8, 0.08, 0.6), 0.03, top * cf(0, 0.08, 0.66), tone(col, 0.7))
	elseif kind == "bonnet" then
		b:blob(v3(1.35, 1.2, 0.9), 1, top * cf(0, 0, -0.18), col)
	elseif kind == "beret" then
		b:blob(v3(1.5, 0.5, 1.4), 1, top * cf(0.18, 0.24, 0), col)
	else
		b:lathe({ v2(1.2, 0), v2(1.18, 0.08), v2(0.56, 0.14), v2(0.5, 0.6), v2(0, 0.66) }, 14, top, col)
	end
end
-- where the nine of them stand in the hatter's window
function Houses.shelf(i: number): CFrame
	return cf(-1.9 + ((i - 1) % 3) * 1.9, 2.3 + ((i - 1) // 3) * 2.75, -0.55)
end

local function hatter(): Tall
	local h = start({
		seed = 3,
		wide = 13.4,
		high = 38,
		rise = 13,
		lean = 9.5,
		tip = 0.1,
		brick = c(118, 100, 126),
		roof = c(62, 60, 96),
		hip = true,
	})
	local b, lit = h.b, h.lit
	-- a shop window like a stage: dim light behind the shelves
	b:box(v3(7.4, 9.6, 0.8), 0.12, cf(-2.4 + 2.4, 5.8, -0.2), WOOD)
	card(lit, cf(0, 6.1, 0.24), 6.4, 8.2, tone(WHITE, 0.62), tone(WHITE, 0.3))
	spill(h, 0, 6.4, 0.7)
	for i = 0, 3 do
		b:box(v3(6.8, 0.2, 1.2), 0.03, cf(0, 1.7 + i * 2.75, 0.7), tone(WOOD, 1.3))
	end
	for _, x in { -3.5, 3.5 } do
		b:box(v3(0.5, 9.2, 1.5), 0.08, cf(x, 5.9, 0.6), tone(WOOD, 1.2))
	end
	b:box(v3(8.6, 1, 2), 0.14, cf(0, 11, 0.8), tone(WOOD, 1.35))
	b:box(v3(8.2, 1.3, 1.6), 0.12, cf(0, 0.8, 0.7), WOOD)
	-- the door is beside it, so narrow that you go in sideways
	door(h, 5.1, 1.5, c(56, 66, 100))
	window(h, -3, 19.4, { w = 2.4 })
	window(h, 3, 19.4, { w = 2.4 })
	window(h, 0, 31.6, { w = 2.6, h = 6, glow = 0.5 })
	-- his sign
	iron(h, 16.4, -4.6, 4)
	b:lathe(
		{ v2(2, 0), v2(2.05, 0.24), v2(1.16, 0.34), v2(1.3, 2.7), v2(0, 2.8) },
		16,
		cf(-4.6, 12.6, 4.2) * ang(0.1, 0, 0.12),
		c(48, 44, 72)
	)
	b:lathe(
		{ v2(1.24, 0.36), v2(1.26, 0.9), v2(1.2, 0.9) },
		16,
		cf(-4.6, 12.6, 4.2) * ang(0.1, 0, 0.12),
		c(178, 122, 92)
	)
	chimney(h, v3(3, 42, -6), 12, 4)
	return finish(h)
end

-- who mends clocks and trusts none of them
local function clocks(): Tall
	local h = start({
		seed = 8,
		wide = 10.6,
		high = 41,
		rise = 17,
		lean = 11,
		tip = -0.2,
		brick = c(98, 106, 136),
		roof = c(76, 62, 94),
	})
	local b = h.b
	door(h, -2, 3.2, c(70, 58, 98))
	window(h, 3, 6.4, { w = 2, h = 4.6, glow = 0.66 })
	window(h, 0, 20)
	window(h, 0.4, 33)
	for i, q in
		{
			{ -3.4, 14.6, 1.7, 1 },
			{ 3.6, 13.4, 1.2, 4 },
			{ 3.7, 25.8, 1.6, 7.5 },
			{ -3.6, 27.4, 1.1, 10 },
			{ 0, 46.6, 2.5, 2.6 },
		}
	do
		local at = cf(q[1], q[2], 0.1) * ang(pi / 2, 0, 0)
		local r = q[3]
		b:lathe({ v2(r + 0.3, 0), v2(r + 0.3, 0.5), v2(r, 0.6), v2(0, 0.6) }, 18, at, c(150, 122, 92))
		b:lathe({ v2(r, 0.6), v2(r, 0.64), v2(0, 0.64) }, 18, at, c(214, 212, 226))
		local face = cf(q[1], q[2], 0.8)
		for k = 0, 3 do
			b:box(v3(0.14, r * 0.2, 0.06), 0.01, face * ang(0, 0, k * pi / 2) * cf(0, r * 0.82, 0), IRON)
		end
		b:box(v3(0.18, r * 0.8, 0.08), 0.02, face * ang(0, 0, q[4]) * cf(0, r * 0.34, 0), IRON)
		b:box(v3(0.24, r * 0.55, 0.08), 0.02, face * ang(0, 0, q[4] * 2.7 + i) * cf(0, r * 0.22, 0.02), IRON)
	end
	chimney(h, v3(-3, 48, -5), 14, -5)
	return finish(h)
end

-- who wants no visitors: no door below, only stairs that climb outside to a small one high up
local function stairs(): Tall
	local h = start({
		seed = 12,
		wide = 12,
		high = 39,
		rise = 15,
		lean = 8,
		tip = 0.24,
		brick = c(134, 116, 122),
		roof = c(58, 66, 98),
	})
	local b = h.b
	for i = 0, 15 do
		local at = cf(-5.4 + i * 0.62, 0.7 + i * 0.86, 1.7)
		b:box(v3(0.9, 0.3, 2.6), 0.04, at, tone(WOOD, 1.35 + (i % 2) * 0.12))
		if i % 2 == 0 then
			b:tube({ at.Position + v3(0, 0, 1.1), at.Position + v3(0, 3.2, 1.1) }, 0.08, 4, IRON)
		end
	end
	b:tube({ v3(-5.4, 3.8, 2.8), v3(4.2, 17, 2.8) }, 0.14, 5, IRON)
	b:tube({ v3(-5.8, 0.4, 2.8), v3(4, 13.8, 2.8) }, 0.24, 5, WOOD)
	b:box(v3(4.4, 0.4, 3), 0.06, cf(3.8, 14.2, 1.6), tone(WOOD, 1.4))
	b:tube({ v3(5.6, 0, 2.8), v3(5.6, 17.4, 2.8) }, 0.22, 5, WOOD)
	b:tube({ v3(2.2, 17.4, 2.8), v3(5.8, 17.4, 2.8), v3(5.8, 17.4, 0) }, 0.14, 5, IRON)
	-- the small door, with a big lock and a spy hole
	b:box(v3(3, 6, 0.4), 0.08, cf(3.8, 17.6, 0.1), STONE)
	b:box(v3(2.3, 5.4, 0.4), 0.05, cf(3.8, 17.2, 0.24), c(62, 78, 98))
	b:box(v3(0.9, 1.1, 0.3), 0.05, cf(4.4, 16.6, 0.5), c(168, 138, 90))
	h.lit:blob(Vector3.one * 0.44, 1, cf(3.8, 18.7, 0.46), WHITE)
	window(h, -2.6, 25)
	window(h, 2.4, 33, { w = 2.2, h = 5 })
	chimney(h, v3(-3.4, 45, -7), 11, 4)
	return finish(h)
end

-- everything shut and barred, and at the very top one line of light
local function shut(): Tall
	local h = start({
		seed = 17,
		wide = 9.8,
		high = 44,
		rise = 13,
		lean = 12.5,
		tip = -0.12,
		brick = c(152, 148, 170),
		roof = c(66, 58, 90),
		hip = true,
	})
	local col = c(72, 82, 112)
	door(h, 0, 3.4, c(82, 74, 104))
	window(h, 0, 20, { shut = col })
	window(h, 0, 33.4, { shut = col })
	card(h.lit, cf(0.02, 33.4, 0.58), 0.24, 6, WHITE, tone(WHITE, 0.8))
	for _, y in { 3, 5.6 } do
		h.b:box(v3(4.6, 0.7, 0.3), 0.05, cf(0, y, 0.75) * ang(0, 0, y * 0.05 - 0.2), tone(WOOD, 1.3))
	end
	chimney(h, v3(2.6, 49, -6), 15, 6)
	return finish(h)
end

-- a family: five pairs of boots on the step, and one pair that is as long as all the others together
local function boots(): Tall
	local h = start({
		seed = 21,
		wide = 11.4,
		high = 37,
		rise = 19,
		lean = 9,
		tip = 0.16,
		brick = c(104, 118, 134),
		roof = c(84, 66, 88),
	})
	local b = h.b
	door(h, 2.4, 3.4, c(98, 80, 72), 10.5)
	window(h, -2.8, 6.6, { w = 2.4, h = 5, glow = 0.6 })
	window(h, 0, 19)
	window(h, 0, 30.4, { h = 5.6 })
	for i, high in { 1, 1.3, 1.1, 1.6, 1.3, 5.4 } do
		for _, s in { -0.22, 0.22 } do
			local x = -5 + i * 0.95 + s * (if i == 6 then 1.6 else 1)
			local r = if i == 6 then 0.34 else 0.2
			local col = ({
				c(86, 76, 110),
				c(110, 92, 86),
				c(72, 92, 112),
				c(98, 72, 84),
				c(120, 110, 100),
				c(58, 54, 82),
			})[i]
			b:lathe({ v2(r, 0), v2(r, high), v2(r * 1.16, high + 0.12), v2(0, high) }, 7, cf(x, 0.3, 1.7), col)
			b:blob(v3(r * 1.9, 0.44, r * 4), 1, cf(x, 0.42, 1.7 + r * 1.2), tone(col, 0.8))
		end
	end
	-- umbrellas, small to very large, hung up to dry
	b:tube({ v3(-5, 13.6, 0.6), v3(5, 13.6, 0.6) }, 0.12, 5, IRON)
	for i = 0, 3 do
		local k = 1 + i * 0.3
		b:lathe(
			{ v2(0.05, 0), v2(0.3 * k, 1 * k), v2(0.16, 2.6 * k), v2(0, 2.7 * k) },
			7,
			cf(-4 + i * 2.5, 13.4 - 2.9 * k, 0.7),
			TINTS[i + 2]
		)
	end
	chimney(h, v3(-3, 42, -6), 13, -4)
	return finish(h)
end

-- a birdcage as large as a room hangs in front, and its little door is open
local function cage(): Tall
	local h = start({
		seed = 26,
		wide = 12.6,
		high = 40,
		rise = 12,
		lean = 10,
		tip = -0.22,
		brick = c(126, 106, 116),
		roof = c(60, 72, 104),
		hip = true,
	})
	local b = h.b
	door(h, -3, 3.2, c(60, 82, 100))
	window(h, 3, 6.6, { w = 2.4, h = 5, glow = 0.5 })
	window(h, -3.4, 19, { w = 2.2 })
	window(h, -3.2, 32, { w = 2.2, h = 5.4 })
	window(h, 3.4, 32, { w = 2.2, h = 5.4 })
	iron(h, 27, 2.6, 3.4)
	local at = cf(2.6, 16.4, 3.2)
	b:lathe({ v2(2.5, -0.3), v2(2.6, 0), v2(0, 0.1) }, 12, at, c(120, 104, 90))
	for i = 0, 13 do
		if i ~= 3 and i ~= 4 then
			local a = i / 14 * pi * 2
			local x, z = cos(a), sin(a)
			b:tube({
				at * v3(x * 2.4, 0, z * 2.4),
				at * v3(x * 2.5, 5, z * 2.5),
				at * v3(x * 1.7, 7.4, z * 1.7),
				at * v3(0, 8.6, 0),
			}, 0.07, 4, c(150, 128, 96))
		end
	end
	b:tube({ at * v3(-1.1, 3.4, 0), at * v3(1.1, 3.4, 0) }, 0.1, 4, WOOD)
	b:tube({ at * v3(0, 8.6, 0), v3(2.6, 27, 3.4) }, 0.09, 4, IRON)
	chimney(h, v3(3.6, 44, -6), 12, 5)
	return finish(h)
end

-- so thin that it has only been let in because the others leaned aside
local function thin(): Tall
	local h = start({
		seed = 31,
		wide = 6.4,
		high = 46,
		rise = 16,
		lean = 13,
		tip = 0.05,
		brick = c(172, 164, 182),
		roof = c(92, 72, 98),
	})
	door(h, 0, 2.2, c(76, 66, 106), 10)
	window(h, 0, 20.6, { w = 1.9, h = 7 })
	window(h, 0, 34, { w = 1.9, h = 7, glow = 0.72 })
	chimney(h, v3(0.6, 54, -7), 13, -3.4)
	return finish(h)
end

-- somebody looks after the moon: a telescope out of the top window, buckets on the sill
local function flower(): Tall
	local h = start({
		seed = 36,
		wide = 11,
		high = 38,
		rise = 18,
		lean = 10.5,
		tip = -0.1,
		brick = c(110, 98, 130),
		roof = c(70, 78, 104),
	})
	local b = h.b
	door(h, 2, 3.2, c(64, 74, 108))
	window(h, -3, 6.2, { w = 2, h = 4.4 })
	window(h, 0, 19.4, { w = 4.4, h = 6, bars = 2, glow = 0.45 })
	window(h, 0, 31.8, { w = 3, h = 5.8 })
	-- a window box in which something grew all the way down to the pavement, looking for the light
	b:box(v3(5.6, 1.2, 1.4), 0.1, cf(0, 15.4, 0.8), c(104, 84, 86))
	for i = 0, 6 do
		local x = -2.4 + i * 0.8
		local pts = Mesh.curve({
			v3(x, 16.2, 1),
			v3(x + sin(i) * 0.8, 14, 1.9),
			v3(x + sin(i * 2) * 1.6, 8, 1.1 + cos(i) * 0.3),
			v3(x * 1.4 + sin(i * 3) * 1.2, 1.4 + (i % 3) * 2.4, 1.4),
		}, 4)
		b:tube(pts, 0.1, 4, c(66, 92, 100))
		for k = 2, #pts do
			for _, s in { -1, 1 } do
				b:blob(
					v3(0.7, 0.16, 0.42),
					1,
					cf(pts[k]) * ang(0.4, k * 1.3 + i, s * 0.5) * cf(s * 0.42, 0, 0),
					tone(c(84, 118, 122), 0.8 + (k % 3) * 0.16)
				)
			end
		end
		b:blob(Vector3.one * 0.7, 1, cf(pts[#pts]), c(206, 190, 226))
	end
	chimney(h, v3(-2.6, 45, -6), 12, -5)
	return finish(h)
end

-- a wide window high up, for the curtain. What moves in it is put there by the landscape
local function curtain(): Tall
	local h = start({
		seed = 41,
		wide = 12.4,
		high = 39,
		rise = 16,
		lean = 6,
		tip = 0.1,
		brick = c(128, 118, 146),
		roof = c(64, 60, 92),
	})
	local b = h.b
	door(h, -3, 3.2, c(74, 64, 100))
	b:box(v3(6.4, 8.4, 0.5), 0.08, cf(2, 17.4, 0.02), tone(STONE, 0.86))
	card(h.lit, cf(2, 17.4, 0.3), 5.4, 7.4, WHITE, tone(WHITE, 0.82))
	b:box(v3(7.4, 1.3, 1.5), 0.14, cf(2, 22, 0.8), tone(WOOD, 1.4))
	b:box(v3(7, 0.5, 1.2), 0.08, cf(2, 12.9, 0.5), STONE)
	window(h, 0, 32)
	chimney(h, v3(3, 44, -6), 12, 4)
	return finish(h)
end

-- the door stands wide open. A table is laid for six
local function supper(): (Tall, B)
	local h = start({
		seed = 47,
		wide = 15,
		high = 36,
		rise = 15,
		lean = 6,
		tip = 0,
		brick = c(140, 120, 128),
		roof = c(66, 64, 98),
	})
	local b = h.b
	-- one wide opening: the room is modelled in front of the brick, in a frame as deep as a doorway
	local w, tall, back = 9.6, 9.4, 0.5
	local room = Mesh.new()
	local warm, floorCol = c(236, 178, 112), c(150, 96, 66)
	b:box(v3(w + 1.6, 1.3, 2.4), 0.16, cf(0, tall + 1.4, 1), STONE)
	for _, s in { -1, 1 } do
		b:box(v3(0.9, tall + 1.2, 2.2), 0.14, cf(s * (w / 2 + 0.4), tall / 2 + 0.5, 1), STONE)
	end
	card(room, cf(0, tall / 2 + 0.6, back), w, tall, tone(warm, 0.9), tone(warm, 0.62))
	-- wallpaper, a picture of nobody, a clock
	for i = 0, 8 do
		room:box(v3(0.16, tall, 0.04), 0.01, cf(-4.4 + i * 1.1, tall / 2 + 0.6, back + 0.04), tone(warm, 0.62))
	end
	room:box(v3(1.9, 2.3, 0.14), 0.03, cf(-2.7, 7, back + 0.1), c(150, 104, 70))
	room:box(v3(1.4, 1.8, 0.1), 0.02, cf(-2.7, 7, back + 0.18), c(104, 92, 96))
	room:box(v3(w, 0.3, 2.6), 0.03, cf(0, 0.6, 1.5), floorCol)
	-- the table with its cloth
	room:box(v3(7.6, 0.24, 1.7), 0.04, cf(0, 3, 1.6), c(252, 236, 214))
	room:box(v3(7.6, 1, 0.1), 0.03, cf(0, 2.6, 2.44), c(232, 206, 184))
	for i = 0, 5 do
		local x = -3.1 + i * 1.24
		room:lathe({ v2(0.36, 0), v2(0.44, 0.08), v2(0, 0.06) }, 10, cf(x, 3.14, 1.9), WHITE)
		room:lathe({ v2(0.16, 0), v2(0.18, 0.42), v2(0, 0.4) }, 7, cf(x + 0.4, 3.14, 1.4), c(128, 156, 178))
		-- chairs behind it, one of them pushed back in a hurry
		local out = if i == 4 then cf(x + 0.3, 0.7, 2.9) * ang(0, 0.5, 0) else cf(x, 0.7, 0.95)
		room:box(v3(0.95, 0.14, 0.7), 0.03, out * cf(0, 1.7, 0), c(142, 90, 64))
		for _, s in { -0.4, 0.4 } do
			room:box(v3(0.12, 4.2, 0.12), 0.02, out * cf(s, 2.1, -0.3), c(122, 76, 58))
		end
		room:box(v3(0.8, 0.9, 0.1), 0.03, out * cf(0, 3.6, -0.3), c(160, 102, 70))
	end
	room:lathe({ v2(0.5, 0), v2(0.8, 0.5), v2(0.7, 0.9), v2(0, 1) }, 12, cf(0, 3.14, 1.6), c(196, 92, 70))
	-- the lamp over it
	b:tube({ v3(0, tall, 1.7), v3(0, 7.6, 1.7) }, 0.05, 4, IRON)
	b:lathe({ v2(1.3, 0), v2(0.3, 0.8), v2(0, 0.9) }, 12, cf(0, 6.9, 1.7), c(158, 96, 70))
	h.lit:blob(Vector3.one * 0.9, 1, cf(0, 6.8, 1.7), WHITE)
	-- two leaves of the door, thrown open
	for _, s in { -1, 1 } do
		b:box(v3(0.3, tall, 3.6), 0.05, cf(s * (w / 2 + 1.1), tall / 2 + 0.6, 3.4) * ang(0, s * 0.3, 0), c(88, 72, 92))
	end
	window(h, -3.6, 19.4, { w = 2.3 })
	window(h, 3.6, 19.4, { w = 2.3, glow = 0.5 })
	window(h, 0, 30.6, { h = 5.4 })
	chimney(h, v3(4, 41, -6), 12, 4)
	Carve.warp(room, h.warp)
	return finish(h), room
end

Houses.ALL = { hatter, clocks, stairs, shut, boots, cage, thin, flower } :: { () -> Tall }
Houses.curtain, Houses.supper = curtain, supper

-- What stands behind them, all in one: roofs, chimneys and gables as dark paper, 66 along the street, a few of them awake
function Houses.back(seed: number, tall: number): (B, B)
	local b, lit = Mesh.new(), Mesh.new()
	local rng = Random.new(seed)
	local x = -33
	while x < 30 do
		local w = rng:NextNumber(9, 15)
		local high = tall * rng:NextNumber(0.66, 1.08)
		local rise = w * rng:NextNumber(0.8, 1.5)
		local lean = rng:NextNumber(-0.1, 0.1)
		local mid = x + w / 2
		local col = ({ c(92, 88, 122), c(82, 90, 124), c(104, 94, 118) })[rng:NextInteger(1, 3)]
		local at = cf(mid, 0, 0) * ang(0, 0, lean)
		b:box(v3(w, high, 14), 0.05, at * cf(0, high / 2, 0), col)
		local roof = tone(c(66, 64, 98), rng:NextNumber(0.86, 1.1))
		local p = {
			at * v3(-w / 2 - 1, high - 0.6, 7.4),
			at * v3(w / 2 + 1, high - 0.6, 7.4),
			at * v3(0, high + rise, 7.4),
			at * v3(-w / 2 - 1, high - 0.6, -7.4),
			at * v3(w / 2 + 1, high - 0.6, -7.4),
			at * v3(0, high + rise, -7.4),
		}
		local function f(i: number, j: number, k: number, l: number, out: Vector3)
			Carve.face(
				b,
				b:vert(p[i], roof),
				b:vert(p[j], roof),
				b:vert(p[k], tone(roof, 1.1)),
				b:vert(p[l], tone(roof, 1.1)),
				out
			)
		end
		f(1, 4, 6, 3, v3(-1, 1, 0))
		f(2, 5, 6, 3, v3(1, 1, 0))
		Carve.tri(
			b,
			b:vert(p[1], tone(col, 1.05)),
			b:vert(p[2], tone(col, 1.05)),
			b:vert(p[3], tone(col, 1.1)),
			v3(0, 0, 1)
		)
		b:tube({
			at * v3(w * 0.28, high, 0),
			at * v3(w * 0.34, high + rise * 0.8, 0),
			at * v3(w * 0.5, high + rise + 7, 0),
		}, 0.9, 5, tone(col, 0.8))
		for q = 0, 2 do
			local pane = at * cf(rng:NextNumber(-0.2, 0.2) * w, high * (0.3 + q * 0.26), 7.1)
			card(b, pane, 2.2, 4.6, c(48, 52, 88), c(120, 126, 172))
			if rng:NextNumber() < 0.09 then
				card(lit, pane * cf(0, 0, 0.06), 2, 4.4, WHITE, tone(WHITE, 0.7))
			end
		end
		x += w + rng:NextNumber(-1, 2)
	end
	return b, lit
end

return Houses
