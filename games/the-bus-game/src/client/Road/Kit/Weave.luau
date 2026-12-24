--!strict
--!native
-- Weave: painted cloth and felt, almost white, so that the colour of the mesh shows. With them large surfaces do not shine and
-- are never empty: from near you see threads, from far a soft unevenness.
local Paint = require(script.Parent.Paint)

local Weave = {}

-- threads over and under each other
function Weave.cloth(): Content?
	local n = 256
	return Paint.image(n, n, function(px: number, py: number)
		local u, v = px / n * 32, py / n * 32
		local over = (math.floor(u) + math.floor(v)) % 2 == 0
		local a = math.sin((if over then u else v) % 1 * math.pi) ^ 0.7
		local b = math.sin((if over then v else u) % 1 * math.pi) ^ 0.35
		local soft = Paint.fbm(px / n * 6, py / n * 6, 3, 3) * 0.05
		local k = 0.8 + 0.2 * a * b + soft
		return k, k, k, 1
	end)
end

-- short grass or felt: clumps, lighter tips, here and there a darker hollow. Repeats without a seam
function Weave.felt(): Content?
	local n = 256
	local function round(x: number, y: number, f: number, z: number): number
		-- noise on a ring in both directions, so that the edges fit
		local a, b = x / n * math.pi * 2, y / n * math.pi * 2
		return math.noise(math.cos(a) * f + math.sin(b) * f * 0.7, math.sin(a) * f + z, math.cos(b) * f)
	end
	return Paint.image(n, n, function(px: number, py: number)
		local big = round(px, py, 0.9, 3)
		local mid = round(px, py, 2.6, 7)
		local fine = round(px, py, 11, 1)
		local blade = round(px * 3 % n, py, 9, 5)
		local k = 0.9 + big * 0.16 + mid * 0.12 + fine * 0.12 + blade * 0.1
		return k * (1 + mid * 0.05), k, k * (1 - big * 0.08), 1
	end)
end

return Weave
