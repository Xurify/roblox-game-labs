--!strict
--!native
-- Every picture in the building is painted here at load: marble inlay, parquet, wallpaper, carpets,
-- canvases and the night city. Results are cached by name.
local Kit = script.Parent.Parent.Kit
local Paint = require(Kit.Paint)

local Paints = {}

local fbm = Paint.fbm
local abs, floor, min, max, sqrt, sin, cos, pi =
	math.abs, math.floor, math.min, math.max, math.sqrt, math.sin, math.cos, math.pi
local clamp = math.clamp

type RGB = { number }
local function rgb(c: Color3, k: number?): RGB
	local m = k or 1
	return { c.R * m, c.G * m, c.B * m }
end
local function hash(a: number, b: number, s: number): number
	local v = sin(a * 127.1 + b * 311.7 + s * 74.7) * 43758.5453
	return v - floor(v)
end
local function step(e0: number, e1: number, x: number): number
	local t = clamp((x - e0) / (e1 - e0), 0, 1)
	return t * t * (3 - 2 * t)
end
local function mix(a: RGB, b: RGB, t: number): (number, number, number)
	return a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t, a[3] + (b[3] - a[3]) * t
end

local cache: { [string]: Content } = {}
local waiting: { [string]: boolean } = {}
local function cached(key: string, make: () -> Content?): Content?
	while waiting[key] do
		task.wait()
	end
	if cache[key] then
		return cache[key]
	end
	waiting[key] = true
	local made = make()
	waiting[key] = nil
	if made then
		cache[key] = made
	end
	return made
end

-- Polished stone with a diamond inlay on every tile corner and thin brass lines between slabs.
function Paints.marble(name: string, a: Color3, b: Color3, inlay: Color3, line: Color3): Content?
	return cached("marble" .. name, function()
		local n = 256
		local A, B, I, L = rgb(a), rgb(b), rgb(inlay), rgb(line)
		return Paint.image(n, n, function(x, y)
			local u, v = x / n, y / n
			local cx, cy = u * 2 % 1, v * 2 % 1
			local odd = (floor(u * 2) + floor(v * 2)) % 2
			local vein = abs(fbm(u * 5 + odd * 7, v * 5, 3, 4))
			vein = 1 - step(0, 0.09, vein)
			local r, g, bb = mix(A, B, if odd == 0 then 0.12 + vein * 0.35 else 0.75 - vein * 0.5)
			local k = 1 + fbm(u * 9, v * 9, 8, 2) * 0.09
			r, g, bb = r * k, g * k, bb * k
			local d = min(cx, 1 - cx) + min(cy, 1 - cy)
			if d < 0.2 then
				r, g, bb = I[1], I[2], I[3]
			elseif d < 0.235 then
				r, g, bb = L[1], L[2], L[3]
			end
			local e = min(min(cx, 1 - cx), min(cy, 1 - cy))
			if e < 0.012 then
				r, g, bb = r * 0.6, g * 0.6, bb * 0.6
			end
			return r, g, bb, 1
		end)
	end)
end

function Paints.checker(name: string, a: Color3, b: Color3): Content?
	return cached("checker" .. name, function()
		local n = 256
		local A, B = rgb(a), rgb(b)
		return Paint.image(n, n, function(x, y)
			local u, v = x / n * 4, y / n * 4
			local i, j = floor(u), floor(v)
			local fx, fy = u - i, v - j
			local e = min(min(fx, 1 - fx), min(fy, 1 - fy))
			local r, g, bb = mix(A, B, (i + j) % 2)
			local k = 0.92 + hash(i, j, 2) * 0.12 + fbm(u, v, 5, 2) * 0.1
			k *= 0.62 + 0.38 * step(0.0, 0.05, e)
			return r * k, g * k, bb * k, 1
		end)
	end)
end

-- Herringbone parquet.
function Paints.parquet(name: string, a: Color3, b: Color3): Content?
	return cached("parquet" .. name, function()
		local n = 256
		local A, B = rgb(a), rgb(b)
		return Paint.image(n, n, function(x, y)
			local u, v = x / n * 8, y / n * 8
			-- 4x1 planks laid in a herringbone; period 8.
			local px, py = floor(u), floor(v)
			local k = (px - py) % 8
			local along, across, id
			if k < 4 then
				along, across, id = (u - py) % 8, v - py, py * 3 + floor((u - py) / 8) * 17
			else
				along, across, id = (v - px + 4) % 8 - 0, u - px, px * 5 + 91 + floor((v - px) / 8) * 13
			end
			along = along % 4
			local tone = hash(id, k // 4, 4)
			local grain = fbm(along * 0.9 + id, across * 5 + id * 3, 6, 3)
			local r, g, bb = mix(A, B, clamp(tone * 0.75 + grain * 0.5 + 0.1, 0, 1))
			local e = min(min(across, 1 - across), min(along, 4 - along))
			local s = 0.55 + 0.45 * step(0, 0.09, e)
			return r * s, g * s, bb * s, 1
		end)
	end)
end

-- Wallpapers. fan = deco scallops, stripe = two-tone regency stripe, damask = diamond trellis, plain = plaster.
function Paints.paper(name: string, pattern: string, a: Color3, b: Color3, line: Color3): Content?
	return cached("paper" .. name, function()
		local n = 256
		local A, B, L = rgb(a), rgb(b), rgb(line)
		return Paint.image(n, n, function(x, y)
			local u, v = x / n, y / n
			local t, l = 0, 0
			if pattern == "fan" then
				local best = 9
				local row = floor(v * 4)
				for j = row, row + 1 do
					local cy = (j + 1) / 4
					local ox = if j % 2 == 0 then 0 else 0.125
					local cx = (floor((u - ox) * 4) + 0.5) / 4 + ox
					local d = sqrt((u - cx) ^ 2 + ((v - cy) * 0.92) ^ 2)
					if d < 0.142 then
						best = d
						break
					end
				end
				if best < 9 then
					local ring = best / 0.142
					l = 1 - step(0.02, 0.05, min(abs(ring - 0.97), min(abs(ring - 0.66), abs(ring - 0.34))))
					t = ring * 0.9
				end
			elseif pattern == "stripe" then
				local s = u * 4 % 1
				t = if s < 0.5 then 0 else 1
				l = 1 - step(0.008, 0.02, min(abs(s - 0.04), abs(s - 0.46)))
			elseif pattern == "damask" then
				local p, q = (u + v) * 4 % 1, (u - v) * 4 % 1
				local e = min(min(p, 1 - p), min(q, 1 - q))
				l = 1 - step(0.012, 0.035, e)
				local c = sqrt((p - 0.5) ^ 2 + (q - 0.5) ^ 2)
				t = 0.9 * (1 - step(0.15, 0.19, c)) + 0.4 * (1 - step(0.02, 0.05, abs(c - 0.28)))
			elseif pattern == "harlequin" then
				-- Tall diamonds, every other one a shade lighter, a small ivory one at each crossing.
				local p, q = (u * 4 + v * 2) % 2, (u * 4 - v * 2) % 2
				local e = min(min(p % 1, 1 - p % 1), min(q % 1, 1 - q % 1))
				l = 1 - step(0.012, 0.03, e)
				t = if (p < 1) == (q < 1) then 0.95 else 0.05
				local cp, cq = min(p % 1, 1 - p % 1), min(q % 1, 1 - q % 1)
				l = max(l, 1 - step(0.09, 0.12, max(cp, cq)))
			elseif pattern == "star" then
				local i, j = floor(u * 5), floor(v * 5)
				local px, py = u * 5 - i - 0.5, v * 5 - j - 0.5
				px += (hash(i, j, 1) - 0.5) * 0.5
				py += (hash(i, j, 9) - 0.5) * 0.5
				local size = 0.05 + hash(i, j, 3) * 0.13
				local d = sqrt(abs(px)) + sqrt(abs(py))
				l = 1 - step(sqrt(size) * 0.9, sqrt(size) * 1.1, d)
			end
			local r, g, bb = mix(A, B, t)
			r, g, bb = r + (L[1] - r) * l * 0.75, g + (L[2] - g) * l * 0.75, bb + (L[3] - bb) * l * 0.75
			local k = 1 + fbm(u * 7, v * 7, 12, 3) * 0.12
			return r * k, g * k, bb * k, 1
		end)
	end)
end

-- One raised and fielded panel per tile.
function Paints.panelling(name: string, c: Color3, wood: boolean): Content?
	return cached("panel" .. name, function()
		local w, h = 160, 160
		local A = rgb(c)
		return Paint.image(w, h, function(x, y)
			local u, v = x / w, y / h
			local ex, ey = min(u, 1 - u), min(v, 1 - v)
			local e = min(ex - 0.12, ey - 0.12)
			local k = 1
			if e > 0 and e < 0.05 then
				-- Bevel lit from above left.
				local vertical = ex - 0.12 < ey - 0.12
				local lit = if vertical then (if u < 0.5 then 0.72 else 1.2) else (if v < 0.5 then 0.66 else 1.28)
				k = lit
			elseif e >= 0.05 then
				k = 1.06
			elseif e > -0.012 then
				k = 0.6
			end
			if u < 0.012 or u > 0.988 then
				k *= 0.75
			end
			local grain = if wood then fbm(u * 22, v * 1.8, 7, 3) * 0.32 else fbm(u * 5, v * 5, 7, 2) * 0.1
			k *= 1 + grain
			return A[1] * k, A[2] * k, A[3] * k, 1
		end)
	end)
end

-- Coffered ceiling.
function Paints.coffer(name: string, c: Color3, field: Color3, line: Color3): Content?
	return cached("coffer" .. name, function()
		local n = 128
		local A, F, L = rgb(c), rgb(field), rgb(line)
		return Paint.image(n, n, function(x, y)
			local u, v = x / n, y / n
			local e = min(min(u, 1 - u), min(v, 1 - v))
			if e < 0.09 then
				return A[1], A[2], A[3], 1
			elseif e < 0.115 then
				return L[1], L[2], L[3], 1
			end
			local k = 0.62 + step(0.115, 0.3, e) * 0.38
			local d = sqrt((u - 0.5) ^ 2 + (v - 0.5) ^ 2)
			local petals = 0.1 + 0.035 * cos(math.atan2(v - 0.5, u - 0.5) * 8)
			if d < petals then
				return L[1] * 0.9, L[2] * 0.9, L[3] * 0.9, 1
			end
			return F[1] * k, F[2] * k, F[3] * k, 1
		end)
	end)
end

-- The hall's compass rose, set into the floor at the foot of the stairs.
function Paints.medallion(name: string, a: Color3, b: Color3, line: Color3, field: Color3): Content?
	return cached("medallion" .. name, function()
		local n = 512
		local A, B, L, F = rgb(a), rgb(b), rgb(line), rgb(field)
		return Paint.image(n, n, function(x, y)
			local px, py = x / n * 2 - 1, y / n * 2 - 1
			local d = sqrt(px * px + py * py)
			if d > 0.985 then
				return 0, 0, 0, 0
			end
			local a0 = math.atan2(py, px)
			local r, g, bb = F[1], F[2], F[3]
			local function star(points: number, outer: number, inner: number, turn: number): (boolean, boolean)
				local w = 2 * pi / points
				local t = ((a0 + turn) / w) % 1
				local half = abs(t - 0.5) * 2
				-- Radius of a straight-edged star point at this angle.
				local ang = (1 - half) * w / 2
				local ox, oy = outer, 0
				local ix, iy = inner * cos(w / 2), inner * sin(w / 2)
				local dx, dy = cos(ang), sin(ang)
				local den = dx * (iy - oy) - dy * (ix - ox)
				local reach = (ox * (iy - oy) - oy * (ix - ox)) / den
				return d < reach, t > 0.5
			end
			local ring = floor(d * 60)
			if d > 0.93 then
				r, g, bb = B[1], B[2], B[3]
			elseif d > 0.915 or (d > 0.72 and d < 0.735) then
				r, g, bb = L[1], L[2], L[3]
			elseif d > 0.735 then
				local wedge = floor((a0 / (2 * pi)) * 48) % 2
				if wedge == 0 then
					r, g, bb = A[1], A[2], A[3]
				end
			else
				local in16, l16 = star(16, 0.7, 0.3, pi / 16)
				if in16 then
					r, g, bb =
						L[1] * (if l16 then 1 else 0.7),
						L[2] * (if l16 then 1 else 0.7),
						L[3] * (if l16 then 1 else 0.7)
				end
				local in8, l8 = star(8, 0.7, 0.22, 0)
				if in8 then
					local q = if l8 then A else B
					r, g, bb = q[1], q[2], q[3]
				end
				if d < 0.13 then
					r, g, bb = L[1], L[2], L[3]
				end
				if d < 0.1 then
					r, g, bb = B[1], B[2], B[3]
				end
			end
			local k = 1 + fbm(px * 6, py * 6, 21, 3) * 0.16
			if ring % 60 == 59 then
				k *= 0.9
			end
			return r * k, g * k, bb * k, 1
		end)
	end)
end

-- A bordered carpet: field, medallion, key-pattern border.
function Paints.rug(name: string, field: Color3, border: Color3, line: Color3, long: number): Content?
	return cached("rug" .. name, function()
		local w, h = floor(200 * long), 200
		local F, B, L = rgb(field), rgb(border), rgb(line)
		return Paint.image(w, h, function(x, y)
			local ex, ey = min(x, w - x) / 200, min(y, h - y) / 200
			local e = min(ex, ey)
			local r, g, b = F[1], F[2], F[3]
			if e < 0.018 then
				r, g, b = L[1] * 0.8, L[2] * 0.8, L[3] * 0.8
			elseif e < 0.12 then
				r, g, b = B[1], B[2], B[3]
				local along = if ex < ey then y / 200 else x / 200
				local s = along * 16 % 1
				local q = (e - 0.018) / 0.102
				if (abs(s - 0.5) < 0.16 and q > 0.25 and q < 0.75) or q < 0.08 or q > 0.92 then
					r, g, b = L[1], L[2], L[3]
				end
			elseif e < 0.135 then
				r, g, b = L[1], L[2], L[3]
			else
				local px, py = (x - w / 2) / 200, (y - h / 2) / 200
				local d = abs(px) / long + abs(py)
				local band = (d * 11) % 1
				if d < 0.3 then
					if band < 0.18 then
						r, g, b = L[1], L[2], L[3]
					elseif floor(d * 11) % 2 == 0 then
						r, g, b = B[1], B[2], B[3]
					end
				else
					local i, j = (x / 200 * 9) % 1 - 0.5, (y / 200 * 9) % 1 - 0.5
					if abs(i) + abs(j) < 0.12 then
						r, g, b = L[1] * 0.9, L[2] * 0.9, L[3] * 0.9
					end
				end
			end
			local weave = 0.93 + ((x + y * 2) % 3) * 0.035 + fbm(x / 40, y / 40, 4, 2) * 0.14
			return r * weave, g * weave, b * weave, 1
		end)
	end)
end

-- The night skyline seen through the great window.
function Paints.city(warm: boolean): Content?
	return cached("city" .. tostring(warm), function()
		local w, h = 768, 384
		local top = if warm then { 0.05, 0.09, 0.24 } else { 0.03, 0.05, 0.17 }
		local low = if warm then { 0.46, 0.24, 0.34 } else { 0.16, 0.24, 0.46 }
		local mx, my, mr = w * 0.655, h * 0.25, 34
		return Paint.image(w, h, function(x, y)
			local v = y / h
			local r, g, b = mix(top, low, step(0.05, 0.78, v))
			-- Stars.
			local si, sj = x // 6, y // 6
			if hash(si, sj, 3) > 0.985 and v < 0.55 then
				local d = abs(x % 6 - 3) + abs(y % 6 - 3)
				local s = max(0, 1 - d / 2)
				r, g, b = r + s * 0.8, g + s * 0.8, b + s * 0.7
			end
			-- Moon with a soft halo.
			local d = sqrt((x - mx) ^ 2 + (y - my) ^ 2)
			local halo = math.exp(-max(0, d - mr) / 46) * 0.4
			r, g, b = r + halo * 0.9, g + halo * 0.82, b + halo * 0.62
			if d < mr then
				local m = 0.92 + fbm(x / 16, y / 16, 5, 3) * 0.2
				r, g, b = 1 * m, 0.94 * m, 0.78 * m
			end
			-- Thin cloud bars, cut like paper.
			local cl = fbm(x / 150, y / 22, 31, 3)
			local ck = step(0.16, 0.2, cl) * 0.35 * (1 - step(0.5, 0.62, v))
			r, g, b = r + (low[1] * 0.9 - r) * ck, g + (low[2] * 0.9 - g) * ck, b + (low[3] * 0.95 - b) * ck
			for layer = 1, 4 do
				local bw = ({ 26, 34, 46, 64 })[layer]
				local off = layer * 13
				local i = (x + off) // bw
				local rnd = hash(i, layer, 7)
				local fx = ((x + off) % bw) / bw
				local base = ({ 0.5, 0.57, 0.67, 0.8 })[layer]
				local tall = base - rnd * ({ 0.2, 0.22, 0.2, 0.16 })[layer]
				local kind = hash(i, layer, 17)
				if kind > 0.72 then
					-- Stepped deco tower with a spire.
					local c = abs(fx - 0.5) * 2
					tall += if c > 0.75 then 0.1 elseif c > 0.45 then 0.05 else 0
					if c < 0.07 then
						tall -= 0.08
					end
				elseif kind < 0.18 then
					tall += abs(fx - 0.5) * 0.12
				end
				if v > tall then
					local shade = ({ 0.62, 0.42, 0.26, 0.13 })[layer]
					local br, bg, bb = low[1] * shade * 0.75, low[2] * shade * 0.8, low[3] * shade * 1.15
					if fx < 0.06 then
						br, bg, bb = br * 0.7, bg * 0.7, bb * 0.7
					end
					local ws = ({ 4, 5, 6, 8 })[layer]
					local wi, wj = x // ws, y // (ws + 2)
					local lit = hash(wi, wj, layer * 5)
					local inside = x % ws >= 1 and x % ws < ws - 1.5 and y % (ws + 2) >= 1 and y % (ws + 2) < ws - 0.5
					if inside and lit > 0.66 and v > tall + 0.02 then
						local glow = 0.55 + lit * 0.45
						if hash(wi, wj, 99) > 0.8 then
							br, bg, bb = 0.45 * glow, 0.72 * glow, 0.78 * glow
						else
							br, bg, bb = 1 * glow, 0.72 * glow, 0.34 * glow
						end
					end
					r, g, b = br, bg, bb
				end
			end
			return r, g, b, 1
		end)
	end)
end

-- A small gallery of cut-paper canvases.
function Paints.canvas(index: number): Content?
	return cached("canvas" .. index, function()
		local w, h = 128, 160
		local sets: { { RGB } } = {
			{ { 0.49, 0.12, 0.18 }, { 0.96, 0.91, 0.82 }, { 0.09, 0.07, 0.1 }, { 0.88, 0.63, 0.19 } },
			{ { 0.11, 0.47, 0.45 }, { 0.96, 0.91, 0.82 }, { 0.8, 0.22, 0.18 }, { 0.09, 0.07, 0.1 } },
			{ { 0.88, 0.63, 0.19 }, { 0.09, 0.07, 0.1 }, { 0.96, 0.91, 0.82 }, { 0.49, 0.12, 0.18 } },
			{ { 0.93, 0.86, 0.72 }, { 0.8, 0.22, 0.18 }, { 0.09, 0.07, 0.1 }, { 0.11, 0.47, 0.45 } },
			{ { 0.08, 0.11, 0.25 }, { 0.96, 0.88, 0.66 }, { 0.8, 0.3, 0.2 }, { 0.2, 0.5, 0.52 } },
		}
		local s = sets[(index - 1) % #sets + 1]
		local kind = (index - 1) % 6
		return Paint.image(w, h, function(x, y)
			local u, v = x / w, y / h
			u += fbm(u * 6, v * 6, index, 2) * 0.012
			local q = s[1]
			if kind == 0 then
				-- Bowler-hatted sitter.
				local d = sqrt(((u - 0.5) / 0.17) ^ 2 + ((v - 0.42) / 0.17) ^ 2)
				if v > 0.62 and abs(u - 0.5) < 0.14 + (v - 0.62) * 1.1 then
					q = s[3]
					if abs(u - 0.5) < 0.07 - (v - 0.62) * 0.18 then
						q = s[2]
					end
				end
				if d < 1 then
					q = s[2]
				end
				if
					(v < 0.36 and v > 0.31 and abs(u - 0.5) < 0.27) or (v <= 0.31 and v > 0.18 and abs(u - 0.5) < 0.15)
				then
					q = s[3]
				end
				if abs(v - 0.43) < 0.028 and abs(abs(u - 0.5) - 0.075) < 0.045 then
					q = s[4]
				end
			elseif kind == 1 then
				-- Sun over stacked hills.
				if sqrt((u - 0.62) ^ 2 + ((v - 0.34) * 1.25) ^ 2) < 0.19 then
					q = s[4]
				end
				if v > 0.55 + sin(u * 5) * 0.06 then
					q = s[3]
				end
				if v > 0.72 + sin(u * 4 + 2) * 0.07 then
					q = s[2]
				end
				if v > 0.87 + sin(u * 6 + 1) * 0.03 then
					q = s[4]
				end
			elseif kind == 2 then
				-- Bars and circles.
				local bar = floor((u + v * 0.35) * 7)
				if bar % 3 == 0 then
					q = s[2]
				elseif bar % 3 == 1 and v > 0.3 then
					q = s[3]
				end
				if sqrt((u - 0.45) ^ 2 + ((v - 0.5) * 1.25) ^ 2) < 0.24 then
					q = if u + v > 0.95 then s[4] else s[1]
				end
			elseif kind == 3 then
				-- An eye, watching.
				local px, py = (u - 0.5) * 2.2, (v - 0.5) * 2.75
				local lid = 0.62 * (1 - px * px)
				if abs(py) < lid then
					q = s[2]
					local d = sqrt(px * px + py * py)
					if d < 0.5 then
						q = s[4]
					end
					if d < 0.24 then
						q = s[3]
					end
				elseif abs(py) < lid + 0.14 and abs(px) < 1.05 then
					q = s[3]
				end
				if v < 0.12 or v > 0.88 then
					q = s[3]
				end
			elseif kind == 4 then
				-- Long-necked lady.
				local dx = u - 0.52 - sin(v * 4) * 0.05
				if v > 0.7 and abs(dx) < 0.1 + (v - 0.7) * 1.2 then
					q = s[4]
				elseif v > 0.4 and v <= 0.75 and abs(dx) < 0.05 then
					q = s[2]
				end
				if sqrt((dx / 0.12) ^ 2 + ((v - 0.31) / 0.14) ^ 2) < 1 then
					q = s[2]
				end
				if sqrt(((dx + 0.02) / 0.17) ^ 2 + ((v - 0.24) / 0.12) ^ 2) < 1 and v < 0.29 + dx * 0.5 then
					q = s[3]
				end
			else
				-- Bottle and bowl.
				if v > 0.7 then
					q = s[3]
				end
				if
					(abs(u - 0.35) < 0.1 and v > 0.4 and v < 0.78) or (abs(u - 0.35) < 0.035 and v > 0.2 and v <= 0.4)
				then
					q = s[4]
				end
				if v > 0.6 and sqrt((u - 0.66) ^ 2 + (v - 0.6) ^ 2) < 0.19 then
					q = s[2]
				end
				if sqrt((u - 0.62) ^ 2 + (v - 0.54) ^ 2) < 0.07 or sqrt((u - 0.74) ^ 2 + (v - 0.55) ^ 2) < 0.06 then
					q = s[1]
					return 0.8, 0.22, 0.18, 1
				end
			end
			local k = 0.94 + fbm(x / 9, y / 9, index, 3) * 0.2
			return q[1] * k, q[2] * k, q[3] * k, 1
		end)
	end)
end

return Paints
