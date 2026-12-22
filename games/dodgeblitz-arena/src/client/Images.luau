--!strict
-- Small painted sprites shared by the effects and the HUD: starburst, ring, vignette, paint splat, halftone.
local Kit = script.Parent:WaitForChild("Kit", 10) :: Folder
local Paint = require(Kit:WaitForChild("Paint", 10) :: ModuleScript) :: any

local Images = {}

local store: { [string]: any } = {}
local waiting: { [string]: { (any) -> () } } = {}

local function clamp(v: number): number
	return math.clamp(v, 0, 1)
end

local INK = { 20 / 255, 27 / 255, 52 / 255 }

-- white star with an ink outline: tint it with ImageColor3
local function star(points: number, inner: number, seed: number): (number, number) -> (number, number, number, number)
	return function(x, y)
		local dx, dy = (x - 96) / 96, (y - 96) / 96
		local r = math.sqrt(dx * dx + dy * dy)
		local a = math.atan2(dy, dx) / (2 * math.pi) * points
		local k = math.floor(a)
		local t = math.abs((a - k) * 2 - 1)
		local len = 0.8 + 0.18 * math.noise(k % points * 3.7 + seed, 0.5)
		local edge = inner + (len - inner) * t
		local outer = clamp((edge + 0.02 - r) * 40)
		local fill = clamp((edge * 0.86 - 0.03 - r) * 40)
		return INK[1] + (1 - INK[1]) * fill, INK[2] + (1 - INK[2]) * fill, INK[3] + (1 - INK[3]) * fill, outer
	end
end

local PAINT: { [string]: { any } } = {
	star = { 192, 192, star(13, 0.5, 2) },
	pow = { 192, 192, star(9, 0.42, 9) },
	ring = {
		192,
		192,
		function(x: number, y: number)
			local dx, dy = (x - 96) / 96, (y - 96) / 96
			local r = math.sqrt(dx * dx + dy * dy)
			return 1, 1, 1, clamp((0.98 - r) * 40) * clamp((r - 0.84) * 40)
		end,
	},
	-- ground marker: broken ring with four arrowheads pointing in
	target = {
		192,
		192,
		function(x: number, y: number)
			local dx, dy = (x - 96) / 96, (y - 96) / 96
			local r = math.sqrt(dx * dx + dy * dy)
			local a = math.atan2(dy, dx) / (math.pi / 2)
			local f = math.abs((a - math.floor(a)) - 0.5) * 2
			local arc = clamp((0.96 - r) * 40) * clamp((r - 0.8) * 40) * clamp((0.74 - f) * 30)
			local side = math.abs(math.sin((a - math.floor(a + 0.5)) * math.pi / 2)) * r
			local tip = clamp((side * -1 + (r - 0.52) * 0.7) * 40) * clamp((0.8 - r) * 40)
			return 1, 1, 1, math.max(arc, tip)
		end,
	},
	vignette = {
		160,
		90,
		function(x: number, y: number)
			local dx, dy = (x - 80) / 80, (y - 45) / 45
			local r = math.sqrt(dx * dx + dy * dy)
			return 1, 1, 1, clamp((r - 0.75) * 1.25) ^ 1.6
		end,
	},
	dots = {
		256,
		256,
		function(x: number, y: number)
			local u, v = (x + y) / 16, (x - y) / 16
			local fu, fv = u - math.floor(u) - 0.5, v - math.floor(v) - 0.5
			local d = math.sqrt(fu * fu + fv * fv)
			local size = 0.62 * (y / 256)
			return 1, 1, 1, clamp((size - d) * 8)
		end,
	},
	cross = {
		160,
		160,
		function(x: number, y: number)
			local function stroke(ax: number, ay: number, bx: number, by: number, seed: number): number
				local dx, dy = bx - ax, by - ay
				local l = math.sqrt(dx * dx + dy * dy)
				local t = ((x - ax) * dx + (y - ay) * dy) / (l * l)
				local side = ((x - ax) * dy - (y - ay) * dx) / l
				local w = 13 + 4 * math.noise(t * 5, seed) - 4 * math.abs(t - 0.4)
				local ragged = math.noise(side * 0.5, t * 3, seed) * 0.09
				local ends = clamp((t + ragged) * 14) * clamp((1 - t + ragged) * 9)
				local bristle = if t > 0.62 then clamp(1.3 + math.noise(side * 0.55, seed) * 3 - (t - 0.62) * 2) else 1
				return clamp((w - math.abs(side)) * 0.7) * ends * bristle
			end
			return 1, 1, 1, math.max(stroke(18, 24, 146, 138, 1), stroke(140, 16, 22, 146, 7))
		end,
	},
	speed = {
		256,
		144,
		function(x: number, y: number)
			local dx, dy = (x - 128) / 128, (y - 72) / 72
			local r = math.sqrt(dx * dx + dy * dy)
			local a = math.atan2(dy, dx) * 14
			local n = math.noise(a, 0.3) + 0.6 * math.noise(a * 2.3, 4.7)
			return 1, 1, 1, clamp((n - 0.28) * 4) * clamp((r - 0.72 - 0.2 * math.noise(a, 9)) * 2.4)
		end,
	},
}

function Images.apply(target: any, name: string)
	target.Image = ""
	if store[name] then
		target.ImageContent = store[name]
		return
	end
	Images.with(name, function(c)
		if target.Parent then
			target.ImageContent = c
		end
	end)
end

function Images.with(name: string, fn: (any) -> ())
	if store[name] then
		fn(store[name])
		return
	end
	local list = waiting[name]
	if list then
		table.insert(list, fn)
		return
	end
	waiting[name] = { fn }
	task.spawn(function()
		local p = PAINT[name]
		local c = Paint.image(p[1], p[2], p[3])
		local fns = waiting[name]
		waiting[name] = nil :: any
		if c then
			store[name] = c
			for _, f in fns do
				f(c)
			end
		end
	end)
end

function Images.preload()
	for name in PAINT do
		Images.with(name, function() end)
		task.wait()
	end
end

return Images
