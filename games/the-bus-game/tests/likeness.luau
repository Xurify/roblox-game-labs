--!nocheck
-- How different two colors and two kids look to somebody who glances down the aisle. Distances in CIELAB: 10 one sees side by side,
-- 20 one sees at a glance
local L = {}
local function line(c)
	return if c <= 0.04045 then c / 12.92 else ((c + 0.055) / 1.055) ^ 2.4
end
function L.lab(c)
	local r, g, b = line(c.R), line(c.G), line(c.B)
	local x = (0.4124 * r + 0.3576 * g + 0.1805 * b) / 0.9505
	local y = 0.2126 * r + 0.7152 * g + 0.0722 * b
	local z = (0.0193 * r + 0.1192 * g + 0.9505 * b) / 1.089
	local function f(t)
		return if t > 0.008856 then t ^ (1 / 3) else 7.787 * t + 16 / 116
	end
	x, y, z = f(x), f(y), f(z)
	return 116 * y - 16, 500 * (x - y), 200 * (y - z)
end
function L.far(a, b)
	local l, m, n = L.lab(a)
	local p, q, r = L.lab(b)
	return math.sqrt((l - p) ^ 2 + (m - q) ^ 2 + (n - r) ^ 2)
end
-- fur: what one sees most of its head. coat: the jumper, and the dungarees if it has some
function L.kids(a, b)
	local fur = L.far(a.fur.fur, b.fur.fur)
	if a.fur.quill then
		fur = math.max(fur, L.far(a.fur.quill, b.fur.quill))
	end
	if a.fur.patch then
		fur = math.max(fur, L.far(a.fur.patch, b.fur.patch), if a.fur.side ~= b.fur.side then 20 else 0)
	end
	local coat = L.far(a.coat.base, b.coat.base)
	if a.coat.front == "bib" or b.coat.front == "bib" then
		local function low(q)
			return if q.coat.front == "bib" then q.coat.second else q.coat.base
		end
		coat = math.max(coat, L.far(low(a), low(b)))
	end
	return fur, coat
end
return L
