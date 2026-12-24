--!strict
--!native
-- Stones: a painted pattern of rounded paving stones that repeats, wet on their upper edges.
local Paint = require(script.Parent.Paint)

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

--[[ Small stones laid in arcs, as in old streets: every arc is `arch` stones wide. Each stone has its own colour, a worn round
top and a soft upper edge. The picture shows as many rows as it has columns, so the stones are square. ]]
function Stones.arcs(size: number, rows: number, arch: number, low: number, high: number): Content?
	local n = size
	return Paint.image(n, n, function(px: number, py: number)
		local across = px / n * rows
		local bow = (across / arch) % 1 * 2 - 1
		local fy = py / n * rows + (1 - bow * bow) * arch * 0.2 + Paint.fbm(px / n * 3, 0.5, 9, 1) * 0
		local row = math.floor(fy)
		local wide = 1 + math.sin(row * 2.7) * 0.06
		local fx = across + (row % 2) * 0.5
		local col = math.floor(fx)
		local r1, c1 = row % rows, col % rows
		local id = math.noise(c1 * 3.7 + 0.5, r1 * 5.3 + 0.5, 7)
		local two = math.noise(c1 * 6.1 + 0.3, r1 * 2.9 + 0.7, 3)
		local x, y = fx - col - 0.5, fy - row - 0.5
		-- turned a little, and not all the same size
		x, y = x + y * id * 0.22, y - x * two * 0.22
		local d = Paint.roundBox(x, y, (0.455 + two * 0.05) * wide, 0.45 + id * 0.04, 0.17)
		local k = math.clamp(-d * 14, 0, 1)
		local dome = math.clamp(-d * 2.6, 0, 1)
		local grain = Paint.fbm(px * 0.09, py * 0.09, 4, 2) * 0.05
		local light = low + k * (high - low) * (0.8 + dome * 0.2 + id * 0.55 + grain)
		-- the upper edge catches the sky, the lower one lies in its own shadow
		light += k * (math.clamp(1 - math.abs(y + 0.31) * 8, 0, 1) * 0.1 - math.clamp(1 - math.abs(y - 0.36) * 8, 0, 1) * 0.12)
		local hue = two * k
		-- moss and sand in the gaps
		local gap = 1 - k
		return light * (1 + hue * 0.22) + gap * 0.02, light * (1 + gap * 0.07), light * (1 - hue * 0.22 + 0.03), 1
	end)
end

-- the stones of the whole town, painted once
local street: Content? = nil
local painting = false
function Stones.street(): Content?
	while painting do
		task.wait()
	end
	if not street then
		painting = true
		street = Stones.arcs(512, 14, 7, 0.42, 0.98)
		painting = false
	end
	return street
end

return Stones
