--!strict
--!native
--[[ Mud: the brook has taken the road. Twelve planks lie in a pile at the kerb; working lays them down one after the other,
from the bus to the other side. A frog lives here since this morning and thinks the planks are for him.
  Mud.new(kit, box) -> t: set(done, busy, pair), open(), step(dt, frame), destroy() ]]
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
local DARK, WET, LIGHT = c(84, 56, 46), c(118, 80, 60), c(168, 122, 86)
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
		local r = 2.2 + i * 0.5
		local ids = { g:vert(MID + p + v3(0, 0.46, 0), Color3.new(1, 1, 1)) }
		for k = 0, 15 do
			local a = k / 16 * 2 * pi
			local w = r * (1 + noise(cos(a) + i * 4, sin(a), 2) * 0.5)
			ids[k + 2] = g:vert(MID + p + v3(cos(a) * w * 1.5, 0.44, sin(a) * w), Color3.new(1, 1, 1))
		end
		for k = 0, 15 do
			Carve.tri(g, ids[1], ids[k + 2], ids[(k + 1) % 16 + 2], Vector3.yAxis)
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
local function plank(seed: number): B
	local b = Mesh.new()
	local rng = Random.new(seed)
	local col = ({ c(204, 148, 98), c(186, 130, 90), c(222, 172, 116) })[seed % 3 + 1]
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

local kit: { [string]: MeshPart } = {}
local loading, loaded = false, false
function Mud.load()
	if loading then
		while not loaded do
			task.wait()
		end
		return
	end
	loading = true
	local b, g = field()
	b:shade({ low = 0.82, high = 1.05, grain = 0.05 })
	kit.field = b:build({ smooth = 70, name = "Mud", material = Enum.Material.SmoothPlastic, reflectance = 0.1 }) :: any
	kit.puddle = g:build({
		smooth = 70,
		name = "Puddle",
		color = c(196, 188, 206),
		reflectance = 0.55,
		material = Enum.Material.SmoothPlastic,
	}) :: any
	kit.lost = lost():build({ smooth = 50, name = "Lost" }) :: any
	for i = 1, 3 do
		kit["plank" .. i] = plank(i):build({ smooth = 20, name = "Plank" }) :: any
	end
	kit.frog = frog():build({ smooth = 60, name = "Frog" }) :: any
	loaded = true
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

function Mud.new(o: any, box: Instance): any
	local self: any = setmetatable({}, Mud)
	self.kit, self.box = o, box
	self.k, self.t, self.laid = 0, 0, 0
	self.still, self.planks, self.bubbles = Fx.group(), {}, {}
	self.hop, self.frogAt, self.frogFrom, self.frogTo = 1, nil, nil, nil
	task.spawn(function()
		Mud.load()
		Fx.load()
		if self.gone then
			return
		end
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
		end
		for i = 1, 3 do
			self.bubbles[i] = {
				part = Fx.shape("puff", Vector3.one * 0.1, cf(0, -400, 0), c(132, 92, 68), box),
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
local SEAT = v3(-6.4, GROUND + 0.4, -35)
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
				self.kit.sound("trouble_bubble", (frame * b.at).Position, 0.4)
				Fx.fling(self.box, {
					n = 5,
					at = frame * (b.at + v3(0, 0.6, 0)),
					speed = { 3, 6 },
					cone = 0.7,
					size = { 0.2, 0.4 },
					color = { WET, LIGHT },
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
			then (lies(self.laid) * cf(-5 + (self.laid % 3) * 1.6, 0.22, 0)).Position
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
		local look = if self.hop < 1 and way.Magnitude > 0.5
			then CFrame.lookAt(at, at + v3(way.X, 0, way.Z))
			else CFrame.lookAt(at, v3(2, at.Y, -16))
		local breath = 1 + sin(t * 3) * 0.03
		self.frog.Size = kit.frog.Size * v3(2 - breath, breath, 1) * 1.5
		table.insert(parts, self.frog)
		table.insert(frames, frame * look * cf(self.frogOff.Position * 1.5))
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
			color = { WET, LIGHT, DARK },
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
