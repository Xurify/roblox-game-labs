--!strict
--!native
--[[ TOWN: a street of crooked houses, all asleep, in a fine rain. One window in ten is still lit. Washing hangs across the
street, cats sit on the kerbs. The big quiet thing: where the street opens to a square, the lamplighter of the sky walks
behind the roofs, as tall as a hill, and hangs up a star with his long pole. ]]
local Kit = script.Parent.Kit
local Mesh = require(Kit.Mesh)
local Carve = require(Kit.Carve)
local Paint = require(Kit.Paint)
local Types = require(script.Parent.Types)

local v3, cf, ang, v2 = Vector3.new, CFrame.new, CFrame.Angles, Vector2.new
local c = Color3.fromRGB
local pi, cos, sin, clamp = math.pi, math.cos, math.sin, math.clamp
local WHITE = Color3.new(1, 1, 1)

local GROUND = -1.95
local WALK = -1.05 -- top of the pavement
local STONE, CREAM = c(150, 152, 178), c(238, 222, 196)
local WOOD, IRON = c(104, 70, 62), c(58, 60, 92)
local PANE = c(44, 60, 110)
local GLOW = Types.AMBER
local TILE = 24
local SLOT = 18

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
local function tone(col: Color3, k: number): Color3
	return Color3.new(math.min(col.R * k, 1), math.min(col.G * k, 1), math.min(col.B * k, 1))
end

local ROAD = {
	{ -19, GROUND, c(60, 64, 96) },
	{ -18.9, WALK, STONE },
	{ -11.9, WALK, STONE },
	{ -11.4, WALK - 0.06, c(186, 188, 208) },
	{ -11.3, -1.62, c(96, 100, 132) },
	{ -5, -1.5, c(176, 176, 204) },
	{ 0, -1.44, c(190, 190, 214) },
	{ 5, -1.5, c(176, 176, 204) },
	{ 11.3, -1.62, c(96, 100, 132) },
	{ 11.4, WALK - 0.06, c(186, 188, 208) },
	{ 11.9, WALK, STONE },
	{ 18.9, WALK, STONE },
	{ 19, GROUND, c(60, 64, 96) },
}

local function street(): Carve.Builder
	local b = Mesh.new()
	local poses = {}
	for i = 0, 4 do
		poses[i + 1] = cf(0, 0, (i / 4 - 0.5) * TILE)
	end
	Carve.ribbon(b, poses, { ROAD[5], ROAD[6], ROAD[7], ROAD[8], ROAD[9] }, 0.08)
	return b
end

local function walk(seed: number): Carve.Builder
	local b = Mesh.new()
	local rng = Random.new(seed)
	for _, s in { -1, 1 } do
		-- kerb stones and slabs
		for i = 0, 5 do
			local z = -TILE / 2 + 2 + i * 4
			b:box(
				v3(0.9, 0.7, 3.9),
				0.14,
				cf(s * 11.7, WALK - 0.32, z),
				tone(c(186, 188, 210), rng:NextNumber(0.85, 1.05))
			)
			b:box(
				v3(3.3, 0.5, 3.9),
				0.08,
				cf(s * 13.9, WALK - 0.26 + rng:NextNumber(-0.03, 0.03), z),
				tone(STONE, rng:NextNumber(0.76, 1))
			)
			b:box(
				v3(3.4, 0.5, 3.9),
				0.08,
				cf(s * 17.3, WALK - 0.26 + rng:NextNumber(-0.03, 0.03), z),
				tone(STONE, rng:NextNumber(0.7, 0.94))
			)
		end
	end
	return b
end

type Plan = {
	w: number,
	d: number,
	floors: { number },
	wall: Color3,
	roof: Color3,
	gable: boolean,
	seed: number,
	timber: boolean,
}

-- Every house: floors that lean over the street a little more each time, a swooping roof, and all the small things.
local function house(o: Plan): (Carve.Builder, Carve.Builder)
	local b, g = Mesh.new(), Mesh.new()
	local rng = Random.new(o.seed)
	local y, front = 0, o.d / 2
	local tops = 0
	for i, h in o.floors do
		local out = (i - 1) * 0.7
		local w = o.w + out * 0.5
		b:box(v3(w, h, o.d + out), 0.12, cf(0, y + h / 2, out / 2), tone(o.wall, 1 - (i % 2) * 0.05))
		-- a beam between the floors, with its ends showing
		if i > 1 then
			b:box(v3(w + 0.5, 0.6, 0.7), 0.1, cf(0, y + 0.1, front + out), WOOD)
			for k = -2, 2 do
				b:box(v3(0.5, 0.5, 0.9), 0.08, cf(k * w / 5, y - 0.35, front + out - 0.1), WOOD)
			end
		end
		if o.timber and i > 1 then
			for _, s in { -1, 1 } do
				b:box(v3(0.55, h, 0.3), 0.06, cf(s * (w / 2 - 0.3), y + h / 2, front + out + 0.05), WOOD)
				b:box(
					v3(0.4, h * 1.05, 0.26),
					0.05,
					cf(s * w * 0.28, y + h / 2, front + out + 0.03) * ang(0, 0, s * 0.42),
					WOOD
				)
			end
		end
		-- windows
		local n = if i == 1 then 1 else (if o.w > 15 then 3 else 2)
		for k = 1, n do
			local x = if i == 1 then o.w * 0.22 else ((k - 0.5) / n - 0.5) * (w - 1.6)
			local ww, wh = if i == 1 then 4 else 2.7, if i == 1 then 3.6 else 4
			local z = front + out
			local at = cf(x, y + h * 0.54, z) * ang(0, 0, rng:NextNumber(-0.05, 0.05))
			b:box(v3(ww + 0.8, wh + 0.8, 0.36), 0.08, at, CREAM)
			b:box(v3(ww, wh, 0.42), 0.02, at, PANE)
			local lit = i > 1 and (k + o.seed) % 3 == 0 or i == 1 and o.seed % 3 == 0
			if lit then
				g:box(v3(ww - 0.05, wh - 0.05, 0.1), 0.02, at * cf(0, 0, 0.2), WHITE)
			end
			b:box(v3(0.2, wh, 0.2), 0.03, at * cf(0, 0, 0.26), CREAM)
			b:box(v3(ww, 0.2, 0.2), 0.03, at * cf(0, 0.4, 0.26), CREAM)
			b:box(v3(ww + 1.2, 0.35, 1), 0.08, at * cf(0, -wh / 2 - 0.45, 0.3), CREAM)
			if i > 1 then
				for _, s in { -1, 1 } do
					b:box(
						v3(1.25, wh + 0.4, 0.2),
						0.05,
						at * cf(s * (ww / 2 + 1), 0, 0.22) * ang(0, s * -0.22, 0),
						tone(o.roof, 1.15)
					)
				end
				if (k + i + o.seed) % 2 == 0 then
					b:box(v3(ww, 0.7, 0.8), 0.12, at * cf(0, -wh / 2 + 0.05, 0.62), c(150, 90, 72))
					for q = 0, 4 do
						b:blob(
							Vector3.one * 0.75,
							1,
							at * cf((q - 2) * ww * 0.21, -wh / 2 + 0.6, 0.66),
							if q % 2 == 0 then c(226, 104, 88) else c(98, 150, 104)
						)
					end
				end
			end
		end
		if i == 1 then
			-- the door under its little roof
			local at = cf(-o.w * 0.24, 0, front)
			b:box(v3(4, 7.6, 0.4), 0.1, at * cf(0, 3.8, 0), CREAM)
			b:box(v3(3.1, 6.8, 0.5), 0.1, at * cf(0, 3.4, 0.08), tone(o.roof, 1.2))
			for k = 0, 2 do
				b:box(v3(0.08, 6.4, 0.06), 0.01, at * cf(-0.8 + k * 0.8, 3.4, 0.35), tone(o.roof, 0.7))
			end
			b:blob(Vector3.one * 0.36, 1, at * cf(1.1, 3.3, 0.5), c(226, 184, 96))
			b:box(v3(4.8, 0.4, 1.8), 0.1, at * cf(0, 8.1, 0.8) * ang(0.3, 0, 0), o.roof)
			b:box(v3(4.4, 0.6, 1.7), 0.12, at * cf(0, 0.2, 0.9), STONE)
		end
		y += h
		tops = out
	end
	local w, d = o.w + tops * 0.5 + 2.2, o.d + tops + 2
	local mid = tops / 2
	-- the roof: courses of tiles that swing out at the eaves
	local rise = o.w * (if o.gable then 0.78 else 0.66)
	local courses = 7
	local span = (if o.gable then w else d) / 2
	local long = if o.gable then d else w
	for _, s in { -1, 1 } do
		for i = 0, courses - 1 do
			local function curve(t: number): (number, number)
				return span * (1 - t), rise * (t ^ 1.35)
			end
			local x0, y0 = curve(i / courses)
			local x1, y1 = curve((i + 1) / courses)
			local run = v2(x1 - x0, y1 - y0)
			local at: CFrame
			if o.gable then
				at = cf(s * (x0 + x1) / 2, y + (y0 + y1) / 2, mid)
					* ang(0, 0, s * math.atan2(run.Y, run.X) + (if s == 1 then pi else 0))
			else
				at = cf(0, y + (y0 + y1) / 2, mid + s * (x0 + x1) / 2) * ang(0, pi / 2, 0) * ang(0, 0, 0)
				at = CFrame.lookAt(at.Position, at.Position + v3(1, 0, 0), v3(0, -run.X, s * run.Y).Unit)
				at *= ang(0, 0, 0)
			end
			if o.gable then
				at = CFrame.lookAt(at.Position, at.Position + v3(0, 0, 1), v3(s * run.Y, -run.X, 0).Unit)
			end
			-- six tiles a course, each a little off
			local n = 5
			for k = 1, n do
				b:box(
					v3(run.Magnitude + 0.7, 0.45, long / n - 0.06),
					0.1,
					at
						* cf(0, 0.1 + rng:NextNumber(-0.06, 0.08), ((k - 0.5) / n - 0.5) * long)
						* ang(0, 0, (if s == 1 then 1 else -1) * (if o.gable then 0.05 else -0.05)),
					tone(o.roof, rng:NextNumber(0.78, 1.12) * (0.9 + i * 0.02))
				)
			end
		end
	end
	-- the wall under the gable
	local steps = 6
	for i = 0, steps - 1 do
		local t0, t1 = i / steps, (i + 1) / steps
		local a0, a1 = (span - 1.2) * (1 - t0), (span - 1.2) * (1 - t1)
		local h0, h1 = rise * t0 ^ 1.35, rise * t1 ^ 1.35
		for _, s in { -1, 1 } do
			local z = s * (d / 2 - 1)
			if o.gable then
				Carve.face(
					b,
					b:vert(v3(-a0, y + h0, mid + z), o.wall),
					b:vert(v3(a0, y + h0, mid + z), o.wall),
					b:vert(v3(a1, y + h1, mid + z), o.wall),
					b:vert(v3(-a1, y + h1, mid + z), o.wall),
					v3(0, 0, s)
				)
			else
				local x = s * (w / 2 - 1.1)
				Carve.face(
					b,
					b:vert(v3(x, y + h0, mid - a0), o.wall),
					b:vert(v3(x, y + h0, mid + a0), o.wall),
					b:vert(v3(x, y + h1, mid + a1), o.wall),
					b:vert(v3(x, y + h1, mid - a1), o.wall),
					v3(s, 0, 0)
				)
			end
		end
	end
	if o.gable then
		-- a round window under the roof
		local at = cf(0, y + rise * 0.34, mid + d / 2 - 0.95) * ang(pi / 2, 0, 0)
		b:lathe({ v2(1.7, 0), v2(1.7, 0.3), v2(1.2, 0.35), v2(0, 0.35) }, 16, at, CREAM)
		if o.seed % 2 == 0 then
			g:lathe({ v2(1.2, 0.3), v2(1.2, 0.42), v2(0, 0.45) }, 16, at, WHITE)
		else
			b:lathe({ v2(1.2, 0.3), v2(1.2, 0.42), v2(0, 0.45) }, 16, at, PANE)
		end
	else
		-- a dormer that looks out of the roof
		local at = cf(o.w * 0.12, y + rise * 0.3, mid + d / 2 - 3)
		b:box(v3(4.4, 5, 5), 0.1, at, o.wall)
		b:box(v3(2.6, 2.8, 0.4), 0.04, at * cf(0, 0.1, 2.5), PANE)
		if o.seed % 2 == 1 then
			g:box(v3(2.6, 2.8, 0.1), 0.02, at * cf(0, 0.1, 2.74), WHITE)
		end
		b:box(v3(0.2, 2.8, 0.2), 0.03, at * cf(0, 0.1, 2.8), CREAM)
		for _, s in { -1, 1 } do
			b:box(v3(3.6, 0.4, 6.4), 0.1, at * cf(s * 1.4, 3.2, 0.4) * ang(0, 0, -s * 0.62), tone(o.roof, 1.06))
		end
	end
	-- chimney with pots
	local pipe = cf(o.w * (if o.seed % 2 == 0 then 0.26 else -0.28), y + rise * 0.72, mid - d * 0.12)
	b:box(v3(2.2, rise * 0.9 + 3, 2.2), 0.14, pipe, c(150, 92, 86))
	b:box(v3(2.8, 0.6, 2.8), 0.14, pipe * cf(0, rise * 0.45 + 1.5, 0), c(172, 112, 100))
	for _, x in { -0.55, 0.55 } do
		b:lathe(
			{ v2(0.42, 0), v2(0.34, 1.5), v2(0.44, 1.7), v2(0, 1.6) },
			8,
			pipe * cf(x, rise * 0.45 + 1.7, 0),
			c(196, 116, 84)
		)
	end
	-- nothing here is straight
	local lean = rng:NextNumber(-0.05, 0.05)
	local all = y + rise
	local function crooked(p: Vector3): Vector3
		local t = clamp(p.Y / all, 0, 1.2)
		return p
			+ v3(
				p.Y * lean + sin(p.Y * 0.16 + o.seed) * 0.45 * t,
				-cos(p.X / o.w * pi) * 0.9 * clamp((p.Y - y) / rise, 0, 1) * (if o.gable then 0 else 1)
					+ sin(p.X * 0.3 + o.seed) * 0.3 * t,
				t * t * 1.4
			)
	end
	Carve.warp(b, crooked)
	Carve.warp(g, crooked)
	b:paint(function(p, col)
		return tone(col, 0.62 + 0.42 * clamp(p.Y / (y * 0.9), 0, 1))
	end)
	return b, g
end

-- What stands behind: roofs and chimneys in one piece.
local function roofs(seed: number, count: number, long: number, tall: number): (Carve.Builder, Carve.Builder)
	local b, g = Mesh.new(), Mesh.new()
	local rng = Random.new(seed)
	local wide = long / count
	for i = 1, count do
		local x = (i - 0.5) * wide - long / 2
		local w, h, d = wide * rng:NextNumber(0.86, 1.06), tall * rng:NextNumber(0.6, 1.05), wide * 1.1
		local wall = ({ c(138, 116, 146), c(112, 128, 160), c(150, 132, 128), c(104, 108, 150) })[rng:NextInteger(1, 4)]
		local roof = ({ c(74, 70, 122), c(112, 66, 92), c(58, 84, 124) })[rng:NextInteger(1, 3)]
		b:box(v3(w, h, d), 0.1, cf(x, h / 2, 0), wall)
		local up = w * rng:NextNumber(0.6, 0.95)
		local peak = rng:NextNumber(-0.1, 0.1) * w
		local z = d / 2 + 0.8
		for _, s in { -1, 1 } do
			local p, q = v3(x + s * (w / 2 + 1), h - 1, 0), v3(x + peak, h + up, 0)
			Carve.face(
				b,
				b:vert(p + v3(0, 0, z), roof),
				b:vert(p - v3(0, 0, z), roof),
				b:vert(q - v3(0, 0, z), tone(roof, 1.2)),
				b:vert(q + v3(0, 0, z), tone(roof, 1.2)),
				v3(s, 1, 0)
			)
			Carve.tri(
				b,
				b:vert(v3(x - w / 2, h, s * d / 2), wall),
				b:vert(v3(x + w / 2, h, s * d / 2), wall),
				b:vert(v3(x + peak, h + up, s * d / 2), wall),
				v3(0, 0, s)
			)
		end
		b:box(v3(w * 0.13, up, w * 0.13), 0.1, cf(x + w * 0.25, h + up * 0.6, 0), c(132, 82, 90))
		for _ = 1, 2 do
			if rng:NextNumber() < 0.3 then
				local k = w / 16
				g:box(
					v3(2.2 * k, 3 * k, 0.2),
					0.03,
					cf(x + rng:NextNumber(-0.3, 0.3) * w, h * rng:NextNumber(0.6, 0.95), d / 2 + 0.1),
					WHITE
				)
			end
		end
	end
	b:shade({ low = 0.5, high = 1.05, grain = 0.05, tint = c(30, 36, 92) })
	return b, g
end

local function lampPost(): (Carve.Builder, Carve.Builder)
	local b, g = Mesh.new(), Mesh.new()
	b:lathe({
		v2(0.75, 0),
		v2(0.7, 0.5),
		v2(0.42, 0.8),
		v2(0.36, 1.8),
		v2(0.5, 2),
		v2(0.24, 2.3),
		v2(0.19, 9.6),
		v2(0.34, 9.8),
		v2(0.2, 10.1),
	}, 10, nil, IRON)
	b:tube(Mesh.curve({ v3(0, 10, 0), v3(0.1, 11.6, 0), v3(1.4, 12.6, 0), v3(2.7, 12, 0) }, 5), 0.14, 6, IRON)
	local ring = {}
	for i = 0, 10 do
		local a = i / 10 * pi * 1.7
		ring[i + 1] = v3(1.1 + cos(a) * 0.6, 11.3 + sin(a) * 0.6, 0)
	end
	b:tube(ring, 0.08, 5, IRON)
	local at = cf(2.7, 9.6, 0)
	b:lathe({ v2(0.95, 2), v2(0.5, 2.35), v2(0.16, 2.6), v2(0, 2.9) }, 6, at, IRON)
	b:lathe({ v2(0, -0.2), v2(0.4, 0), v2(0.52, 0.25) }, 6, at, IRON)
	for i = 0, 5 do
		local a = i / 6 * pi * 2
		b:tube({ at * v3(cos(a) * 0.52, 0.2, sin(a) * 0.52), at * v3(cos(a) * 0.92, 2, sin(a) * 0.92) }, 0.05, 4, IRON)
	end
	g:lathe({ v2(0.4, 0.25), v2(0.8, 1.9), v2(0, 2) }, 6, at, WHITE)
	b:shade({ low = 0.8, high = 1.1 })
	return b, g
end

local function washing(seed: number): Carve.Builder
	local b = Mesh.new()
	local rng = Random.new(seed)
	local function rope(x: number): number
		return -2.4 * (1 - (x / 20) ^ 2)
	end
	local pts = {}
	for i = 0, 14 do
		local x = -20 + i / 14 * 40
		pts[i + 1] = v3(x, rope(x), 0)
	end
	b:tube(pts, 0.06, 4, c(214, 200, 180))
	local colors = { c(226, 96, 82), CREAM, c(232, 178, 88), c(108, 168, 178), c(206, 150, 178) }
	local x = -15
	local i = 0
	while x < 14 do
		i += 1
		local col = colors[(i + seed) % 5 + 1]
		local y = rope(x)
		local kind = rng:NextInteger(1, 3)
		local bow = rng:NextNumber(-0.25, 0.25)
		if kind == 1 then
			-- a shirt, hung by its hem
			b:extrude(
				{ v2(-1.5, -4), v2(1.5, -4), v2(1.6, 0), v2(-1.6, 0) },
				0.16,
				0.05,
				cf(x, y, 0) * ang(bow, 0, 0),
				col
			)
			for _, s in { -1, 1 } do
				b:extrude(
					{ v2(-0.5, -2.4), v2(0.5, -2.4), v2(0.5, 0), v2(-0.5, 0) },
					0.14,
					0.05,
					cf(x + s * 1.9, y - 2.6, 0) * ang(bow, 0, s * 0.35),
					col
				)
			end
			x += 5
		elseif kind == 2 then
			b:extrude(
				{ v2(-2.2, -5), v2(2.2, -4.8), v2(2.2, 0), v2(-2.2, 0) },
				0.12,
				0.04,
				cf(x + 0.8, y, 0) * ang(bow, 0, 0),
				col
			)
			b:box(v3(4.4, 0.5, 0.14), 0.02, cf(x + 0.8, y, 0) * ang(bow, 0, 0) * cf(0, -4, 0.02), tone(col, 0.7))
			x += 6.2
		else
			for k = 0, 1 do
				b:extrude(
					{ v2(-0.4, -2.2), v2(0.9, -2.4), v2(0.9, -1.6), v2(0.4, -1.5), v2(0.4, 0), v2(-0.4, 0) },
					0.2,
					0.06,
					cf(x + k * 1.6 - 0.6, y, 0) * ang(bow, 0, 0),
					col
				)
			end
			x += 4
		end
	end
	b:shade({ low = 0.72, high = 1.05, grain = 0.05 })
	return b
end

local function cat(seed: number): (Carve.Builder, Carve.Builder)
	local b, g = Mesh.new(), Mesh.new()
	local col = ({ c(46, 44, 74), c(214, 138, 84), c(214, 206, 214) })[seed]
	b:lathe({ v2(0.8, 0), v2(0.86, 0.5), v2(0.6, 1.4), v2(0.34, 2), v2(0, 2.1) }, 12, cf(0, 0, 0.1), col)
	b:blob(v3(1.15, 0.95, 1), 2, cf(0, 2.35, -0.15), col)
	for _, s in { -1, 1 } do
		b:lathe({ v2(0.26, 0), v2(0, 0.55) }, 5, cf(s * 0.34, 2.66, -0.1) * ang(0, 0, -s * 0.2), col)
		b:tube({ v3(s * 0.24, 1.4, -0.5), v3(s * 0.24, 0.1, -0.72) }, 0.17, 6, col)
		g:blob(v3(0.2, 0.26, 0.12), 1, cf(s * 0.24, 2.42, -0.62), WHITE)
	end
	b:tube(Mesh.curve({ v3(0.3, 0.2, 0.7), v3(1.2, 0.15, 0.9), v3(1.5, 0.2, 0), v3(1.1, 0.4, -0.7) }, 5), 0.17, 6, col)
	b:shade({ low = 0.7, high = 1.1 })
	return b, g
end

local function tower(): (Carve.Builder, Carve.Builder)
	local b, g = Mesh.new(), Mesh.new()
	local wall, roof = c(176, 160, 172), c(66, 88, 132)
	b:box(v3(15, 74, 15), 0.4, cf(0, 37, 0), wall)
	b:box(v3(17, 2, 17), 0.4, cf(0, 52, 0), CREAM)
	b:box(v3(18, 2, 18), 0.4, cf(0, 75, 0), CREAM)
	b:lathe({ v2(13.5, 76), v2(10.4, 80), v2(8, 84), v2(2, 108), v2(0, 114) }, 4, ang(0, pi / 4, 0), roof)
	b:blob(Vector3.one * 2, 1, cf(0, 114, 0), c(230, 186, 100))
	for i = 0, 3 do
		local side = ang(0, i * pi / 2, 0)
		g:lathe({ v2(5.2, 0), v2(5.2, 0.4), v2(0, 0.5) }, 24, side * cf(0, 64, 7.5) * ang(pi / 2, 0, 0), WHITE)
		local rim = {}
		for k = 0, 24 do
			rim[k + 1] = side * v3(cos(k / 12 * pi) * 5.4, 64 + sin(k / 12 * pi) * 5.4, 7.8)
		end
		b:tube(rim, 0.4, 6, IRON)
		b:tube({ side * v3(0, 64, 8.2), side * v3(-1.2, 67.4, 8.2) }, 0.26, 4, IRON)
		b:tube({ side * v3(0, 64, 8.2), side * v3(0.6, 59.8, 8.2) }, 0.22, 4, IRON)
		b:box(v3(2.6, 7, 0.4), 0.1, side * cf(0, 40, 7.5), PANE)
		b:box(v3(2.6, 7, 0.4), 0.1, side * cf(0, 22, 7.5), PANE)
	end
	local function crooked(p: Vector3): Vector3
		return p + v3(sin(p.Y * 0.035) * 3.4, 0, p.Y * 0.02)
	end
	Carve.warp(b, crooked)
	Carve.warp(g, crooked)
	b:shade({ low = 0.5, high = 1.06, grain = 0.05, tint = c(30, 36, 92) })
	return b, g
end

local function bareTree(seed: number): Carve.Builder
	local b = Mesh.new()
	local rng = Random.new(seed)
	local function limb(p: Vector3, dir: Vector3, long: number, r: number, depth: number)
		local mid = p + dir * long * 0.5 + v3(rng:NextNumber(-0.5, 0.5), 0, rng:NextNumber(-0.5, 0.5))
		local tip = p + dir * long
		b:tube({ p, mid, tip }, function(t)
			return r * (1 - t * 0.4)
		end, if depth == 0 then 8 else 5, c(92, 78, 104))
		if depth < 3 then
			for i = 1, 3 do
				local a = i * 2.1 + rng:NextNumber(0, 1)
				limb(tip, (dir + v3(cos(a), 0.25, sin(a)) * 0.75).Unit, long * 0.68, r * 0.56, depth + 1)
			end
		end
	end
	limb(v3(0, -0.5, 0), v3(0.05, 1, 0).Unit, 7, 0.7, 0)
	b:shade({ low = 0.7, high = 1.1 })
	return b
end

local function fountain(): Carve.Builder
	local b = Mesh.new()
	b:lathe(
		{ v2(10, 0), v2(10.4, 0.4), v2(10.4, 2.2), v2(10.8, 2.6), v2(9.4, 2.7), v2(9.2, 1.6), v2(0, 1.6) },
		22,
		nil,
		STONE
	)
	b:lathe(
		{ v2(1.8, 1.4), v2(1.1, 3), v2(1, 6), v2(4.4, 7.4), v2(4.6, 7.9), v2(3.8, 7.8), v2(0, 7.3) },
		16,
		nil,
		c(170, 172, 198)
	)
	b:lathe({ v2(0.7, 7), v2(0.5, 10), v2(1.9, 10.8), v2(0, 10.7) }, 12, nil, c(170, 172, 198))
	b:blob(v3(2, 1.6, 2.6), 2, cf(0, 11.6, 0), c(150, 156, 188))
	b:lathe({ v2(9.2, 1.7), v2(0, 1.75) }, 22, nil, c(70, 104, 170))
	b:shade({ low = 0.6, high = 1.05, grain = 0.1 })
	return b
end

-- ---------------------------------------------------------------- the lamplighter
local ARM = 40
local function giant(): { [string]: Carve.Builder }
	local out: { [string]: Carve.Builder } = {}
	local coat, dark, skin = c(74, 84, 150), c(46, 50, 104), c(226, 178, 154)
	local body = Mesh.new()
	-- a coat down to the ground, with folds
	local rings = {}
	local profile = { { 0, 38 }, { 20, 33 }, { 50, 27 }, { 80, 23 }, { 104, 22 }, { 122, 19 }, { 132, 12 }, { 138, 8 } }
	for i, q in profile do
		local ring = {}
		local fold = clamp(1 - q[1] / 90, 0, 1)
		for k = 0, 35 do
			local a = -k / 36 * pi * 2
			local r = q[2] * (1 + sin(a * 9) * 0.07 * fold + sin(a * 4 + 1) * 0.04 * fold)
			ring[k + 1] = v3(cos(a) * r, q[1], sin(a) * r * 0.82)
		end
		rings[i] = ring
	end
	body:loft(rings, coat, true, true)
	body:paint(function(p, col)
		return if p.Y < 8 then dark else col
	end)
	-- patches, buttons, a belt, pockets
	for i = 0, 5 do
		body:blob(v3(3.4, 3.4, 2), 1, cf(0, 50 + i * 13, -(27 - i * 1.3) * 0.82 - 0.4), c(236, 190, 100))
	end
	for _, q in
		{ { -14, 34, 0.5, c(214, 104, 84) }, { 13, 62, -0.4, c(232, 180, 96) }, { -12, 88, -0.45, c(98, 158, 156) } }
	do
		local r = 33 - (q[2] :: number) * 0.12
		local a = (q[1] :: number) / r
		body:box(
			v3(11, 12, 0.8),
			0.2,
			cf(sin(a) * r, q[2] :: number, -cos(a) * r * 0.84) * ang(0.1, -a, q[3] :: number * 0.3),
			q[4] :: Color3
		)
	end
	local belt = {}
	for k = 0, 36 do
		local a = k / 36 * pi * 2
		belt[k + 1] = v3(cos(a) * 24, 76, sin(a) * 24 * 0.84)
	end
	body:tube(belt, 1.8, 6, c(130, 80, 66))
	-- a bag of stars on his back
	body:blob(v3(34, 40, 26), 2, cf(6, 92, 26), c(166, 120, 96), Mesh.rough(0.1, 2, 4))
	body:tube({ v3(-16, 118, -12), v3(4, 96, -21), v3(20, 74, -10) }, 1.6, 6, c(130, 80, 66))
	body:shade({ low = 0.5, high = 1.1, grain = 0.05, tint = c(26, 32, 92) })
	out.body = body
	local scarf = Mesh.new()
	for i = 0, 2 do
		local ring = {}
		for k = 0, 20 do
			local a = k / 20 * pi * 2
			ring[k + 1] = v3(cos(a) * (13.4 - i), 129 + i * 4 + sin(a * 2 + i) * 1, sin(a) * (12.4 - i))
		end
		scarf:tube(ring, 3.4, 7, if i == 1 then c(236, 120, 96) else c(222, 92, 80))
	end
	out.scarf = scarf
	local tail = Mesh.new()
	local r = {}
	for i = 0, 8 do
		local t = i / 8
		r[i + 1] = Mesh.ring(cf(0, -t * 4 + sin(t * 6) * 1.6, t * 52) * ang(0, pi, 0), 9 + t * 3, 2, 8)
	end
	tail:loft(r, c(222, 92, 80))
	for i = 1, 7, 2 do
		tail:box(v3(11, 2.8, 3), 0.4, cf(0, -i / 8 * 4 + sin(i / 8 * 6) * 1.6, i / 8 * 52), c(246, 214, 170))
	end
	tail:shade({ low = 0.8, high = 1.05 })
	out.tail = tail
	local head = Mesh.new()
	head:blob(v3(26, 27, 26), 3, cf(0, 10, 0), skin)
	head:blob(v3(7.4, 6.6, 9), 2, cf(0, 9, -14), c(236, 150, 128))
	for _, s in { -1, 1 } do
		head:blob(v3(5, 7, 4), 2, cf(s * 13, 10, 1), skin)
		head:blob(v3(8, 5, 2.4), 2, cf(s * 8.6, 6, -10), c(236, 146, 126))
		-- a big soft moustache and brows
		head:loft({
			Mesh.ring(cf(0, 3.8, -13.4) * ang(0, s * -pi / 2, 0), 4, 4.6, 8),
			Mesh.ring(cf(s * 6, 3, -13) * ang(0, s * -pi / 2, 0.2), 4.6, 5.4, 8),
			Mesh.ring(cf(s * 12, 2, -9.6) * ang(0, s * -pi / 2, 0.2), 3, 3.6, 8),
			Mesh.ring(cf(s * 16, 5, -7) * ang(0, s * -pi / 2, 0.2), 0.8, 0.9, 8),
		}, c(236, 232, 240))
		head:tube(
			Mesh.curve({ v3(s * 3, 17.4, -11.4), v3(s * 6.4, 18.8, -10.6), v3(s * 10, 17, -8.4) }, 4),
			1.3,
			6,
			c(236, 232, 240)
		)
		head:blob(v3(2.6, 3.4, 1.8), 2, cf(s * 5.4, 13.4, -11.8), c(38, 34, 66))
		head:blob(Vector3.one * 0.9, 1, cf(s * 5.4 + 0.5, 14.3, -12.7), WHITE)
	end
	-- a tall hat, sat on more than once
	head:lathe({
		v2(12, 19),
		v2(21, 18.4),
		v2(21.4, 19.4),
		v2(13, 21.6),
		v2(12.4, 22),
		v2(12, 34),
		v2(13.4, 44),
		v2(13, 45.4),
		v2(0, 46),
	}, 18, ang(0.04, 0, 0.1), dark)
	head:lathe({ v2(12.7, 21.4), v2(12.6, 26), v2(12, 26.2) }, 18, ang(0.04, 0, 0.1), c(222, 92, 80))
	head:shade({ low = 0.86, high = 1.08, grain = 0.03 })
	out.head = head
	local arm = Mesh.new()
	arm:tube({ v3(0, 0, 0), v3(0, 0, -ARM * 0.5), v3(0, 0, -ARM) }, function(t)
		return 8.2 - t * 2.2
	end, 10, coat)
	arm:blob(Vector3.one * 12.6, 2, cf(0, 0, -ARM), coat)
	arm:shade({ low = 0.8, high = 1.05 })
	out.arm = arm
	local fore = Mesh.new()
	fore:tube({ v3(0, 0, 0), v3(0, 0, -ARM * 0.5), v3(0, 0, -ARM * 0.86) }, function(t)
		return 6.2 + t * 1.6
	end, 10, coat)
	fore:lathe({ v2(8.6, 0), v2(8.6, 5), v2(7, 5.4) }, 12, cf(0, 0, -ARM * 0.8) * ang(-pi / 2, 0, 0), c(222, 92, 80))
	fore:blob(v3(11, 10, 12), 2, cf(0, 0, -ARM - 2), skin)
	for i = -1, 1 do
		fore:blob(v3(3.6, 4, 7), 1, cf(i * 3.2, -3.4, -ARM - 5), skin)
	end
	fore:shade({ low = 0.8, high = 1.05 })
	out.fore = fore
	local pole = Mesh.new()
	pole:tube({ v3(0, -40, 0), v3(0.6, 40, 0), v3(0, 112, 0) }, 1.3, 7, c(150, 104, 80))
	pole:tube(Mesh.curve({ v3(0, 110, 0), v3(5, 116, 0), v3(3, 123, 0), v3(-3, 120, 0) }, 5), 1, 6, c(226, 184, 100))
	pole:shade({ low = 0.8, high = 1.05 })
	out.pole = pole
	local star = Mesh.new()
	for _, z in { 5, -5 } do
		for i = 0, 9 do
			local a0, a1 = i / 5 * pi + pi / 2, (i + 1) / 5 * pi + pi / 2
			local r0, r1 = if i % 2 == 0 then 17 else 7.4, if i % 2 == 0 then 7.4 else 17
			local w = tone(WHITE, if i % 2 == 0 then 1 else 0.82)
			Carve.tri(
				star,
				star:vert(v3(cos(a0) * r0, sin(a0) * r0, 0), w),
				star:vert(v3(cos(a1) * r1, sin(a1) * r1, 0), w),
				star:vert(v3(0, 0, z), w),
				v3(0, 0, z)
			)
		end
	end
	out.star = star
	return out
end

local PLANS: { Plan } = {
	{
		w = 14,
		d = 15,
		floors = { 9.5, 8.5, 8 },
		wall = c(214, 172, 160),
		roof = c(86, 74, 138),
		gable = true,
		seed = 1,
		timber = false,
	},
	{
		w = 16.4,
		d = 15,
		floors = { 9.5, 9 },
		wall = c(224, 206, 170),
		roof = c(168, 84, 76),
		gable = false,
		seed = 2,
		timber = true,
	},
	{
		w = 13,
		d = 14,
		floors = { 9.5, 8, 8, 7.6 },
		wall = c(134, 176, 184),
		roof = c(66, 86, 134),
		gable = true,
		seed = 3,
		timber = false,
	},
	{
		w = 16.8,
		d = 16,
		floors = { 10, 8.4, 8 },
		wall = c(206, 178, 206),
		roof = c(98, 62, 104),
		gable = false,
		seed = 4,
		timber = false,
	},
	{
		w = 15,
		d = 15,
		floors = { 9.5, 8.6 },
		wall = c(230, 188, 128),
		roof = c(74, 98, 128),
		gable = true,
		seed = 5,
		timber = true,
	},
	{
		w = 12.6,
		d = 14,
		floors = { 9.5, 8.4, 8 },
		wall = c(178, 196, 160),
		roof = c(152, 78, 84),
		gable = true,
		seed = 6,
		timber = true,
	},
}

local land: Types.Land = {
	name = "TOWN",
	sky = {
		zenith = c(8, 14, 48),
		mid = c(30, 48, 112),
		horizon = c(104, 118, 176),
		ground = c(40, 46, 84),
		stars = 900,
		milky = 0.35,
		clouds = 0.5,
		cloudLight = c(104, 118, 172),
		cloudDark = c(30, 42, 96),
		glowAt = v3(0.3, 0, -1),
		glow = c(214, 156, 150),
		seed = 51,
	},
	light = {
		clock = 9.6,
		latitude = -28,
		moon = 1.35,
		moonColor = c(142, 160, 236),
		ambient = c(62, 58, 86),
		outdoor = c(84, 88, 142),
		exposure = 0.16,
		density = 0.26,
		haze = 1.2,
		air = c(112, 122, 178),
		decay = c(64, 72, 140),
		mist = c(136, 142, 188),
		contrast = 0.1,
		saturation = 0.12,
	},
	moon = { dir = v3(0.22, 0.5, -1), size = 150 },
	road = ROAD,
	post = IRON,
	deep = -3,
	weather = { kind = "rain", rate = 0.45, color = c(176, 194, 240) },
	load = function()
		-- cobbles: rows of rounded stones, wet on top
		local n = 256
		cobbles = Paint.image(n, n, function(px: number, py: number)
			local rows = 9
			local fy = py / n * rows
			local row = math.floor(fy)
			local fx = px / n * 7 + (row % 2) * 0.5 + sin(row * 2.4) * 0.12
			local col = math.floor(fx) % 7
			local x, y = fx % 1 - 0.5, fy % 1 - 0.5
			local d = Paint.roundBox(x * 1.3, y, 0.58, 0.42, 0.2)
			local id = math.noise(col * 3.7 + 0.5, row * 5.3 + 0.5, 7)
			local k = clamp(-d * 9, 0, 1)
			local light = 0.34 + k * (0.42 + id * 0.36)
			-- a wet shine on the upper edge
			light += clamp(1 - math.abs(y + 0.24) * 9, 0, 1) * k * clamp(0.4 - math.abs(x), 0, 1) * 0.6
			return light * 0.95, light * 0.97, light * 1.06, 1
		end)
		local jobs: { () -> () } = {}
		table.insert(jobs, function()
			local p = finish("street", street(), { smooth = 80, uv = 14 })
			Carve.dress(p, cobbles)
			finish("walk1", walk(3))
			finish("walk2", walk(8))
		end)
		for i, plan in PLANS do
			table.insert(jobs, function()
				local b, g = house(plan)
				finish("house" .. i, b)
				finish("house" .. i .. "Lit", g, { material = Enum.Material.Neon, color = GLOW })
			end)
		end
		for i = 1, 2 do
			table.insert(jobs, function()
				local b, g = roofs(i * 7, 5, 92, 44)
				finish("back" .. i, b)
				finish("back" .. i .. "Lit", g, { material = Enum.Material.Neon, color = GLOW })
			end)
			table.insert(jobs, function()
				local b, g = roofs(i * 13 + 1, 24, 620, 46)
				finish("far" .. i, b, nil, 760)
				finish("far" .. i .. "Lit", g, { material = Enum.Material.Neon, color = GLOW }, 760)
			end)
		end
		table.insert(jobs, function()
			local b, g = lampPost()
			finish("post", b)
			finish("postLit", g, { material = Enum.Material.Neon, color = GLOW })
		end)
		table.insert(jobs, function()
			local b, g = tower()
			finish("tower", b, nil, 520)
			finish("towerLit", g, { material = Enum.Material.Neon, color = GLOW }, 520)
		end)
		for i = 1, 3 do
			table.insert(jobs, function()
				finish("wash" .. i, washing(i))
				local b, g = cat(i)
				finish("cat" .. i, b, { smooth = 60 })
				finish("cat" .. i .. "Lit", g, { material = Enum.Material.Neon, color = c(140, 132, 74) })
			end)
		end
		table.insert(jobs, function()
			finish("bare", bareTree(4))
			finish("fountain", fountain())
		end)
		Types.all(jobs)
	end,
	layers = {
		{
			every = TILE,
			ahead = 700,
			behind = 330,
			slot = function(t)
				t.put(kit.street, CFrame.identity, nil, nil, { ground = true })
				t.put(
					kit["walk" .. t.rng:NextInteger(1, 2)],
					ang(0, if t.i % 2 == 0 then 0 else pi, 0),
					nil,
					nil,
					{ ground = true }
				)
			end,
		},
		{
			every = 72,
			ahead = 700,
			behind = 330,
			slot = function(t)
				local side = if t.i % 2 == 0 then -1 else 1
				local at = cf(side * 13.4, WALK, 0) * ang(0, if side > 0 then pi else 0, 0)
				if t.put(kit.post, at, 1.15, nil, { lamp = v3(3.1, 11.4, 0), lampColor = c(255, 176, 92) }) then
					t.put(kit.postLit, at, 1.15)
				end
			end,
		},
		{
			every = SLOT,
			ahead = 640,
			behind = 280,
			slot = function(t)
				for _, side in { -1, 1 } do
					local rng = t.rng
					local open = side == -1 and t.near > -250 and t.near < 190
					local k = rng:NextInteger(1, #PLANS)
					local gap = rng:NextNumber() < 0.09
					if open then
						-- the square: trees round a fountain
						if t.i % 4 == 0 then
							t.put(
								kit.bare,
								cf(-34, GROUND, 0) * ang(0, rng:NextNumber(0, 6), 0),
								rng:NextNumber(0.6, 0.75),
								nil,
								{ wide = 5 }
							)
						elseif math.abs(t.near + 20) < SLOT / 2 then
							t.put(kit.fountain, cf(-62, GROUND, 0), 1.2, nil, { wide = 14 })
						end
						local at = cf(-136, GROUND, 0) * ang(0, pi / 2, 0)
						if t.put(kit["house" .. k], at, 1.05, nil, { wide = 9 }) and rng:NextNumber() < 0.4 then
							t.put(kit["house" .. k .. "Lit"], at, 1.05, nil, { wide = 9 })
						end
					elseif gap then
						t.put(kit.bare, cf(side * 27, GROUND, 0), 1.1, nil, { wide = 6 })
					else
						local at = cf(side * 27.4, WALK, 0) * ang(0, -side * pi / 2, 0)
						local tall = rng:NextNumber(0.94, 1.14)
						local o: Types.Options = { wide = 9 }
						if t.put(kit["house" .. k], at, tall, nil, o) and rng:NextNumber() < 0.42 then
							t.put(kit["house" .. k .. "Lit"], at, tall, nil, o)
						end
					end
				end
			end,
		},
		{
			every = 90,
			ahead = 760,
			behind = 330,
			slot = function(t)
				for _, side in { -1, 1 } do
					if not (side == -1 and t.near > -300 and t.near < 240) then
						local k = t.rng:NextInteger(1, 2)
						local at = cf(side * 58, GROUND, 0) * ang(0, -side * pi / 2, 0)
						local o: Types.Options = { wide = 12 }
						if t.put(kit["back" .. k], at, nil, nil, o) then
							t.put(kit["back" .. k .. "Lit"], at, nil, nil, o)
						end
					end
				end
			end,
		},
		{
			every = 590,
			ahead = 1900,
			behind = 700,
			slot = function(t)
				for _, side in { -1, 1 } do
					local k = t.rng:NextInteger(1, 2)
					local at = cf(side * t.rng:NextNumber(420, 520), GROUND, 0) * ang(0, -side * (pi / 2 - 0.1), 0)
					local o: Types.Options = { ground = true }
					local size = t.rng:NextNumber(1, 1.5)
					t.put(kit["far" .. k], at, size, nil, o)
					t.put(kit["far" .. k .. "Lit"], at, size, nil, o)
				end
			end,
		},
		{
			every = 470,
			ahead = 1300,
			behind = 420,
			slot = function(t)
				local side = if t.i % 2 == 0 then 1 else -1
				if side == -1 and math.abs(t.near) < 420 then
					side = 1
				end
				local at = cf(side * t.rng:NextNumber(92, 130), GROUND, 0) * ang(0, t.rng:NextNumber(0, 1.5), 0)
				local o: Types.Options = { wide = 14 }
				if t.put(kit.tower, at, 1.25, nil, o) then
					t.put(kit.towerLit, at, 1.25, nil, o)
				end
			end,
		},
		{
			-- washing from house to house, above everybody who sits on the roof
			every = 116,
			ahead = 560,
			behind = 240,
			slot = function(t)
				if t.near > -270 and t.near < 210 then
					return
				end
				local phase = t.rng:NextNumber(0, 6)
				t.put(
					kit["wash" .. t.rng:NextInteger(1, 3)],
					cf(0, 26.5, 0) * ang(0, t.rng:NextNumber(-0.12, 0.12), 0),
					nil,
					nil,
					{
						wide = 10,
						move = function(ahead: number, time: number): CFrame
							local rush = math.exp(-((ahead + 6) / 22) ^ 2) * 0.35
							return ang(sin(time * 1.1 + phase) * 0.06 + rush, 0, 0)
						end,
					}
				)
			end,
		},
		{
			every = 46,
			ahead = 260,
			behind = 110,
			slot = function(t)
				if t.rng:NextNumber() < 0.7 then
					local side = if t.rng:NextNumber() < 0.5 then -1 else 1
					local k = t.rng:NextInteger(1, 3)
					local at = cf(side * t.rng:NextNumber(12.4, 16.6), WALK, 0)
						* ang(0, side * pi / 2 + t.rng:NextNumber(-0.5, 0.5), 0)
					-- it follows the bus with its whole body, a little
					local function move(ahead: number, _: number): CFrame
						return ang(0, side * clamp(ahead / 30, -1, 1) * -0.9, 0)
					end
					if t.put(kit["cat" .. k], at, 1.15, nil, { move = move, wide = 1 }) then
						t.put(kit["cat" .. k .. "Lit"], at, 1.15, nil, { move = move, wide = 1 })
					end
				end
			end,
		},
	},
	statics = function()
		local folder = Instance.new("Folder")
		folder.Name = "Ground"
		local sheet = Carve.part(folder, v3(2048, 0.1, 2048), cf(0, GROUND - 0.1, 0), c(70, 76, 116))
		sheet.CastShadow = false
		sheet.Name = "Square"
		local studs = 22
		local stones = Carve.tiles(sheet, Enum.NormalId.Top, cobbles, studs, c(150, 156, 200))
		return {
			folder = folder,
			step = function(frame: CFrame, d: number)
				if stones then
					stones.OffsetStudsV = -d % studs
					stones.OffsetStudsU = -frame.X % studs
				end
			end,
		}
	end,
	moment = {
		at = 0.52,
		before = 600,
		after = 380,
		build = function()
			local model = Instance.new("Model")
			model.Name = "Lamplighter"
			local parts: { [string]: MeshPart } = {}
			local jobs = {}
			for name, b in giant() do
				table.insert(jobs, function()
					local p = b:build({
						smooth = if name == "star" then 5 else 50,
						name = name,
						material = if name == "star" then Enum.Material.Neon else nil,
						color = if name == "star" then GLOW else nil,
					})
					if p then
						p.CastShadow = false
						p.Parent = model
						parts[name] = p
					end
				end)
			end
			Types.all(jobs)
			for _, name in { "arm", "fore" } do
				if parts[name] then
					local other = parts[name]:Clone()
					other.Parent = model
					parts[name .. "2"] = other
				end
			end
			local lamp = Carve.part(model, Vector3.one, cf(0, 0, 0), WHITE)
			lamp.Transparency = 1
			local light = Instance.new("PointLight")
			light.Range = 60
			light.Brightness = 3
			light.Color = c(255, 190, 110)
			light.Parent = lamp
			return { model = model, parts = parts, lamp = lamp }
		end,
		step = function(big, p, at, time)
			local parts = big.parts :: { [string]: MeshPart }
			local function set(name: string, pose: CFrame, k: number?)
				local part = parts[name]
				if part then
					part.CFrame = pose * cf((part:GetAttribute("Offset") :: Vector3) * (k or 1))
				end
			end
			local function ease(a: number, b: number): number
				local t = clamp((p - a) / (b - a), 0, 1)
				return t * t * (3 - 2 * t)
			end
			-- he comes from ahead, stops behind the houses of the square, works, and goes on
			local way = ease(0, 0.36) * 0.62 + ease(0.86, 1) * 0.38
			local walking = ease(0.02, 0.08) * (1 - ease(0.3, 0.38)) + ease(0.86, 0.92)
			local step = way * 26
			local z = -300 + way * 430
			local rock = sin(step * pi) * 0.05 * walking
			local heading = CFrame.lookAt(v3(0, 0, 0), v3(0, 0, 1))
			local turned = ease(0.32, 0.42) * (1 - ease(0.86, 0.92))
			local base = at * cf(-300, GROUND - 6 + math.abs(sin(step * pi)) * 3 * walking, z)
			local body = base
				* heading:Lerp(ang(0, -pi / 2 - 0.35, 0), turned)
				* ang(-0.04 * walking, 0, rock + sin(time * 0.8) * 0.008)
			set("body", body)
			set("scarf", body * ang(0, 0, sin(time) * 0.01))
			set(
				"tail",
				body
					* cf(-9, 130, 8)
					* ang(0.12 + sin(time * 1.3) * 0.1, 0.5 + sin(time * 0.9) * 0.16, sin(time * 1.1) * 0.2)
			)
			-- the pole: carried on the shoulder, then raised into the sky with the star on it
			local raise = ease(0.42, 0.58) * (1 - ease(0.7, 0.8))
			local right = body * cf(-21, 118, -3)
			local grip = body * cf(-30 + raise * 10, 88 + raise * 66, -26)
			local pole = grip * ang(-0.2 + raise * 0.12, 0, 0.32 - raise * 0.3)
			set("pole", pole)
			local tip = (pole * cf(0, 112, 0)).Position
			-- the star hangs on the hook until it is up; then it stays where he put it
			local hung = ease(0.58, 0.61)
			local put = (at * cf(-300, 262, -34)).Position
			local star = tip + v3(0, 6, 0)
			if p > 0.58 then
				star = star:Lerp(put, hung)
			end
			local burn = 0.5 + 0.5 * ease(0.56, 0.62) + math.max(0, 1 - math.abs(p - 0.61) / 0.03) * 0.5
			local s = parts.star
			if s then
				s.Color = c(96, 62, 46):Lerp(GLOW, clamp(burn, 0, 1))
				s.CFrame = CFrame.lookAt(star, v3(0, star.Y, 0))
					* ang(0, 0, sin(time * 0.7) * 0.12)
					* cf(s:GetAttribute("Offset") :: Vector3)
			end
			big.lamp.CFrame = CFrame.new(star)
			-- arms: two bones each
			local function reach(from: Vector3, to: Vector3, a: string, b: string, out: Vector3)
				local line = to - from
				local far = math.min(line.Magnitude, ARM * 1.98)
				local h = math.sqrt(math.max(ARM * ARM - far * far / 4, 0))
				local dir = line.Unit
				local side = (out - dir * out:Dot(dir)).Unit
				local elbow = from + dir * far / 2 + side * h
				set(a, CFrame.lookAt(from, elbow))
				set(b, CFrame.lookAt(elbow, from + dir * far))
			end
			reach(right.Position, grip.Position, "arm", "fore", (body * cf(-1, -1, 0.2)).Position - body.Position)
			-- the other hand holds on lower down, and later lifts the hat to the bus
			local hat = ease(0.76, 0.8) * (1 - ease(0.84, 0.88))
			local low = (pole * cf(0, -26, 0)).Position
			local brim = (body * cf(20, 156, -8)).Position
			reach(
				(body * cf(21, 118, -3)).Position,
				low:Lerp(brim, hat),
				"arm2",
				"fore2",
				(body * cf(1, -0.6, 0)).Position - body.Position
			)
			-- he looks up at his work, then down at the bus
			local neck = body * cf(0, 138, -2)
			local up = ease(0.44, 0.52) * (1 - ease(0.64, 0.7))
			local down = ease(0.66, 0.74) * (1 - ease(0.88, 0.94))
			local ahead = neck.LookVector
			local dir =
				ahead:Lerp((star - neck.Position).Unit, up * 0.8):Lerp((v3(0, 30, 0) - neck.Position).Unit, down)
			set(
				"head",
				CFrame.lookAt(neck.Position, neck.Position + dir) * ang(0, 0, down * 0.12 + sin(time * 0.6) * 0.02)
			)
		end,
	},
}

return land
