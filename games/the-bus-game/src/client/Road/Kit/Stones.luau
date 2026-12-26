--!strict
--!native
-- Stones: a painted pattern of rounded paving stones that repeats, wet on their upper edges.
local Paint = require(script.Parent.Paint)
local Weave = require(script.Parent.Weave)

local Stones = {}

-- rows and columns in one picture; low = the gaps, high = the stones, 0 to 1
function Stones.paint(rows: number, cols: number, low: number, high: number): Content?
	local n = 256
	return Paint.image(n, n, function(px: number, py: number)
		local fy = py / n * rows
		local row = math.floor(fy)
		local fx = px / n * cols + (row % 2) * 0.5 + math.sin(row * 2.4) * 0.12
		local col = math.floor(fx) % cols
		local x, y = fx % 1 - 0.5, fy % 1 - 0.5
		local d = Paint.roundBox(x * 1.3, y, 0.58, 0.42, 0.2)
		local id = math.noise(col * 3.7 + 0.5, row * 5.3 + 0.5, 7)
		local k = math.clamp(-d * 9, 0, 1)
		local light = low + k * (high - low) * (1 + id * 0.85)
		light += math.clamp(1 - math.abs(y + 0.24) * 9, 0, 1) * k * math.clamp(0.4 - math.abs(x), 0, 1) * 0.6
		return light * 0.95, light * 0.97, light * 1.06, 1
	end)
end

-- the stones of the old town and of the yard: large and quiet (Sim/Ground.setts)
function Stones.street(): Content?
	return Weave.setts()
end

return Stones
