--!strict
--!optimize 2
-- Patterns: painted wallpapers, floors and rugs. Everything is drawn in code once and tiled.
local Paint = require(script.Parent.Parent.Kit.Paint)

local Patterns = {}

local RGB = Color3.fromRGB
local cache: { [string]: Content } = {}
local waiting: { [string]: boolean } = {}

local function mix(a: Color3, b: Color3, t: number): Color3
	return a:Lerp(b, math.clamp(t, 0, 1))
end

-- distance helpers on a repeating tile (x, y in 0..1)
local function wrap(v: number): number
	return v - math.floor(v)
end
local function near(x: number, y: number, cx: number, cy: number): (number, number)
	local dx, dy = wrap(x - cx + 0.5) - 0.5, wrap(y - cy + 0.5) - 0.5
	return dx, dy
end
local function starDist(dx: number, dy: number, r: number): number
	local a = math.atan2(dy, dx)
	local k = math.cos((a * 5 / (2 * math.pi) % 1 - 0.5) * 2 * math.pi / 5 * 1.6)
	return math.sqrt(dx * dx + dy * dy) - r * (0.55 + 0.5 * (1 - k) * 2.1)
end
local function heartDist(dx: number, dy: number, r: number): number
	local x, y = dx / r, -dy / r
	local v = (x * x + y * y - 1)
	return (v * v * v - x * x * y * y * y) * r * 0.4
end

type Pattern = (x: number, y: number) -> Color3

local defs: { [string]: { size: number, fn: Pattern } } = {}

local function grain(c: Color3, x: number, y: number, amount: number): Color3
	local n = Paint.fbm(x * 9, y * 9, 4, 3) - 0.5
	local k = 1 + n * amount
	return Color3.new(math.clamp(c.R * k, 0, 1), math.clamp(c.G * k, 0, 1), math.clamp(c.B * k, 0, 1))
end

-- Wallpapers ---------------------------------------------------------------
defs.Living = {
	size = 256,
	fn = function(x: number, y: number)
		local stripe = wrap(x * 2) < 0.5
		local c = if stripe then RGB(104, 156, 150) else RGB(116, 168, 160)
		for _, p in { { 0.25, 0.25 }, { 0.75, 0.75 } } do
			local dx, dy = near(x, y, p[1], p[2])
			local d = heartDist(dx, dy, 0.07)
			if d < 0 then
				c = RGB(255, 214, 178)
			end
			for i = 0, 1 do
				local s = if i == 0 then -1 else 1
				local lx, ly = dx - s * 0.11, dy - 0.05
				local leaf = (lx * 0.8 + ly * 0.6 * s) ^ 2 / 0.0032 + (lx * 0.6 - ly * 0.8 * s) ^ 2 / 0.0006
				if leaf < 1 then
					c = RGB(74, 118, 122)
				end
			end
		end
		return grain(c, x, y, 0.12)
	end,
}
defs.Kitchen = {
	size = 256,
	fn = function(x: number, y: number)
		local a = if wrap(x * 4) < 0.5 then 1 else 0
		local b = if wrap(y * 4) < 0.5 then 1 else 0
		local c = mix(RGB(248, 206, 138), RGB(236, 172, 104), (a + b) / 2)
		local dx, dy = near(x, y, 0.5, 0.5)
		if
			math.sqrt((dx + 0.055) ^ 2 + (dy - 0.03) ^ 2) < 0.045
			or math.sqrt((dx - 0.05) ^ 2 + (dy - 0.045) ^ 2) < 0.045
		then
			c = RGB(222, 90, 84)
		elseif math.abs(dx - (dy + 0.02) * -0.4) < 0.01 and dy < 0.02 and dy > -0.1 then
			c = RGB(92, 132, 88)
		end
		return grain(c, x, y, 0.1)
	end,
}
defs.Nursery = {
	size = 256,
	fn = function(x: number, y: number)
		local c = RGB(140, 138, 206)
		local function moon(cx: number, cy: number)
			local dx, dy = near(x, y, cx, cy)
			if math.sqrt(dx * dx + dy * dy) < 0.09 and math.sqrt((dx - 0.045) ^ 2 + (dy + 0.02) ^ 2) > 0.075 then
				c = RGB(255, 226, 160)
			end
		end
		moon(0.25, 0.25)
		moon(0.75, 0.75)
		for _, p in { { 0.72, 0.22, 0.045 }, { 0.2, 0.7, 0.05 }, { 0.5, 0.48, 0.026 }, { 0.95, 0.02, 0.026 } } do
			local dx, dy = near(x, y, p[1], p[2])
			if starDist(dx, dy, p[3]) < 0 then
				c = RGB(240, 232, 255)
			end
		end
		return grain(c, x, y, 0.1)
	end,
}
defs.Study = {
	size = 256,
	fn = function(x: number, y: number)
		local u, w = wrap(x * 2 + y * 2), wrap(x * 2 - y * 2)
		local edge = math.min(math.abs(u - 0.5), math.abs(w - 0.5))
		local c = if (math.floor(x * 2 + y * 2) + math.floor(x * 2 - y * 2)) % 2 == 0
			then RGB(158, 76, 92)
			else RGB(142, 66, 88)
		if math.max(math.abs(u - 0.5), math.abs(w - 0.5)) > 0.475 then
			c = RGB(222, 164, 110)
		elseif edge * edge + (math.max(math.abs(u - 0.5), math.abs(w - 0.5))) ^ 2 < 0.007 then
			c = RGB(238, 186, 128)
		end
		return grain(c, x, y, 0.14)
	end,
}
defs.Garage = {
	size = 256,
	fn = function(x: number, y: number)
		local row = math.floor(y * 8)
		local bx = wrap(x * 4 + (row % 2) * 0.5)
		local by = wrap(y * 8)
		local id = math.floor(x * 4 + (row % 2) * 0.5) % 4 + row * 7
		local c = mix(RGB(176, 108, 98), RGB(204, 134, 110), (id * 0.37) % 1)
		if bx < 0.05 or by < 0.1 then
			c = RGB(120, 84, 104)
		end
		return grain(c, x, y, 0.2)
	end,
}
defs.Cellar = {
	size = 256,
	fn = function(x: number, y: number)
		local best, second, id = 9, 9, 0
		for i = 0, 15 do
			local cx = (i % 4) / 4 + 0.12 + math.sin(i * 12.9) * 0.07
			local cy = math.floor(i / 4) / 4 + 0.12 + math.cos(i * 7.7) * 0.07
			local dx, dy = near(x, y, cx, cy)
			local d = math.sqrt(dx * dx + dy * dy * 1.5)
			if d < best then
				best, second, id = d, best, i
			elseif d < second then
				second = d
			end
		end
		local c = mix(RGB(108, 94, 140), RGB(140, 122, 168), (id * 0.41) % 1)
		c = mix(RGB(62, 50, 92), c, (second - best) / 0.035)
		return grain(c, x, y, 0.2)
	end,
}
defs.Hall = {
	size = 256,
	fn = function(x: number, y: number)
		local c = if wrap(x * 2) < 0.5 then RGB(108, 84, 150) else RGB(98, 75, 140)
		for _, p in { { 0.25, 0.3 }, { 0.75, 0.8 } } do
			local dx, dy = near(x, y, p[1], p[2])
			local r = math.sqrt(dx * dx + dy * dy)
			if starDist(dx, dy, 0.08) < 0 then
				c = RGB(232, 190, 140)
			elseif math.abs(r - 0.155) < 0.007 then
				c = RGB(142, 116, 188)
			end
			for i = 0, 7 do
				local a = i / 8 * math.pi * 2
				if (dx - math.cos(a) * 0.19) ^ 2 + (dy - math.sin(a) * 0.19) ^ 2 < 0.0002 then
					c = RGB(160, 134, 204)
				end
			end
		end
		return grain(c, x, y, 0.1)
	end,
}

-- Floors -------------------------------------------------------------------
local function planks(a: Color3, b: Color3): Pattern
	return function(x, y)
		local col = math.floor(x * 4)
		local off = ({ 0.1, 0.62, 0.35, 0.84 })[col % 4 + 1]
		local along = wrap(y + off)
		local bx = wrap(x * 4)
		local n = Paint.fbm(x * 26, y * 3 + col * 3, 7, 3)
		local c = mix(a, b, (col * 0.37 + (if along < 0.5 then 0.3 else 0)) % 1 * 0.6 + n * 0.5)
		if bx < 0.035 or wrap(along * 2) < 0.01 then
			c = mix(c, RGB(46, 26, 52), 0.65)
		end
		return c
	end
end
defs.HallFloor = { size = 256, fn = planks(RGB(134, 84, 88), RGB(176, 116, 100)) }
defs.LivingFloor = { size = 256, fn = planks(RGB(150, 92, 72), RGB(192, 126, 88)) }
defs.NurseryFloor = { size = 256, fn = planks(RGB(186, 138, 124), RGB(220, 174, 146)) }
defs.StudyFloor = { size = 256, fn = planks(RGB(104, 62, 66), RGB(144, 88, 78)) }
defs.KitchenFloor = {
	size = 256,
	fn = function(x: number, y: number)
		local k = (math.floor(x * 4) + math.floor(y * 4)) % 2
		local bx, by = wrap(x * 4), wrap(y * 4)
		local c = if k == 0 then RGB(238, 216, 190) else RGB(120, 164, 158)
		if bx < 0.03 or by < 0.03 then
			c = RGB(120, 96, 120)
		end
		return grain(c, x, y, 0.12)
	end,
}
defs.GarageFloor = {
	size = 256,
	fn = function(x: number, y: number)
		local n = Paint.fbm(x * 6, y * 6, 3, 4)
		return mix(RGB(118, 104, 136), RGB(156, 140, 168), n)
	end,
}
defs.CellarFloor = {
	size = 256,
	fn = function(x: number, y: number)
		local row = math.floor(y * 4)
		local bx, by = wrap(x * 3 + (row % 2) * 0.5), wrap(y * 4)
		local n = Paint.fbm(x * 8, y * 8, 5, 3)
		local c = mix(RGB(84, 70, 112), RGB(126, 108, 150), n)
		if bx < 0.03 or by < 0.04 then
			c = RGB(52, 40, 76)
		end
		return c
	end,
}
defs.Ceiling = {
	size = 256,
	fn = function(x: number, y: number)
		local c = RGB(86, 70, 128)
		for i = 0, 6 do
			local dx, dy = near(x, y, (i * 0.37) % 1, (i * 0.61 + 0.1) % 1)
			if starDist(dx, dy, 0.02 + (i % 3) * 0.012) < 0 then
				c = RGB(226, 196, 150)
			end
		end
		return grain(c, x, y, 0.08)
	end,
}
defs.Rug = {
	size = 256,
	fn = function(x: number, y: number)
		local ex, ey = math.min(x, 1 - x), math.min(y, 1 - y)
		local e = math.min(ex, ey)
		local c = RGB(206, 94, 92)
		if e < 0.035 then
			c = RGB(255, 226, 172)
		elseif e < 0.11 then
			c = if math.floor((x + y) * 24) % 2 == 0 then RGB(96, 66, 132) else RGB(128, 94, 168)
		elseif e < 0.125 then
			c = RGB(255, 224, 168)
		else
			local dx, dy = x - 0.5, y - 0.5
			local r = math.sqrt(dx * dx + dy * dy)
			if starDist(dx, dy, 0.13) < 0 then
				c = RGB(255, 214, 140)
			elseif r < 0.21 and r > 0.195 then
				c = RGB(255, 228, 176)
			else
				local gx, gy = near(x * 6, y * 6, 0.5, 0.5)
				if gx * gx + gy * gy < 0.012 then
					c = RGB(236, 150, 130)
				end
			end
		end
		local weave = math.sin(x * 256 * 1.6) * math.sin(y * 256 * 1.6) * 0.05
		return grain(mix(c, Color3.new(0, 0, 0), 0.05 + weave), x, y, 0.16)
	end,
}

defs.NightPane = {
	size = 256,
	fn = function(x: number, y: number)
		-- y runs down: deep plum above, a lavender glow over dark hills below
		local c = mix(RGB(58, 42, 112), RGB(168, 132, 214), y ^ 1.3)
		local mx, my = x - 0.68, y - 0.3
		local r = math.sqrt(mx * mx + my * my)
		c = mix(c, RGB(255, 232, 190), math.clamp(0.26 - r, 0, 0.26) * 1.6)
		if r < 0.105 then
			c = RGB(255, 238, 204)
		end
		for i = 0, 11 do
			local sx, sy = (i * 0.381 + 0.07) % 1, (i * 0.227 + 0.04) % 0.6
			if (x - sx) ^ 2 + (y - sy) ^ 2 < 0.00005 + (i % 3) * 0.00003 then
				c = RGB(255, 246, 226)
			end
		end
		if y > 0.74 + math.sin(x * 7 + 1) * 0.06 then
			c = RGB(76, 56, 122)
		end
		if y > 0.86 + math.sin(x * 11) * 0.035 then
			c = RGB(50, 36, 88)
		end
		return c
	end,
}

-- Moonlit Manor: midnight damask, emerald crowns, cold stone, marble and dark parquet
defs.Midnight = {
	size = 256,
	fn = function(x: number, y: number)
		local c = if wrap(x * 2) < 0.5 then RGB(48, 60, 118) else RGB(56, 70, 134)
		for i, p in { { 0.25, 0.25 }, { 0.75, 0.75 } } do
			local dx, dy = near(x, y, p[1], p[2])
			if i == 1 then -- a crescent
				local far = (dx - 0.045) ^ 2 + (dy + 0.02) ^ 2
				if dx * dx + dy * dy < 0.0085 and far > 0.0058 then
					c = RGB(206, 216, 246)
				end
			elseif starDist(dx, dy, 0.062) < 0 then
				c = RGB(228, 200, 142)
			end
			-- a dotted diamond joins them up
			local d = math.abs(dx) + math.abs(dy)
			if math.abs(d - 0.235) < 0.007 and wrap(dx * 26) < 0.55 then
				c = RGB(122, 140, 206)
			end
		end
		return grain(c, x, y, 0.14)
	end,
}
defs.Crowns = {
	size = 256,
	fn = function(x: number, y: number)
		local s = wrap(x * 2)
		local c = if s < 0.5 then RGB(34, 92, 92) else RGB(42, 108, 104)
		if math.abs(s - 0.5) < 0.02 or s < 0.02 or s > 0.98 then
			c = RGB(206, 168, 96)
		end
		for _, p in { { 0.125, 0.25 }, { 0.625, 0.25 }, { 0.375, 0.75 }, { 0.875, 0.75 } } do
			local dx, dy = near(x, y, p[1], p[2])
			local ax = math.abs(dx)
			local spike = 0.05 - math.abs(wrap(dx / 0.064 + 0.5) - 0.5) * 0.09
			if ax < 0.088 and dy < 0.05 and dy > -spike then
				c = if dy > 0.018 and dy < 0.032 then RGB(168, 60, 88) else RGB(236, 194, 112)
			end
		end
		return grain(c, x, y, 0.14)
	end,
}
defs.Vault = {
	size = 256,
	fn = function(x: number, y: number)
		local row = math.floor(y * 4)
		local wide = x * 2 + (row % 2) * 0.5
		local bx, by = wrap(wide), wrap(y * 4)
		local n = Paint.fbm(x * 9, y * 9, 8, 3)
		local tone = (math.floor(wide) * 0.37 + row * 0.61) % 1
		local c = mix(RGB(84, 96, 146), RGB(128, 140, 188), n * 0.6 + tone * 0.4)
		local e = math.min(math.min(bx, 1 - bx) * 2, math.min(by, 1 - by))
		if e < 0.05 then
			c = RGB(50, 54, 98)
		elseif e < 0.1 then
			c = mix(c, if by < 0.5 then RGB(170, 184, 226) else RGB(60, 66, 112), 0.5)
		end
		return c
	end,
}
defs.Marble = {
	size = 256,
	fn = function(x: number, y: number)
		local dark = (math.floor(x * 2) + math.floor(y * 2)) % 2 == 0
		local vein = math.abs(Paint.fbm(x * 5, y * 5, 9, 4) - 0.5)
		local c = if dark then RGB(58, 62, 112) else RGB(196, 200, 230)
		if vein < 0.022 then
			c = mix(c, if dark then RGB(130, 140, 196) else RGB(140, 146, 194), 0.65)
		end
		local bx, by = wrap(x * 2), wrap(y * 2)
		if bx < 0.016 or by < 0.016 then
			c = RGB(214, 176, 104)
		end
		return grain(c, x, y, 0.1)
	end,
}
defs.Parquet = {
	size = 256,
	fn = function(x: number, y: number)
		local tx, ty = math.floor(x * 4), math.floor(y * 4)
		local across = (tx + ty) % 2 == 0
		local u, w = wrap(x * 4), wrap(y * 4)
		local along, side = if across then u else w, if across then w else u
		local slat = math.floor(side * 4)
		local n = Paint.fbm(x * (if across then 6 else 30), y * (if across then 30 else 6), 6, 3)
		local c = mix(RGB(74, 46, 72), RGB(122, 78, 90), n * 0.6 + ((slat * 0.4 + tx * 0.3 + ty * 0.2) % 1) * 0.4)
		if wrap(side * 4) < 0.07 or along < 0.02 then
			c = RGB(40, 24, 50)
		end
		return c
	end,
}
-- Attic Nook: honey boards, a papered corner gone pale, wide dusty floorboards
defs.Boards = {
	size = 256,
	fn = function(x: number, y: number)
		local row = math.floor(y * 4)
		local by = wrap(y * 4)
		local joint = wrap(x + ({ 0.12, 0.6, 0.34, 0.86 })[row % 4 + 1])
		local n = Paint.fbm(x * 4, y * 30 + row * 5, 3, 3)
		local c = mix(RGB(156, 132, 124), RGB(206, 182, 162), n * 0.7 + (row * 0.37 % 1) * 0.3)
		if by < 0.05 or joint < 0.008 then
			c = RGB(94, 70, 84)
		elseif by < 0.1 then
			c = mix(c, RGB(236, 220, 200), 0.4)
		end
		for _, jx in { 0.03, 0.97 } do -- nails either side of a joint
			if (joint - jx) ^ 2 + ((by - 0.5) / 4) ^ 2 < 0.00006 then
				c = RGB(96, 62, 66)
			end
		end
		return c
	end,
}
defs.Faded = {
	size = 256,
	fn = function(x: number, y: number)
		local s = wrap(x * 4)
		local c = if s < 0.5 then RGB(244, 220, 178) else RGB(232, 190, 154)
		if s < 0.04 or math.abs(s - 0.5) < 0.04 then
			c = RGB(206, 134, 112)
		end
		for _, p in { { 0.0625, 0.25 }, { 0.5625, 0.25 }, { 0.3125, 0.75 }, { 0.8125, 0.75 } } do
			local dx, dy = near(x, y, p[1], p[2])
			local r = math.sqrt(dx * dx + dy * dy)
			local petal = 0.026 + math.cos(math.atan2(dy, dx) * 5) * 0.009
			if r < 0.011 then
				c = RGB(250, 206, 110)
			elseif r < petal then
				c = RGB(206, 98, 100)
			elseif math.abs(dx + math.sin(dy * 40) * 0.006) < 0.004 and dy > 0 and dy < 0.11 then
				c = RGB(124, 148, 104)
			end
		end
		local old = Paint.fbm(x * 4, y * 4, 12, 3)
		return grain(mix(c, RGB(200, 150, 104), math.clamp(old - 0.52, 0, 0.3) * 1.6), x, y, 0.12)
	end,
}
defs.RugTeal = {
	size = 256,
	fn = function(x: number, y: number)
		local c = defs.Rug.fn(x, y)
		return Color3.new(c.B * 0.7, c.R * 0.5 + c.G * 0.32, c.R * 0.42 + c.G * 0.36)
	end,
}
defs.DustBoards = { size = 256, fn = planks(RGB(132, 98, 92), RGB(180, 142, 122)) }
defs.DuskPane = {
	size = 256,
	fn = function(x: number, y: number)
		-- late light over the roofs: rose above, gold at the chimneys
		local c = mix(RGB(226, 128, 134), RGB(255, 206, 128), y ^ 1.2)
		local sx, sy = x - 0.42, y - 0.6
		local r = math.sqrt(sx * sx + sy * sy)
		c = mix(c, RGB(255, 244, 206), math.clamp(0.34 - r, 0, 0.34) * 2)
		if r < 0.1 then
			c = RGB(255, 246, 216)
		end
		local roof = 0.72 + math.abs(wrap(x * 3) - 0.5) * 0.22
		if y > roof or (wrap(x * 3 + 0.2) < 0.14 and y > 0.68) then
			c = RGB(140, 76, 104)
		end
		return c
	end,
}

function Patterns.get(name: string): Content?
	if cache[name] then
		return cache[name]
	end
	while waiting[name] do
		task.wait()
	end
	if cache[name] then
		return cache[name]
	end
	local def = defs[name]
	if not def then
		return nil
	end
	waiting[name] = true
	local content = Paint.image(def.size, def.size, function(x, y)
		-- Paint.image hands over pixel positions
		local c = def.fn(x / def.size, y / def.size)
		return c.R, c.G, c.B, 1
	end)
	if content then
		cache[name] = content
	end
	waiting[name] = nil
	return content
end

-- Tiles a pattern over one face of a part. `studs` is the size of one repeat.
function Patterns.cover(part: BasePart, face: Enum.NormalId, name: string, studs: number, tint: Color3?): Instance?
	local content = Patterns.get(name)
	if not content then
		return nil
	end
	local tex = Instance.new("Texture")
	tex.Face = face
	tex.StudsPerTileU = studs
	tex.StudsPerTileV = studs
	tex.Color3 = tint or Color3.new(1, 1, 1);
	(tex :: any).ColorMapContent = content
	tex.Parent = part
	return tex
end

return Patterns
