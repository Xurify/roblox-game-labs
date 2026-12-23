--!strict
--!native
-- Paints: the painted surfaces of the bus. Each picture is made once, in the background, and shared.
local Road = script.Parent.Parent.Road
local Paint = require(Road.Kit.Paint)

local Paints = {}

local noise, floor, abs, max, min, sqrt, sin, clamp =
	math.noise, math.floor, math.abs, math.max, math.min, math.sqrt, math.sin, math.clamp
local smooth, fbm = Paint.smooth, Paint.fbm

local c = Color3.fromRGB
-- One place for every colour of the bus.
Paints.colour = {
	mustard = c(238, 152, 40),
	cream = c(244, 228, 190),
	teal = c(28, 110, 116),
	coral = c(214, 74, 56),
	wood = c(132, 80, 48),
	honey = c(196, 130, 72),
	dark = c(66, 40, 32),
	brass = c(226, 170, 78),
	seat = c(52, 132, 130),
	navy = c(38, 48, 102),
	lamp = c(255, 196, 120),
	burn = c(154, 115, 78), -- the same lamp as Neon: Neon comes out far brighter than its colour
	iron = c(40, 42, 58),
}
local C = Paints.colour

local store: { [string]: Content } = {}
local busy: { [string]: { thread } } = {}

-- Runs a painter once; whoever asks meanwhile waits for the same picture.
local function once(name: string, make: () -> Content?): Content?
	if store[name] then
		return store[name]
	end
	local line = busy[name]
	if line then
		table.insert(line, coroutine.running())
		coroutine.yield()
		return store[name]
	end
	busy[name] = {}
	local made = make()
	if made then
		store[name] = made
	end
	for _, t in busy[name] do
		task.defer(t)
	end
	busy[name] = nil :: any
	return store[name]
end

local function mix(r: number, g: number, b: number, to: Color3, k: number): (number, number, number)
	return r + (to.R - r) * k, g + (to.G - g) * k, b + (to.B - b) * k
end

-- a five-pointed star, 1 inside
local function star(x: number, y: number, size: number, turn: number): number
	local d = sqrt(x * x + y * y)
	local a = math.atan2(y, x) + turn
	local k = abs((a / (math.pi * 2) * 5) % 1 - 0.5) * 2
	return smooth(0, 0.08, size * (0.42 + 0.58 * k ^ 1.4) - d)
end

-- The outside. One half of the bus: x = how far around from the middle of the back to the middle of the front,
-- y = from the skirt up to the middle of the roof (17.5 studs). Both halves share it, so nothing in here may be text.
Paints.OUT_W, Paints.OUT_H = 60.4, 17.5
function Paints.outside(paint: Color3?): Content?
	local lower = paint or C.mustard
	local deep = if paint then paint:Lerp(Color3.new(0, 0, 0), 0.3) else c(204, 104, 34)
	return once("outside" .. lower:ToHex(), function()
		local w, h = 1024, 300
		local sx, sy = Paints.OUT_W / w, Paints.OUT_H / h
		return Paint.image(w, h, function(px: number, py: number)
			local x, y = px * sx, Paints.OUT_H - py * sy -- studs; y = 1 is the floor
			local r, g, b
			local k = 1 + fbm(x * 0.22, y * 0.22, 3, 4) * 0.13 + noise(x * 5, y * 0.8, 2) * 0.035
			-- brush strokes run along the bus
			k += noise(x * 0.35, y * 7, 8) * 0.05
			if y < 4.05 then
				r, g, b = lower.R, lower.G, lower.B
				r, g, b = mix(r, g, b, deep, smooth(3.2, 0.4, y) * 0.55)
				-- a scalloped teal hem with little cream stars
				local wave = 1.55 + abs(sin(x * 1.05)) * 0.5
				if y < wave then
					r, g, b = mix(r, g, b, C.teal, smooth(0, 0.07, wave - y))
				end
				local edge = abs(y - wave)
				if edge < 0.09 then
					r, g, b = mix(r, g, b, C.cream, 1 - smooth(0.04, 0.09, edge))
				end
				local cell = math.pi / 1.05
				local n = floor(x / cell)
				local s = star((x / cell - n - 0.5) * cell, y - 2.75, 0.34, n * 1.3 + 0.3)
				r, g, b = mix(r, g, b, C.cream, s * 0.95)
			elseif y < 4.35 then
				r, g, b = C.teal.R, C.teal.G, C.teal.B
			else
				r, g, b = C.cream.R, C.cream.G, C.cream.B
				if y > 9.0 then
					-- the roof is canvas, sewn from pieces and painted over
					r, g, b = mix(r, g, b, c(226, 176, 112), 0.45)
					local seam = min(abs(x % 7.5 - 3.75), abs((y - 9.0) % 3.6 - 1.8))
					k -= (1 - smooth(0.05, 0.16, seam)) * 0.22
					if seam > 0.2 and seam < 0.3 and (x + y) % 0.7 < 0.4 then
						k += 0.16
					end
				end
			end
			-- chips and rust near the bottom and along the edges, dust under the windows
			local wear = fbm(x * 0.8, y * 0.8, 17, 4)
			local low = smooth(3.4, 0.2, y) * 0.3 + (1 - smooth(0.05, 0.5, abs(y - 4.2))) * 0.12
			local chip = smooth(0.62, 0.68, wear + low)
			r, g, b = mix(r, g, b, c(120, 66, 44), chip * 0.85)
			local rim = smooth(0.56, 0.6, wear + low) - chip
			r, g, b = mix(r, g, b, c(255, 244, 220), rim * 0.4)
			k -= smooth(2.2, 0.2, y) * 0.2
			return r * k, g * k, b * k, 1
		end)
	end)
end

-- The inside of the wall: boards below the windows, painted cream above, planks on the ceiling.
Paints.IN_W, Paints.IN_H = 58.8, 17.5
function Paints.inside(): Content?
	return once("inside", function()
		local w, h = 1024, 304
		local sx, sy = Paints.IN_W / w, Paints.IN_H / h
		return Paint.image(w, h, function(px: number, py: number)
			local x, y = px * sx, Paints.IN_H - py * sy
			local r, g, b
			local k = 1
			if y < 4.3 then
				-- upright boards
				local board = floor(x / 0.72)
				local f = (x / 0.72 - board) * 0.72
				r, g, b = 0.70, 0.40, 0.235
				k += noise(board * 3.7 + 0.5, 4, 1) * 0.3
				k += noise(x * 6 + board * 9, y * 0.35, 2) * 0.16 + noise(x * 17, y * 0.8 + board, 5) * 0.09
				k *= 0.55 + 0.45 * smooth(0, 0.075, min(f, 0.72 - f))
				k -= smooth(2.4, 0.9, y) * 0.28
			elseif y < 9.0 then
				r, g, b = 0.90, 0.80, 0.60
				k += fbm(x * 0.5, y * 0.5, 9, 3) * 0.1 + noise(x * 0.5, y * 9, 3) * 0.03
			else
				local row = floor((y - 9.0) / 0.86)
				local f = (y - 9.0) - row * 0.86
				r, g, b = 0.93, 0.82, 0.62
				k += noise(row * 5.1 + 0.5, 2, 7) * 0.14 + noise(x * 0.5, y * 6 + row, 4) * 0.1
				k *= 0.62 + 0.38 * smooth(0, 0.08, min(f, 0.86 - f))
			end
			local worn = smooth(0.35, 0.75, fbm(x * 0.35, y * 0.35, 31, 4))
			k -= worn * 0.16
			return r * k, g * k, b * k, 1
		end)
	end)
end

-- The floor: planks along the bus and a woven runner in the middle. 13 by 48 studs.
function Paints.floor(): Content?
	return once("floor", function()
		local w, h = 288, 1024
		return Paint.image(w, h, function(px: number, py: number)
			local x, y = (px / w - 0.5) * 13, py / h * 48
			local r, g, b
			local k = 1
			local ax = abs(x)
			if ax < 1.9 and y > 5.5 and y < 43.5 then
				-- the runner: coral ground, navy edge, cream zigzag, worn along the middle
				r, g, b = 0.72, 0.21, 0.17
				if ax > 1.52 then
					r, g, b = C.navy.R, C.navy.G, C.navy.B
				elseif ax > 1.32 then
					r, g, b = 0.90, 0.78, 0.55
				end
				local zig = abs((y % 3.2) - 1.6) * 0.72
				local d = abs(ax - zig)
				if ax < 1.3 and d < 0.13 then
					r, g, b = 0.92, 0.80, 0.56
				elseif ax < 1.3 and d < 0.27 then
					r, g, b = C.navy.R, C.navy.G, C.navy.B
				end
				k = 0.94 + sin(py * 3.14) * 0.05 + noise(px * 0.9, py * 0.9, 1) * 0.13
				local worn = smooth(0.9, 0, ax) * (0.4 + noise(x, y * 0.3, 5) * 0.5)
				r, g, b = mix(r, g, b, c(178, 132, 104), clamp(worn, 0, 0.5))
				local side = 1.9 - ax
				k *= 0.7 + 0.3 * smooth(0, 0.1, side)
			else
				local board = floor(x / 0.8)
				local f = x / 0.8 - board
				local joint = (y + board * 5.3) % 9
				r, g, b = 0.44, 0.27, 0.18
				k += noise(board * 2.7 + 0.5, floor((y + board * 5.3) / 9) * 1.7, 3) * 0.32
				k += noise(x * 7, y * 0.4 + board * 7, 2) * 0.18
				k *= 0.5 + 0.5 * smooth(0, 0.06, min(f, 1 - f))
				k *= 0.6 + 0.4 * smooth(0, 0.07, min(joint, 9 - joint))
				k -= (1 - smooth(0, 0.6, ax - 1.9)) * 0.22
				k -= smooth(5.4, 6.6, ax) * 0.3
			end
			return r * k, g * k, b * k, 1
		end)
	end)
end

export type Cloth = { base: Color3, a: Color3, b: Color3, style: string }
local cloths: { [string]: Cloth } = {
	seat = { base = C.seat, a = c(86, 168, 158), b = c(34, 96, 102), style = "leaf" },
	check = { base = c(224, 158, 56), a = c(246, 214, 140), b = c(176, 92, 38), style = "check" },
	dots = { base = C.coral, a = C.cream, b = c(168, 48, 42), style = "dots" },
	stripe = { base = C.navy, a = c(236, 214, 170), b = c(86, 108, 176), style = "stripe" },
	curtain = { base = c(206, 66, 50), a = c(250, 214, 150), b = c(150, 38, 40), style = "dots" },
}
-- A square of woven cloth that tiles.
function Paints.cloth(name: string): Content?
	return once("cloth" .. name, function()
		local o = cloths[name]
		local n = 128
		return Paint.image(n, n, function(px: number, py: number)
			local x, y = px / n, py / n
			local col = o.base
			if o.style == "check" then
				local i = (if x % 0.5 < 0.25 then 1 else 0) + (if y % 0.5 < 0.25 then 1 else 0)
				col = if i == 2 then o.b elseif i == 1 then o.base else o.a
			elseif o.style == "dots" then
				local dx, dy = (x * 4 + (floor(y * 4) % 2) * 0.5) % 1 - 0.5, (y * 4) % 1 - 0.5
				if dx * dx + dy * dy < 0.045 then
					col = o.a
				end
			elseif o.style == "stripe" then
				local s = (x * 4) % 1
				col = if s < 0.12 then o.a elseif s > 0.5 and s < 0.72 then o.b else o.base
			else
				-- small leaves, two by two
				local cx, cy = (x * 4) % 1 - 0.5, (y * 4) % 1 - 0.5
				local flip = (floor(x * 4) + floor(y * 4)) % 2 == 0
				local u, v = cx + cy, cx - cy
				if flip then
					u, v = v, u
				end
				local leaf = abs(v) - 0.16 * (1 - (u * 1.9) ^ 2)
				if leaf < 0 then
					col = if abs(v) < 0.025 then o.b else o.a
				end
			end
			local k = 1
				+ sin(px * 3.14159) * sin(py * 3.14159) * 0.04
				+ noise(px * 0.8, py * 0.8, 3) * 0.12
				+ sin(px * 1.5708) * 0.03
				+ sin(py * 1.5708) * 0.03
			return col.R * k, col.G * k, col.B * k, 1
		end)
	end)
end

-- Plain weave, nearly white, so that the colours of a mesh show through it.
function Paints.weave(): Content?
	return once("weave", function()
		local n = 192
		return Paint.image(n, n, function(px: number, py: number)
			local cx, cy = floor(px / 6), floor(py / 6)
			local fx, fy = (px / 6) % 1 - 0.5, (py / 6) % 1 - 0.5
			local over = (cx + cy) % 2 == 0
			local bump = if over then 1 - fx * fx * 2.4 else 1 - fy * fy * 2.4
			local thread = if over
				then noise(cy * 0.7, floor(px / 12) * 0.13, 2)
				else noise(cx * 0.7, 4, floor(py / 12) * 0.13)
			local k = 0.62 + bump * 0.3 + thread * 0.2 + noise(px * 0.033, py * 0.033, 7) * 0.08
			return k, k, k * 0.985, 1
		end)
	end)
end

-- Breath on a window: thick at the sill, thinner up, with a few drops that ran down. Alpha only.
function Paints.fog(): Content?
	return once("fog", function()
		local n = 192
		return Paint.image(n, n, function(px: number, py: number)
			local x, y = px / n * 2 - 1, py / n
			local a = 1
				- smooth(0.2, 1.05, sqrt(x * x + ((y - 0.62) * 1.7) ^ 2) + fbm(px * 0.02, py * 0.02, 6, 3) * 0.3)
			for i = 1, 7 do
				local dx = abs(px - (i * 25.7 + sin(py * 0.06 + i) * 2.5) % n)
				local from = noise(i * 1.7, 0.5, 2) * 60 + 70
				if dx < 2.6 and py > from and py < from + 50 + i * 9 then
					a *= 0.25 + 0.75 * smooth(0.6, 2.6, dx)
				end
			end
			a *= 0.86 + noise(px * 0.7, py * 0.7, 4) * 0.2
			return 0.86, 0.92, 1, a * 0.93
		end)
	end)
end

-- The line map: a winding road with 20 places. open = how many are lit, now = where you are.
function Paints.map(open: number, now: number): Content?
	local w, h = 200, 300
	local spots: { Vector2 } = Paints.spots(w, h)
	return Paint.image(w, h, function(px: number, py: number)
		local k = 1 + fbm(px * 0.03, py * 0.03, 4, 4) * 0.16 + noise(px * 0.7, py * 0.7, 2) * 0.05
		local r, g, b = 0.93, 0.83, 0.62
		-- pencil hills, a coast, folds in the paper
		local hill = (py + sin(px * 0.05) * 9 + noise(px * 0.02, 1, 3) * 22) % 46
		if hill < 1.2 and noise(px * 0.02, py * 0.02, 8) > 0 then
			r, g, b = mix(r, g, b, c(86, 118, 130), 0.4)
		end
		local coast = px - 150 - sin(py * 0.035) * 26 - noise(py * 0.05, 3, 1) * 16
		if coast > 0 then
			r, g, b = mix(r, g, b, c(72, 146, 160), 0.55)
			if (coast + sin(py * 0.2) * 1.5) % 9 < 1.2 then
				r, g, b = mix(r, g, b, C.cream, 0.35)
			end
		elseif coast > -1.6 then
			r, g, b = mix(r, g, b, C.navy, 0.8)
		end
		k -= (1 - smooth(0, 2.2, min(abs(px - w / 2), abs(py - h / 3), abs(py - h * 2 / 3)))) * 0.13
		for i = 1, #spots - 1 do
			local p, q = spots[i], spots[i + 1]
			local dx, dy = q.X - p.X, q.Y - p.Y
			local t = clamp(((px - p.X) * dx + (py - p.Y) * dy) / (dx * dx + dy * dy), 0, 1)
			local ex, ey = px - p.X - dx * t, py - p.Y - dy * t
			local d = sqrt(ex * ex + ey * ey)
			if d < 2.6 then
				if i < open then
					r, g, b = mix(r, g, b, C.coral, 1 - smooth(1.6, 2.6, d))
				elseif (t * sqrt(dx * dx + dy * dy)) % 7 < 3.6 then
					r, g, b = mix(r, g, b, C.navy, (1 - smooth(0.6, 1.5, d)) * 0.6)
				end
			end
		end
		for i, p in spots do
			local dx, dy = px - p.X, py - p.Y
			local d = sqrt(dx * dx + dy * dy)
			local size = if i == now then 10 else 6.4
			if d < size + 1 then
				local ring = smooth(size - 3, size - 2, d)
				local fill = if i == now then C.mustard elseif i <= open then C.coral else c(214, 196, 160)
				local fr, fg, fb = mix(fill.R, fill.G, fill.B, C.navy, ring)
				local t = 1 - smooth(size - 0.4, size + 0.6, d)
				r, g, b = r + (fr - r) * t, g + (fg - g) * t, b + (fb - b) * t
				if i == now then
					r, g, b = mix(r, g, b, C.cream, star(dx, dy, 5.4, 0.3))
				end
			end
		end
		k -= smooth(-7, 0, max(abs(px - w / 2) - w / 2, abs(py - h / 2) - h / 2)) * 0.35
		return r * k, g * k, b * k, 1
	end)
end
function Paints.spots(w: number, h: number): { Vector2 }
	local out = {}
	for i = 1, 20 do
		local row = floor((i - 1) / 4)
		local col = (i - 1) % 4
		if row % 2 == 1 then
			col = 3 - col
		end
		out[i] = Vector2.new(
			(0.14 + col * 0.24) * w + noise(i * 1.3, 0.5, 1) * 12,
			(0.91 - row * 0.195 - (if row % 2 == 0 then col else 3 - col) * 0.022) * h + noise(i * 2.1, 2.5, 1) * 14
		)
	end
	return out
end

-- Soft round glow, white with alpha: light cones, halos, mist.
-- what the mirror shows behind the windows: a dark blue night with stars and far hills
function Paints.night(): Content?
	return once("night", function()
		return Paint.image(320, 128, function(px: number, py: number)
			local t = py / 128
			local r, g, b = 0.05 + t * 0.2, 0.08 + t * 0.17, 0.24 + t * 0.26
			local cx, cy = px // 11, py // 11
			local h = sin(cx * 91.7 + cy * 47.3) * 9173.1
			h -= floor(h)
			local d = sqrt((px % 11 - 2 - h * 7) ^ 2 + (py % 11 - 2 - (h * 13 % 1) * 7) ^ 2)
			local s = if h > 0.45 then clamp((0.6 + h * 0.9 - d) * 1.4, 0, 1) * (1 - t) else 0
			r, g, b = r + s * 0.8, g + s * 0.8, b + s * 0.7
			for i = 0, 1 do
				local hill = 82 + i * 20 + fbm(px * 0.013, i * 3.1, 5, 3) * 30
				if py > hill then
					r, g, b = 0.09 - i * 0.04, 0.12 - i * 0.05, 0.28 - i * 0.11
				end
			end
			-- somebody still has a light on
			local lamp = max(0, 1 - sqrt((px - 74) ^ 2 + (py - 100) ^ 2) / 4)
				+ max(0, 1 - sqrt((px - 251) ^ 2 + (py - 94) ^ 2) / 3)
			return r + lamp, g + lamp * 0.75, b + lamp * 0.35, 1
		end)
	end)
end

function Paints.glow(): Content?
	return once("glow", function()
		return Paint.image(128, 128, function(px: number, py: number)
			local x, y = px / 64 - 1, py / 64 - 1
			local d = 1 - min(1, sqrt(x * x + y * y))
			return 1, 1, 1, d * d * (3 - 2 * d) * d
		end)
	end)
end

-- A cone of light for a Beam: bright near the lamp, soft at the sides, with a little dust. x runs away from the lamp.
function Paints.beam(): Content?
	return once("beam", function()
		return Paint.image(256, 128, function(px: number, py: number)
			local x, y = px / 256, abs(py / 64 - 1)
			local side = (1 - smooth(0.05, 1, y)) ^ 1.4
			local dust = 0.8 + fbm(px * 0.03, py * 0.05, 3, 3) * 0.5
			return 1, 1, 1, clamp(side * dust * (1 - smooth(0.55, 1, x)), 0, 1)
		end)
	end)
end

return Paints
