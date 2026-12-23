--!strict
--!native
--[[ Embroidered letters: every stroke is a row of threads laid side by side (satin stitch), slightly raised.
  Letters.width(text) -> number                         width of a line in letter heights
  Letters.lay(text, x, y, h, fat, lean?) -> Laid        strokes of a line in pixels; y = the foot of the letters
  Letters.at(laid, x, y) -> a, k, high, shadow          at one pixel: covered 0..1, brightness, relief, shadow under it
  Letters.glyph(ch, h) -> Sew.Piece                     one sign as a white picture (tint it), for numbers that change ]]
local Sew = require(script.Parent.Sew)

local Letters = {}
local sin, cos, sqrt, abs, max, min, floor = math.sin, math.cos, math.sqrt, math.abs, math.max, math.min, math.floor

-- Strokes in a box 1 high, y up from the foot. One hand drew all of them: round, a little wider at the foot.
type Stroke = { Vector2 }
type Glyph = { w: number, s: { Stroke } }
local function P(...: number): Stroke -- corners: x, y, x, y ...
	local v, out = { ... }, {}
	for i = 1, #v, 2 do
		table.insert(out, Vector2.new(v[i], v[i + 1]))
	end
	return out
end
-- middle, radii, from and to in degrees: 0 = right, 90 = up
local function O(x: number, y: number, rx: number, ry: number, from: number, to: number): Stroke
	local n, out = max(4, floor(abs(to - from) / 15)), {}
	for k = 0, n do
		local a = math.rad(from + (to - from) * k / n)
		table.insert(out, Vector2.new(x + cos(a) * rx, y + sin(a) * ry))
	end
	return out
end
local function J(...: Stroke): Stroke -- one after the other, without lifting the needle
	local out = {}
	for _, s in { ... } do
		table.move(s, 1, #s, #out + 1, out)
	end
	return out
end
local X = 0.66 -- height of a small letter
local G: { [string]: Glyph } = {
	S = { w = 0.6, s = { J(O(0.31, 0.735, 0.25, 0.265, 38, 270), O(0.31, 0.25, 0.27, 0.22, 90, -142)) } },
	A = { w = 0.76, s = { P(0.02, 0, 0.38, 1, 0.74, 0), P(0.17, 0.32, 0.59, 0.32) } },
	B = {
		w = 0.6,
		s = {
			P(0.02, 0, 0.02, 1),
			J(P(0.02, 1), O(0.28, 0.76, 0.24, 0.24, 90, -90), P(0.02, 0.52)),
			J(P(0.28, 0.52), O(0.3, 0.26, 0.29, 0.26, 90, -90), P(0.02, 0)),
		},
	},
	P = { w = 0.58, s = { P(0.02, 0, 0.02, 1), J(P(0.02, 1), O(0.29, 0.72, 0.27, 0.28, 90, -90), P(0.02, 0.44)) } },
	y = {
		w = 0.52,
		s = { J(P(0.01, X), O(0.25, 0.27, 0.24, 0.27, 180, 340)), J(P(0.5, X), O(0.25, -0.06, 0.25, 0.25, 0, -140)) },
	},
	c = { w = 0.5, s = { O(0.27, 0.33, 0.25, 0.33, 48, 312) } },
	k = { w = 0.5, s = { P(0.02, 0, 0.02, 1.02), P(0.45, 0.62, 0.04, 0.28), P(0.17, 0.4, 0.49, 0) } },
	e = { w = 0.54, s = { J(P(0.03, 0.34), O(0.27, 0.33, 0.25, 0.33, 0, 312)) } },
	t = { w = 0.4, s = { J(P(0.16, 0.96), O(0.32, 0.17, 0.16, 0.17, 180, 296)), P(0, X, 0.36, X) } },
	h = { w = 0.52, s = { P(0, 0, 0, 1.02), J(O(0.25, 0.39, 0.25, 0.27, 180, 0), P(0.5, 0)) } },
	l = { w = 0.2, s = { J(P(0.02, 1.02), O(0.15, 0.14, 0.13, 0.14, 180, 280)) } },
	a = { w = 0.56, s = { O(0.26, 0.32, 0.25, 0.32, 0, 360), P(0.52, X, 0.52, 0) } },
	W = { w = 0.98, s = { P(0, 1, 0.25, 0, 0.49, 0.78, 0.73, 0, 0.98, 1) } },
	i = { w = 0.12, s = { P(0.05, 0, 0.05, X), P(0.05, 0.93, 0.05, 0.94) } },
	p = { w = 0.56, s = { P(0.02, X, 0.02, -0.3), O(0.28, 0.32, 0.25, 0.32, 0, 360) } },
	r = { w = 0.36, s = { P(0, 0, 0, X), O(0.25, 0.36, 0.25, 0.29, 180, 62) } },
	m = {
		w = 0.84,
		s = {
			P(0, 0, 0, X),
			J(O(0.21, 0.42, 0.21, 0.24, 180, 0), P(0.42, 0)),
			J(O(0.63, 0.42, 0.21, 0.24, 180, 0), P(0.84, 0)),
		},
	},
	["0"] = { w = 0.6, s = { O(0.3, 0.5, 0.27, 0.49, 0, 360) } },
	["1"] = { w = 0.36, s = { P(0.02, 0.79, 0.24, 0.99, 0.24, 0) } },
	["2"] = { w = 0.58, s = { J(O(0.28, 0.72, 0.25, 0.27, 165, -32), P(0.03, 0.01, 0.57, 0.01)) } },
	["3"] = { w = 0.58, s = { O(0.27, 0.755, 0.23, 0.235, 150, -90), O(0.27, 0.265, 0.27, 0.255, 90, -150) } },
	["4"] = { w = 0.62, s = { P(0.42, 0, 0.42, 0.99, 0.02, 0.29, 0.6, 0.29) } },
	["5"] = { w = 0.58, s = { J(P(0.5, 0.985, 0.11, 0.985, 0.07, 0.56), O(0.27, 0.32, 0.27, 0.31, 125, -145)) } },
	["6"] = { w = 0.58, s = { O(0.29, 0.31, 0.26, 0.3, 0, 360), O(0.5, 0.33, 0.47, 0.66, 180, 101) } },
	["7"] = { w = 0.56, s = { P(0.01, 0.985, 0.54, 0.985, 0.19, 0) } },
	["8"] = { w = 0.58, s = { O(0.29, 0.755, 0.21, 0.235, 0, 360), O(0.29, 0.27, 0.26, 0.26, 0, 360) } },
	["9"] = { w = 0.58, s = { O(0.29, 0.69, 0.26, 0.3, 0, 360), O(0.08, 0.67, 0.47, 0.66, 0, -79) } },
	[":"] = { w = 0.1, s = { P(0.05, 0.6, 0.05, 0.61), P(0.05, 0.16, 0.05, 0.17) } },
	x = { w = 0.46, s = { P(0.02, 0.52, 0.44, 0.04), P(0.44, 0.52, 0.02, 0.04) } },
	[" "] = { w = 0.28, s = {} },
}
local GAP = 0.27

function Letters.width(text: string): number
	local w = 0
	for i = 1, #text do
		local g = G[string.sub(text, i, i)]
		w += (if g then g.w else 0.3) + GAP
	end
	return w - GAP
end

-- ax, ay, bx, by, length so far, box of the letter
export type Laid = { { x0: number, x1: number, y0: number, y1: number, s: { number } } }

function Letters.lay(text: string, x: number, y: number, h: number, fat: number, lean: number?): Laid
	local out: Laid, slant = {}, lean or 0
	for i = 1, #text do
		local ch = string.sub(text, i, i)
		local g = G[ch]
		if g then
			local s: { number } = {}
			local x0, x1, y0, y1 = 1e9, -1e9, 1e9, -1e9
			local far = 0
			for _, p in g.s do
				for k = 1, #p - 1 do
					local ax, ay = x + (p[k].X + p[k].Y * slant) * h, y - p[k].Y * h
					local bx, by = x + (p[k + 1].X + p[k + 1].Y * slant) * h, y - p[k + 1].Y * h
					local l = sqrt((bx - ax) ^ 2 + (by - ay) ^ 2)
					for _, v in { ax, ay, bx, by, far, l } do
						table.insert(s, v)
					end
					far += l
					x0, x1 = min(x0, ax, bx), max(x1, ax, bx)
					y0, y1 = min(y0, ay, by), max(y1, ay, by)
				end
				far += 40
			end
			local m = fat * 2 + 8
			table.insert(out, { x0 = x0 - m, x1 = x1 + m, y0 = y0 - m, y1 = y1 + m, s = s })
			x += (g.w + GAP) * h
		end
	end
	return out
end

-- `fat`: half a stroke in pixels. `t`: width of one thread in pixels
function Letters.at(laid: Laid, x: number, y: number, fat: number, t: number): (number, number, number, number)
	local best, bs, bo, bnx, bny = 1e9, 0, 0, 0, 0
	local shade = 1e9
	local sx, sy = x - fat * 0.35, y - fat * 0.75
	for _, l in laid do
		if x > l.x0 and x < l.x1 and y > l.y0 and y < l.y1 then
			local s = l.s
			for i = 1, #s, 6 do
				local ax, ay = s[i], s[i + 1]
				local dx, dy, len = s[i + 2] - ax, s[i + 3] - ay, s[i + 5]
				if len > 1e-4 then
					local ux, uy = dx / len, dy / len
					local px, py = x - ax, y - ay
					local k = px * ux + py * uy
					local q = if k < 0 then 0 elseif k > len then len else k
					local ex, ey = px - ux * q, py - uy * q
					local d = sqrt(ex * ex + ey * ey)
					if d < best then
						best = d
						bs, bo = s[i + 4] + k, -px * uy + py * ux
						bnx, bny = -uy, ux
					end
					local hx, hy = sx - ax, sy - ay
					local kk = hx * ux + hy * uy
					local qq = if kk < 0 then 0 elseif kk > len then len else kk
					local fx, fy = hx - ux * qq, hy - uy * qq
					shade = min(shade, sqrt(fx * fx + fy * fy))
				end
			end
		end
	end
	local dark = 1 - Sew.edge(fat * 0.55, fat * 1.75, shade)
	if best > fat + 3 then
		return 0, 0, 0, dark
	end
	-- threads lie across the stroke, a little slanted; each ends a little differently
	local n = (bs + bo * 0.45) / t
	local i = floor(n)
	local f = n - i - 0.5
	local ends = fat + (Sew.hash(i, 3) - 0.5) * t * 0.55
	local a = 1 - Sew.edge(ends - 0.8, ends + 0.7, best)
	local o = bo / fat
	local lit = -(bnx * -0.5 + bny * -0.86) * o -- the side towards the lamp
	local k = 0.84 + 0.17 * (1 - 5 * f * f) - 0.2 * lit + 0.1 * (1 - o * o) + (Sew.hash(i, 9) - 0.5) * 0.09
	local high = sqrt(max(0, 1 - min(1, best / fat) ^ 2)) * (0.86 + 0.14 * (1 - 4 * f * f))
	return a, k, high, dark
end

-- One sign, or a whole word, as a white picture: tint it with ImageColor3.
function Letters.glyph(ch: string, h: number): Sew.Piece
	return Sew.once("glyph" .. ch .. h, function()
		local fat, pad = h * 2 * 0.105, 16
		local tail = if string.find(ch, "[py]") then h * 0.6 else 0
		local w = Letters.width(ch) * h * 2
		local W, H = w + fat * 2 + pad * 2, h * 2 + fat * 2 + pad * 2 + tail
		local laid = Letters.lay(ch, W / 2 - w / 2, H - pad - fat - tail, h * 2, fat)
		local c = { r = 0, g = 0, b = 0, a = 0 }
		local image = Sew.paint(W, H, function(x, y)
			local a, k, _, dark = Letters.at(laid, x, y, fat, 4.2)
			c.r, c.g, c.b, c.a = 0, 0, 0, 0
			Sew.over(c, 0.1, 0.04, 0.1, dark * 0.5)
			Sew.over(c, k, k, k, a)
			return c.r, c.g, c.b, c.a
		end)
		return { image = image, w = W / 2, h = H / 2, slice = nil, pad = pad / 2 }
	end)
end

return Letters
