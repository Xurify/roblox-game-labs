--!strict
-- The paint pots. Every picture in the interface is painted here, pixel by pixel, the first time it is needed:
-- brush strokes, hides, bone, and cave-painting glyphs. White ones are tinted where they are used.
local Paint = require(script.Parent.Parent.Kit.Paint)

local Art = {}

local abs, max, min, sqrt, floor = math.abs, math.max, math.min, math.sqrt, math.floor
local fbm = Paint.fbm
local smooth = Paint.smooth
local noise = math.noise

local function clamp01(x: number): number
	return max(0, min(1, x))
end

type Fill = (number, number) -> (number, number, number, number)
type Job = { w: number, h: number, make: () -> Fill }

---------------------------------------------------------------- glyphs: tapered strokes on a 100 x 100 stone

-- { x0, y0, r0, x1, y1, r1, cut? } : a stroke that swells or thins; cut = 1 scrapes paint away.
type Stroke = { number }
local G: { [string]: { Stroke } } = {
	harpoon = {
		{ 14, 86, 3, 66, 34, 3.4 },
		{ 88, 12, 0.5, 66, 34, 10 },
		{ 64, 36, 5, 46, 34, 1 },
		{ 64, 36, 5, 66, 54, 1 },
		{ 24, 90, 2, 40, 84, 2 },
		{ 40, 84, 2, 38, 70, 2 },
	},
	cage = {
		{ 14, 74, 4, 20, 44, 4 },
		{ 20, 44, 4, 36, 24, 4 },
		{ 36, 24, 4, 64, 24, 4 },
		{ 64, 24, 4, 80, 44, 4 },
		{ 80, 44, 4, 86, 74, 4 },
		{ 10, 78, 5, 90, 78, 5 },
		{ 38, 74, 2.6, 42, 28, 2.6 },
		{ 62, 74, 2.6, 58, 28, 2.6 },
		{ 18, 52, 2.2, 82, 52, 2.2 },
		{ 42, 24, 3, 34, 10, 1 },
		{ 58, 24, 3, 66, 10, 1 },
	},
	heal = {
		{ 50, 90, 3.4, 50, 36, 2.6 },
		{ 49, 70, 1, 28, 54, 11 },
		{ 28, 54, 11, 16, 40, 1 },
		{ 51, 58, 1, 71, 42, 12 },
		{ 71, 42, 12, 86, 26, 1 },
		{ 50, 40, 5, 48, 24, 10 },
		{ 48, 24, 10, 50, 6, 1 },
	},
	shield = {
		{ 50, 32, 27, 50, 74, 9 },
		{ 50, 74, 9, 50, 88, 1 },
		{ 50, 34, 19, 50, 68, 4, 1 },
		{ 50, 26, 5, 50, 66, 2 },
		{ 36, 40, 3, 64, 40, 3 },
	},
	skyfall = {
		{ 34, 68, 17, 34, 68, 17 },
		{ 42, 58, 11, 86, 12, 0.5 },
		{ 30, 48, 5, 52, 14, 0.5 },
		{ 54, 72, 5, 90, 46, 0.5 },
		{ 30, 66, 6, 36, 72, 5, 1 },
	},
	guard = {
		{ 18, 84, 7, 34, 66, 6.4 },
		{ 34, 66, 6.4, 62, 40, 4.6 },
		{ 62, 40, 4.6, 82, 12, 0.5 },
		{ 82, 84, 7, 66, 66, 6.4 },
		{ 66, 66, 6.4, 38, 40, 4.6 },
		{ 38, 40, 4.6, 18, 12, 0.5 },
		{ 42, 78, 4, 58, 78, 4 },
	},
	claw = {
		{ 26, 10, 1, 22, 48, 6.5 },
		{ 22, 48, 6.5, 12, 84, 0.5 },
		{ 54, 8, 1, 50, 50, 8 },
		{ 50, 50, 8, 38, 94, 0.5 },
		{ 82, 14, 1, 78, 52, 6.5 },
		{ 78, 52, 6.5, 64, 88, 0.5 },
	},
	breath = {
		{ 12, 50, 3, 52, 30, 7 },
		{ 52, 30, 7, 88, 24, 1 },
		{ 12, 52, 4, 54, 54, 9 },
		{ 54, 54, 9, 92, 48, 1 },
		{ 12, 54, 3, 50, 76, 7 },
		{ 50, 76, 7, 84, 78, 1 },
	},
	pounce = {
		{ 10, 82, 2, 22, 48, 3.6 },
		{ 22, 48, 3.6, 48, 26, 5 },
		{ 48, 26, 5, 72, 34, 6 },
		{ 72, 34, 6, 80, 62, 7 },
		{ 80, 84, 1, 80, 62, 13 },
		{ 60, 62, 1, 80, 60, 6 },
		{ 98, 62, 1, 80, 60, 6 },
	},
	burrow = {
		{ 6, 62, 3, 28, 50, 7 },
		{ 28, 50, 7, 40, 62, 3 },
		{ 60, 62, 3, 72, 50, 7 },
		{ 72, 50, 7, 94, 62, 3 },
		{ 50, 12, 6, 50, 62, 7 },
		{ 50, 92, 1, 50, 68, 14 },
	},
	prowl = {
		{ 8, 50, 1, 30, 30, 5 },
		{ 30, 30, 5, 50, 25, 6 },
		{ 50, 25, 6, 70, 30, 5 },
		{ 70, 30, 5, 92, 50, 1 },
		{ 8, 52, 1, 30, 70, 4 },
		{ 30, 70, 4, 70, 70, 4 },
		{ 70, 70, 4, 92, 52, 1 },
		{ 50, 34, 5, 50, 62, 5 },
	},
	skull = {
		{ 50, 36, 24, 50, 48, 21 },
		{ 50, 60, 14, 50, 82, 9 },
		{ 30, 26, 8, 12, 18, 5 },
		{ 12, 18, 5, 6, 2, 0.5 },
		{ 70, 26, 8, 88, 18, 5 },
		{ 88, 18, 5, 94, 2, 0.5 },
		{ 36, 42, 7, 42, 48, 4, 1 },
		{ 64, 42, 7, 58, 48, 4, 1 },
		{ 46, 66, 1, 44, 74, 3, 1 },
		{ 54, 66, 1, 56, 74, 3, 1 },
	},
	hammer = {
		{ 18, 90, 5, 56, 42, 4.4 },
		{ 42, 24, 12, 74, 50, 12 },
		{ 34, 16, 5, 42, 24, 12 },
		{ 50, 38, 2, 62, 26, 2, 1 },
	},
	sack = {
		{ 50, 66, 25, 50, 62, 23 },
		{ 50, 44, 11, 50, 36, 8 },
		{ 34, 18, 4, 50, 32, 7 },
		{ 66, 18, 4, 50, 32, 7 },
		{ 50, 16, 4, 50, 32, 7 },
		{ 36, 39, 1.6, 64, 39, 1.6, 1 },
		{ 42, 66, 4, 58, 66, 4, 1 },
	},
	mask = {
		{ 50, 38, 27, 50, 62, 17 },
		{ 50, 62, 17, 50, 86, 5 },
		{ 30, 22, 8, 22, 4, 1 },
		{ 70, 22, 8, 78, 4, 1 },
		{ 32, 42, 2, 43, 47, 5, 1 },
		{ 68, 42, 2, 57, 47, 5, 1 },
		{ 42, 74, 2, 58, 74, 2, 1 },
	},
	moon = {
		{ 48, 50, 36, 48, 50, 36 },
		{ 64, 42, 30, 64, 42, 30, 1 },
		{ 76, 26, 3, 76, 26, 3 },
		{ 82, 54, 2.4, 82, 54, 2.4 },
	},
	bone = {
		{ 32, 68, 7, 68, 32, 7 },
		{ 20, 68, 9.5, 24, 66, 9.5 },
		{ 32, 80, 9.5, 34, 76, 9.5 },
		{ 68, 20, 9.5, 66, 24, 9.5 },
		{ 80, 32, 9.5, 76, 34, 9.5 },
	},
	paw = {
		{ 50, 70, 17, 50, 64, 13 },
		{ 40, 76, 11, 60, 76, 11 },
		{ 20, 46, 8, 22, 52, 7 },
		{ 38, 28, 8.4, 39, 36, 8 },
		{ 62, 28, 8.4, 61, 36, 8 },
		{ 80, 46, 8, 78, 52, 7 },
		{ 17, 30, 0.5, 19, 40, 4 },
		{ 36, 8, 0.5, 38, 20, 4 },
		{ 64, 8, 0.5, 62, 20, 4 },
		{ 83, 30, 0.5, 81, 40, 4 },
	},
	flame = {
		{ 50, 70, 22, 46, 46, 14 },
		{ 46, 46, 14, 58, 8, 0.5 },
		{ 66, 62, 10, 78, 34, 0.5 },
		{ 34, 60, 9, 24, 38, 0.5 },
		{ 50, 78, 10, 52, 58, 1, 1 },
	},
	tick = { { 16, 54, 5, 40, 78, 8 }, { 40, 78, 8, 86, 20, 2 } },
	lock = {
		{ 34, 66, 17, 66, 66, 17 },
		{ 32, 50, 5, 34, 32, 5 },
		{ 34, 32, 5, 50, 20, 5 },
		{ 50, 20, 5, 66, 32, 5 },
		{ 66, 32, 5, 68, 50, 5 },
		{ 50, 60, 5, 50, 74, 2.6, 1 },
	},
	arrow = { { 6, 50, 1, 64, 50, 7 }, { 96, 50, 0.5, 60, 50, 24 } },
	meat = {
		{ 38, 42, 25, 52, 56, 18 },
		{ 58, 62, 7, 78, 82, 5 },
		{ 76, 88, 7, 78, 86, 6 },
		{ 88, 76, 7, 86, 78, 6 },
		{ 28, 36, 3, 38, 28, 3, 1 },
	},
	slash = { { 72, 2, 0.5, 52, 48, 13 }, { 52, 48, 13, 26, 98, 0.5 } },
	crack = { { 50, 0, 7, 46, 30, 5 }, { 46, 30, 5, 58, 56, 4 }, { 58, 56, 4, 48, 98, 0.5 } },
	target = {
		{ 50, 2, 5, 50, 30, 1 },
		{ 50, 98, 5, 50, 70, 1 },
		{ 2, 50, 5, 30, 50, 1 },
		{ 98, 50, 5, 70, 50, 1 },
	},
	people = {
		{ 34, 26, 11, 34, 26, 11 },
		{ 34, 50, 10, 34, 84, 16 },
		{ 68, 32, 10, 68, 32, 10 },
		{ 68, 54, 9, 68, 84, 14 },
	},
	jet = {
		{ 40, 14, 9, 40, 42, 10 },
		{ 62, 14, 9, 62, 42, 10 },
		{ 40, 92, 0.5, 40, 58, 8 },
		{ 62, 92, 0.5, 62, 58, 8 },
	},
}

-- A chalk loop drawn by hand: it overshoots where it closes.
G.chalk = {}
for i = 0, 21 do
	local a, b = math.rad(i * 18 - 70), math.rad((i + 1) * 18 - 70)
	local r, q = 40 + i * 0.28, 40 + (i + 1) * 0.28
	local w = 3.1 - i * 0.08
	table.insert(G.chalk, {
		50 + math.cos(a) * r,
		50 + math.sin(a) * r * 0.94,
		w,
		50 + math.cos(b) * q,
		50 + math.sin(b) * q * 0.94,
		w - 0.08,
	})
end

local function glyph(strokes: { Stroke }, seed: number): () -> Fill
	return function(): Fill
		local k = 100 / 96
		return function(px: number, py: number)
			local x, y = px * k, py * k
			x += noise(x * 0.11, y * 0.11, seed) * 2.6
			y += noise(x * 0.11, y * 0.11, seed + 9) * 2.6
			local a = 0
			for _, s in strokes do
				local dx, dy = s[4] - s[1], s[5] - s[2]
				local len = dx * dx + dy * dy
				local t = if len > 0 then clamp01(((x - s[1]) * dx + (y - s[2]) * dy) / len) else 0
				local ox, oy = x - s[1] - dx * t, y - s[2] - dy * t
				local r = s[3] + (s[6] - s[3]) * t
				local d = sqrt(ox * ox + oy * oy) - r
				if d < 1.4 then
					local c = clamp01(0.5 - d * 0.7)
					if s[7] then
						a *= 1 - c
					elseif c > a then
						a = c
					end
				end
			end
			if a <= 0 then
				return 1, 1, 1, 0
			end
			-- Dry pigment: a few bare grains, and a tone that is never flat.
			local grain = noise(px * 0.55, py * 0.55, seed)
			local tone = 0.88 + 0.12 * clamp01(0.5 + fbm(px * 0.06, py * 0.06, seed))
			return tone, tone, tone, a * (if grain > 0.42 then 0.55 else 1)
		end
	end
end

---------------------------------------------------------------- the painted beast

local BODY: { { number } } = {
	{ 4, 34 },
	{ 30, 48 },
	{ 80, 48 },
	{ 126, 38 },
	{ 150, 26 },
	{ 158, 10 },
	{ 176, 24 },
	{ 204, 20 },
	{ 214, 3 },
	{ 236, 18 },
	{ 262, 15 },
	{ 276, 0 },
	{ 298, 14 },
	{ 326, 10 },
	{ 344, 0 },
	{ 364, 14 },
	{ 398, 22 },
	{ 426, 26 },
	{ 440, 8 },
	{ 458, 0 },
	{ 454, 22 },
	{ 478, 32 },
	{ 512, 42 },
	{ 544, 54 },
	{ 554, 64 },
	{ 548, 72 },
	{ 530, 70 },
	{ 522, 80 },
	{ 514, 71 },
	{ 502, 72 },
	{ 496, 82 },
	{ 488, 73 },
	{ 474, 76 },
	{ 498, 88 },
	{ 528, 88 },
	{ 516, 98 },
	{ 478, 98 },
	{ 446, 90 },
	{ 420, 88 },
	{ 408, 98 },
	{ 412, 112 },
	{ 430, 119 },
	{ 382, 119 },
	{ 380, 102 },
	{ 366, 88 },
	{ 300, 80 },
	{ 246, 80 },
	{ 222, 90 },
	{ 204, 100 },
	{ 214, 112 },
	{ 230, 119 },
	{ 182, 119 },
	{ 176, 102 },
	{ 158, 84 },
	{ 122, 66 },
	{ 74, 62 },
	{ 26, 60 },
}
local WING: { { number } } = {
	{ 330, 34 },
	{ 300, 2 },
	{ 232, 0 },
	{ 150, 16 },
	{ 96, 6 },
	{ 118, 34 },
	{ 90, 52 },
	{ 150, 56 },
	{ 170, 78 },
	{ 214, 58 },
	{ 250, 80 },
	{ 284, 58 },
}

local function inside(poly: { { number } }, x: number, y: number): boolean
	local hit = false
	local j = #poly
	for i = 1, #poly do
		local a, b = poly[i], poly[j]
		if (a[2] > y) ~= (b[2] > y) and x < (b[1] - a[1]) * (y - a[2]) / (b[2] - a[2]) + a[1] then
			hit = not hit
		end
		j = i
	end
	return hit
end

local function beast(winged: boolean): () -> Fill
	return function(): Fill
		return function(px: number, py: number)
			local x = px + noise(px * 0.07, py * 0.07, 3) * 4
			local y = py + noise(px * 0.07, py * 0.07, 7) * 3
			local a = 0
			for k = 0, 3 do
				local sx, sy = x + (k % 2) * 0.5 - 0.25, y + floor(k / 2) * 0.5 - 0.25
				if inside(BODY, sx, sy) or (winged and inside(WING, sx, sy)) then
					a += 0.25
				end
			end
			if a == 0 then
				return 1, 1, 1, 0
			end
			-- the eye, the ribs and the shoulder are left bare, the way a finger wipes them
			local ex, ey = (x - 468) / 7, (y - 45) / 4.5
			if ex * ex + ey * ey < 1 then
				a = 0
			end
			for i = 0, 4 do
				local rx = 252 + i * 20 + (y - 50) * 0.28
				if y > 34 and y < 70 and abs(x - rx) < 2.3 - abs(y - 52) * 0.07 then
					a *= 0.25
				end
			end
			local grain = noise(px * 0.05, py * 0.6, 5) + noise(px * 0.5, py * 0.5, 2) * 0.4
			local tone = 0.84 + 0.2 * clamp01(0.5 + fbm(px * 0.03, py * 0.05, 4))
			return tone, tone, tone, a * (if grain > 0.5 then 0.45 else 1)
		end
	end
end

---------------------------------------------------------------- materials

local function mix3(a: { number }, b: { number }, t: number): (number, number, number)
	return a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t, a[3] + (b[3] - a[3]) * t
end

local PALE = { 0.83, 0.70, 0.52 }
local TAN = { 0.62, 0.44, 0.28 }
local BURNT = { 0.25, 0.15, 0.09 }
local BONE = { 0.94, 0.89, 0.79 }
local OLD = { 0.62, 0.5, 0.34 }

-- A scraped hide: pale belly, burnt ragged edge, a hem of sinew stitches.
local function hide(w: number, h: number, pad: number, rough: number, stitch: boolean, seed: number): () -> Fill
	return function(): Fill
		return function(x: number, y: number)
			local dx = min(x, w - x)
			local dy = min(y, h - y)
			-- distance to the edge, softened at the corners, bitten by noise
			local d = min(dx, dy)
			local corner = pad * 3.2
			if dx < corner and dy < corner then
				local cx, cy = corner - dx, corner - dy
				d = corner - sqrt(cx * cx + cy * cy)
			end
			local wob = fbm(x * 0.022, y * 0.022, seed) * rough + noise(x * 0.12, y * 0.12, seed) * rough * 0.32
			d += wob - pad
			if d < -1 then
				-- a soft shadow falls out of the hem
				local s = clamp01(1 + (d + 1) / (pad * 0.9)) ^ 2 * 0.42
				return 0.03, 0.05, 0.05, s
			end
			local a = clamp01(d + 1)
			local cloud = fbm(x * 0.011, y * 0.016, seed + 3)
			local t = clamp01(0.35 + cloud * 0.9)
			local r, g, b = mix3(PALE, TAN, t * 0.62)
			local edge = clamp01(1 - d / (pad * 2.1))
			local e = edge * edge
			r, g, b = r + (BURNT[1] - r) * e, g + (BURNT[2] - g) * e, b + (BURNT[3] - b) * e
			if d < 2.2 then
				r, g, b = r * 1.5 + 0.06, g * 1.45 + 0.05, b * 1.4 + 0.04
			end
			local grain = 1 + noise(x * 0.42, y * 0.42, seed) * 0.05 + noise(x * 0.035, y * 0.3, seed + 5) * 0.05
			r, g, b = r * grain, g * grain, b * grain
			if stitch then
				local sd = abs(d - pad * 1.35)
				local along = if dx < dy then y else x
				local m = along % 18
				if sd < 1.5 and m < 11 then
					r, g, b = 0.95, 0.86, 0.68
				elseif sd < 3 and m > 10 and m < 14 then
					r, g, b = r * 0.45, g * 0.42, b * 0.4
				elseif sd < 3 and m < 11 then
					r, g, b = r * 0.72, g * 0.7, b * 0.68
				end
			end
			return r, g, b, a
		end
	end
end

local function bonePaint(x: number, y: number, d: number, seed: number, light: number): (number, number, number)
	-- d: depth inside the edge. Rounded, worn, with hairline cracks.
	local t = clamp01(0.4 + fbm(x * 0.03, y * 0.05, seed) * 0.9)
	local r, g, b = mix3(BONE, OLD, t * 0.5)
	local round = clamp01(d / 7)
	local k = 0.62 + 0.38 * round + light
	local crack = abs(noise(x * 0.035, y * 0.11, seed + 2))
	if crack < 0.018 then
		k *= 0.66
	end
	k *= 1 + noise(x * 0.5, y * 0.5, seed) * 0.05
	return r * k, g * k, b * k
end

-- The beast from above, pegged out: head to the left, tail to the right. Scars are painted on it later,
-- so its shoulders and flanks sit where Results.PLACES says they do.
local RUG: { Stroke } = {
	{ 92, 100, 23, 60, 100, 13 }, -- head and snout
	{ 60, 100, 13, 38, 100, 8 },
	{ 90, 84, 7, 112, 52, 1 }, -- horns
	{ 90, 116, 7, 112, 148, 1 },
	{ 104, 100, 21, 140, 100, 34 },
	{ 140, 100, 40, 200, 100, 34 }, -- shoulders to hips
	{ 200, 100, 34, 252, 100, 27 },
	{ 252, 100, 25, 316, 97, 10 }, -- tail
	{ 316, 97, 10, 386, 116, 1 },
	{ 136, 74, 19, 108, 28, 9 }, -- legs
	{ 108, 28, 9, 88, 14, 5 },
	{ 136, 126, 19, 108, 172, 9 },
	{ 108, 172, 9, 88, 186, 5 },
	{ 236, 78, 19, 266, 32, 9 },
	{ 266, 32, 9, 252, 14, 5 },
	{ 236, 122, 19, 266, 168, 9 },
	{ 266, 168, 9, 252, 186, 5 },
	{ 90, 14, 4, 74, 16, 0.5 }, -- toes
	{ 88, 12, 4, 78, 4, 0.5 },
	{ 90, 186, 4, 74, 184, 0.5 },
	{ 88, 188, 4, 78, 196, 0.5 },
	{ 252, 14, 4, 238, 14, 0.5 },
	{ 252, 12, 4, 246, 2, 0.5 },
	{ 252, 186, 4, 238, 186, 0.5 },
	{ 252, 188, 4, 246, 198, 0.5 },
	{ 76, 88, 3.4, 70, 86, 1.4, 1 }, -- eyes, spine and ribs are left bare
	{ 76, 112, 3.4, 70, 114, 1.4, 1 },
	{ 118, 100, 1, 160, 100, 2.4, 1 },
	{ 168, 100, 2.4, 206, 100, 2.4, 1 },
	{ 214, 100, 2.2, 250, 100, 1.8, 1 },
	{ 260, 99, 1.8, 300, 98, 0.8, 1 },
	{ 156, 88, 1.8, 172, 72, 0.6, 1 },
	{ 156, 112, 1.8, 172, 128, 0.6, 1 },
	{ 178, 88, 1.8, 194, 72, 0.6, 1 },
	{ 178, 112, 1.8, 194, 128, 0.6, 1 },
	{ 200, 88, 1.8, 215, 74, 0.6, 1 },
	{ 200, 112, 1.8, 215, 126, 0.6, 1 },
}
local WINGS: { Stroke } = {
	{ 150, 80, 13, 176, 10, 3 },
	{ 170, 76, 14, 236, 18, 1 },
	{ 176, 14, 3, 236, 18, 1 },
	{ 150, 120, 13, 176, 190, 3 },
	{ 170, 124, 14, 236, 182, 1 },
	{ 176, 186, 3, 236, 182, 1 },
}
local function rug(winged: boolean): () -> Fill
	local all = table.clone(RUG)
	if winged then
		table.move(WINGS, 1, #WINGS, 1, all)
		for i = 1, #RUG do
			all[#WINGS + i] = RUG[i]
		end
	end
	return glyph(all, 23)
end

local JOBS: { [string]: Job } = {
	rug = { w = 400, h = 200, make = rug(false) },
	rugWing = { w = 400, h = 200, make = rug(true) },
	-- One pull of a loaded brush.
	stroke = {
		w = 384,
		h = 64,
		make = function(): Fill
			return function(x: number, y: number)
				local v = (y - 32) / 32
				local band = 0.74 + noise(x * 0.012, 0.3, 1) * 0.2 + noise(x * 0.06, y * 0.02, 4) * 0.07
				local a = clamp01((band - abs(v + noise(x * 0.008, 5.1, 2) * 0.12)) * 9)
				local bristle = noise(y * 0.42, x * 0.004, 8)
				local from = 10 + (bristle + 0.5) * 16 + abs(v) * 8
				local to = 374 - (noise(y * 0.5, x * 0.004, 21) + 0.5) * 44 - abs(v) * 12
				a *= clamp01((x - from) / 5) * clamp01((to - x) / 7)
				local dry = noise(x * 0.012, y * 0.55, 6) + (x / 384) * 0.22
				if dry > 0.4 then
					a *= clamp01(1 - (dry - 0.4) * 4.5)
				end
				local tone = 0.9 + 0.1 * noise(x * 0.02, y * 0.5, 3) + (if v < 0 then 0.03 else -0.05)
				return tone, tone, tone, a
			end
		end,
	},
	-- A dab of paint to stand something on.
	daub = {
		w = 160,
		h = 160,
		make = function(): Fill
			return function(x: number, y: number)
				local dx, dy = (x - 80) / 80, (y - 80) / 80
				local r = sqrt(dx * dx + dy * dy)
				local ang = math.atan2(dy, dx)
				local edge = 0.78 + noise(math.cos(ang) * 1.6, math.sin(ang) * 1.6, 3) * 0.3
				local a = clamp01((edge - r) * 11)
				local streak = noise(x * 0.02 + y * 0.012, (y - x * 0.35) * 0.3, 5)
				if streak > 0.34 then
					a *= clamp01(1 - (streak - 0.34) * 3)
				end
				return 1, 1, 1, a
			end
		end,
	},
	glow = {
		w = 96,
		h = 96,
		make = function(): Fill
			return function(x: number, y: number)
				local dx, dy = (x - 48) / 48, (y - 48) / 48
				local a = clamp01(1 - sqrt(dx * dx + dy * dy))
				return 1, 1, 1, a * a * (0.75 + 0.25 * a)
			end
		end,
	},
	vignette = {
		w = 160,
		h = 90,
		make = function(): Fill
			return function(x: number, y: number)
				local dx, dy = (x - 80) / 80, (y - 45) / 45
				local d = sqrt(dx * dx * 0.8 + dy * dy * 0.8)
				local wob = fbm(x * 0.05, y * 0.05, 4) * 0.22
				return 1, 1, 1, clamp01((d + wob - 0.62) * 1.5) ^ 1.5
			end
		end,
	},
	-- The big hide the lodge keeps its business on.
	sheet = { w = 620, h = 330, make = hide(620, 330, 11, 13, true, 12) },
	scrap = { w = 360, h = 104, make = hide(360, 104, 8, 11, false, 31) },
	pelt = { w = 200, h = 240, make = hide(200, 240, 9, 10, true, 47) },
	banner = { w = 640, h = 132, make = hide(640, 132, 9, 12, true, 63) },
	-- A ring sawn from a thigh bone, with a tooth-marked rim.
	ring = {
		w = 144,
		h = 144,
		make = function(): Fill
			return function(x: number, y: number)
				local dx, dy = x - 72, y - 72
				local r = sqrt(dx * dx + dy * dy) + noise(x * 0.05, y * 0.05, 4) * 3
				local out = 66 - r
				if out < -0.5 then
					return 0.02, 0.04, 0.04, clamp01(1 + out / 7) * 0.45
				end
				if r > 51 then
					local d = min(out, r - 51)
					local rr, g, b = bonePaint(x, y, d * 1.6, 9, -dy * 0.002 - dx * 0.001)
					local ang = math.atan2(dy, dx) * 12 / math.pi
					local notch = abs(ang - math.round(ang))
					if notch < 0.09 and out < 6 then
						rr, g, b = rr * 0.4, g * 0.36, b * 0.32
					end
					return rr, g, b, clamp01(out + 0.5)
				end
				local t = 0.72 + 0.28 * fbm(x * 0.06, y * 0.06, 6) + (51 - r) * 0.004
				if r > 45 then
					t *= 0.45 + 0.55 * (51 - r) / 6
				end
				return 0.2 * t, 0.14 * t, 0.105 * t, 1
			end
		end,
	},
	-- A flat knuckle of bone: key caps and tabs.
	tile = {
		w = 96,
		h = 72,
		make = function(): Fill
			return function(x: number, y: number)
				local wob = noise(x * 0.06, y * 0.06, 14) * 5
				local d = -Paint.roundBox(x - 48, y - 34, 43, 29, 15) + wob
				if d < -0.5 then
					local s = -Paint.roundBox(x - 48, y - 40, 43, 29, 15) + wob
					return 0.16, 0.1, 0.06, clamp01(s + 0.5)
				end
				local r, g, b = bonePaint(x, y, d, 15, (34 - y) * 0.004)
				return r, g, b, clamp01(d + 0.5)
			end
		end,
	},
	-- A long bone with knuckles, for buttons that are not the main one.
	long = {
		w = 320,
		h = 84,
		make = function(): Fill
			return function(x: number, y: number)
				local e = min(x, 320 - x)
				local half = 26 + 9 * smooth(46, 12, e) + noise(x * 0.03, 2.2, 6) * 3
				local v = y - 40
				local cap = if e < 26 then sqrt(max(0, 1 - ((26 - e) / 23) ^ 2)) else 1
				local dent = 9 * smooth(24, 6, e) * clamp01(1 - abs(v) / 13)
				local d = min(half * cap - abs(v), e - 3 - dent) + noise(x * 0.09, y * 0.09, 3) * 1.6
				if d < -0.5 then
					local s = min(half * cap - abs(v - 5), e - 3 - dent)
					return 0.1, 0.07, 0.05, clamp01(s + 0.5) * 0.85
				end
				local r, g, b = bonePaint(x, y, d * 0.8, 22, -v * 0.0045)
				return r, g, b, clamp01(d + 0.5)
			end
		end,
	},
	mouse = {
		w = 60,
		h = 72,
		make = function(): Fill
			return function(x: number, y: number)
				local d = -Paint.roundBox(x - 30, y - 34, 23, 30, 21)
				if d < -0.5 then
					local s = -Paint.roundBox(x - 30, y - 39, 23, 30, 21)
					return 0.16, 0.1, 0.06, clamp01(s + 0.5)
				end
				local r, g, b = bonePaint(x, y, d, 5, (34 - y) * 0.004)
				if (abs(y - 33) < 1.4) or (abs(x - 30) < 1.4 and y < 33) then
					r, g, b = r * 0.35, g * 0.3, b * 0.26
				end
				return r, g, b, clamp01(d + 0.5)
			end
		end,
	},
	beast = { w = 560, h = 122, make = beast(false) },
	beastWing = { w = 560, h = 122, make = beast(true) },
}
do
	local seed = 1
	for name, strokes in G do
		seed += 3
		JOBS[name] = { w = 96, h = 96, make = glyph(strokes, seed) }
	end
end

---------------------------------------------------------------- the studio

local done: { [string]: Content } = {}
local queue: { string } = {}
local asked: { [string]: { (Content) -> () } } = {}
local running = 0
Art.workers = 2

local function work()
	running += 1
	while #queue > 0 do
		local name = table.remove(queue, 1) :: string
		local job = JOBS[name]
		local content = Paint.image(job.w, job.h, job.make())
		if content then
			done[name] = content
			for _, fn in asked[name] or {} do
				task.spawn(fn, content)
			end
		end
		asked[name] = nil
	end
	running -= 1
end

-- Hands the picture over now, or as soon as the paint is dry.
function Art.get(name: string, fn: (Content) -> ())
	local hit = done[name]
	if hit then
		fn(hit)
		return
	end
	assert(JOBS[name], "no such picture: " .. name)
	local list = asked[name]
	if list then
		table.insert(list, fn)
		return
	end
	asked[name] = { fn }
	table.insert(queue, name)
	if running < Art.workers then
		task.spawn(work)
	end
end

function Art.want(names: { string })
	for _, n in names do
		Art.get(n, function() end)
	end
end

function Art.has(name: string): boolean
	return JOBS[name] ~= nil
end

function Art.idle(): boolean
	return #queue == 0 and running == 0
end

function Art.put(label: ImageLabel | ImageButton, name: string)
	local l = label :: any
	l.BackgroundTransparency = 1
	l.BorderSizePixel = 0
	Art.get(name, function(content: Content)
		l.ImageContent = content
	end)
end

return Art
