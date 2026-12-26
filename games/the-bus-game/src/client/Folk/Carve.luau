--!strict
--!native
-- Carve: the shapes and painted cloth all passengers are made of. Everything faces -Z, sizes in studs.
local Mesh = require(script.Parent.Kit.Mesh)
local Paint = require(script.Parent.Kit.Paint)
local Surface = require(script.Parent.Parent.Kit.Surface)

local Carve = {}
local v2, v3, cf = Vector2.new, Vector3.new, CFrame.new
local sin, cos, pi, abs, floor, clamp = math.sin, math.cos, math.pi, math.abs, math.floor, math.clamp
local smooth, fbm, noise = Paint.smooth, Paint.fbm, math.noise

function Carve.hex(s: string): Color3
	return Color3.fromHex(s)
end
local hex = Carve.hex
Carve.INK = hex("15131F")
local WHITE = Color3.new(1, 1, 1)
local BLACK = Color3.new(0, 0, 0)

-- One slice through a body, listed from the top down. round: 2 = circle, more = rounded box.
export type Slice = { y: number, w: number, d: number, z: number?, x: number?, round: number?, c: Color3? }

-- { y, w, d, z, round } per line
function Carve.slices(list: { { number } }): { Slice }
	local out: { Slice } = {}
	for _, p in list do
		table.insert(out, { y = p[1], w = p[2], d = p[3] or p[2], z = p[4], round = p[5] })
	end
	return out
end

-- Softens a short list of slices into a long one.
function Carve.flow(list: { Slice }, steps: number): { Slice }
	local out: { Slice } = {}
	local function mix(k: string, i: number, t: number): number
		local function at(j: number): number
			local s: any = list[clamp(j, 1, #list)]
			return s[k] or (if k == "round" then 2 else 0)
		end
		local a, b, c, d = at(i - 1), at(i), at(i + 1), at(i + 2)
		return 0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t * t * t)
	end
	for i = 1, #list - 1 do
		for s = 0, steps - 1 do
			local t = s / steps
			table.insert(out, {
				y = mix("y", i, t),
				w = math.max(0.01, mix("w", i, t)),
				d = math.max(0.01, mix("d", i, t)),
				z = mix("z", i, t),
				x = mix("x", i, t),
				round = mix("round", i, t),
			})
		end
	end
	table.insert(out, list[#list])
	return out
end

-- A closed skin through the slices. The picture goes once around: 0 back, 0.25 right, 0.5 front, 0.75 left.
function Carve.skin(b: Mesh.Builder, slices: { Slice }, sides: number, color: Color3, at: CFrame?)
	local base = at or CFrame.identity
	local long = { 0 }
	for r = 2, #slices do
		local p, q = slices[r - 1], slices[r]
		long[r] = long[r - 1] + math.sqrt((p.y - q.y) ^ 2 + ((p.w - q.w) / 2) ^ 2)
	end
	local rows: { { number } } = {}
	for r, s in slices do
		local row: { number } = {}
		local e = 2 / (s.round or 2)
		for i = 0, sides do
			local a = pi / 2 - i / sides * 2 * pi
			local x, z = cos(a), sin(a)
			local p = v3(
				(s.x or 0) + math.sign(x) * abs(x) ^ e * s.w / 2,
				s.y,
				(s.z or 0) + math.sign(z) * abs(z) ^ e * s.d / 2
			)
			local id = b:vert(base:PointToWorldSpace(p), s.c or color)
			b.u[id] = v2(i / sides, long[r] / long[#slices])
			row[i + 1] = id
		end
		rows[r] = row
	end
	for r = 1, #rows - 1 do
		for i = 1, sides do
			b:quad(rows[r][i], rows[r + 1][i], rows[r + 1][i + 1], rows[r][i + 1])
		end
	end
	for _, last in { false, true } do
		local s = slices[if last then #slices else 1]
		if s.w > 0.03 then
			local row = rows[if last then #slices else 1]
			local m = b:vert(base:PointToWorldSpace(v3(s.x or 0, s.y, s.z or 0)), s.c or color)
			b.u[m] = v2(0.5, if last then 0.999 else 0.001)
			for i = 1, sides do
				if last then
					b:tri(m, row[i + 1], row[i])
				else
					b:tri(m, row[i], row[i + 1])
				end
			end
		end
	end
end

-- A sheet seen from both sides. f(u, v) gives the place; u, v run 0 to 1 and are the place in the picture too.
function Carve.sheet(b: Mesh.Builder, nu: number, nv: number, color: Color3, f: (u: number, v: number) -> Vector3)
	local thick = 0.012
	local at: { { Vector3 } } = {}
	for i = 0, nu do
		at[i + 1] = {}
		for j = 0, nv do
			at[i + 1][j + 1] = f(i / nu, j / nv)
		end
	end
	for side = 1, 2 do
		local ids: { { number } } = {}
		for i = 0, nu do
			ids[i + 1] = {}
			for j = 0, nv do
				local p = at[i + 1][j + 1]
				local du = at[math.min(i + 2, nu + 1)][j + 1] - at[math.max(i, 1)][j + 1]
				local dv = at[i + 1][math.min(j + 2, nv + 1)] - at[i + 1][math.max(j, 1)]
				local n = du:Cross(dv)
				n = if n.Magnitude > 1e-6 then n.Unit else Vector3.yAxis
				local id = b:vert(p + n * (if side == 1 then thick else -thick), color)
				b.u[id] = v2(i / nu, j / nv)
				ids[i + 1][j + 1] = id
			end
		end
		for i = 1, nu do
			for j = 1, nv do
				if side == 1 then
					b:quad(ids[i][j], ids[i + 1][j], ids[i + 1][j + 1], ids[i][j + 1])
				else
					b:quad(ids[i][j], ids[i][j + 1], ids[i + 1][j + 1], ids[i + 1][j])
				end
			end
		end
	end
end

-- A soft tuft of wool or fur, bent towards the ground.
function Carve.tuft(b: Mesh.Builder, from: Vector3, dir: Vector3, long: number, r: number, c: Color3, tip: Color3)
	local d = dir.Unit
	local rows = {}
	local sag = v3(0, -0.22 * long, 0)
	local path = { from, from + d * long * 0.45 + sag * 0.25, from + d * long * 0.8 + sag * 0.7, from + d * long + sag }
	for i, p in path do
		local q = path[math.min(i + 1, 4)] - path[math.max(i - 1, 1)]
		rows[i] = Mesh.ring(
			CFrame.lookAt(p, p + q, if abs(q.Unit.Y) > 0.95 then Vector3.xAxis else Vector3.yAxis),
			({ r * 2, r * 1.9, r * 1.1, r * 0.12 })[i],
			({ r * 1.4, r * 1.3, r * 0.8, r * 0.1 })[i],
			6
		)
	end
	b:loft(rows, { c, c, c:Lerp(tip, 0.6), tip })
end

-- A collar of tufts around the neck. out: 0 = up, 1 = straight out
function Carve.ruff(
	b: Mesh.Builder,
	y: number,
	rx: number,
	rz: number,
	count: number,
	long: number,
	out: number,
	c: Color3,
	tip: Color3,
	turn: number?
)
	for i = 1, count do
		local a = (i + (turn or 0)) / count * 2 * pi
		local wild = noise(i * 3.7, y * 5, count) * 0.6
		local d = v3(cos(a) * out, 1 - out + wild * 0.5, sin(a) * out)
		Carve.tuft(b, v3(cos(a) * rx, y, sin(a) * rz), d, long * (1 + wild * 0.5), long * 0.27, c, tip)
	end
end

function Carve.line(b: Mesh.Builder, points: { Vector3 }, r: number, c: Color3, sides: number?)
	b:tube(if #points > 2 then Mesh.curve(points, 4) else points, r, sides or 5, c)
end

-- Two big glass beads with a point of light; origin = middle between them. Baked with their glint in one piece.
function Carve.eyes(x: number, size: Vector3, c: Color3, turn: number?): MeshPart?
	local b = Mesh.new()
	for s = -1, 1, 2 do
		local at = cf(s * x, 0, 0) * CFrame.Angles(0, -s * (turn or 0), 0)
		b:blob(size, 3, at, c)
		b:blob(size * 0.26, 2, at * cf(-size.X * 0.14, size.Y * 0.2, -size.Z * 0.42), WHITE)
		b:blob(size * 0.12, 1, at * cf(size.X * 0.17, -size.Y * 0.17, -size.Z * 0.44), WHITE:Lerp(c, 0.25))
	end
	return b:build({ smooth = 60, reflectance = 0.04, name = "Eyes" })
end

-- Both eyelids as one piece, turning around the line through the eyes. Turned 0 they are open and hide in the head,
-- turned Carve.SHUT they are closed.
Carve.SHUT = math.rad(-134)
function Carve.lids(x: number, size: Vector3, c: Color3, lash: Color3?): MeshPart?
	local b = Mesh.new()
	for s = -1, 1, 2 do
		-- round around the hinge, so that it never cuts into the taller eye while it turns
		local m = math.max(size.Y, size.Z) * 0.54
		local r = v3(size.X * 0.55, m, m)
		local rows, n = {}, 6
		for k = 0, n do -- from the pole at the back over to the rim
			local a = k / n * pi / 2
			local ring = {}
			for i = 0, 15 do
				local t = i / 16 * 2 * pi
				local d = v3(sin(a) * cos(t), sin(a) * sin(t), cos(a))
				-- half a ball that looks up and back
				local q = CFrame.Angles(math.rad(-12), 0, 0) * d
				ring[i + 1] = v3(s * x, 0, 0) + v3(q.X * r.X, q.Y * r.Y, q.Z * r.Z)
			end
			rows[n + 1 - k] = ring
		end
		b:loft(rows, c, true, false)
		local back = {}
		for i, ring in rows do -- the inside, so that nobody looks through
			local flip = table.create(16, Vector3.zero)
			for k = 1, 16 do
				flip[k] = ring[17 - k]:Lerp(v3(s * x, 0, 0), 0.03)
			end
			back[i] = flip
		end
		b:loft(back, c:Lerp(BLACK, 0.4), false, false)
		if lash then
			local rim = {}
			for i, p in rows[1] do
				if i <= 9 then
					rim[i] = p
				end
			end
			b:tube(rim, 0.018, 4, lash)
		end
		-- the drawn line of a closed eye; open lids carry it to the back, inside the head
		local line, turn = {}, CFrame.Angles(-Carve.SHUT, 0, 0)
		for k = -5, 5 do
			local u = k / 5
			local d = v3(u * 0.8, -0.02 + 0.32 * u * u, 0)
			d = v3(d.X, d.Y, -math.sqrt(math.max(0, 1 - d.X * d.X - d.Y * d.Y)))
			line[k + 6] = v3(s * x, 0, 0) + turn * v3(d.X * r.X, d.Y * r.Y, d.Z * r.Z)
		end
		b:tube(line, math.max(0.018, size.Y * 0.055), 5, c:Lerp(BLACK, 0.78))
	end
	return b:build({ smooth = 60, of = "cloth", name = "Lids", uv = 1.5 })
end

function Carve.smile(b: Mesh.Builder, at: CFrame, w: number, deep: number, r: number, c: Color3)
	local p = {}
	for i = -4, 4 do
		local t = i / 4
		p[i + 5] = at * v3(t * w / 2, -deep * (1 - t * t), 0.1 * w * t * t)
	end
	b:tube(p, r, 5, c)
end

-- ---------------------------------------------------------------- painted cloth
export type Cloth = {
	base: Color3,
	second: Color3?,
	pattern: ("plain" | "tweed" | "plaid" | "stripe" | "bands" | "dots" | "stars" | "knit")?,
	scale: number?, -- how often the pattern repeats around
	thread: Color3?, -- running stitches
	buttons: Color3?,
	open: boolean?, -- a coat that closes at the front
	pockets: boolean?,
	patch: Color3?,
	ratio: number?, -- width of the picture over its height, in studs
	folds: number?,
	wear: number?,
	seed: number?,
	size: number?,
}
function Carve.cloth(o: Cloth): Content?
	local n = o.size or 256
	local soft = 1.3 / n -- one pixel, for edges without steps
	local base = o.base
	local second = o.second or base:Lerp(BLACK, 0.25)
	local ratio = o.ratio or 2.6
	local seed = o.seed or 3
	local rep = o.scale or 10
	local pattern = o.pattern or "plain"
	local thread = o.thread or base:Lerp(WHITE, 0.55)
	local wear = o.wear or 0.5
	local folds = o.folds or 7
	return Paint.image(n, n, function(px: number, py: number): (number, number, number, number)
		local u, v = px / n, py / n
		local X, Y = u * ratio, v -- square units
		local c = base
		local k = 1 + noise(px * 0.9, py * 0.25, seed) * 0.1 + noise(px * 0.25, py * 0.9, seed + 4) * 0.1
		if pattern == "tweed" then
			local zig = abs((u * rep * 4 + v * rep * 2) % 2 - 1)
			local d = (v * rep * 6 + zig * 2) % 1
			c = base:Lerp(second, if d < 0.42 then 0.45 else 0)
		elseif pattern == "plaid" then
			local a, b2 = (u * rep) % 1, (v * rep / ratio) % 1
			local m = (if a < 0.34 then 0.4 else 0) + (if b2 < 0.34 then 0.4 else 0)
			c = base:Lerp(second, m)
			if (a > 0.62 and a < 0.68) or (b2 > 0.62 and b2 < 0.68) then
				c = c:Lerp(thread, 0.55)
			end
		elseif pattern == "stripe" then
			c = if (u * rep) % 1 < 0.5 then base else second
		elseif pattern == "bands" then
			c = if (v * rep) % 1 < 0.5 then base else second
		elseif pattern == "dots" or pattern == "stars" then
			local gx, gy = u * rep, v * rep / ratio
			local row = floor(gy)
			gx += (row % 2) * 0.5
			local dx, dy = gx % 1 - 0.5, gy % 1 - 0.5
			local r = math.sqrt(dx * dx + dy * dy)
			if pattern == "stars" then
				local a = math.atan2(dy, dx)
				local wild = noise(floor(gx) * 3.3, row * 5.1, seed)
				if r < (0.1 + wild * 0.2) * (1 + 0.6 * cos(a * 5)) then
					c = second
				end
			elseif r < 0.2 then
				c = second
			end
		elseif pattern == "knit" then
			local col = (u * rep * 6) % 1
			local rib = abs(col - 0.5)
			k += 0.16 - rib * 0.5 + sin((v * rep * 5 + rib * 2) * 2 * pi) * 0.09
			c = if (v * rep / 2.2) % 1 < 0.5 then base else second
		end
		-- soft folds, deeper towards the hem
		k += sin(u * folds * 2 * pi + sin(v * 3) * 0.8) * 0.09 * smooth(0.1, 1, v)
		k += fbm(X * 3, Y * 3, seed + 8, 3) * 0.16
		k -= smooth(0.86, 1, v) * 0.22 * wear + smooth(0.12, 0, v) * 0.12
		-- worn light spots
		local rub = smooth(0.28, 0.55, fbm(X * 6, Y * 5, seed + 20, 3)) * wear
		local r, g, b = c.R * k, c.G * k, c.B * k
		r, g, b = r + (1 - r) * rub * 0.22, g + (1 - g) * rub * 0.2, b + (1 - b) * rub * 0.17
		local function sew(d: number, along: number) -- running stitch: d = distance to the line
			if abs(d) < 0.03 then
				local groove = 1 - smooth(0, 0.03, abs(d))
				r, g, b = r * (1 - groove * 0.28), g * (1 - groove * 0.28), b * (1 - groove * 0.28)
				local dash = abs((along * 11) % 1 - 0.3) / 11 -- from the middle of the stitch
				local t = smooth(0.028 + soft, 0.028 - soft, dash) * smooth(0.011 + soft, 0.011 - soft * 0.5, abs(d))
				r, g, b = r + (thread.R - r) * t, g + (thread.G - g) * t, b + (thread.B - b) * t
			end
		end
		sew(v - 0.925, X)
		for _, seam in { 0.25, 0.75 } do
			sew((u - seam) * ratio, Y)
		end
		if o.patch then
			local x, y = abs((u - 0.34) * ratio + (v - 0.72) * 0.25), abs(v - 0.72 - (u - 0.34) * 0.4)
			local d = math.max(x, y) - 0.105
			if d < 0 then
				local m = 0.92 + noise(px * 0.7, py * 0.7, 5) * 0.2
				r, g, b = o.patch.R * m, o.patch.G * m, o.patch.B * m
			end
			if abs(d) < 0.028 and ((x + y) * 14) % 1 < 0.45 then
				r, g, b = thread.R, thread.G, thread.B
			end
		end
		if o.pockets then
			for s = -1, 1, 2 do
				local x, y = (u - 0.5 - s * 0.125) * ratio, v - 0.64
				local d = Paint.roundBox(x, y, 0.13, 0.085, 0.03)
				if abs(d) < 0.02 then
					r, g, b = r * 0.72, g * 0.72, b * 0.72
				end
				if d < 0 and y < -0.035 then
					r, g, b = r * 0.88, g * 0.88, b * 0.88
				end
				local dash = abs(((x + y) * 13) % 1 - 0.3) / 13
				local t = smooth(0.022 + soft, 0.022 - soft, dash)
					* smooth(0.01 + soft, 0.01 - soft * 0.5, abs(d + 0.03))
				r, g, b = r + (thread.R - r) * t, g + (thread.G - g) * t, b + (thread.B - b) * t
			end
		end
		if o.open then
			local x = (u - 0.5) * ratio
			if x > 0.06 and x < 0.1 then
				local m = 0.62 + smooth(0.06, 0.1, x) * 0.38
				r, g, b = r * m, g * m, b * m
			end
			sew(x - 0.035, Y)
			if o.buttons then
				for i = 0, 3 do
					local dx, dy = x + 0.02, v - (0.2 + i * 0.185)
					local d = math.sqrt(dx * dx + dy * dy)
					if d < 0.062 then
						local edge = smooth(0.047 + soft, 0.047 - soft, d)
						r, g, b =
							r * (0.55 + 0.45 * smooth(0.047, 0.062, d)),
							g * (0.55 + 0.45 * smooth(0.047, 0.062, d)),
							b * (0.55 + 0.45 * smooth(0.047, 0.062, d))
						if edge > 0 then
							local m = 1 + (-dx - dy) * 6
							local hole = math.min(abs(abs(dx) - 0.012), 1) < 0.007 and abs(dy) < 0.008
							if hole then
								m = 0.3
							elseif d > 0.034 then
								m *= 0.8
							end
							r, g, b =
								r + (o.buttons.R * m - r) * edge,
								g + (o.buttons.G * m - g) * edge,
								b + (o.buttons.B * m - b) * edge
						end
					end
				end
			end
		end
		return r, g, b, 1
	end)
end

-- Any other picture, square.
function Carve.picture(size: number, fn: (u: number, v: number) -> Color3): Content?
	return Paint.image(size, size, function(x, y)
		local c = fn(x / size, y / size)
		return c.R, c.G, c.B, 1
	end)
end

function Carve.wear(part: MeshPart?, picture: Content?): MeshPart?
	if part and picture then
		Surface.picture(part, picture)
		part:SetAttribute("Dressed", true)
	end
	return part
end

-- The engine's own cloth and wood are dark and swallow the colours. These two are nearly white, so the painted
-- colours stay as they were chosen: felt with short hairs, and enamel with small knocks.
local plain: { [string]: Content } = {}
local function neutral(what: string): Content?
	if not plain[what] then
		plain[what] = Paint.image(160, 160, function(x, y)
			-- repeats without a seam: noise walked around a circle
			local a, b = x / 160 * 2 * pi, y / 160 * 2 * pi
			local function n(f: number, s: number): number
				return noise(cos(a) * f + s, sin(a) * f + cos(b) * f, sin(b) * f + s * 2)
			end
			local k
			if what == "felt" then
				local hair = noise(x * 0.9 + sin(y * 0.3) * 2, y * 0.22, 3) * 0.5
					+ noise(x * 0.2, y * 0.8 + sin(x * 0.25) * 2, 7) * 0.5
				k = 0.94 + n(2.2, 1) * 0.06 + hair * 0.16
			else
				k = 0.92 + n(1.5, 5) * 0.12 - smooth(0.42, 0.6, n(5, 9)) * 0.3
			end
			return k, k, k, 1
		end) :: any
	end
	return plain[what]
end
function Carve.dress(part: MeshPart)
	if part:GetAttribute("Dressed") or not Surface.woven() then
		return
	end
	if Surface.is(part, "cloth", "wool") then
		part.TextureContent = neutral("felt") :: Content
	elseif part.Name == "LampIron" or part.Name == "Suitcase" or part.Name == "Boot" then
		part.TextureContent = neutral("enamel") :: Content
	end
end

-- An arm or a leg, hanging from y 0 to y -long, one end a round joint. Radius at top, middle, bottom.
function Carve.limb(b: Mesh.Builder, long: number, r0: number, r1: number, r2: number, c: Color3, at: CFrame?)
	Carve.skin(
		b,
		Carve.flow(
			Carve.slices({
				{ r0 * 0.9, 0.02 },
				{ r0 * 0.6, r0 * 1.6 },
				{ 0, r0 * 2 },
				{ -long * 0.5, r1 * 2 },
				{ -long + r2 * 0.4, r2 * 2 },
				{ -long - r2 * 0.4, r2 * 1.7 },
				{ -long - r2 * 0.75, 0.02 },
			}),
			2
		),
		10,
		c,
		at
	)
end

-- A mitten: palm, thumb. Hangs from y 0, back of the hand outwards.
function Carve.mitt(b: Mesh.Builder, y: number, r: number, c: Color3)
	b:blob(v3(r * 1.7, r * 2.3, r * 1.9), 2, cf(0, y - r * 0.8, -r * 0.1), c)
	b:blob(v3(r * 0.8, r * 1.4, r * 0.8), 2, cf(0, y - r * 0.5, -r * 1.05) * CFrame.Angles(0.5, 0, 0), c)
end

return Carve
