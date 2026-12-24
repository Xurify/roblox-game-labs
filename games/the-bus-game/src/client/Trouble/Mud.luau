--!strict
--!native
--[[ Mud: the brook has taken the road. Twelve planks lie in a pile at the kerb; working lays them down one after the other,
from the bus to the other side. A frog lives here since this morning and thinks the planks are for him.
The second one is the duck pond, which has got out of bed: reeds, water lilies, green water standing on grey mud, boards off old
boats, and a heron in one red rubber boot.
  Mud.new(kit, box, seed) -> t: set(done, busy, pair), open(), step(dt, frame), destroy() ]]
local Mesh = require(script.Parent.Parent.Kit.Mesh)
local Carve = require(script.Parent.Parent.Road.Kit.Carve)
local Fx = require(script.Parent.Fx)

local Mud = {}
Mud.__index = Mud
local v3, v2, cf, ang = Vector3.new, Vector2.new, CFrame.new, CFrame.Angles
local c = Color3.fromRGB
local pi, sin, cos, noise = math.pi, math.sin, math.cos, math.noise
type B = Mesh.Builder

local GROUND = -1.5
local MID = v3(0.5, GROUND, -42)
local BROOK = {
	dark = c(84, 56, 46),
	wet = c(118, 80, 60),
	light = c(168, 122, 86),
	water = c(120, 104, 112),
	wood = { c(204, 148, 98), c(186, 130, 90), c(222, 172, 116) },
}
local POND = {
	dark = c(62, 74, 70),
	wet = c(92, 104, 88),
	light = c(150, 146, 108),
	water = c(58, 118, 116),
	mirror = 0.16,
	wood = { c(70, 146, 146), c(232, 216, 182), c(212, 104, 78) },
	pond = true,
}
local DARK, WET, LIGHT = BROOK.dark, BROOK.wet, BROOK.light
local look: any = BROOK
local function paint(n: number)
	look = if n == 2 then POND else BROOK
	DARK, WET, LIGHT = look.dark, look.wet, look.light
end
local N = 12
local PLANK = v3(20, 0.42, 1.8)
local PILE = cf(17, GROUND, -32) * ang(0, 0.32, 0)

-- how far the mud reaches in this direction
local function reach(a: number): (number, number)
	local k = 1 + noise(cos(a) * 1.7, sin(a) * 1.7, 3) * 0.32
	return 15.5 * k, 13 * k
end
local function field(): (B, B)
	local b, g = Mesh.new(), Mesh.new()
	local rings, spokes = 9, 44
	local last: { number }? = nil
	for q = 0, rings do
		local t = q / rings
		local now = {}
		for i = 1, spokes do
			local a = i / spokes * 2 * pi
			local rx, rz = reach(a)
			local x, z = cos(a) * rx * t, sin(a) * rz * t
			local wave = noise(x * 0.3, z * 0.3, 1) * 0.34 + noise(x * 0.8, z * 0.8, 6) * 0.14
			-- a fat round edge that creeps over the cobbles
			local lip = if t > 0.99 then -0.1 elseif t > 0.88 then 0.42 else 0.2 + wave
			local col = WET:Lerp(DARK, math.clamp(0.5 - wave * 2, 0, 1)):Lerp(LIGHT, math.clamp((t - 0.8) * 3, 0, 0.7))
			now[i] = b:vert(MID + v3(x, lip, z), col)
		end
		if last then
			for i = 1, spokes do
				local j = i % spokes + 1
				Carve.face(b, last[i], last[j], now[j], now[i], Vector3.yAxis)
			end
		end
		last = now
	end
	-- lumps the brook has pushed together
	for i = 1, 22 do
		local a = i * 2.4
		local rx, rz = reach(a)
		local k = 0.86 + (i * 7 % 5) * 0.03
		local r = 0.5 + (i * 5 % 7) * 0.13
		b:blob(
			v3(r * 2.4, r * 1.1, r * 2),
			1,
			cf(MID + v3(cos(a) * rx * k, 0.18, sin(a) * rz * k)),
			LIGHT:Lerp(DARK, (i % 4) / 5),
			Mesh.rough(0.16, 2, i)
		)
	end
	-- three clear puddles on top, they mirror the sky
	for i, p in { v3(-7, 0, 6), v3(6, 0, -5), v3(-3, 0, -8) } do
		local r = (2.2 + i * 0.5) * (if look.pond then 1.5 else 1)
		local ids = { g:vert(MID + p + v3(0, 0.46, 0), Color3.new(1, 1, 1)) }
		for k = 0, 79 do
			local a = k / 80 * 2 * pi
			local w = r * (1 + noise(cos(a) * 1.4 + i * 4, sin(a) * 1.4, 2) * 0.7)
			ids[k + 2] = g:vert(MID + p + v3(cos(a) * w * 1.5, 0.44, sin(a) * w), Color3.new(1, 1, 1))
		end
		for k = 0, 79 do
			Carve.tri(g, ids[1], ids[k + 2], ids[(k + 1) % 80 + 2], Vector3.yAxis)
		end
	end
	return b, g
end
local function lost(): B
	-- what the mud has kept: a rubber boot with a daisy in it, a bicycle wheel, a hat
	local b = Mesh.new()
	local boot = cf(MID + v3(-8.6, 0.1, 3.2)) * ang(0.2, 0.5, 0.22)
	local red = c(214, 78, 62)
	b:loft({
		Mesh.ring(boot * cf(0, -0.4, 0) * ang(pi / 2, 0, 0), 1.3, 1.5, 12, 2.2),
		Mesh.ring(boot * cf(0, 1.2, 0) * ang(pi / 2, 0, 0), 1.2, 1.4, 12, 2.2),
		Mesh.ring(boot * cf(0, 2.1, 0) * ang(pi / 2, 0, 0), 1.45, 1.6, 12, 2.2),
	}, red)
	b:lathe({ v2(0.84, 1.95), v2(0.86, 2.25), v2(0.7, 2.25), v2(0.62, 1.8), v2(0, 1.8) }, 12, boot, c(250, 232, 200))
	b:tube({ boot * v3(0, 1.7, 0), boot * v3(0.2, 3.4, 0.1) }, 0.07, 5, c(116, 150, 84))
	for i = 0, 7 do
		local a = i / 8 * 2 * pi
		b:blob(v3(0.5, 0.12, 0.24), 0, boot * cf(0.2, 3.45, 0.1) * ang(0.3, a, 0) * cf(0.34, 0, 0), c(255, 250, 236))
	end
	b:blob(v3(0.4, 0.26, 0.4), 1, boot * cf(0.2, 3.5, 0.1), c(246, 196, 84))
	local wheel = cf(MID + v3(9.4, 0.5, 5.6)) * ang(0.3, 0.7, 0.5)
	local rim = {}
	for i = 0, 20 do
		local a = i / 20 * 2 * pi
		rim[i + 1] = wheel * v3(cos(a) * 1.7, sin(a) * 1.7, 0)
	end
	b:tube(rim, 0.15, 6, c(74, 66, 84))
	for i = 0, 7 do
		local a = i / 8 * 2 * pi
		b:tube({ wheel.Position, wheel * v3(cos(a) * 1.7, sin(a) * 1.7, 0) }, 0.035, 3, c(210, 206, 216))
	end
	return b
end
-- the pond has brought its furniture: reeds at the edges, lilies on the water, a bathing hut's lifebelt, an umbrella as a boat
local function pond(): B
	local b = Mesh.new()
	local rng = Random.new(21)
	local green, dry = c(116, 148, 78), c(206, 182, 104)
	-- clumps of reed, all round but never where the bus goes
	for _, p in { v3(-14.6, 0, 7), v3(-15.6, 0, -2), v3(-13, 0, -9), v3(15.4, 0, 3), v3(16.2, 0, -4), v3(13.6, 0, -10) } do
		for i = 1, 13 do
			local foot = MID + p + v3(rng:NextNumber(-1.6, 1.6), 0.1, rng:NextNumber(-1.6, 1.6))
			local high = rng:NextNumber(2.8, 5.6)
			local lean = v3(rng:NextNumber(-0.9, 0.9), 0, rng:NextNumber(-0.7, 0.7))
			local col = green:Lerp(dry, rng:NextNumber(0, 0.8))
			local top = foot + lean + v3(0, high, 0)
			b:tube({ foot, foot + lean * 0.35 + v3(0, high * 0.6, 0), top }, function(t)
				return 0.09 * (1 - t * 0.75)
			end, 5, col)
			if i % 3 == 0 then
				-- a cat tail, brown and fat
				b:tube({ top - v3(0, 0.7, 0) - lean * 0.12, top + v3(0, 0.35, 0) }, 0.2, 8, c(128, 78, 54))
				b:tube({ top + v3(0, 0.3, 0), top + v3(0, 0.8, 0) }, 0.035, 4, dry)
			elseif i % 3 == 1 then
				-- a long leaf that has given up halfway
				local out = v3(rng:NextNumber(-1, 1), 0, rng:NextNumber(-1, 1)).Unit * rng:NextNumber(0.9, 1.7)
				b:tube(
					Mesh.curve({ foot, foot + v3(0, high * 0.62, 0) + out * 0.3, foot + v3(0, high * 0.5, 0) + out }, 4),
					function(t)
						return 0.14 * (1 - t) + 0.02
					end,
					4,
					col
				)
			end
		end
	end
	-- lily pads with a bite taken out of them
	for i, p in
		{ v3(-8.6, 0, 7.4), v3(-5.6, 0, 5), v3(7.8, 0, -6.2), v3(4.8, 0, -3.8), v3(-4.6, 0, -9.6), v3(-1.4, 0, -7.2) }
	do
		local r = 0.9 + (i * 3 % 4) * 0.2
		local at = cf(MID + p + v3(0, 0.52, 0)) * ang(0, i * 1.7, 0)
		local rim = { v2(0, 0) }
		for k = 0, 16 do
			local a = 0.3 + k / 16 * (2 * pi - 0.6)
			rim[k + 2] = v2(cos(a) * r, sin(a) * r)
		end
		b:extrude(rim, 0.09, 0.03, at * ang(pi / 2, 0, 0), green:Lerp(c(74, 116, 82), (i % 3) / 2))
		if i % 2 == 1 then
			for ring = 0, 1 do
				for k = 0, 6 do
					local a = k / 7 * 2 * pi + ring * 0.45
					b:blob(
						v3(0.72 - ring * 0.2, 0.16, 0.34),
						1,
						at
							* cf(0, 0.22 + ring * 0.14, 0)
							* ang(0, a, 0)
							* cf(0.34 - ring * 0.12, 0, 0)
							* ang(0, 0, 0.6 + ring * 0.4),
						if ring == 0 then c(240, 150, 162) else c(252, 206, 204)
					)
				end
			end
			b:blob(Vector3.one * 0.3, 1, at * cf(0, 0.36, 0), c(250, 204, 90))
		end
	end
	-- the umbrella floats on its back, and somebody has tied a paper boat's flag to its handle
	local boat = cf(MID + v3(-9.6, 1.3, 1.6)) * ang(0.1, 0.4, 0.14)
	local last: { number }? = nil
	for q = 0, 5 do
		local t = q / 5
		local now = {}
		for i = 0, 31 do
			local a = i / 32 * 2 * pi
			local scallop = 1 - 0.07 * math.abs(sin(a * 4)) * t
			local r = 2.1 * sin(t * 1.32) / sin(1.32) * scallop
			now[i + 1] = b:vert(
				boat * v3(cos(a) * r, (1 - cos(t * 1.32)) * 1.5 - 0.7, sin(a) * r),
				if i // 4 % 2 == 0 then c(226, 96, 74) else c(250, 236, 208)
			)
		end
		if last then
			for i = 1, 32 do
				local j = i % 32 + 1
				Carve.face(b, last[i], last[j], now[j], now[i], Vector3.yAxis)
				Carve.face(b, last[i], last[j], now[j], now[i], -Vector3.yAxis)
			end
		end
		last = now
	end
	b:tube({ boat * v3(0, -0.7, 0), boat * v3(0, 2.5, 0) }, 0.07, 6, c(120, 80, 60))
	b:tube(
		Mesh.curve({ boat * v3(0, 2.5, 0), boat * v3(0.05, 2.9, 0), boat * v3(0.4, 3, 0), boat * v3(0.55, 2.6, 0) }, 4),
		0.1,
		6,
		c(120, 80, 60)
	)
	b:extrude({ v2(0, 0), v2(1.2, 0.3), v2(0, 0.66) }, 0.05, 0.01, boat * cf(0.05, 1.6, 0), c(240, 190, 80))
	-- a lifebelt that has come much too late
	local ring_ = cf(MID + v3(9.4, 0.62, 6)) * ang(0.16, 0.5, 0.1)
	for i = 0, 7 do
		local arc = {}
		for k = 0, 4 do
			local a = (i + k / 4) / 8 * 2 * pi
			arc[k + 1] = ring_ * v3(cos(a) * 1.35, 0, sin(a) * 1.35)
		end
		b:tube(arc, 0.42, 10, if i % 2 == 0 then c(222, 88, 70) else c(250, 240, 220))
	end
	return b
end
local function plank(seed: number): B
	local b = Mesh.new()
	local rng = Random.new(seed)
	local col = look.wood[seed % 3 + 1]
	b:box(PLANK, 0.1, nil, col)
	for i = 1, 3 do
		b:box(
			v3(PLANK.X * rng:NextNumber(0.4, 0.9), 0.02, 0.07),
			0,
			cf(rng:NextNumber(-2, 2), 0.21, -0.7 + i * 0.36),
			col:Lerp(DARK, 0.4)
		)
	end
	for _, s in { -1, 1 } do
		for _, z in { -0.5, 0.5 } do
			b:blob(v3(0.26, 0.12, 0.26), 0, cf(s * (PLANK.X / 2 - 0.6), 0.22, z), c(120, 112, 128))
		end
	end
	b:shade({ low = 0.8, high = 1.05, grain = 0.09, seed = seed })
	return b
end
local function frog(): B
	local b = Mesh.new()
	local skin, belly = c(122, 168, 84), c(232, 222, 162)
	b:blob(v3(1.5, 1.1, 1.6), 2, cf(0, 0.55, 0), skin)
	b:blob(v3(1.2, 0.8, 0.9), 2, cf(0, 0.44, -0.46), belly)
	b:blob(v3(1.36, 0.8, 1.1), 2, cf(0, 1.02, -0.36), skin)
	for _, s in { -1, 1 } do
		b:blob(Vector3.one * 0.5, 2, cf(s * 0.38, 1.46, -0.42), skin)
		b:blob(Vector3.one * 0.38, 2, cf(s * 0.4, 1.5, -0.56), c(252, 246, 222))
		b:blob(v3(0.2, 0.26, 0.12), 1, cf(s * 0.38, 1.5, -0.73), c(48, 38, 48))
		b:blob(v3(0.62, 0.5, 1), 1, cf(s * 0.72, 0.3, 0.3) * ang(0, s * 0.4, 0), skin:Lerp(DARK, 0.12))
		b:blob(v3(0.5, 0.14, 0.5), 1, cf(s * 0.6, 0.06, -0.7), skin:Lerp(DARK, 0.12))
	end
	b:tube(Mesh.curve({ v3(-0.42, 1, -0.82), v3(0, 0.88, -0.98), v3(0.42, 1, -0.82) }, 4), 0.035, 5, c(74, 84, 52))
	-- a small yellow rain hat, like everybody who has something to do here
	b:lathe(
		{ v2(0.62, 1.68), v2(0.64, 1.74), v2(0.36, 1.82), v2(0.3, 2.1), v2(0, 2.16) },
		12,
		cf(0, 0, -0.2) * ang(-0.1, 0, 0),
		c(246, 190, 62)
	)
	return b
end

-- the heron: stands on one leg, for the other boot is somewhere in here
local function heron(): B
	local b = Mesh.new()
	local coat, bib, slate, beak = c(158, 176, 196), c(248, 242, 230), c(72, 84, 116), c(242, 178, 74)
	b:tube({ v3(0.12, 0.1, 0), v3(0.1, 1.05, 0.06), v3(0.12, 1.9, 0) }, 0.075, 6, c(214, 150, 90))
	-- the boot
	local red = c(218, 74, 58)
	b:lathe(
		{ v2(0.24, 0), v2(0.26, 0.1), v2(0.25, 0.8), v2(0.31, 0.84), v2(0.31, 0.96), v2(0, 0.96) },
		12,
		cf(0.12, 0, 0),
		red
	)
	b:blob(v3(0.5, 0.34, 0.78), 2, cf(0.12, 0.14, -0.2), red)
	-- the other leg is folded up into the feathers
	b:tube({ v3(-0.2, 1.9, 0), v3(-0.26, 1.3, 0.34), v3(-0.24, 1.42, -0.26) }, 0.07, 6, c(214, 150, 90))
	b:blob(v3(1.15, 1.05, 1.9), 3, cf(0, 2.25, 0.16) * ang(0.36, 0, 0), coat)
	for _, side in { -1, 1 } do
		b:blob(v3(0.34, 0.86, 1.8), 2, cf(side * 0.5, 2.3, 0.3) * ang(0.42, 0, side * 0.12), coat:Lerp(slate, 0.45))
	end
	b:tube({ v3(0, 1.9, 0.8), v3(0, 1.5, 1.5) }, function(t)
		return 0.34 * (1 - t * 0.7)
	end, 8, slate)
	b:tube(
		Mesh.curve({ v3(0, 2.5, -0.5), v3(0, 3, -0.86), v3(0, 3.5, -0.5), v3(0, 4.05, -0.46), v3(0, 4.4, -0.56) }, 5),
		function(t)
			return 0.34 - t * 0.14
		end,
		10,
		bib
	)
	b:blob(v3(0.62, 0.58, 0.78), 3, cf(0, 4.5, -0.62), bib)
	b:tube({ v3(0, 4.46, -0.9), v3(0, 4.3, -2.05) }, function(t)
		return 0.15 * (1 - t) + 0.015
	end, 8, beak)
	for _, side in { -1, 1 } do
		b:blob(v3(0.1, 0.26, 0.28), 2, cf(side * 0.27, 4.58, -0.74) * ang(0, side * 0.24, 0), c(255, 250, 232))
		b:blob(v3(0.07, 0.15, 0.15), 1, cf(side * 0.315, 4.57, -0.78), c(42, 34, 50))
		b:blob(v3(0.12, 0.14, 0.4), 1, cf(side * 0.26, 4.73, -0.7) * ang(0.1, side * 0.2, 0), slate)
		-- two long feathers behind the ear
		b:tube(
			Mesh.curve({ v3(side * 0.16, 4.72, -0.5), v3(side * 0.2, 4.78, 0), v3(side * 0.26, 4.4, 0.5) }, 4),
			function(t)
				return 0.09 * (1 - t * 0.8)
			end,
			5,
			slate
		)
	end
	return b
end

local kits: { [number]: { [string]: MeshPart } } = {}
local loading, loaded: { [number]: boolean } = false, {}
function Mud.load(which: number?)
	local n = which or 1
	while loading do
		task.wait()
	end
	if loaded[n] then
		return
	end
	loading = true
	paint(n)
	local kit: { [string]: MeshPart } = {}
	local b, g = field()
	b:shade({ low = 0.82, high = 1.05, grain = 0.05 })
	kit.field = b:build({ smooth = 70, name = "Mud", material = Enum.Material.Concrete }) :: any
	kit.puddle = g:build({
		smooth = 70,
		name = "Puddle",
		color = look.water,
		reflectance = look.mirror or 0.35,
		material = Enum.Material.SmoothPlastic,
	}) :: any
	kit.lost = (if look.pond then pond() else lost()):build({ smooth = 50, name = "Lost" }) :: any
	for i = 1, 3 do
		kit["plank" .. i] = plank(i):build({ smooth = 20, name = "Plank" }) :: any
	end
	kit.frog = (if n == 2 then heron() else frog()):build({ smooth = 60, name = "Guest" }) :: any
	kits[n], loaded[n] = kit, true
	loading = false
end

local function lies(i: number): CFrame
	local r = Random.new(i * 7)
	return cf(MID.X - 0.5 + r:NextNumber(-0.9, 0.9), GROUND + 0.62, MID.Z + 13 - i * 2.06)
		* ang(r:NextNumber(-0.02, 0.02), r:NextNumber(-0.05, 0.05), r:NextNumber(-0.012, 0.012))
end
local function piled(i: number): CFrame
	local r = Random.new(i * 3)
	local layer, col = (i - 1) // 3, (i - 1) % 3
	return PILE
		* cf((col - 1) * 2 + r:NextNumber(-0.1, 0.1), 0.24 + layer * 0.44, r:NextNumber(-0.7, 0.7))
		* ang(0, pi / 2 + r:NextNumber(-0.05, 0.05), 0)
end

function Mud.new(o: any, box: Instance, seed: number?): any
	local self: any = setmetatable({}, Mud)
	self.kit, self.box = o, box
	self.k, self.t, self.laid = 0, 0, 0
	self.look = (seed or 1) // 1 % 2 + 1
	self.paint = if self.look == 2 then POND else BROOK
	self.still, self.planks, self.bubbles = Fx.group(), {}, {}
	self.hop, self.frogAt, self.frogFrom, self.frogTo = 1, nil, nil, nil
	task.spawn(function()
		Mud.load(self.look)
		Fx.load()
		if self.gone then
			return
		end
		local kit = kits[self.look]
		for _, name in { "field", "puddle", "lost" } do
			if kit[name] then
				Fx.join(self.still, Mesh.place(kit[name], CFrame.identity, box))
			end
		end
		for i = 1, N do
			local t = kit["plank" .. i % 3 + 1]
			if t then
				-- the last ones of the pile go first
				self.planks[i] = {
					part = t:Clone(),
					k = if i <= self.laid then 1 else 0,
					i = i,
					off = cf(t:GetAttribute("Offset") :: Vector3),
				}
				self.planks[i].part.Parent = box
			end
		end
		if kit.frog then
			self.frog = kit.frog:Clone()
			self.frog.Parent = box
			self.frogOff = cf(kit.frog:GetAttribute("Offset") :: Vector3)
			self.frogSize = kit.frog.Size
		end
		for i = 1, 3 do
			self.bubbles[i] = {
				part = Fx.shape("puff", Vector3.one * 0.1, cf(0, -400, 0), self.paint.wet, box),
				t = i * 0.7,
				at = v3(0, 0, 0),
			}
		end
	end)
	return self
end
function Mud.set(self: any, done: number, busy: boolean, pair: boolean)
	self.k, self.busy, self.pair = done, busy, pair
end
function Mud.open(self: any)
	self.k = 1
	self.opened = true
end
-- never where somebody works: its feathers filled half of the picture there
local SEAT = v3(-0.6, GROUND + 0.4, -34)
function Mud.step(self: any, dt: number, frame: CFrame)
	self.t += dt
	local t: number = self.t
	Fx.move(self.still, frame)
	local want = math.floor(self.k * N + 0.001)
	local parts: { BasePart }, frames: { CFrame } = {}, {}
	for i, p in self.planks do
		if i <= want and p.k == 0 then
			p.k = 0.001
			self.kit.sound("trouble_plank_up", (frame * PILE).Position, 0.6)
		end
		local from, to = piled(N + 1 - i), lies(i)
		local pose = from
		if p.k > 0 then
			local was: number = p.k
			p.k = math.min(1.5, p.k + dt * 1.9)
			local k = Fx.ease(p.k)
			pose = from:Lerp(to, k) * ang((1 - k) * 3.1, 0, 0) + v3(0, sin(math.min(1, p.k) * pi) * 5.5, 0)
			if p.k > 1 and p.k < 1.5 then
				-- it bounces in the mud
				pose = to
					* cf(0, -sin((p.k - 1) * 2 * pi) * 0.22 * (1.5 - p.k) * 2, 0)
					* ang(0, 0, sin((p.k - 1) * 14) * 0.02)
			end
			if was < 1 and p.k >= 1 then
				self:splat(frame * to, i)
			end
		end
		table.insert(parts, p.part)
		table.insert(frames, frame * pose * p.off)
	end
	-- bubbles: grow, wait, burst
	for i, b in self.bubbles do
		b.t += dt * 0.5
		if b.t >= 1 then
			if frame.Position.Magnitude < 120 then
				self.kit.sound("trouble_bubble", frame * b.at, 0.4)
				Fx.fling(self.box, {
					n = 5,
					at = frame * (b.at + v3(0, 0.6, 0)),
					speed = { 3, 6 },
					cone = 0.7,
					size = { 0.2, 0.4 },
					color = { self.paint.wet, self.paint.light },
					life = { 0.4, 0.7 },
					fall = 22,
					shape = "drop",
				})
			end
			b.t = 0
			local a = (t * 7.3 + i * 2.1) % (2 * pi)
			local r = 0.3 + (t * 3.1 + i) % 1 * 0.45
			b.at = MID + v3(cos(a) * 14 * r, 0.3, sin(a) * 11 * r)
		end
		local s = Fx.ease(b.t * 1.4) * (1.1 + i * 0.35)
		b.part.Size = v3(s, s * 0.9, s) + Vector3.one * 0.02
		table.insert(parts, b.part)
		table.insert(frames, frame * cf(b.at))
	end
	if self.frog then
		-- on the pile's side first; then always on the newest plank, in the way
		local seat = if self.laid > 0
			then (lies(self.laid) * cf(-1.2 + (self.laid % 3) * 1.4, 0.22, 0)).Position
			else SEAT
		if self.opened then
			seat = v3(-16, GROUND + 0.5, -30)
		end
		if self.frogTo ~= seat then
			self.frogFrom, self.frogTo, self.hop = self.frogAt or seat, seat, 0
		end
		self.hop = math.min(1, self.hop + dt * 1.7)
		local h = Fx.ease(self.hop)
		local at = (self.frogFrom :: Vector3):Lerp(seat, h) + v3(0, sin(self.hop * pi) * 3.2, 0)
		self.frogAt = at
		local way = seat - (self.frogFrom :: Vector3)
		-- between the jumps it looks at the bus and blows up its throat
		local stand = if self.hop < 1 and way.Magnitude > 0.5
			then CFrame.lookAt(at, at + v3(way.X, 0, way.Z))
			else CFrame.lookAt(at, v3(2, at.Y, -16))
		local breath = 1 + sin(t * 3) * 0.03
		self.frog.Size = self.frogSize * v3(2 - breath, breath, 1) * 1.5
		table.insert(parts, self.frog)
		table.insert(frames, frame * stand * cf(self.frogOff.Position * 1.5))
	end
	if #parts > 0 then
		workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
	end
end
function Mud.splat(self: any, at: CFrame, i: number)
	self.laid = math.max(self.laid, i)
	self.kit.sound("trouble_plank_down", at.Position)
	for _, s in { -1, 1 } do
		Fx.fling(self.box, {
			n = 8,
			at = at * v3(s * 6, 0, 0),
			spread = v3(9, 0.2, 2),
			speed = { 6, 12 },
			cone = 0.55,
			size = { 0.25, 0.75 },
			color = { self.paint.wet, self.paint.light, self.paint.dark },
			life = { 0.5, 0.9 },
			fall = 30,
			shape = "drop",
		})
	end
end
function Mud.destroy(self: any)
	self.gone = true
end

return Mud
