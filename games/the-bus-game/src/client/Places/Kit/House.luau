--!strict
--!native
--[[ House: walls with real openings, roofs of single shingles, windows with a lit room behind the glass, doors.
Everything is carved in the frame of the house: x to the right as you look at its front, y up from the ground, z out of the
front wall towards the bus (the front wall is z = 0). ]]
local Client = script.Parent.Parent.Parent
local Mesh = require(Client.Kit.Mesh)
local Carve = require(Client.Road.Kit.Carve)
local Craft = require(script.Parent.Craft)
local Pane = require(script.Parent.Pane)

local House = {}
local v3, v2, cf, ang = Vector3.new, Vector2.new, CFrame.new, CFrame.Angles
local pi, sin, cos, noise = math.pi, math.sin, math.cos, math.noise
local c = Color3.fromRGB
local vary = Craft.vary
type B = Craft.B
type Set = Craft.Set
export type Hole = { number } -- x0, x1, y0, y1

-- more orange than it should look: the storm paints everything a little green
House.WARM = c(255, 142, 66)

local function hash(a: number, b: number): number
	local s = sin(a * 127.1 + b * 311.7) * 43758.5453
	return s - math.floor(s)
end
House.hash = hash

-- the pieces of a row from x0 to x1 that no hole takes away
local function spans(x0: number, x1: number, y0: number, y1: number, holes: { Hole }): { Vector2 }
	local out = { v2(x0, x1) }
	for _, h in holes do
		if y1 > h[3] + 0.02 and y0 < h[4] - 0.02 then
			local next_ = {}
			for _, s in out do
				if h[1] > s.X then
					table.insert(next_, v2(s.X, math.min(s.Y, h[1])))
				end
				if h[2] < s.Y then
					table.insert(next_, v2(math.max(s.X, h[2]), s.Y))
				end
				if h[1] >= s.Y or h[2] <= s.X then
					table.insert(next_, s)
				end
			end
			out = {}
			for _, s in next_ do
				local twice = false
				for _, o in out do
					twice = twice or (math.abs(o.X - s.X) < 0.01 and math.abs(o.Y - s.Y) < 0.01)
				end
				if s.Y - s.X > 0.05 and not twice then
					table.insert(out, s)
				end
			end
		end
	end
	return out
end

-- a board on a wall without the sides nobody sees: front, lower edge and both ends
function House.board(b: B, at: CFrame, w: number, h: number, d: number, col: Color3)
	local x, y, z = w / 2, h / 2, d / 2
	local p = {
		b:vert(at * v3(-x, -y, z), vary(col, 0.94)),
		b:vert(at * v3(x, -y, z), vary(col, 0.94)),
		b:vert(at * v3(x, y, z), col),
		b:vert(at * v3(-x, y, z), col),
		b:vert(at * v3(-x, -y, -z), vary(col, 0.6)),
		b:vert(at * v3(x, -y, -z), vary(col, 0.6)),
		b:vert(at * v3(x, y, -z), vary(col, 0.6)),
		b:vert(at * v3(-x, y, -z), vary(col, 0.6)),
	}
	b:quad(p[1], p[2], p[3], p[4])
	b:quad(p[5], p[6], p[2], p[1])
	b:quad(p[2], p[6], p[7], p[3])
	b:quad(p[5], p[1], p[4], p[8])
end

-- weatherboards, each a little different. edge(y) = from which x to which x the wall goes at that height
function House.clap(
	b: B,
	at: CFrame,
	y0: number,
	y1: number,
	edge: (y: number) -> (number, number),
	holes: { Hole },
	col: Color3,
	row: number?
)
	local h = row or 0.86
	local n = math.ceil((y1 - y0) / h - 0.01)
	h = (y1 - y0) / n
	for i = 0, n - 1 do
		local y = y0 + i * h
		local a0, a1 = edge(y)
		local b0, b1 = edge(y + h)
		local x0, x1 = math.max(a0, b0), math.min(a1, b1)
		x0, x1 = (a0 + x0) / 2, (a1 + x1) / 2
		if x1 - x0 < 0.2 then
			continue
		end
		for _, s in spans(x0, x1, y, y + h, holes) do
			-- long boards are two boards
			local cuts = { s.X, s.Y }
			if s.Y - s.X > 9 then
				cuts = { s.X, s.X + (s.Y - s.X) * (0.3 + hash(i, s.X) * 0.4), s.Y }
			end
			for k = 1, #cuts - 1 do
				local x, w = (cuts[k] + cuts[k + 1]) / 2, cuts[k + 1] - cuts[k]
				local t = hash(i * 3.1 + k, x)
				House.board(
					b,
					at * cf(x, y + h / 2, 0) * ang(-0.13, 0, (t - 0.5) * 0.008),
					w - 0.05,
					h + 0.12,
					0.3,
					vary(col, 0.88 + t * 0.2)
				)
			end
		end
	end
end

-- a rendered or stone wall: one skin with a coloured noise, so that lamps can paint light on it
function House.skin(
	b: B,
	at: CFrame,
	y0: number,
	y1: number,
	edge: (y: number) -> (number, number),
	holes: { Hole },
	paint: (x: number, y: number) -> Color3,
	step: number?,
	bulge: ((x: number, y: number) -> number)?
)
	local s = step or 1.4
	local ys: { number } = { y0, y1 }
	local lo: number = 1e9
	local hi: number = -1e9
	for i = 0, 8 do
		local a: number, d: number = edge(y0 + (y1 - y0) * i / 8)
		lo = math.min(lo, a)
		hi = math.max(hi, d)
	end
	local xs: { number } = { lo, hi }
	local function cut(list: { number }, at_: number, from: number, to: number)
		if at_ > from and at_ < to then
			table.insert(list, at_)
		end
	end
	for _, h in holes do
		cut(xs, h[1], lo, hi)
		cut(xs, h[2], lo, hi)
		cut(ys, h[3], y0, y1)
		cut(ys, h[4], y0, y1)
	end
	local function fine(list: { number }): { number }
		table.sort(list)
		local out = {}
		for i = 1, #list - 1 do
			local n = math.max(1, math.ceil((list[i + 1] - list[i]) / s))
			for k = 0, n - 1 do
				table.insert(out, list[i] + (list[i + 1] - list[i]) * k / n)
			end
		end
		table.insert(out, list[#list])
		return out
	end
	xs = fine(xs)
	ys = fine(ys)
	local out = at.LookVector * -1
	for j = 1, #ys - 1 do
		for i = 1, #xs - 1 do
			local mx, my = (xs[i] + xs[i + 1]) / 2, (ys[j] + ys[j + 1]) / 2
			local open = false
			for _, h in holes do
				open = open or (mx > h[1] and mx < h[2] and my > h[3] and my < h[4])
			end
			if open or xs[i + 1] - xs[i] < 0.001 or ys[j + 1] - ys[j] < 0.001 then
				continue
			end
			local ids = {}
			for k, q in { { i, j }, { i + 1, j }, { i + 1, j + 1 }, { i, j + 1 } } do
				local y = ys[q[2]]
				local e0, e1 = edge(y)
				local x = math.clamp(xs[q[1]], e0, e1)
				ids[k] = b:vert(at * v3(x, y, if bulge then bulge(x, y) else 0), paint(x, y))
			end
			Carve.face(b, ids[1], ids[2], ids[3], ids[4], out)
		end
	end
end

-- a roof along a bent line. line = { (y, z) ... } from the eave up; along x from x0 to x1. Single shingles, nothing repeats
export type Shingle = {
	row: number?,
	wide: number?,
	round: boolean?,
	thick: number?,
	moss: number?,
	skip: { Hole }?,
	under: Color3?,
}
function House.shingles(b: B, at: CFrame, line: { Vector2 }, x0: number, x1: number, cols: { Color3 }, o: Shingle?)
	local q: Shingle = o or {}
	local row, wide, thick = q.row or 1.35, q.wide or 1.25, q.thick or 0.24
	-- even steps along the line
	local long = 0
	for i = 1, #line - 1 do
		long += (line[i + 1] - line[i]).Magnitude
	end
	local function point(s: number): (Vector2, Vector2)
		local left = math.clamp(s, 0, long)
		for i = 1, #line - 1 do
			local d = line[i + 1] - line[i]
			local m = d.Magnitude
			if left <= m or i == #line - 1 then
				return line[i] + d * (left / m), d.Unit
			end
			left -= m
		end
		return line[#line], v2(1, 0)
	end
	-- the boards you see from below where the roof stands out over a wall
	local low = q.under or c(150, 104, 74)
	local half = math.ceil(long / 3)
	for i = 0, half - 1 do
		local p, pd = point(i / half * long)
		local r, rd = point((i + 1) / half * long)
		local a, e = p + v2(pd.Y, -pd.X) * -0.1, r + v2(rd.Y, -rd.X) * -0.1
		if q.skip then
			break
		end
		local ids = {
			b:vert(at * v3(x0, a.X, a.Y), low),
			b:vert(at * v3(x1, a.X, a.Y), low),
			b:vert(at * v3(x1, e.X, e.Y), vary(low, 0.86)),
			b:vert(at * v3(x0, e.X, e.Y), vary(low, 0.86)),
		}
		local along = at:VectorToWorldSpace(v3(0, pd.X, pd.Y))
		local down = along:Cross(at.RightVector)
		Carve.face(b, ids[1], ids[2], ids[3], ids[4], if down.Y > 0 then -down else down)
	end
	local n = math.ceil(long / row)
	row = long / n
	for i = 0, n - 1 do
		local p, d = point((i + 0.5) * row)
		-- x along the eave, z up the slope, y out of the roof
		local up = v3(0, d.X, d.Y)
		local right = v3(1, 0, 0)
		local out = up:Cross(right).Unit
		if out.Y < 0 then
			out = -out
		end
		local frame = at * CFrame.fromMatrix(v3(0, p.X, p.Y), right, out, right:Cross(out))
		local count = math.floor((x1 - x0) / wide)
		local w = (x1 - x0) / count
		for k = 0, count do
			local x = x0 + (k + (if i % 2 == 0 then 0.5 else 0)) * w
			local ww = w
			if i % 2 == 1 and (k == 0 or k == count) then
				ww = w / 2
				x += if k == 0 then w / 4 else -w / 4
			elseif i % 2 == 0 and k == count then
				continue
			end
			local h1, h2 = hash(i * 7.3, k * 3.1), hash(k * 5.7, i * 1.9)
			if q.skip then
				local gone = false
				for _, h in q.skip :: { Hole } do
					gone = gone or (x > h[1] and x < h[2] and p.X > h[3] and p.X < h[4])
				end
				if gone then
					continue
				end
			end
			local col = vary(cols[1 + math.floor(h1 * #cols * 0.999)], 0.86 + h2 * 0.24)
			if q.moss and h1 * 0.5 + noise(x * 0.2, i * 0.31, 7) + 0.1 > 1 - (q.moss :: number) then
				col = col:Lerp(c(120, 148, 70), 0.7)
			end
			local tilt = ang(-0.1 - h2 * 0.04, (h1 - 0.5) * 0.05, 0)
			local deep = row * (1.25 + h2 * 0.14)
			House.tile(
				b,
				frame * cf(x, thick * 0.4 + h1 * 0.05, 0) * tilt,
				ww - 0.06,
				deep,
				thick,
				col,
				q.round == true
			)
		end
	end
end

-- one shingle: its top and the edges you can see. x along the eave, z down the slope
function House.tile(b: B, at: CFrame, w: number, deep: number, thick: number, col: Color3, round: boolean)
	local e: { Vector2 } = if round
		then {
			v2(-w / 2, -deep / 2),
			v2(-w / 2, deep * 0.2),
			v2(-w * 0.32, deep * 0.42),
			v2(0, deep * 0.52),
			v2(w * 0.32, deep * 0.42),
			v2(w / 2, deep * 0.2),
			v2(w / 2, -deep / 2),
		}
		else { v2(-w / 2, -deep / 2), v2(-w / 2, deep / 2), v2(w / 2, deep / 2), v2(w / 2, -deep / 2) }
	local top, low = {}, {}
	local dark = vary(col, 0.7)
	for i, p in e do
		top[i] = b:vert(at * v3(p.X, thick / 2, p.Y), if p.Y > 0 then col else vary(col, 0.82))
		low[i] = b:vert(at * v3(p.X, -thick / 2, p.Y), dark)
	end
	local up = at.UpVector
	for i = 2, #e - 1 do
		Carve.tri(b, top[1], top[i], top[i + 1], up)
	end
	for i = 1, #e - 1 do
		local m = (e[i] + e[i + 1]) / 2
		Carve.face(b, top[i], top[i + 1], low[i + 1], low[i], at:VectorToWorldSpace(v3(m.X, 0, m.Y + deep * 0.1)))
	end
end

-- bricks around a line that bends: chimneys
function House.stack(
	b: B,
	path: { CFrame },
	size: (t: number) -> Vector2,
	cols: { Color3 },
	cap: Color3?,
	inner: Color3? -- the middle of the front in another colour
)
	for i, at in path do
		local t = (i - 1) / (#path - 1)
		local s = size(t)
		local h = if i < #path
			then (path[i + 1].Position - at.Position).Magnitude
			else (at.Position - path[i - 1].Position).Magnitude
		for side = 0, 3 do
			local w = if side % 2 == 0 then s.X else s.Y
			local d = if side % 2 == 0 then s.Y else s.X
			local n = math.max(1, math.floor(w / 0.95 + 0.5))
			for k = 0, n - 1 do
				local r = hash(i * 3.7 + side, k * 2.3 + side * 11)
				b:box(
					v3(w / n - 0.07, h - 0.07, 0.5),
					0.03,
					at * ang(0, side * pi / 2, 0) * cf(-w / 2 + (k + 0.5) * w / n, 0, d / 2 - 0.22 + (r - 0.5) * 0.12),
					vary(
						if inner
								and side == 0
								and k > 0
								and k < n - 1
								and i > 2
								and i < #path - 1
							then inner
							else cols[1 + math.floor(r * #cols * 0.999)],
						0.84 + r * 0.26
					)
				)
			end
		end
		b:box(v3(s.X - 0.3, h + 0.02, s.Y - 0.3), 0.02, at, c(120, 96, 84))
	end
	if cap then
		local at, s = path[#path], size(1)
		b:box(v3(s.X + 0.7, 0.4, s.Y + 0.7), 0.1, at * cf(0, 0.55, 0), cap)
		b:lathe(
			{ v2(0.55, 0), v2(0.62, 1), v2(0.75, 1.05), v2(0.75, 1.3), v2(0.5, 1.3), v2(0.4, 0.4) },
			10,
			at * cf(0, 0.7, 0),
			c(200, 108, 74)
		)
	end
end

-- ---------------------------------------------------------------- rooms behind windows
--[[ kind: "kitchen" "beds" "books" "plain"; wall: colour of the paper; two: the stripe in it.
at = middle of the opening on the wall, z out. The room goes back into the house and shines by itself. ]]
export type Room = { kind: string?, wall: Color3?, two: Color3?, deep: number?, dim: number?, seed: number? }
function House.room(s: Set, at: CFrame, w: number, h: number, o: Room?)
	Craft.rest()
	local q: Room = o or {}
	local b = Craft.new()
	local deep = q.deep or 3.4
	local seed = q.seed or 1
	local paper = q.wall or c(222, 176, 120)
	local two = q.two or vary(paper, 0.88)
	local W, H = w + 1.6, h + 1.5 -- wider than the hole, so you never see its end
	local dim = q.dim or 1
	local light = v3(0, h * 0.34, -deep * 0.52)
	local function lit(p: Vector3, col: Color3, up: number?): Color3
		local d = (p - light).Magnitude
		local k = (0.4 + 1.05 * math.max(0, 1 - d / (W * 0.95)) ^ 1.1) * dim * (up or 1)
		local r = Color3.new(col.R * k * 1.12, col.G * k * 0.94, col.B * k * 0.72)
		return Craft.self(Color3.new(math.min(r.R, 1), math.min(r.G, 1), math.min(r.B, 1)), 0.7)
	end
	local function wall(
		o0: Vector3,
		x: Vector3,
		y: Vector3,
		nx: number,
		ny: number,
		out: Vector3,
		col: (number, number) -> Color3
	)
		local ids = {}
		for j = 0, ny do
			for i = 0, nx do
				local p = o0 + x * (i / nx) + y * (j / ny)
				ids[j * (nx + 1) + i] = b:vert(p, lit(p, col(i, j)))
			end
		end
		for j = 0, ny - 1 do
			for i = 0, nx - 1 do
				local k = j * (nx + 1) + i
				Carve.face(b, ids[k], ids[k + 1], ids[k + nx + 2], ids[k + nx + 1], out)
			end
		end
	end
	local x0, y0 = -W / 2, -H / 2
	local n = math.ceil(W / 0.42) // 2 * 2
	-- striped paper: every stripe has its own corners, so the edge between two is sharp
	for i = 0, n - 1 do
		local col = if i % 2 == 0 then paper else two
		wall(v3(x0 + W * i / n, y0, -deep), v3(W / n, 0, 0), v3(0, H, 0), 1, 5, v3(0, 0, 1), function()
			return col
		end)
	end
	for _, e in { -1, 1 } do
		wall(v3(e * W / 2, y0, -deep), v3(0, 0, deep), v3(0, H, 0), 3, 5, v3(-e, 0, 0), function()
			return vary(paper, 0.86)
		end)
	end
	wall(v3(x0, y0, -deep), v3(W, 0, 0), v3(0, 0, deep), 5, 3, v3(0, 1, 0), function()
		return c(150, 96, 60)
	end)
	wall(v3(x0, y0 + H, -deep), v3(W, 0, 0), v3(0, 0, deep), 5, 3, v3(0, -1, 0), function()
		return c(236, 214, 176)
	end)
	local from = #b.p + 1
	local BROWN, CREAM = c(140, 84, 52), c(244, 228, 196)
	-- the lamp
	b:tube({ light + v3(0, H * 0.2, 0), light }, 0.04, 4, BROWN)
	b:lathe({ v2(0.1, 0.42), v2(0.8, -0.03), v2(0.85, 0), v2(0.16, 0.5) }, 12, cf(light), c(206, 84, 62))
	local floor = y0 + 0.02
	local kind = q.kind or "plain"
	if kind == "kitchen" then
		-- a shelf with plates and jars, a table with a big pot, spoons on hooks
		local y = h * 0.12
		b:box(v3(W * 0.8, 0.12, 0.7), 0.03, cf(0, y, -deep + 0.4), BROWN)
		for i = 0, math.floor(W * 0.8 / 0.7) - 1 do
			local x = -W * 0.4 + 0.45 + i * 0.7
			if i % 3 == 0 then
				b:lathe(
					{ v2(0.3, 0), v2(0.34, 0.06), v2(0, 0.04) },
					12,
					cf(x, y + 0.42, -deep + 0.24) * ang(pi / 2 - 0.2, 0, 0),
					CREAM
				)
			else
				b:lathe(
					{ v2(0.2, 0), v2(0.22, 0.4), v2(0.12, 0.5), v2(0.14, 0.62), v2(0, 0.62) },
					8,
					cf(x, y + 0.06, -deep + 0.4),
					({ c(206, 78, 62), c(74, 140, 128), c(226, 156, 58) })[1 + (i + seed) % 3]
				)
			end
		end
		b:box(v3(W * 0.62, 0.18, 1.3), 0.04, cf(-0.2, -h * 0.3, -deep * 0.5), c(196, 132, 80))
		b:lathe(
			{ v2(0.5, 0), v2(0.62, 0.14), v2(0.62, 0.66), v2(0.7, 0.7), v2(0.3, 0.86), v2(0, 0.9) },
			14,
			cf(-0.5, -h * 0.3 + 0.1, -deep * 0.5),
			c(204, 84, 60)
		)
		for i = -1, 1 do
			b:lathe(
				{ v2(0.12, 0), v2(0.24, 0.16), v2(0, 0.1) },
				8,
				cf(0.7 + i * 0.44, -h * 0.3 + 0.1, -deep * 0.4 + i * 0.1),
				CREAM
			)
		end
	elseif kind == "beds" then
		-- two small beds, a star on the wall
		for i, e in { -1, 1 } do
			local x = e * W * 0.25
			b:box(v3(W * 0.36, 0.5, deep * 0.8), 0.1, cf(x, floor + 0.5, -deep * 0.52), BROWN)
			Carve.cushion(
				b,
				v3(W * 0.35, 0.6, deep * 0.55),
				cf(x, floor + 0.9, -deep * 0.42),
				({ c(206, 84, 66), c(70, 130, 140) })[i],
				6,
				14
			)
			Carve.cushion(b, v3(W * 0.26, 0.4, 0.6), cf(x, floor + 1, -deep * 0.82), CREAM, 3, 12)
			b:box(v3(W * 0.37, 1.7, 0.14), 0.05, cf(x, floor + 0.9, -deep + 0.14), BROWN)
		end
		b:box(v3(1.1, 0.8, 0.06), 0.02, cf(0.2, h * 0.16, -deep + 0.06), CREAM)
		b:box(v3(0.9, 0.6, 0.04), 0.01, cf(0.2, h * 0.16, -deep + 0.1), c(84, 128, 160))
	elseif kind == "books" then
		for r = 0, 2 do
			local y = -h * 0.36 + r * h * 0.27
			b:box(v3(W * 0.7, 0.1, 0.6), 0.02, cf(W * 0.1, y, -deep + 0.35), BROWN)
			local x = -W * 0.24
			local k = 0
			while x < W * 0.42 do
				k += 1
				local t = hash(k + seed, r)
				local bw = 0.13 + t * 0.12
				b:box(
					v3(bw, h * (0.14 + t * 0.07), 0.4),
					0.02,
					cf(x, y + h * 0.1, -deep + 0.34) * ang(0, 0, if t > 0.86 then 0.2 else 0),
					({ c(206, 78, 62), c(44, 118, 120), c(226, 156, 58), c(104, 74, 130), CREAM })[1 + math.floor(
						t * 4.99
					)]
				)
				x += bw + 0.03
			end
		end
		-- the back of an armchair
		Carve.cushion(b, v3(1.7, 1.9, 0.7), cf(-W * 0.26, -h * 0.3, -deep * 0.5), c(86, 146, 128), 4, 14)
	else
		b:box(v3(1.3, 1, 0.08), 0.03, cf(-w * 0.2, h * 0.08, -deep + 0.08), BROWN)
		b:box(v3(1.05, 0.76, 0.05), 0.01, cf(-w * 0.2, h * 0.08, -deep + 0.13), c(120, 160, 120))
		b:lathe({ v2(0.3, 0), v2(0.42, 0.6), v2(0, 0.6) }, 10, cf(w * 0.24, -h * 0.42, -deep * 0.3), c(204, 108, 72))
		b:blob(
			v3(1.2, 1.2, 1.1),
			1,
			cf(w * 0.24, -h * 0.42 + 1, -deep * 0.3),
			c(96, 150, 84),
			Mesh.rough(0.25, 2, seed)
		)
	end
	for i = from, #b.p do
		b.c[i] = lit(b.p[i], b.c[i], 1.05)
	end
	-- the bulb, last: it is brighter than all
	b:blob(Vector3.one * 0.5, 1, cf(light - v3(0, 0.06, 0)), c(255, 226, 160))
	s:lay("glow", b, at)
end

-- ---------------------------------------------------------------- windows
export type Window = {
	frame: Color3?,
	shutter: Color3?,
	box: boolean?, -- flowers under it
	bloom: Color3?,
	room: Room?,
	curtain: Color3?,
	bars: number?, -- upright bars (default 1)
	round: boolean?,
	sill: boolean?,
	seed: number?,
	pane: Pane.Lit?, -- only a lit pane, no room behind it
}
local function flowers(s: Set, at: CFrame, w: number, col: Color3, seed: number)
	local g, f = Craft.new(), Craft.new()
	local n = math.floor(w / 0.36)
	for i = 0, n - 1 do
		local x = -w / 2 + (i + 0.5) * w / n
		local t = hash(i, seed)
		g:blob(
			v3(0.8, 0.6 + t * 0.3, 0.8),
			1,
			at * cf(x, 0.1 + t * 0.1, t * 0.1),
			vary(c(92, 138, 66), 0.8 + t * 0.4),
			Mesh.rough(0.3, 2, i)
		)
		for k = 0, 1 do
			local q = at * cf(x + (hash(i, k + 3) - 0.5) * 0.4, 0.42 + hash(k, i) * 0.3, 0.2 + hash(i + k, 9) * 0.3)
			f:lathe(
				{ v2(0.05, -0.05), v2(0.17, 0.02), v2(0.12, 0.1), v2(0, 0.12) },
				6,
				q * ang(0.5, i, 0),
				if (i + k) % 4 == 0 then c(250, 232, 200) else vary(col, 0.9 + t * 0.2)
			)
		end
	end
	s:lay("leaf", g)
	s:lay("plain", f)
end
House.flowers = flowers

function House.window(s: Set, at: CFrame, w: number, h: number, o: Window?)
	local q: Window = o or {}
	table.insert(s.panes, { at, w, h })
	local frame = q.frame or c(246, 232, 204)
	local pane = q.pane
	if pane then
		s:put("glow", function(b)
			Pane.lit(b, at * cf(0, 0, -0.42), w, h, pane)
		end, nil, { low = 1, high = 1, under = 0, grain = 0 })
	else
		House.room(s, at * cf(0, 0, -0.35), w, h, q.room)
	end
	local wood = Craft.new()
	local function bar(size: Vector3, p: CFrame, col: Color3?)
		wood:box(size, 0.07, at * p, col or frame)
	end
	if q.round then
		local r = w / 2
		local path = {}
		for i = 0, 23 do
			local a = i / 24 * 2 * pi
			path[i + 1] = {
				p = at * v3(cos(a) * r, sin(a) * r, 0),
				u = at:VectorToWorldSpace(v3(cos(a), sin(a), 0)),
				v = at:VectorToWorldSpace(v3(0, 0, 1)),
			}
		end
		Carve.sweep(wood, path, Carve.bar(-0.1, 0.5, -0.5, 0.42, 0.1), frame, true)
		bar(v3(0.16, h, 0.18), cf(0, 0, -0.1))
		bar(v3(w, 0.16, 0.18), cf(0, 0, -0.1))
		s:lay("wood", wood)
		local g = Craft.new()
		g:lathe({ v2(r, 0), v2(0, 0.01) }, 20, at * cf(0, 0, -0.2) * ang(pi / 2, 0, 0), c(214, 226, 240))
		s:lay("glass", g)
		return
	end
	for _, e in { -1, 1 } do
		bar(v3(0.42, h + 0.5, 0.5), cf(e * (w / 2 + 0.12), 0, 0.12))
		-- the reveal, so that the wall is thick
		bar(v3(0.12, h, 0.7), cf(e * w / 2, 0, -0.3), vary(frame, 0.8))
	end
	bar(v3(w + 1, 0.52, 0.62), cf(0, h / 2 + 0.2, 0.14))
	bar(v3(w + 1.3, 0.2, 0.9), cf(0, h / 2 + 0.5, 0.2))
	bar(v3(w, 0.12, 0.7), cf(0, h / 2, -0.3), vary(frame, 0.75))
	if q.sill ~= false then
		bar(v3(w + 1.1, 0.28, 1), cf(0, -h / 2 - 0.1, 0.24))
	end
	local n = q.bars or 1
	for i = 1, n do
		bar(v3(0.16, h, 0.16), cf(-w / 2 + w * i / (n + 1), 0, -0.12))
	end
	bar(v3(w, 0.16, 0.16), cf(0, h * 0.14, -0.12))
	if q.shutter then
		for _, e in { -1, 1 } do
			local hang = at * cf(e * (w / 2 + 0.36), 0, 0.26) * ang(0, e * -0.16, 0) * cf(e * w * 0.24, 0, 0)
			local sw = w * 0.46
			wood:box(v3(sw, h + 0.3, 0.16), 0.05, hang, q.shutter)
			wood:box(v3(sw, 0.3, 0.26), 0.05, hang * cf(0, h / 2, 0), vary(q.shutter, 0.86))
			wood:box(v3(sw, 0.3, 0.26), 0.05, hang * cf(0, -h / 2, 0), vary(q.shutter, 0.86))
			local slats = math.floor(h / 0.5)
			for i = 1, slats - 1 do
				wood:box(
					v3(sw * 0.76, 0.26, 0.14),
					0.03,
					hang * cf(0, -h / 2 + h * i / slats, 0.1) * ang(-0.5, 0, 0),
					vary(q.shutter, 1.12)
				)
			end
		end
	end
	s:lay("wood", wood)
	-- cloth at both sides, in folds
	local cur = q.curtain
	if cur then
		local cl = Craft.new()
		for _, e in { -1, 1 } do
			cl:sheet(w * 0.27, h * 1.04, 9, 5, function(x, z)
				local t = (x / (w * 0.27) + 0.5) * 9
				local pull = 0.12 * sin(t * pi)
				local shine = 0.72 + 0.22 * sin(t * pi) + z / h * 0.12
				-- the lamp of the room shines through it
				return pull,
					Craft.self(Color3.new(cur.R * shine * 1.06, cur.G * shine * 0.88, cur.B * shine * 0.66), 0.86)
			end, at * cf(e * w * 0.365, 0, -0.5) * ang(pi / 2, 0, 0), true)
		end
		-- gathered in the middle
		s:lay("glow", cl)
	end
	local g = Craft.new()
	g:box(v3(w, h, 0.04), 0.01, at * cf(0, 0, -0.2), c(214, 226, 240))
	s:lay("glass", g)
	if q.box then
		s:put("wood", function(b)
			b:box(v3(w + 0.5, 0.75, 0.85), 0.12, nil, q.shutter or frame)
			for _, e in { -1, 1 } do
				b:box(v3(0.2, 0.7, 0.5), 0.05, cf(e * w * 0.36, -0.6, -0.1), frame)
			end
		end, at * cf(0, -h / 2 - 0.62, 0.62))
		flowers(s, at * cf(0, -h / 2 - 0.36, 0.62), w + 0.2, q.bloom or c(226, 86, 72), q.seed or 1)
	end
end

-- ---------------------------------------------------------------- the front door
House.DOOR = v2(4.6, 7.6)
--[[ The way in: a small hall behind the door with a lamp, coats on hooks, boots and a rug, all lit by itself.
paper, two: the wallpaper. coats: colours of what hangs there ]]
function House.hall(s: Set, at: CFrame, paper: Color3, two: Color3, coats: { Color3 }, more: ((b: B) -> ())?)
	Craft.rest()
	local b = Craft.new()
	local W, H, D = 8.4, 9.4, 9
	local light = v3(0, 6.9, -3.6)
	local CREAM, BROWN = c(244, 228, 196), c(140, 84, 52)
	local function wall(
		o0: Vector3,
		x: Vector3,
		y: Vector3,
		nx: number,
		ny: number,
		out: Vector3,
		col: (number, number) -> Color3
	)
		for j = 0, ny - 1 do
			for i = 0, nx - 1 do
				local k = col(i, j)
				local function q(a: number, d: number): number
					return b:vert(o0 + x * (a / nx) + y * (d / ny), k)
				end
				Carve.face(b, q(i, j), q(i + 1, j), q(i + 1, j + 1), q(i, j + 1), out)
			end
		end
	end
	local function stripe(i: number, j: number): Color3
		return if j == 0 then (if i % 4 == 3 then vary(CREAM, 0.8) else CREAM) else if i % 2 == 0 then paper else two
	end
	wall(v3(-W / 2, 0, -D), v3(W, 0, 0), v3(0, H, 0), 18, 4, v3(0, 0, 1), stripe)
	for _, e in { -1, 1 } do
		wall(v3(e * W / 2, 0, -D), v3(0, 0, D), v3(0, H, 0), 18, 4, v3(-e, 0, 0), stripe)
		b:box(v3(0.3, 0.3, D), 0.05, cf(e * (W / 2 - 0.1), H / 4, -D / 2), BROWN)
	end
	wall(v3(-W / 2, 0.02, -D), v3(W, 0, 0), v3(0, 0, D), 8, 9, v3(0, 1, 0), function(i, j)
		return if (i + j) % 2 == 0 then c(238, 218, 184) else c(176, 92, 70)
	end)
	wall(v3(-W / 2, H, -D), v3(W, 0, 0), v3(0, 0, D), 5, 5, v3(0, -1, 0), function()
		return CREAM
	end)
	b:box(v3(W, 0.3, 0.3), 0.05, cf(0, H / 4, -D + 0.1), BROWN)
	-- the stairs go up at the back on the left; on the right a clock and a picture
	for i = 0, 6 do
		b:box(
			v3(2.9, 0.86 * (i + 1), 0.72),
			0.04,
			cf(-2.6, 0.43 * (i + 1), -D + 5.4 - i * 0.72),
			if i % 2 == 0 then BROWN else vary(BROWN, 1.14)
		)
		b:box(v3(0.16, 2.3, 0.16), 0.03, cf(-1.2, 0.86 * (i + 1) + 1.1, -D + 5.4 - i * 0.72), CREAM)
	end
	b:tube({ v3(-1.2, 3.1, -D + 5.4), v3(-1.2, 8.3, -D + 1.1) }, 0.16, 6, BROWN)
	b:lathe(
		{ v2(0.2, 0), v2(0.95, 0), v2(1.05, 0.12), v2(0.95, 0.24), v2(0, 0.24) },
		20,
		cf(1.8, 5.6, -D + 0.1) * ang(pi / 2, 0, 0),
		BROWN
	)
	b:lathe({ v2(0.8, 0), v2(0, 0.02) }, 20, cf(1.8, 5.6, -D + 0.36) * ang(pi / 2, 0, 0), CREAM)
	b:box(v3(0.09, 0.6, 0.05), 0.01, cf(1.8, 5.84, -D + 0.42), c(60, 40, 40))
	b:box(v3(0.4, 0.09, 0.05), 0.01, cf(1.98, 5.6, -D + 0.42), c(60, 40, 40))
	-- a rail with hooks, coats of all sizes, boots below them in a row
	b:box(v3(0.2, 0.4, 6), 0.05, cf(W / 2 - 0.2, 5.1, -4.3), BROWN)
	for i, col in coats do
		local z = -1.5 - (i - 1) * 1.35
		local k = if i == 1 then 1.35 else 0.82
		b:loft({
			Mesh.ring(cf(W / 2 - 0.75, 4.9 - 2.4 * k, z) * ang(pi / 2, 0, 0), 0.95, 1.3 * k, 10, 2.4),
			Mesh.ring(cf(W / 2 - 0.72, 4.4, z) * ang(pi / 2, 0, 0), 0.8, 1.05 * k, 10, 2.4),
			Mesh.ring(cf(W / 2 - 0.75, 4.9, z) * ang(pi / 2, 0, 0), 0.5 * k, 0.4, 10, 2.4),
		}, col)
		b:box(v3(0.12, 0.3, 0.12), 0.03, cf(W / 2 - 0.36, 5, z), c(222, 170, 90))
		for _, e in { -0.25, 0.25 } do
			local boot = cf(W / 2 - 1, 0, z + e * 1.2)
			b:lathe(
				{ v2(0.2, 0), v2(0.22, 0.2), v2(0.17, 0.5), v2(0.2, 0.9 * k), v2(0.14, 0.9 * k) },
				8,
				boot,
				vary(col, 0.75)
			)
			b:blob(v3(0.62, 0.34, 0.36), 1, boot * cf(-0.22, 0.15, 0), vary(col, 0.75))
		end
	end
	-- a runner, an umbrella stand, a table with a letter, the lamp
	for i, r in { v2(3.2, 7.4), v2(2.8, 7), v2(2.2, 6.4) } do
		b:box(v3(r.X, 0.05, r.Y), 0.02, cf(0.6, 0.03 + i * 0.02, -4.1), ({ c(150, 60, 58), CREAM, c(52, 104, 112) })[i])
	end
	b:lathe({ v2(0.4, 0), v2(0.5, 1.7), v2(0.42, 1.7), v2(0.35, 0.2) }, 10, cf(-3.4, 0, -0.9), c(64, 116, 112))
	for i = 0, 1 do
		b:tube(
			{ v3(-3.4 + i * 0.2, 0.3, -0.9), v3(-3.6 + i * 0.5, 2.7, -0.8 - i * 0.3) },
			0.11,
			5,
			({ c(206, 78, 62), c(226, 156, 58) })[i + 1]
		)
	end
	b:tube({ v3(0, H, light.Z), light + v3(0, 0.7, 0) }, 0.05, 4, BROWN)
	b:lathe({ v2(0.1, 0.8), v2(1.05, 0.05), v2(1.15, 0.1), v2(0.2, 0.9) }, 14, cf(light), c(222, 150, 66))
	if more then
		more(b)
	end
	-- light by hand: warm around the lamp, darker in the corners
	for i, p in b.p do
		local d = (p - light).Magnitude
		local k = 0.36 + 1 * math.max(0, 1 - d / 9.5) ^ 1.15
		local col = b.c[i]
		b.c[i] = Craft.self(
			Color3.new(math.min(col.R * k * 1.12, 1), math.min(col.G * k * 0.95, 1), math.min(col.B * k * 0.74, 1)),
			0.72
		)
	end
	b:blob(Vector3.one * 0.85, 2, cf(light + v3(0, -0.05, 0)), c(255, 226, 160))
	s:lay("glow", b, at)
end

-- the leaf, with its hinge at the origin; it opens into the house. Its middle is at x = w / 2. mark(b, at) draws the mark
function House.leaf(col: Color3, frame: Color3, mark: (b: B, at: CFrame) -> ()): MeshPart?
	local w, h = House.DOOR.X, House.DOOR.Y
	return Craft.piece("Door", "plain", function(b)
		local n = 5
		for i = 0, n - 1 do
			b:box(v3(w / n - 0.04, h, 0.34), 0.06, cf((i + 0.5) * w / n, h / 2, 0), vary(col, 0.94 + hash(i, 2) * 0.12))
		end
		for _, y in { 0.5, h - 0.5 } do
			b:box(v3(w - 0.1, 0.62, 0.46), 0.08, cf(w / 2, y, 0), vary(col, 0.84))
		end
		-- a pale oval field, and the number of the house on it: to be read from the door of the bus
		local mid = cf(w / 2, h * 0.6, 0.2)
		local from = #b.p
		b:lathe(
			{ v2(1.6, 0), v2(1.6, 0.12), v2(1.46, 0.2), v2(1.36, 0.12), v2(0, 0.12) },
			28,
			mid * ang(pi / 2, 0, 0),
			{ frame, frame, frame, c(250, 238, 212), c(250, 238, 212) }
		)
		for i = from + 1, #b.p do
			b.p[i] = v3(w / 2 + (b.p[i].X - w / 2) * 1.2, b.p[i].Y, b.p[i].Z)
		end
		mark(b, mid * cf(0, 0, 0.14))
		-- a brass knob and the letter box
		local BRASS = c(232, 176, 84)
		b:lathe(
			{ v2(0.3, 0), v2(0.3, 0.06), v2(0.1, 0.1), v2(0.1, 0.25), v2(0.24, 0.32), v2(0.24, 0.48), v2(0, 0.56) },
			12,
			cf(w - 0.55, h * 0.42, 0.2) * ang(pi / 2, 0, 0),
			BRASS
		)
		b:box(v3(1.5, 0.42, 0.1), 0.04, cf(w / 2, h * 0.25, 0.22), BRASS)
		b:box(v3(1.1, 0.12, 0.06), 0.02, cf(w / 2, h * 0.25, 0.28), c(70, 48, 40))
	end, { low = 0.94, high = 1.03, under = 0.1, grain = 0.03 })
end

return House
