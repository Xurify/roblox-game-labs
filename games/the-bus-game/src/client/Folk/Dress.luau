--!strict
--!native
--[[ Dress: clothes, school bags and the cap with the ribbon of home. A body's origin is between the hips, -Z is the belly. ]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Town = require(ReplicatedStorage:WaitForChild("Shared", 10):WaitForChild("Town", 10) :: any) :: any
local Mesh = require(script.Parent.Kit.Mesh)
local Paint = require(script.Parent.Kit.Paint)
local Carve = require(script.Parent.Carve)
local Shape = require(script.Parent.Shape)

local Dress = {}
local v2, v3, cf, ang = Vector2.new, Vector3.new, CFrame.new, CFrame.Angles
local sin, cos, pi, abs, clamp, sqrt = math.sin, math.cos, math.pi, math.abs, math.clamp, math.sqrt
local hex, smooth = Shape.hex, Paint.smooth
local WHITE, BLACK = Shape.WHITE, Shape.BLACK

export type Outfit = {
	cloth: string, -- picture of Shape.cloth
	base: Color3,
	second: Color3,
	trim: Color3,
	collar: "roll" | "hood" | "sailor" | "scarf" | "round" | "none",
	front: "buttons" | "toggles" | "bib" | "bands" | "pocket" | "none",
	bag: Color3?,
	button: Color3?,
	trousers: Color3?,
	boot: Color3?,
}
export type Slices = { Carve.Slice }

-- a place on the skin of a body: y up, a around (0 = belly, positive = its left as we see it). Looks outwards along -Z
function Dress.on(s: Slices, y: number, a: number, out: number?): CFrame
	local p, q = s[1], s[#s]
	for i = 2, #s do
		if s[i].y <= y then
			p, q = s[i - 1], s[i]
			break
		end
	end
	local t = if p.y - q.y > 1e-4 then clamp((p.y - y) / (p.y - q.y), 0, 1) else 0
	local w, d = p.w + (q.w - p.w) * t, p.d + (q.d - p.d) * t
	local z = (p.z or 0) + ((q.z or 0) - (p.z or 0)) * t
	local spot = v3(sin(a) * w / 2, y, z - cos(a) * d / 2)
	local slope = if p.y - q.y > 1e-4 then (q.w - p.w) / 2 / (p.y - q.y) else 0
	local n = v3(sin(a) / w, 0, -cos(a) / d).Unit
	n = (n + v3(0, slope, 0)).Unit
	return CFrame.lookAt(spot + n * (out or 0), spot + n * 2)
end

function Dress.body(b: Mesh.Builder, shape: { { number } }, o: Outfit): Slices
	local s = Carve.flow(Carve.slices(shape), 3)
	local top, low = shape[1][1], shape[#shape][1]
	local from = #b.p
	Carve.skin(b, s, 24, o.base)
	for i = from + 1, #b.p do
		local p = b.p[i]
		local k = (p.Y - low) / (top - low)
		local a = math.atan2(p.X, -p.Z)
		local c = o.base
		if o.front == "bands" then
			if k > 0.5 and k < 0.66 then
				c = o.second
			elseif k > 0.38 and k < 0.44 then
				c = o.trim
			end
		elseif o.front == "bib" then
			-- dungarees over a jumper: trousers up to the waist and a bib in front
			if k < 0.44 or (k < 0.78 and abs(a) < 0.62) then
				c = o.second
			end
		end
		b.c[i] = c
	end
	local function spot(y: number, a: number, out: number?): CFrame
		return Dress.on(s, y, a, out)
	end
	local function around(y: number, a0: number, a1: number, out: number): { Vector3 }
		local path = {}
		for i = 0, 12 do
			path[i + 1] = spot(y, a0 + (a1 - a0) * i / 12, out).Position
		end
		return path
	end
	local mid = (top + low) / 2
	local neck = s[1]
	local nw, nd = neck.w / 2, neck.d / 2
	if o.collar == "roll" then
		Shape.ring(b, top - 0.05, nw + 0.05, nd + 0.05, 0.1, o.trim, neck.z, 0.01, 8)
		Shape.ring(b, top + 0.05, nw, nd, 0.085, o.trim:Lerp(WHITE, 0.1), neck.z, 0.01, 8)
	elseif o.collar == "round" then
		-- two white petals
		for side = -1, 1, 2 do
			b:blob(
				v3(0.42, 0.09, 0.3),
				2,
				spot(top - 0.09, side * 0.42, 0.02) * ang(pi / 2 - 0.5, 0, side * 0.25),
				o.trim
			)
		end
		Shape.ring(b, top - 0.03, nw + 0.02, nd + 0.02, 0.055, o.trim, neck.z)
	elseif o.collar == "hood" then
		-- a hood lies on the back
		local ring = {}
		for i = 0, 20 do
			local a = i / 20 * 2 * pi
			local back = (1 - cos(a)) / 2 -- 0 in front, 1 behind
			ring[i + 1] = v3(
				sin(a) * (nw + 0.09 + back * 0.12),
				top - 0.08 + back * 0.1,
				(neck.z or 0) - cos(a) * (nd + 0.05 + back * 0.12)
			)
		end
		b:tube(ring, function(t)
			return 0.075 + 0.1 * sin(pi * t) ^ 2
		end, 8, o.base:Lerp(WHITE, 0.08))
	elseif o.collar == "scarf" then
		Shape.ring(b, top - 0.06, nw + 0.07, nd + 0.07, 0.115, o.trim, neck.z, 0.03, 8)
		Shape.ring(b, top + 0.07, nw + 0.03, nd + 0.03, 0.1, o.trim:Lerp(BLACK, 0.12), neck.z, -0.03, 8)
	elseif o.collar == "sailor" then
		-- a wide flap on the back, two points in front, two white lines along the edge
		local function flap(u: number, v: number): Vector3
			local a = -pi + u * 2 * pi -- starts and ends in front
			local a2 = a + pi
			local front = (1 + cos(a2)) / 2 -- 1 in front
			local deep = 0.36 - 0.12 * sin(a2) ^ 2 + (if front > 0.93 then 0.06 else 0)
			local y = top - 0.02 - v * deep
			local at = spot(y, a2 * 0.985 + (if a2 > pi then 0 else 0.02), 0.03 + v * 0.05)
			return at.Position
		end
		local collar = #b.p
		Carve.sheet(b, 28, 4, o.trim, flap)
		for _, v in { 0.62, 0.82 } do
			local path = {}
			for i = 0, 28 do
				path[i + 1] = flap(i / 28, v) + v3(0, 0.006, 0) + (flap(i / 28, v) * v3(1, 0, 1)).Unit * 0.012
			end
			b:tube(path, 0.013, 4, hex("FFF6E2"))
		end
		-- the knot
		local k = spot(top - 0.36, 0, 0.07)
		b:blob(v3(0.15, 0.13, 0.12), 2, k, o.second)
		for side = -1, 1, 2 do
			b:blob(v3(0.12, 0.28, 0.07), 2, k * cf(side * 0.075, -0.17, 0.01) * ang(0, 0, side * 0.35), o.second)
		end
		Shape.plain(b, collar)
	end
	local sewn = #b.p
	if o.front == "buttons" or o.front == "toggles" then
		-- the edge where the coat closes
		local edge = {}
		for i = 0, 10 do
			edge[i + 1] = spot(top - 0.1 - i / 10 * (top - low - 0.26), 0.07, 0.012).Position
		end
		b:tube(edge, 0.022, 5, o.base:Lerp(BLACK, 0.3))
		for i = 0, 2 do
			local y = top - 0.24 - i * (top - low) * 0.23
			if o.front == "buttons" then
				Shape.button(b, spot(y, -0.05, 0.015), 0.068, o.button or o.trim)
			else
				local at = spot(y, 0, 0.05)
				b:tube({ at * v3(-0.17, 0.0, 0.045), at * v3(-0.06, 0.02, 0) }, 0.018, 5, o.trim)
				b:tube({ at * v3(0.17, 0.0, 0.045), at * v3(0.06, 0.02, 0) }, 0.018, 5, o.trim)
				b:blob(v3(0.24, 0.085, 0.085), 2, at, o.button or hex("8A5A33"))
			end
		end
		for side = -1, 1, 2 do -- pockets with a flap
			local at = spot(mid - 0.17, side * 0.72, 0.012)
			b:box(v3(0.27, 0.055, 0.05), 0.02, at * cf(0, 0.09, 0), o.base:Lerp(WHITE, 0.12))
			b:box(v3(0.25, 0.2, 0.03), 0.012, at, o.base:Lerp(BLACK, 0.08))
		end
	elseif o.front == "bib" then
		for side = -1, 1, 2 do
			local strap = {}
			for i = 0, 9 do
				local t = i / 9
				strap[i + 1] =
					spot(low + (top - low) * (0.76 + 0.22 * sin(t * pi * 0.98)), side * (0.42 + t * 2.3), 0.03).Position
			end
			b:tube(strap, 0.045, 6, o.second)
			Shape.button(b, spot(low + (top - low) * 0.745, side * 0.42, 0.04), 0.062, hex("E9B95A"))
		end
		local at = spot(low + (top - low) * 0.56, 0, 0.02)
		b:box(v3(0.36, 0.24, 0.05), 0.02, at, o.second:Lerp(WHITE, 0.14))
		Shape.stitch(b, {
			at * v3(-0.15, 0.09, -0.03),
			at * v3(-0.15, -0.09, -0.03),
			at * v3(0.15, -0.09, -0.03),
			at * v3(0.15, 0.09, -0.03),
		}, o.trim, 0.08, 0.045, 0.009)
	elseif o.front == "pocket" then
		local at = spot(mid, 0.5, 0.012)
		b:box(v3(0.26, 0.24, 0.035), 0.012, at, o.second)
		Shape.stitch(b, {
			at * v3(-0.1, 0.09, -0.02),
			at * v3(-0.1, -0.09, -0.02),
			at * v3(0.1, -0.09, -0.02),
			at * v3(0.1, 0.09, -0.02),
		}, o.trim, 0.075, 0.042, 0.009)
	end
	Shape.plain(b, sewn)
	-- the hem, with stitches above it
	sewn = #b.p
	Shape.stitch(b, around(low + (top - low) * 0.24, -1.9, 1.9, 0.012), o.trim, 0.14, 0.08, 0.011)
	if o.bag then
		for side = -1, 1, 2 do
			local strap = {}
			for i = 0, 18 do
				local t = i / 18
				-- from the collar down over the front; under the arm it is gone
				local a = 0.62 + 0.12 * sin(t * pi) + 0.95 * t ^ 2.6
				strap[i + 1] = spot(top - 0.03 - (top - low) * 0.52 * sin(t * pi * 0.5), side * a, 0.012)
			end
			Shape.strap(b, strap, 0.115, 0.03, o.bag)
		end
	end
	Shape.plain(b, sewn)
	return s
end

-- a school bag. Origin: the middle of the side that lies on the back; the flap looks towards +Z
function Dress.bag(b: Mesh.Builder, c: Color3, flap: Color3)
	local w, h, d = 0.86, 0.72, 0.34
	b:box(v3(w, h, d), 0.09, cf(0, 0, d / 2), c)
	-- the flap, bent over the front
	local rows = {}
	for i = 0, 8 do
		local t = i / 8
		local y = h / 2 + 0.03 - math.max(0, t - 0.3) / 0.7 * h * 0.66
		local z = if t < 0.3 then 0.02 + t / 0.3 * d else d + 0.035 + sin((t - 0.3) / 0.7 * pi) * 0.03
		local wide = w * 0.53 * (if t > 0.85 then 1 - (t - 0.85) * 0.9 else 1)
		rows[i + 1] = { v3(-wide, y, z), v3(wide, y, z) }
	end
	Carve.sheet(b, 6, 8, flap, function(u, v)
		local r = rows[math.floor(v * 8 + 0.5) + 1]
		return r[1]:Lerp(r[2], u)
	end)
	local brass, dark = hex("F0C668"), c:Lerp(BLACK, 0.35)
	for side = -1, 1, 2 do
		b:box(v3(0.085, 0.36, 0.03), 0.01, cf(side * 0.23, -0.08, d + 0.065), dark)
		b:box(v3(0.14, 0.11, 0.05), 0.02, cf(side * 0.23, -0.17, d + 0.075), brass)
		b:box(v3(0.2, 0.3, 0.12), 0.04, cf(side * (w / 2 + 0.06), -0.14, d * 0.5), c:Lerp(BLACK, 0.1))
	end
	b:tube(
		Mesh.curve(
			{ v3(-0.12, h / 2, 0.08), v3(-0.1, h / 2 + 0.13, 0.08), v3(0.1, h / 2 + 0.13, 0.08), v3(0.12, h / 2, 0.08) },
			3
		),
		0.03,
		6,
		dark
	)
	Shape.stitch(b, {
		v3(-w * 0.49, h * 0.42, d + 0.045),
		v3(-w * 0.49, -0.07, d + 0.075),
		v3(w * 0.49, -0.07, d + 0.075),
		v3(w * 0.49, h * 0.42, d + 0.045),
	}, hex("FFF0CF"), 0.09, 0.05, 0.01)
	-- a round reflector on the flap: something for the headlamps to find
	b:blob(v3(0.17, 0.17, 0.04), 2, cf(0, 0.1, d + 0.075), hex("FFB65C"))
	b:shade({ low = 0.82, high = 1.05, grain = 0.05, under = 0.2 })
end

-- ---------------------------------------------------------------- the marks of the homes, all in one picture of 4 x 4
local CELL: { [string]: number } = { lantern = 1, carrot = 2, apple = 3, star = 4, candle = 5, anchor = 6 }
local cream = hex("FFF6E0")
local function seg(x: number, y: number, ax: number, ay: number, bx: number, by: number): number
	local vx, vy = bx - ax, by - ay
	local t = clamp(((x - ax) * vx + (y - ay) * vy) / math.max(1e-6, vx * vx + vy * vy), 0, 1)
	return sqrt((x - ax - vx * t) ^ 2 + (y - ay - vy * t) ^ 2)
end
local INK = Shape.INK
-- x, y from -1 to 1, y up. Every one is a bold shape with a dark line around it
local DRAW: { [number]: (x: number, y: number) -> (number, Color3) } = {
	function(x, y) -- lantern
		local glass = Paint.roundBox(x, y + 0.08, 0.36, 0.38, 0.1)
		local lid =
			math.min(Paint.roundBox(x, y - 0.36, 0.46, 0.09, 0.05), Paint.roundBox(x, y + 0.54, 0.46, 0.09, 0.05))
		local ring = abs(sqrt(x * x + (y - 0.5) ^ 2) - 0.24) - 0.055
		if y < 0.42 then
			ring = 1
		end
		if lid < glass and lid < ring then
			return lid, hex("8A4B2A")
		elseif ring < glass then
			return ring, hex("8A4B2A")
		end
		return glass, if (x * 1.7) ^ 2 + (y + 0.1) ^ 2 < 0.07 then hex("FFFBE0") else hex("F6B93B")
	end,
	function(x, y) -- carrot
		local t = clamp((0.3 - y) / 1.1, 0, 1)
		local root = abs(x) - (0.36 * (1 - t) ^ 0.75)
		root = math.max(root * 0.85, y - 0.32, -0.8 - y)
		local leaf = math.min(seg(x, y, 0, 0.3, 0, 0.82), seg(x, y, 0, 0.3, 0.32, 0.7), seg(x, y, 0, 0.3, -0.32, 0.7))
			- 0.1
		if leaf < root then
			return leaf, hex("5DA04A")
		end
		return root,
			if (abs(y + 0.05) < 0.03 and x > 0) or (abs(y + 0.3) < 0.03 and x < 0) then hex("C95F1D") else hex("F2802B")
	end,
	function(x, y) -- apple
		local r = math.min(sqrt((x - 0.2) ^ 2 + (y + 0.12) ^ 2 * 0.9), sqrt((x + 0.2) ^ 2 + (y + 0.12) ^ 2 * 0.9))
			- 0.46
		local stem = seg(x, y, 0, 0.25, 0.06, 0.62) - 0.05
		local leaf = sqrt(((x - 0.28) * 1 + (y - 0.58) * 0.5) ^ 2 * 1.2 + ((y - 0.58) - (x - 0.28) * 0.5) ^ 2 * 4)
			- 0.24
		if leaf < r and leaf < stem then
			return leaf, hex("63A24B")
		elseif stem < r then
			return stem, hex("6B432A")
		end
		return r, if (x + 0.3) ^ 2 + (y - 0.08) ^ 2 < 0.018 then hex("FFD9CC") else hex("D8402F")
	end,
	function(x, y) -- star
		local a = math.atan2(x, y)
		local r = sqrt(x * x + (y - 0.02) ^ 2)
		local m = (a / (2 * pi / 5) + 0.5) % 1 - 0.5
		return r - (0.44 + 0.34 * (1 - abs(m) * 2) ^ 1.25), hex("F6A12F")
	end,
	function(x, y) -- candle
		local wax = Paint.roundBox(x, y + 0.32, 0.22, 0.42, 0.06)
		local f = sqrt((x * (1.9 + (y - 0.4) * 1.3)) ^ 2 + (y - 0.42) ^ 2) - 0.34
		if f < wax then
			return f, if (x * 3) ^ 2 + (y - 0.32) ^ 2 < 0.03 then hex("FFF7D0") else hex("F49B2E")
		end
		return wax, hex("C9A27C")
	end,
	function(x, y) -- anchor
		local d = math.min(
			seg(x, y, 0, 0.42, 0, -0.66),
			seg(x, y, -0.3, 0.2, 0.3, 0.2),
			abs(sqrt(x * x + (y - 0.56) ^ 2) - 0.15),
			if y < -0.12 then abs(sqrt(x * x + (y + 0.12) ^ 2) - 0.56) else 1
		) - 0.095
		return d, hex("2F6F92")
	end,
}
local atlas: Content? = nil
local drawing = false
function Dress.marks(): Content?
	while drawing do
		task.wait()
	end
	if atlas then
		return atlas
	end
	drawing = true
	atlas = Paint.image(256, 256, function(px, py)
		local i, j = math.floor(px / 64), math.floor(py / 64)
		local n = j * 4 + i + 1
		local draw = DRAW[n]
		if not draw then
			return 1, 1, 1, 1
		end
		local x, y = ((px % 64) / 32 - 1) * 1.12, (1 - (py % 64) / 32) * 1.12
		local d, c = draw(x, y)
		local out = cream
		out = out:Lerp(INK, smooth(0.12, 0.08, d))
		out = out:Lerp(c, smooth(0.02, -0.02, d))
		return out.R, out.G, out.B, 1
	end)
	drawing = false
	return atlas
end
local PLAIN = v2(0.9, 0.9)

local CLOTH = hex("2F3B63")
-- the school cap. Origin: the middle of the head under the band. wide = across the band
function Dress.cap(home: string?): BasePart?
	local h = home and Town.HOMES[home]
	local ribbon = if h then hex(h.colour) else hex("B9AFA0")
	local b = Mesh.new()
	-- a soft crown that falls a little over the band
	b:lathe({
		v2(0.47, -0.02),
		v2(0.49, 0.13),
		v2(0.58, 0.17),
		v2(0.655, 0.25),
		v2(0.63, 0.34),
		v2(0.46, 0.405),
		v2(0.2, 0.42),
		v2(0, 0.415),
	}, 26, nil, CLOTH)
	-- in front it stands up and makes room for the badge, behind it hangs down
	for i, p in b.p do
		if p.Y > 0.15 then
			local front = clamp(-p.Z / 0.6, -1, 1)
			b.p[i] = v3(p.X, p.Y + front * 0.055, if p.Z < 0 then p.Z * 0.84 else p.Z * 1.06)
		end
	end
	-- the ribbon around it, with the light edge of real ribbon
	b:lathe({ v2(0.485, -0.045), v2(0.512, -0.03), v2(0.515, 0.13), v2(0.49, 0.145) }, 26, nil, ribbon)
	Shape.ring(b, -0.02, 0.512, 0.512, 0.014, ribbon:Lerp(WHITE, 0.55), 0, 0, 4)
	Shape.ring(b, 0.12, 0.512, 0.512, 0.014, ribbon:Lerp(WHITE, 0.55), 0, 0, 4)
	b:blob(Vector3.one * 0.2, 2, cf(0, 0.47, 0), ribbon)
	-- its two ends behind
	for s = -1, 1, 2 do
		Carve.sheet(b, 2, 6, ribbon, function(u, v)
			local cut = if v > 0.99 then abs(u - 0.5) * 0.2 else 0
			return v3(
				s * (0.1 + v * 0.07) + (u - 0.5) * 0.17,
				0.06 - v * 0.62 - cut,
				0.51 + sin(v * 4 + s) * 0.045 + v * 0.06
			)
		end)
	end
	b:blob(v3(0.17, 0.15, 0.09), 2, cf(0, 0.06, 0.53), ribbon:Lerp(BLACK, 0.12))
	b:shade({ low = 0.86, high = 1.08, grain = 0.04, under = 0.25 })
	for i = 1, #b.p do
		b.u[i] = PLAIN
	end
	-- the badge
	local at = cf(0, 0.15, -0.575) * ang(0.1, 0, 0)
	local rim = {}
	for i = 0, 22 do
		local a = i / 22 * 2 * pi
		rim[i + 1] = at * v3(cos(a) * 0.235, sin(a) * 0.235, -0.02)
	end
	local before = #b.p
	b:tube(rim, 0.03, 6, hex("F3C766"))
	b:lathe({ v2(0.2, 0), v2(0.235, -0.02), v2(0.2, -0.13) }, 20, at * ang(pi / 2, 0, 0), hex("C9963F"))
	for i = before + 1, #b.p do
		b.u[i] = PLAIN
	end
	local cell = (if h then CELL[h.mark] else nil) or 16
	local cx, cy = ((cell - 1) % 4 + 0.5) / 4, ((cell - 1) // 4 + 0.5) / 4
	local rows = {}
	for k = 0, 2 do
		local row = {}
		for i = 0, 21 do
			local a = i / 22 * 2 * pi
			local r = k / 2
			local p = v3(cos(a) * r, sin(a) * r, 0)
			local id = b:vert(at * (p * 0.235 + v3(0, 0, -0.045 + r * r * 0.02)), WHITE)
			-- seen from the front, +X is on the left
			b.u[id] = v2(cx - p.X * 0.118, cy - p.Y * 0.118)
			row[i + 1] = id
		end
		rows[k + 1] = row
	end
	for k = 1, 2 do
		for i = 1, 22 do
			local j = i % 22 + 1
			b:quad(rows[k][i], rows[k][j], rows[k + 1][j], rows[k + 1][i])
		end
	end
	return Shape.bake(b, { smooth = 60, material = Enum.Material.Fabric, name = "Cap" }, Dress.marks())
end

-- ---------------------------------------------------------------- small things on a face
function Dress.glasses(b: Mesh.Builder, e: Shape.Eyes, c: Color3)
	for s = -1, 1, 2 do
		local ring = {}
		local at = cf(e.x * s, e.y, e.z) * ang(0, -s * e.turn, 0) * cf(0, 0, -e.size.Z * 0.5 - 0.045)
		for i = 0, 20 do
			local a = i / 20 * 2 * pi
			ring[i + 1] = at * v3(cos(a) * e.size.X * 0.66, sin(a) * e.size.Y * 0.6, 0)
		end
		b:tube(ring, 0.028, 6, c)
		b:tube({ at * v3(s * e.size.X * 0.64, 0.04, 0), at * v3(s * (e.size.X * 0.7 + 0.12), 0.06, 0.55) }, 0.022, 5, c)
	end
	local z = e.z - e.size.Z * 0.5 - 0.06
	b:tube(
		Mesh.curve({
			v3(-e.x + e.size.X * 0.56, e.y + 0.02, z),
			v3(0, e.y + 0.07, z - 0.06),
			v3(e.x - e.size.X * 0.56, e.y + 0.02, z),
		}, 4),
		0.024,
		5,
		c
	)
end
function Dress.plaster(b: Mesh.Builder, at: CFrame)
	b:box(v3(0.27, 0.1, 0.028), 0.012, at * ang(0, 0, 0.5), hex("F2C08E"))
	b:box(v3(0.1, 0.085, 0.034), 0.012, at * ang(0, 0, 0.5), hex("FFE7CC"))
end
function Dress.bow(b: Mesh.Builder, at: CFrame, c: Color3, k: number?)
	local m = k or 1
	for s = -1, 1, 2 do
		b:blob(v3(0.24, 0.2, 0.12) * m, 2, at * cf(s * 0.14 * m, 0, 0) * ang(0, 0, s * 0.3), c, function(d)
			return 1 - 0.35 * math.max(0, -d.X * s)
		end)
	end
	b:blob(v3(0.1, 0.12, 0.13) * m, 2, at, c:Lerp(BLACK, 0.2))
end

return Dress
