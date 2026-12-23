--!strict
--!native
--!optimize 2
-- Sculpted porcelain-and-chalk shapes. Each function adds to a builder or returns a finished template.
local Mesh = require(script.Parent.Kit.Mesh)
local Art = require(script.Parent.Art)

local Shapes = {}

type Builder = Mesh.Builder
local C = Art.rgb
local V2, V3 = Vector2.new, Vector3.new
local pi = math.pi

local WALL = C(240, 233, 219)
local WALL2 = C(247, 226, 208)
local WALL3 = C(222, 230, 236)
local TRIM = C(206, 192, 168)
local DARK = C(38, 60, 104)

---------------------------------------------------------------------------
-- Cliffs
---------------------------------------------------------------------------

-- Joins two closed rings of equal length, facing away from `mid`.
local function band(b: Builder, upper: { number }, lower: { number }, flip: boolean)
	local n = #upper
	for i = 1, n do
		local k = i % n + 1
		if flip then
			b:quad(upper[i], lower[i], lower[k], upper[k])
		else
			b:quad(upper[i], upper[k], lower[k], lower[i])
		end
	end
end

local function clockwise(pts: { Vector2 }): boolean
	local area = 0
	for i, p in pts do
		local q = pts[i % #pts + 1]
		area += p.X * q.Y - q.X * p.Y
	end
	return area < 0
end

local function normals(pts: { Vector2 }): { Vector2 }
	local out = {}
	local s = if clockwise(pts) then -1 else 1
	local n = #pts
	for i = 1, n do
		local a, c = pts[(i - 3) % n + 1], pts[(i + 1) % n + 1]
		local d = c - a
		local nn = V2(d.Y, -d.X) * s
		out[i] = if nn.Magnitude > 0.001 then nn.Unit else V2(1, 0)
	end
	return out
end

export type Cliff = {
	top: number,
	bottom: number,
	seed: number,
	lip: Color3?,
	flare: number?,
	amp: number?,
	coarse: boolean?,
}

-- A chalk cliff hanging from a closed outline (x, z): cut-stone lip, strata, sea-stained foot.
function Shapes.cliff(b: Builder, pts: { Vector2 }, o: Cliff)
	local nrm = normals(pts)
	local flip = clockwise(pts)
	local h = o.top - o.bottom
	local flare, amp = o.flare or 5, o.amp or 2.6
	local rows = if o.coarse
		then {
			{ 0, -1.5, 0 },
			{ 0, 1.5, 0 },
			{ 0.3, 1.5, 0 },
			{ 1.4, 1.5, 0 },
			{ 1.8, 0.6, 0.1 },
			{ h * 0.22, 1.1, 0.8 },
			{ h * 0.45, 1.7, 1 },
			{ h * 0.7, 2.5, 1.1 },
			{ h * 0.88, flare * 0.8, 1.2 },
			{ h, flare, 1.3 },
		}
		else {
			{ 0.4, -1.7, 0 },
			{ 0, -1.5, 0 },
			{ 0, 1.5, 0 },
			{ 0.3, 1.5, 0 },
			{ 0.3, 1.5, 0 }, -- a band of cobalt tile runs under every lip
			{ 1.3, 1.5, 0 },
			{ 1.3, 1.5, 0 },
			{ 1.6, 1.5, 0 },
			{ 1.8, 0.6, 0.1 },
			{ h * 0.14, 0.2, 0.7 },
			{ h * 0.2, 1.3, 0.8 },
			{ h * 0.36, 0.6, 1 },
			{ h * 0.42, 1.9, 1 },
			{ h * 0.58, 1.2, 1.1 },
			{ h * 0.65, 2.6, 1.1 },
			{ h * 0.82, flare * 0.6, 1.2 },
			{ h * 0.88, flare * 0.8, 1.2 },
			{ h, flare, 1.3 },
		}
	local lipStart, lipEnd, footRow = if o.coarse then 3 else 5, if o.coarse then 4 else 6, if o.coarse then 5 else 9
	local prev: { number }? = nil
	for r, row in rows do
		local y = o.top - row[1]
		local t = row[1] / h
		local ids = {}
		for i, p in pts do
			local bump = (
				math.noise(p.X * 0.07 + o.seed, y * 0.05, p.Y * 0.07) * 1.6
				+ math.noise(p.X * 0.19, y * 0.12 + o.seed, p.Y * 0.19)
			) * amp
			-- Fissures: narrow clefts that wander as they fall.
			local cleft = 0
			if r > footRow then
				local run = math.noise(p.X * 0.31 + o.seed, y * 0.03, p.Y * 0.31)
				cleft = math.clamp((run - 0.2) * 5, 0, 1) * (1 - t * 0.5)
			end
			local q = p + nrm[i] * (row[2] + bump * row[3] - cleft * 2.4)
			local col: Color3
			if r == lipStart or r == lipEnd then
				col = if o.lip then o.lip:Lerp(Art.Cobalt, 0.85) else Art.Cobalt
			elseif r < footRow then
				col = o.lip or Art.Chalk
			elseif r == footRow then
				col = Art.Stone:Lerp(Art.Ink, 0.35)
			else
				local strata = 0.5 + 0.5 * math.noise(o.seed, y * 0.34 + math.noise(p.X * 0.03, p.Y * 0.03) * 2, 7)
				-- Warm chalk over honey-coloured beds, so the shaded side still reads as sunlit stone.
				col = C(255, 238, 208):Lerp(C(232, 186, 142), strata)
				col = col:Lerp(C(196, 158, 142), t * 0.25)
				if r % 2 == 0 then
					col = col:Lerp(C(206, 142, 102), 0.3)
				end
				col = col:Lerp(C(112, 78, 74), cleft * 0.8)
				if t > 0.86 then
					col = col:Lerp(C(54, 122, 128), 0.6)
				end
			end
			ids[i] = b:vert(V3(q.X, y, q.Y), col)
		end
		if prev then
			band(b, prev, ids, flip)
		end
		prev = ids
	end
end

-- A flat-ish top for a star-shaped outline.
function Shapes.cap(b: Builder, pts: { Vector2 }, y: number, color: Color3, color2: Color3, rise: number?)
	local mid = V2(0, 0)
	for _, p in pts do
		mid += p
	end
	mid /= #pts
	local flip = clockwise(pts)
	local prev: { number }? = nil
	for r = 0, 4 do
		local s = 1 - r / 4
		local ids = {}
		for i, p in pts do
			local q = mid:Lerp(p, math.max(s, 0.02))
			local n = math.noise(q.X * 0.06, q.Y * 0.06, 3) + 0.5
			ids[i] = b:vert(
				V3(q.X, y + (rise or 0) * (1 - s * s) + math.noise(q.X * 0.1, q.Y * 0.1) * (1 - s) * 2, q.Y),
				color:Lerp(color2, n)
			)
		end
		if prev then
			band(b, ids, prev, flip)
		end
		prev = ids
	end
end

function Shapes.circle(cx: number, cz: number, r: number, n: number, seed: number, rough: number?): { Vector2 }
	local out = {}
	for i = 1, n do
		local a = i / n * pi * 2
		local k = 1 + math.noise(math.cos(a) * 1.3 + seed, math.sin(a) * 1.3, seed) * (rough or 0.35)
		out[i] = V2(cx + math.cos(a) * r * k, cz + math.sin(a) * r * k)
	end
	return out
end

-- Flat ring on the water around an outline (foam or a shallow shelf).
function Shapes.skirt(
	b: Builder,
	pts: { Vector2 },
	y: number,
	inner: number,
	outer: number,
	color: Color3,
	seed: number,
	wild: number
)
	local nrm = normals(pts)
	local flip = clockwise(pts)
	local a, c = {}, {}
	for i, p in pts do
		local n = math.noise(p.X * 0.11 + seed, p.Y * 0.11, seed) * wild
		local q, w = p + nrm[i] * (inner + n * 0.6), p + nrm[i] * (math.max(inner + 0.2, outer + n * 1.6))
		a[i] = b:vert(V3(q.X, y, q.Y), color)
		c[i] = b:vert(V3(w.X, y, w.Y), color)
	end
	band(b, a, c, flip)
end

---------------------------------------------------------------------------
-- Town
---------------------------------------------------------------------------

local function dome(b: Builder, r: number, cf: CFrame, color: Color3, sides: number?)
	local prof = { V2(r * 1.06, 0), V2(r * 1.06, r * 0.1), V2(r * 0.98, r * 0.14) }
	for i = 1, 5 do
		local a = i / 6 * pi / 2
		table.insert(prof, V2(math.cos(a) * r * 0.98, r * 0.14 + math.sin(a) * r * 1.02))
	end
	table.insert(prof, V2(r * 0.09, r * 1.18))
	table.insert(prof, V2(r * 0.13, r * 1.42))
	table.insert(prof, V2(0, r * 1.62))
	local cols = {}
	for i = 1, #prof do
		cols[i] = if i <= 2 then TRIM elseif i > 8 then Art.Gold else color
	end
	b:lathe(prof, sides or 12, cf, cols)
end
Shapes.dome = dome

local function window(b: Builder, cf: CFrame, w: number, h: number)
	b:plainBox(V3(w + 0.45, h + 0.35, 0.22), cf * CFrame.new(0, h / 2, 0), TRIM)
	b:plainBox(V3(w, h, 0.36), cf * CFrame.new(0, h / 2 + 0.05, 0), DARK)
end

-- One house facing -Z. kind 1 flat roof, 2 cobalt dome, 3 tall with awning.
function Shapes.house(b: Builder, cf: CFrame, kind: number, w: number, h: number, d: number)
	local wall = if kind == 2 then WALL3 elseif kind == 3 then WALL2 else WALL
	b:plainBox(V3(w, h, d), cf * CFrame.new(0, h / 2, 0), wall)
	b:plainBox(V3(w + 0.7, 0.7, d + 0.7), cf * CFrame.new(0, h, 0), TRIM)
	local front = cf * CFrame.new(0, 0, -d / 2 - 0.05)
	window(b, front, 1.8, 3.4)
	for _, s in { -1, 1 } do
		if w > 7 then
			window(b, front * CFrame.new(s * w * 0.32, h * 0.52, 0), 1.1, 1.9)
		end
		window(b, cf * CFrame.new(s * (w / 2 + 0.05), h * 0.45, 0) * CFrame.Angles(0, pi / 2, 0), 1.2, 2.2)
	end
	if kind == 2 then
		b:lathe({ V2(w * 0.42, 0), V2(w * 0.42, 1.6) }, 10, cf * CFrame.new(0, h, 0), wall)
		dome(b, w * 0.42, cf * CFrame.new(0, h + 1.6, 0), Art.Cobalt, 10)
	elseif kind == 3 then
		b:plainBox(V3(w * 0.62, h * 0.42, d * 0.62), cf * CFrame.new(w * 0.1, h * 1.2, d * 0.1), WALL)
		b:plainBox(V3(w * 0.7, 0.5, d * 0.7), cf * CFrame.new(w * 0.1, h * 1.42, d * 0.1), C(206, 116, 84))
		b:plainBox(
			V3(w * 0.8, 0.25, 2.4),
			front * CFrame.new(0, 4.3, -1) * CFrame.Angles(math.rad(-20), 0, 0),
			Art.Pink
		)
	else
		b:plainBox(V3(w - 1.2, 0.5, d - 1.2), cf * CFrame.new(0, h + 0.35, 0), C(214, 128, 96))
	end
end

function Shapes.tower(b: Builder, cf: CFrame, h: number)
	b:plainBox(V3(8, h, 8), cf * CFrame.new(0, h / 2, 0), WALL)
	for i = 1, 3 do
		b:plainBox(V3(8.8, 0.6, 8.8), cf * CFrame.new(0, h * i / 3, 0), TRIM)
	end
	for s = 0, 3 do
		local face = cf * CFrame.Angles(0, s * pi / 2, 0) * CFrame.new(0, 0, -4.05)
		window(b, face * CFrame.new(0, h * 0.72, 0), 2.6, 5.4)
		window(b, face * CFrame.new(0, h * 0.38, 0), 1.4, 3)
	end
	b:lathe({ V2(3.6, 0), V2(3.6, 3) }, 10, cf * CFrame.new(0, h, 0), WALL3)
	dome(b, 3.8, cf * CFrame.new(0, h + 3, 0), Art.Cobalt, 10)
end

-- Low-poly hilltop village for distant horizon isles (700-1300 studs away): same cobalt-dome silhouette.
function Shapes.farVillage(b: Builder, cf: CFrame, seed: number)
	local rng = Random.new(seed)
	for k = 1, 6 do
		local a = pi * 0.8 + pi * 1.4 * (k - 0.5) / 6 + rng:NextNumber(-0.05, 0.05)
		local at = cf * CFrame.new(math.cos(a) * 17, 33, math.sin(a) * 17) * CFrame.Angles(0, -a, 0)
		local w, h, d = rng:NextNumber(8, 12), rng:NextNumber(8, 15), rng:NextNumber(8, 10)
		local kind = (k + seed) % 3 + 1
		local wall = if kind == 2 then WALL3 elseif kind == 3 then WALL2 else WALL
		b:plainBox(V3(w, h, d), at * CFrame.new(0, h / 2, 0), wall)
		if kind == 2 then
			dome(b, w * 0.42, at * CFrame.new(0, h + 0.5, 0), Art.Cobalt, 8)
		elseif kind == 3 then
			b:plainBox(V3(w * 0.62, h * 0.42, d * 0.62), at * CFrame.new(w * 0.1, h * 1.2, d * 0.1), WALL)
		end
	end
	b:plainBox(V3(8, 34, 8), cf * CFrame.new(0, 50, 0), WALL)
	b:plainBox(V3(8.8, 0.8, 8.8), cf * CFrame.new(0, 67, 0), TRIM)
	b:lathe({ V2(3.6, 0), V2(3.6, 3) }, 8, cf * CFrame.new(0, 67, 0), WALL3)
	dome(b, 3.8, cf * CFrame.new(0, 70, 0), Art.Cobalt, 8)
end

function Shapes.cypress(b: Builder, cf: CFrame, h: number)
	b:tube({ cf * V3(0, 0, 0), cf * V3(0, h * 0.2, 0) }, h * 0.03, 6, C(104, 82, 66))
	local r = h * 0.115
	local prof = {
		V2(0, h * 0.1),
		V2(r * 0.8, h * 0.16),
		V2(r, h * 0.32),
		V2(r * 0.82, h * 0.55),
		V2(r * 0.5, h * 0.78),
		V2(0, h),
	}
	b:lathe(
		prof,
		9,
		cf,
		{ C(38, 72, 66), C(42, 82, 68), C(54, 100, 74), C(68, 116, 78), C(84, 132, 84), C(100, 146, 90) }
	)
end

-- Bougainvillea: a dark green mass smothered in papery, folded bracts.
function Shapes.blossom(b: Builder, cf: CFrame, s: number, seed: number)
	local rng = Random.new(seed * 97 + 5)
	local lumps: { { at: Vector3, r: number } } = {}
	for i = 1, 5 do
		local a = i * 1.26 + seed
		local r = s * (0.42 + (i % 3) * 0.07)
		table.insert(
			lumps,
			{ at = V3(math.cos(a) * s * 0.52, s * (0.32 + (i % 3) * 0.16), math.sin(a) * s * 0.36), r = r }
		)
	end
	for i, l in lumps do
		b:blob(Vector3.one * l.r * 1.86, 0, cf * CFrame.new(l.at), C(48, 92, 58), Mesh.rough(0.2, 2.2, seed + i))
	end
	local tones = { C(236, 44, 130), C(250, 82, 156), C(255, 122, 180), C(255, 168, 206), C(244, 60, 146) }
	for i, l in lumps do
		for k = 1, 34 do
			-- Even spread over the lump, leaving gaps of green near the ground.
			local y = 1 - (k - 0.5) / 34 * 1.62
			local a = k * 2.39996 + i
			local ring = math.sqrt(math.max(0, 1 - y * y))
			local dir = V3(math.cos(a) * ring, y, math.sin(a) * ring)
			if rng:NextNumber() < 0.92 then
				local leafy = rng:NextNumber() < 0.16
				local col = if leafy
					then C(74, 132, 66):Lerp(C(140, 178, 84), rng:NextNumber())
					else tones[rng:NextInteger(1, 5)]
				if i % 2 == 0 and not leafy then
					col = col:Lerp(C(255, 150, 120), 0.18)
				end
				local at = cf
					* CFrame.lookAt(l.at + dir * l.r * (0.94 + rng:NextNumber() * 0.16), l.at + dir * l.r * 2)
					* CFrame.Angles(0, 0, rng:NextNumber() * 6)
				local w = s * (0.105 + rng:NextNumber() * 0.06)
				for q = 0, 2 do
					local leaf = at * CFrame.Angles(0, 0, q * 2.094) * CFrame.Angles(0.5 + rng:NextNumber() * 0.4, 0, 0)
					local deep, tip =
						col:Lerp(if leafy then C(30, 70, 40) else C(170, 16, 104), 0.35),
						col:Lerp(C(255, 235, 240), 0.14)
					local p1 = b:vert(leaf * V3(-w * 0.68, w * 0.35, -w * 0.16), deep)
					local p2 = b:vert(leaf * V3(w * 0.68, w * 0.35, -w * 0.16), col)
					local p3 = b:vert(leaf * V3(0, w * 1.62, 0), tip)
					b:tri(p1, p2, p3)
					b:tri(p1, p3, p2)
				end
			end
		end
	end
end

-- The plaza's centrepiece: thousands of cut stones set in rings, a sun and the six elements in enamel.
function Shapes.mosaic(b: Builder, elements: { Color3 }, radius: number)
	local rng = Random.new(11)
	local cobalt, sky, gold, ochre = C(104, 136, 188), C(190, 214, 226), C(228, 200, 142), C(218, 178, 124)
	local pale, cream = C(246, 240, 226), C(232, 220, 196)
	local function pick(r: number, a: number): Color3
		if r < 1.3 then
			return cobalt
		elseif r < 2.9 then
			return gold
		end
		if r < 11.4 then
			local step = math.pi / 5
			local k = math.floor(a / step + 0.5)
			local off = math.abs(a - k * step)
			local w = math.sin(math.clamp((r - 1.6) / 9.6, 0, 1) * math.pi) * (if k % 2 == 0 then 0.25 else 0.17)
			if off < w then
				return if k % 2 == 0 then gold:Lerp(ochre, (r - 3) / 9) else sky
			elseif off < w + 0.9 / r then
				return cobalt
			end
			return pale
		elseif r < 12.4 then
			return cobalt
		elseif r < 12.9 then
			return gold
		elseif r > radius - 1.5 then
			return if math.floor(a * 24 / math.pi) % 4 == 0 then gold else cobalt
		elseif r > radius - 2.1 then
			return cream
		end
		local step = math.pi * 2 / #elements
		local k = math.floor(a / step + 0.5)
		local mid = (12.9 + radius - 2.1) / 2
		local d = (V2(math.cos(a), math.sin(a)) * r - V2(math.cos(k * step), math.sin(k * step)) * mid).Magnitude
		if d < 1.9 then
			return elements[k % #elements + 1]:Lerp(pale, if d < 0.8 then 0.7 else 0.35)
		elseif d < 2.7 then
			return cobalt
		end
		-- Waves run between the medallions.
		return if math.sin(a * 36 + r * 2.2) > 0.25 then sky else pale
	end
	-- Mortar bed, just under the stones.
	local hub = b:vert(V3(0, -0.02, 0), C(176, 166, 150))
	local rim = {}
	for i = 1, 60 do
		local a = i / 60 * 2 * math.pi
		rim[i] = b:vert(V3(math.cos(a) * radius, -0.02, math.sin(a) * radius), C(176, 166, 150))
	end
	for i = 1, 60 do
		b:tri(hub, rim[i % 60 + 1], rim[i])
	end
	local size = 0.62
	for row = 0, math.floor(radius / size) - 1 do
		local r0, r1 = row * size + 0.04, (row + 1) * size - 0.03
		local r = (r0 + r1) / 2
		local count = math.max(6, math.floor(2 * math.pi * r / (size * 1.12)))
		local shift = rng:NextNumber()
		local gap = 0.035 / r
		for k = 1, count do
			local a0, a1 = (k + shift) / count * 2 * math.pi + gap, (k + 1 + shift) / count * 2 * math.pi - gap
			local col = pick(r, ((a0 + a1) / 2) % (2 * math.pi))
			local j = rng:NextNumber(-0.07, 0.05)
			col = if j < 0 then col:Lerp(C(40, 40, 70), -j) else col:Lerp(C(255, 255, 255), j * 2)
			b:quad(
				b:vert(V3(math.cos(a1) * r0, 0, math.sin(a1) * r0), col),
				b:vert(V3(math.cos(a1) * r1, 0, math.sin(a1) * r1), col),
				b:vert(V3(math.cos(a0) * r1, 0, math.sin(a0) * r1), col),
				b:vert(V3(math.cos(a0) * r0, 0, math.sin(a0) * r0), col)
			)
		end
	end
end

-- Fluted column with a scrolled capital. cut < 1 leaves it broken.
function Shapes.column(b: Builder, cf: CFrame, h: number, r: number, cut: number?)
	local k = cut or 1
	b:plainBox(V3(r * 2.7, r * 0.5, r * 2.7), cf * CFrame.new(0, r * 0.25, 0), Art.Chalk)
	b:lathe({ V2(r * 1.25, r * 0.5), V2(r * 1.3, r * 0.7), V2(r * 1.05, r * 0.95) }, 14, cf, Art.Porcelain)
	local rings, cols = {}, {}
	local steps = if k < 1 then 4 else 4
	local flutes = 24
	for i = 0, steps do
		local t = i / steps * k
		local y = r * 0.95 + (h - r * 1.8) * t
		local rr = r * (1 - t * 0.16)
		local ring = {}
		for s = 1, flutes do
			local a = s / flutes * pi * 2
			local fl = rr * (if s % 2 == 0 then 1 else 0.9)
			local dy = if k < 1 and i == steps then math.noise(math.cos(a) * 1.4, math.sin(a) * 1.4, h) * r * 1.8 else 0
			ring[flutes + 1 - s] = cf * V3(math.cos(a) * fl, y + dy, math.sin(a) * fl)
		end
		rings[i + 1] = ring
		cols[i + 1] = WALL:Lerp(C(214, 205, 196), (i % 2) * 0.35)
	end
	-- cobalt band a third of the way up
	b:loft(rings, cols, false, true)
	b:lathe(
		{ V2(r * 1.02, 0), V2(r * 1.08, 0.1), V2(r * 1.08, 0.9), V2(r * 1.02, 1) },
		16,
		cf * CFrame.new(0, h * 0.24, 0),
		Art.Cobalt
	)
	if k >= 1 then
		b:lathe(
			{ V2(r * 0.86, 0), V2(r * 1.25, r * 0.5), V2(r * 1.25, r * 0.6) },
			14,
			cf * CFrame.new(0, h - r * 0.95, 0),
			Art.Gold
		)
		b:plainBox(V3(r * 2.8, r * 0.45, r * 2.8), cf * CFrame.new(0, h - r * 0.15, 0), Art.Porcelain)
	end
end

-- Ten studs of balustrade along X.
function Shapes.rail(b: Builder)
	b:plainBox(V3(10, 0.55, 1.5), CFrame.new(0, 0.28, 0), Art.Chalk)
	b:box(V3(10, 0.5, 1.5), 0.14, CFrame.new(0, 2.95, 0), Art.Porcelain)
	b:plainBox(V3(1.5, 3.6, 1.7), CFrame.new(-4.4, 1.8, 0), Art.Chalk)
	b:blob(V3(1.5, 1.5, 1.5), 1, CFrame.new(-4.4, 4.1, 0), Art.Cobalt)
	for i = 0, 4 do
		b:lathe(
			{ V2(0.36, 0.5), V2(0.22, 0.95), V2(0.46, 1.6), V2(0.22, 2.35), V2(0.38, 2.7) },
			6,
			CFrame.new(-2.6 + i * 1.75, 0, 0),
			WALL
		)
	end
end

-- Element urn: lidded porcelain jar, painted band, glowing seams.
function Shapes.urn(b: Builder, tint: Color3)
	local prof = {
		V2(0, 0),
		V2(1.15, 0),
		V2(0.95, 0.6),
		V2(1.7, 1.6),
		V2(2.05, 2.6),
		V2(1.95, 3.4),
		V2(1.35, 4.2),
		V2(1.05, 4.6),
		V2(1.35, 5.05),
		V2(0.9, 5.5),
		V2(0.28, 5.7),
		V2(0.4, 6.1),
		V2(0, 6.35),
	}
	local cols = {
		Art.Gold,
		Art.Gold,
		Art.Porcelain,
		Art.Porcelain,
		tint,
		tint,
		Art.Porcelain,
		Art.Porcelain,
		Art.Cobalt,
		Art.Cobalt,
		Art.Gold,
		Art.Gold,
		Art.Gold,
	}
	b:lathe(prof, 16, nil, cols)
	for _, s in { -1, 1 } do
		local path =
			Mesh.curve({ V3(s * 1.2, 4.5, 0), V3(s * 2.3, 4.6, 0), V3(s * 2.6, 3.7, 0), V3(s * 1.95, 3, 0) }, 3)
		b:tube(path, 0.2, 5, Art.Cobalt)
	end
	for i = 0, 5 do
		local a = i / 6 * pi * 2
		b:blob(
			V3(0.62, 0.62, 0.3),
			0,
			CFrame.new(math.cos(a) * 1.98, 2.98, math.sin(a) * 1.98) * CFrame.Angles(0, -a + pi / 2, 0),
			Art.Porcelain
		)
	end
end

function Shapes.boat(b: Builder, sail: Color3)
	local rings, cols = {}, {}
	for i = 0, 8 do
		local t = i / 8
		local w = math.sin(math.clamp(t * 0.94 + 0.06, 0, 1) * pi) ^ 0.6 * 2.4
		local z = -6 + t * 12
		local lift = (t - 0.5) ^ 2 * 5
		rings[i + 1] = {
			V3(-w, 1.6 + lift, z),
			V3(-w * 0.8, 0.4 + lift * 0.6, z),
			V3(0, -0.6 + lift * 0.5, z),
			V3(w * 0.8, 0.4 + lift * 0.6, z),
			V3(w, 1.6 + lift, z),
			V3(0, 1.1 + lift, z),
		}
		cols[i + 1] = if i % 8 == 0 then Art.Cobalt else WALL
	end
	b:loft(rings, cols, true, true)
	b:tube({ V3(0, 1, -0.6), V3(0, 13, -0.4) }, 0.18, 6, C(130, 96, 68))
	b:tube({ V3(0, 2.4, -0.6), V3(0, 2.6, 5) }, 0.13, 6, C(130, 96, 68))
	-- lateen sail, bellied, both faces
	for _, s in { 1, -1 } do
		local id = {}
		for i = 0, 5 do
			id[i] = {}
			for k = 0, 5 do
				local u, v = i / 5, k / 5
				local len = (1 - v) * 5.2
				local z = -0.3 + u * len
				local y = 2.8 + v * 9.6 - u * (1 - v) * 0.2
				local x = math.sin(u * pi) * math.sin((1 - v) * pi * 0.8) * 1.3 + s * 0.03
				local stripe = if k == 2 then Art.Cobalt else sail
				id[i][k] = b:vert(V3(x, y, z), stripe)
			end
		end
		for i = 0, 4 do
			for k = 0, 4 do
				if s == 1 then
					b:quad(id[i][k], id[i][k + 1], id[i + 1][k + 1], id[i + 1][k])
				else
					b:quad(id[i][k], id[i + 1][k], id[i + 1][k + 1], id[i][k + 1])
				end
			end
		end
	end
end

-- Porcelain keeper behind a counter: robe, round face, two dot eyes and a hat in the stall's colour.
local function keeper(b: Builder, at: CFrame, accent: Color3, tall: number)
	b:lathe({ V2(1.35, 0), V2(1.2, 2), V2(0.75, 3.6 * tall), V2(0, 3.8 * tall) }, 14, at, Art.DeepCobalt)
	b:lathe({ V2(1.24, 1.6), V2(1.3, 1.9), V2(1.16, 2.1) }, 14, at, Art.Gold)
	local head = at * CFrame.new(0, 4.5 * tall, 0)
	b:blob(V3(1.9, 1.8, 1.8), 2, head, Art.Porcelain)
	for _, x in { -0.36, 0.36 } do
		b:blob(V3(0.2, 0.34, 0.16), 1, head * CFrame.new(x, 0.02, -0.88), Art.Ink)
		b:blob(V3(0.34, 0.2, 0.1), 1, head * CFrame.new(x * 1.7, -0.28, -0.74), C(240, 150, 150))
	end
	b:lathe({ V2(1.55, 0.5), V2(1.5, 0.66), V2(0.86, 0.8), V2(0.72, 1.5), V2(0, 1.7) }, 16, head, accent)
	b:lathe({ V2(0.9, 0.76), V2(0.92, 0.98), V2(0.82, 1) }, 16, head, Art.Gold)
	for _, x in { -1, 1 } do
		b:tube(
			{ (at * CFrame.new(x * 0.8, 3.1 * tall, 0)).Position, (at * CFrame.new(x * 1.3, 3.8, -1.3)).Position },
			0.32,
			7,
			Art.Cobalt
		)
		b:blob(V3(0.6, 0.6, 0.6), 1, at * CFrame.new(x * 1.3, 3.95, -1.5), Art.Porcelain)
	end
end

-- What each stall sells, standing on its counter (top at y 3.65, front at z -3.4).
local WARES: { (Builder) -> () } = {
	-- Merchant: heaped bowls of glaze pigment and two flasks.
	function(b)
		for i, col in { C(255, 106, 61), C(143, 227, 255), C(155, 224, 74), C(255, 224, 102) } do
			local at = CFrame.new(-4.4 + (i - 1) * 1.7, 3.65, -2.5)
			b:lathe({ V2(0.4, 0), V2(0.75, 0.35), V2(0.8, 0.5), V2(0.66, 0.5) }, 14, at, Art.Porcelain)
			b:lathe({ V2(0.7, 0.45), V2(0.4, 0.95), V2(0, 1.2) }, 12, at, col)
		end
		for i, col in { C(229, 67, 138), C(44, 181, 184) } do
			local at = CFrame.new(2.6 + (i - 1) * 1.5, 3.65, -2.3)
			b:lathe({ V2(0.5, 0), V2(0.68, 0.45), V2(0.5, 1), V2(0.22, 1.2), V2(0.22, 1.7), V2(0, 1.7) }, 14, at, col)
			b:lathe({ V2(0.26, 1.6), V2(0.26, 2), V2(0, 2) }, 10, at, C(190, 130, 80))
		end
	end,
	-- Kiln: a brick beehive oven with a glowing mouth, and jars waiting beside it.
	function(b)
		local at = CFrame.new(-2.7, 3.6, -1.9)
		b:lathe(
			{ V2(1.7, 0), V2(1.75, 0.9), V2(1.35, 2), V2(0.5, 2.7), V2(0.45, 3.3), V2(0, 3.3) },
			18,
			at,
			C(196, 104, 74)
		)
		b:lathe({ V2(1.8, 0.8), V2(1.86, 1), V2(1.72, 1.1) }, 18, at, Art.Gold)
		b:blob(V3(1.7, 1.7, 0.6), 2, at * CFrame.new(0, 0.95, -1.5), C(70, 34, 34))
		b:blob(V3(1.3, 1.2, 0.5), 2, at * CFrame.new(0, 0.85, -1.68), C(255, 150, 60))
		b:blob(V3(0.8, 0.7, 0.4), 1, at * CFrame.new(0, 0.7, -1.84), C(255, 226, 130))
		for i, col in { Art.Porcelain, C(229, 67, 138), Art.Cobalt } do
			local q = CFrame.new(1 + (i - 1) * 1.6, 3.65, -2.5 + (i % 2) * 0.7)
			b:lathe({ V2(0.42, 0), V2(0.7, 0.6), V2(0.55, 1.15), V2(0.36, 1.3), V2(0.46, 1.5), V2(0, 1.5) }, 14, q, col)
		end
	end,
	-- Exchange: a gold balance with a shard in one pan and an idol in the other.
	function(b)
		b:lathe(
			{ V2(0.9, 0), V2(0.8, 0.25), V2(0.16, 0.45), V2(0.14, 3), V2(0, 3.2) },
			14,
			CFrame.new(-1.6, 3.65, -2.4),
			Art.Gold
		)
		b:tube({ V3(-3.6, 6.2, -2.4), V3(-1.6, 6.5, -2.4), V3(0.4, 6.2, -2.4) }, 0.12, 6, Art.Gold)
		for _, x in { -3.6, 0.4 } do
			b:tube({ V3(x, 6.2, -2.4), V3(x, 4.9, -2.4) }, 0.05, 5, Art.Gold)
			b:lathe({ V2(0, 0), V2(0.6, 0.12), V2(0.85, 0.4), V2(0.7, 0.36) }, 14, CFrame.new(x, 4.6, -2.4), Art.Gold)
		end
		b:lathe({ V2(0, 0), V2(0.42, 0.6), V2(0, 1.5) }, 6, CFrame.new(-3.6, 4.7, -2.4), C(143, 227, 255))
		b:lathe(
			{ V2(0.4, 0), V2(0.5, 0.5), V2(0.28, 0.8), V2(0.4, 1.1), V2(0, 1.4) },
			10,
			CFrame.new(0.4, 4.75, -2.4),
			C(255, 106, 61)
		)
		for i = 0, 2 do
			b:lathe(
				{ V2(0, 0), V2(0.45, 0.6), V2(0, 1.7 - i * 0.3) },
				6,
				CFrame.new(2 + i * 1.1, 3.65, -2.6 + (i % 2) * 0.5) * CFrame.Angles(0, i, 0.1),
				if i == 1 then C(255, 224, 102) else C(190, 120, 240)
			)
		end
	end,
	-- Archipelago: a globe on a brass stand, rolled charts and a little ship.
	function(b)
		local g = CFrame.new(-2.9, 5.35, -2.2)
		b:lathe({ V2(0.9, -1.7), V2(0.8, -1.45), V2(0.18, -1.3), V2(0.18, -1), V2(0, -1) }, 14, g, Art.Gold)
		b:blob(V3(2.3, 2.3, 2.3), 2, g, C(44, 160, 184))
		for i = 1, 5 do
			local a = i * 2.3
			b:blob(
				V3(0.8, 0.6, 0.8),
				1,
				g * CFrame.new(math.cos(a) * 0.86, math.sin(i * 1.7) * 0.6, math.sin(a) * 0.86),
				C(130, 184, 92)
			)
		end
		local arc = {}
		for i = 0, 12 do
			local a = -pi / 2 + pi * i / 12
			arc[i + 1] = V3(-2.9 + math.cos(a) * 1.4, 5.35 + math.sin(a) * 1.4, -2.2)
		end
		b:tube(arc, 0.1, 6, Art.Gold)
		for i = 0, 2 do
			b:tube({
				V3(-0.9, 3.95 + (i == 1 and 0.5 or 0), -2.7 + i * 0.45),
				V3(1.3, 3.95 + (i == 1 and 0.5 or 0), -2.4 + i * 0.45),
			}, 0.27, 9, C(246, 232, 200))
		end
		b:blob(V3(2.4, 0.9, 0.9), 2, CFrame.new(3.2, 4.1, -2.4), C(176, 108, 70))
		b:tube({ V3(3.2, 4.2, -2.4), V3(3.2, 6.3, -2.4) }, 0.07, 6, Art.Gold)
		b:extrude({ V2(0, 0), V2(1.2, 0.1), V2(0, 1.6) }, 0.08, 0.02, CFrame.new(3.25, 4.6, -2.4), Art.Porcelain)
		b:extrude({ V2(0, 0), V2(0, 1.4), V2(-0.9, 0.1) }, 0.08, 0.02, CFrame.new(3.15, 4.6, -2.4), Art.Pink)
	end,
}

-- Harbour stall with striped awning, its keeper and its goods; `accent` and `kind` tell the four apart.
function Shapes.stall(b: Builder, accent: Color3, kind: number)
	b:box(V3(10, 3.2, 3.4), 0.2, CFrame.new(0, 1.6, -1.4), WALL)
	b:box(V3(10.8, 0.5, 4.2), 0.15, CFrame.new(0, 3.4, -1.4), Art.Cobalt)
	-- Glazed panels on the counter front.
	for i = -2, 2 do
		local at = CFrame.new(i * 1.9, 1.65, -3.12)
		b:box(V3(1.6, 1.9, 0.16), 0.05, at, if i % 2 == 0 then accent else Art.Cobalt)
		b:box(V3(0.72, 0.72, 0.16), 0.04, at * CFrame.new(0, 0, -0.06) * CFrame.Angles(0, 0, pi / 4), Art.Porcelain)
	end
	b:box(V3(10, 7.6, 0.8), 0.15, CFrame.new(0, 3.8, 3), WALL3)
	for _, x in { -4.8, 4.8 } do
		b:tube({ V3(x, 3.4, -3), V3(x, 8.6, -3) }, 0.22, 8, Art.Gold)
	end
	for i = 0, 6 do
		local col = if i % 2 == 0 then accent else Art.Porcelain
		b:box(
			V3(1.66, 0.3, 8.2),
			0.06,
			CFrame.new(-4.95 + i * 1.65, 9.1, -0.8) * CFrame.Angles(math.rad(-15), 0, 0),
			col
		)
		b:blob(V3(1.6, 1.3, 0.5), 1, CFrame.new(-4.95 + i * 1.65, 7.95, -4.75), col)
	end
	keeper(
		b,
		CFrame.new(if kind == 2 then 1.6 elseif kind == 3 then 1.8 else 0.6, 0.6, 1.1),
		accent,
		0.98 + kind % 3 * 0.05
	)
	WARES[kind](b)
end

function Shapes.lantern(b: Builder)
	b:lathe({ V2(0.9, 0), V2(0.9, 0.4), V2(0.35, 0.8), V2(0.22, 1.4), V2(0.18, 8) }, 10, nil, Art.DeepCobalt)
	b:tube(Mesh.curve({ V3(0, 7.8, 0), V3(0, 9.2, 0), V3(1.2, 9.5, 0), V3(1.9, 8.7, 0) }, 4), 0.14, 7, Art.Gold)
	b:lathe({ V2(0, 8.6), V2(0.8, 8.2), V2(0.75, 8.05), V2(0, 8.05) }, 10, CFrame.new(1.9, 0, 0), Art.Cobalt)
	b:lathe({ V2(0, 6), V2(0.5, 6.1), V2(0.45, 6.3), V2(0, 6.3) }, 10, CFrame.new(1.9, 0, 0), Art.Gold)
end

-- One orrery ring: a flat gold band with cobalt teeth, standing in the XY plane.
function Shapes.orbit(b: Builder, r: number, w: number, color: Color3, teeth: number)
	local rings = {}
	local seg = 48
	for i = 0, seg do
		local a = i / seg * pi * 2
		local dir = V3(math.cos(a), math.sin(a), 0)
		rings[i + 1] = {
			dir * (r - w / 2) + V3(0, 0, -w * 0.32),
			dir * (r + w / 2) + V3(0, 0, -w * 0.32),
			dir * (r + w / 2) + V3(0, 0, w * 0.32),
			dir * (r - w / 2) + V3(0, 0, w * 0.32),
		}
	end
	b:loft(rings, color)
	for i = 1, teeth do
		local a = i / teeth * pi * 2
		local cf = CFrame.Angles(0, 0, a) * CFrame.new(r, 0, 0)
		if i % 6 == 0 then
			b:blob(V3(w * 1.7, w * 1.7, w * 1.2), 0, cf, Art.Cobalt)
		else
			b:plainBox(V3(w * 1.5, w * 0.22, w * 0.9), cf, Art.Gold)
		end
	end
end

return Shapes
