--!strict
--!native
--[[ Homes: crooked storybook houses, a street lamp, washing on a line and cats. TOWN and HILL build with the same pieces.
Every function gives a builder for what is painted, and a second one for what glows. ]]
local Mesh = require(script.Parent.Mesh)
local Carve = require(script.Parent.Carve)
local Tree = require(script.Parent.Parent.Parent.Kit.Tree)

local Homes = {}
local v3, cf, ang, v2 = Vector3.new, CFrame.new, CFrame.Angles, Vector2.new
local c = Color3.fromRGB
local pi, cos, sin, clamp = math.pi, math.cos, math.sin, math.clamp
local WHITE = Color3.new(1, 1, 1)
local STONE, CREAM = c(150, 152, 178), c(238, 222, 196)
local WOOD, IRON = c(104, 70, 62), c(58, 60, 92)
local PANE = c(44, 60, 110)

local function tone(col: Color3, k: number): Color3
	return Color3.new(math.min(col.R * k, 1), math.min(col.G * k, 1), math.min(col.B * k, 1))
end
Homes.tone = tone

export type Plan = {
	w: number,
	d: number,
	floors: { number },
	wall: Color3,
	roof: Color3,
	gable: boolean,
	seed: number,
	timber: boolean,
	free: boolean?, -- nothing stands beside it: windows and ivy on its sides too
}

-- Every house: floors that lean over the street a little more each time, a swooping roof, and all the small things.
function Homes.house(o: Plan): (Carve.Builder, Carve.Builder)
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
		if o.free then
			for _, s in { -1, 1 } do
				local side = cf(s * w / 2, y + h * 0.54, out / 2 + (if i % 2 == 0 then -2.2 else 2.4))
					* ang(0, s * pi / 2, 0)
				b:box(v3(3.4, 4.2, 0.36), 0.08, side, CREAM)
				b:box(v3(2.7, 3.5, 0.42), 0.02, side, PANE)
				if (i + s + o.seed) % 3 == 0 then
					g:box(v3(2.65, 3.45, 0.1), 0.02, side * cf(0, 0, 0.2), WHITE)
				end
				b:box(v3(0.2, 3.5, 0.2), 0.03, side * cf(0, 0, 0.26), CREAM)
				b:box(v3(2.7, 0.2, 0.2), 0.03, side * cf(0, 0.3, 0.26), CREAM)
				b:box(v3(3.9, 0.35, 0.9), 0.08, side * cf(0, -2.2, 0.3), CREAM)
				for _, q in { -1, 1 } do
					b:box(
						v3(1.2, 3.9, 0.2),
						0.05,
						side * cf(q * 2.35, 0, 0.22) * ang(0, q * -0.22, 0),
						tone(o.roof, 1.15)
					)
				end
				for _, z in { -(o.d + out) / 2 + 0.35, (o.d + out) / 2 - 0.35 } do
					b:box(v3(0.3, h, 0.7), 0.06, cf(s * (w / 2 + 0.05), y + h / 2, out / 2 + z), WOOD)
				end
				if i > 1 then
					b:box(v3(0.4, 0.6, o.d + out), 0.1, cf(s * (w / 2 + 0.05), y + 0.1, out / 2), WOOD)
				end
				-- ivy climbs up from a corner
				if i == 1 and (o.seed + s) % 2 == 0 then
					Tree.ivy(b, cf(s * (w / 2 + 0.05), 0, -o.d / 2 + 2.6) * ang(0, s * pi / 2, 0), 13.6, function(t)
						return 2.2 * (1 - t * 0.75)
					end, c(120, 140, 66), 0.85, o.seed)
				end
			end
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
				local size = v3(run.Magnitude + 0.7, 0.45, long / n - 0.06)
				local tile = at
					* cf(0, 0.1 + rng:NextNumber(-0.06, 0.08), ((k - 0.5) / n - 0.5) * long)
					* ang(0, 0, (if s == 1 then 1 else -1) * (if o.gable then 0.05 else -0.05))
				local own = tone(o.roof, rng:NextNumber(0.78, 1.12) * (0.9 + i * 0.02))
				if i == 0 then
					b:box(size, 0.1, tile, own)
				else
					Carve.slab(b, size, 0.1, tile, own)
				end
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
	-- a little out of true, but never falling over
	local lean = rng:NextNumber(-0.012, 0.012)
	local all = y + rise
	local function crooked(p: Vector3): Vector3
		local t = clamp(p.Y / all, 0, 1.2)
		return p
			+ v3(
				p.Y * lean + sin(p.Y * 0.16 + o.seed) * 0.15 * t,
				-cos(p.X / o.w * pi) * 0.9 * clamp((p.Y - y) / rise, 0, 1) * (if o.gable then 0 else 1)
					+ sin(p.X * 0.3 + o.seed) * 0.12 * t,
				t * t * 0.5
			)
	end
	Carve.warp(b, crooked)
	Carve.warp(g, crooked)
	b:paint(function(p, col)
		return tone(col, 0.62 + 0.42 * clamp(p.Y / (y * 0.9), 0, 1))
	end)
	return b, g
end

function Homes.lampPost(): (Carve.Builder, Carve.Builder)
	local b, g = Mesh.new(), Mesh.new()
	-- eight flat sides, each with its own light: round and thin it was a black stick
	local iron = c(84, 86, 126)
	b:lathe({
		v2(0.98, 0),
		v2(0.98, 0.42),
		v2(0.8, 0.62),
		v2(0.62, 0.8),
		v2(0.54, 2),
		v2(0.68, 2.16),
		v2(0.68, 2.4),
		v2(0.4, 2.62),
		v2(0.3, 9.4),
		v2(0.46, 9.56),
		v2(0.46, 9.8),
		v2(0.28, 10.1),
	}, 8, nil, iron)
	b:tube(Mesh.curve({ v3(0, 10, 0), v3(0.1, 11.6, 0), v3(1.4, 12.6, 0), v3(2.7, 12, 0) }, 4), 0.2, 8, iron)
	local IRON = iron
	local ring = {}
	for i = 0, 10 do
		local a = i / 10 * pi * 1.7
		ring[i + 1] = v3(1.1 + cos(a) * 0.6, 11.3 + sin(a) * 0.6, 0)
	end
	b:tube(ring, 0.1, 5, IRON)
	local at = cf(2.7, 9.6, 0)
	b:lathe({ v2(0.95, 2), v2(0.5, 2.35), v2(0.16, 2.6), v2(0, 2.9) }, 6, at, IRON)
	b:lathe({ v2(0, -0.2), v2(0.4, 0), v2(0.52, 0.25) }, 6, at, IRON)
	for i = 0, 5 do
		local a = i / 6 * pi * 2
		b:tube({ at * v3(cos(a) * 0.52, 0.2, sin(a) * 0.52), at * v3(cos(a) * 0.92, 2, sin(a) * 0.92) }, 0.075, 4, IRON)
	end
	g:lathe({ v2(0.4, 0.25), v2(0.8, 1.9), v2(0, 2) }, 6, at, WHITE)
	b:shade({ low = 0.8, high = 1.1 })
	return b, g
end

function Homes.washing(seed: number): Carve.Builder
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

function Homes.cat(seed: number): (Carve.Builder, Carve.Builder)
	local b, g = Mesh.new(), Mesh.new()
	local col = ({ c(46, 44, 74), c(214, 138, 84), c(214, 206, 214) })[seed]
	local light = col:Lerp(WHITE, 0.45)
	-- sits like a pear: one smooth body, wide below, and a large round head right on top of it, as our kids have. No neck
	b:lathe({
		v2(0.7, 0),
		v2(0.94, 0.14),
		v2(1.02, 0.42),
		v2(0.98, 0.74),
		v2(0.86, 1.08),
		v2(0.73, 1.36),
		v2(0.6, 1.58),
		v2(0.42, 1.74),
		v2(0, 1.86),
	}, 22, cf(0, 0, 0.06), col)
	b:blob(v3(1.04, 1.2, 0.5), 2, cf(0, 0.86, -0.62) * ang(-0.24, 0, 0), light)
	b:blob(v3(1.74, 1.38, 1.4), 2, cf(0, 2.16, -0.1), col)
	-- the muzzle, one soft cushion
	b:blob(v3(0.74, 0.44, 0.4), 2, cf(0, 1.93, -0.66), light)
	b:blob(v3(0.16, 0.11, 0.1), 1, cf(0, 2.06, -0.845), c(206, 122, 122))
	for _, s in { -1, 1 } do
		b:blob(v3(0.4, 0.28, 0.5), 2, cf(s * 0.26, 0.14, -0.94), light)
		-- soft ears, the light inside lies flat in them
		local ear = cf(s * 0.5, 2.6, -0.08) * ang(-0.12, -s * 0.2, -s * 0.34)
		b:blob(v3(0.62, 0.98, 0.34), 2, ear, col)
		b:blob(v3(0.36, 0.64, 0.12), 2, ear * cf(0, 0.09, -0.135), light)
		-- dark round eyes that lie in the face. What glows is a thin rim round them
		local eye = cf(s * 0.385, 2.24, -0.69) * ang(0.06, -s * 0.5, 0)
		g:blob(v3(0.29, 0.35, 0.1), 1, eye * cf(0, 0, 0.012), WHITE)
		b:blob(v3(0.25, 0.31, 0.12), 2, eye * cf(0, 0, -0.004), c(38, 30, 46))
		b:blob(v3(0.08, 0.09, 0.05), 1, eye * cf(0.04, 0.07, -0.055), c(255, 250, 240))
	end
	-- the tail lies round the side, to its light tip
	b:tube(
		Mesh.curve({ v3(0.3, 0.2, 0.9), v3(1.02, 0.19, 0.74), v3(1.24, 0.18, -0.1), v3(0.86, 0.18, -0.78) }, 6),
		0.17,
		8,
		col
	)
	b:blob(v3(0.38, 0.36, 0.44), 2, cf(0.84, 0.18, -0.82) * ang(0, 0.7, 0), light)
	b:shade({ low = 0.7, high = 1.1 })
	return b, g
end

Homes.PLANS = {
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
} :: { Plan }

return Homes
