--!strict
--!native
--[[ Fire in the cocoa machine: the milk that boils over before, the flames out of the lid (those of the machine itself burn
inside the copper, nobody sees them), the smoke that gathers under the ceiling, and how it ends.
  right: foam. Far too much foam, and it sets like a cake with two mugs on it.
  wrong: the machine takes a deep breath and throws burnt marshmallows through the whole bus.
  kind:  a mug stands under the burning machine, black with soot, and burnt cocoa runs into it. Whoever takes it has the one drink
         every kid wants. The fire goes on: that has to be put out all the same. ]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local BusPlan = require(ReplicatedStorage.Shared.BusPlan)
local Mesh = require(script.Parent.Parent.Kit.Mesh)
local Fx = require(script.Parent.Parent.Trouble.Fx)
local Surface = require(script.Parent.Parent.Kit.Surface)

local Fire = {}
Fire.__index = Fire
local v3, v2, cf = Vector3.new, Vector2.new, CFrame.new
local c = Color3.fromRGB
local sin = math.sin

local MUG = v3(-6.4, 3.05, 20.5) -- in front of the machine, between the two places where a mug fills
local TOP = v3(BusPlan.TEA.Position.X, 6.2, 22)
local MILK, SMOKE = { c(255, 246, 228), c(244, 226, 200) }, { c(150, 138, 152), c(128, 116, 134), c(172, 158, 166) }
local foam: MeshPart?, cup: MeshPart? = nil, nil
local loading = false
function Fire.load()
	if loading then
		return
	end
	loading = true
	local b = Mesh.new()
	local rng = Random.new(5)
	-- a cake of foam over the machine: big balls below, small ones on top
	for i = 1, 26 do
		local k = i / 26
		local a = i * 2.4
		local r = (1 - k ^ 1.6) * 2
		local s = 1.9 - k * 0.9 + rng:NextNumber(-0.2, 0.3)
		b:blob(
			v3(s, s * 0.86, s),
			2,
			cf(math.cos(a) * r * 1.05, k * 2.5, math.sin(a) * r * 0.8),
			MILK[1]:Lerp(c(222, 226, 240), rng:NextNumber(0, 0.7)),
			Mesh.rough(0.07, 3, i)
		)
	end
	b:shade({ low = 0.74, high = 1.03, grain = 0.03, tint = c(170, 160, 200) })
	foam = b:build({ smooth = 70, name = "Foam" })
	-- an enamel mug that has stood too near: soot from below, burnt cocoa up to the rim and over it
	local m = Mesh.new()
	local soot, tin, rim, burnt = c(58, 44, 46), c(222, 206, 184), c(48, 92, 128), c(70, 34, 24)
	m:lathe({
		v2(0, 0),
		v2(0.38, 0),
		v2(0.41, 0.05),
		v2(0.42, 0.3),
		v2(0.43, 0.74),
		v2(0.46, 0.76),
		v2(0.46, 0.84),
		v2(0.4, 0.84),
		v2(0.38, 0.72),
		v2(0, 0.74),
	}, 24, nil, { soot, soot, soot, soot:Lerp(tin, 0.2), tin:Lerp(soot, 0.25), rim, rim, rim, burnt, burnt })
	m:tube(Mesh.curve({ v3(0.4, 0.62, 0), v3(0.68, 0.62, 0), v3(0.7, 0.3, 0), v3(0.42, 0.2, 0) }, 5), 0.06, 7, rim)
	for i, p in { v3(-0.2, 0.55, -0.37), v3(-0.1, 0.63, -0.41), v3(0.02, 0.67, -0.42) } do
		-- what has run over
		m:blob(v3(0.12, 0.34 - i * 0.04, 0.07), 1, cf(p), burnt)
	end
	cup = m:build({ smooth = 50, name = "Mug" })
end

-- it stands there from the first flame on: nobody says a word about it
local function mug(self: any)
	if cup and not self.mug then
		self.mug = Mesh.place(cup, cf(MUG) * CFrame.Angles(0, -0.5, 0), self.box)
	end
end
function Fire.new(kit: any, _d: any, box: Instance): any
	local self: any = setmetatable({}, Fire)
	self.kit, self.box = kit, box
	self.t, self.mode, self.next, self.cloud = 0, "sign", 0, {}
	task.spawn(Fire.load)
	self.high, self.flames = 0, {}
	return self
end
function Fire.sign(self: any)
	self.kit.sound("danger_fire_hiss", TOP)
end
function Fire.here(self: any)
	self.mode, self.t = "burn", 0
	mug(self)
	self.kit.sound("danger_fire_on", TOP)
	Fx.fling(self.box, {
		n = 12,
		at = TOP,
		speed = { 5, 11 },
		cone = 0.6,
		size = { 0.3, 0.7 },
		color = MILK,
		life = { 0.5, 1 },
		fall = 18,
		floor = 0,
	})
end
function Fire.right(self: any)
	if self.mug then
		self.mug:Destroy()
		self.mug = nil
	end
	self.mode, self.t = "foam", 0
	self.kit.sound("danger_fire_foam", TOP)
	if foam then
		self.cake = foam:Clone()
		self.cake.Parent = self.box
		self.cakeOff = foam:GetAttribute("Offset") :: Vector3
	end
	for _, b in { 1, 2 } do
		Fx.fling(self.box, {
			n = 22,
			at = TOP + v3(0.6, 0.2, -b),
			spread = v3(2, 1, 1),
			dir = v3(0.5, 0.8, -0.7),
			speed = { 3, 12 },
			cone = 0.7,
			size = { 0.35, 1 },
			color = MILK,
			life = { 1.4, 3 },
			fall = 13,
			drag = 0.8,
			floor = 0,
			bounce = 0,
		})
	end
end
function Fire.wrong(self: any)
	self.mode, self.t = "breath", 0
	self.kit.sound("danger_fire_breath", TOP)
end
function Fire.kind(self: any)
	if not self.mug then
		return
	end
	self.mug:Destroy()
	self.mug = nil
	self.kit.sound("danger_fire_mug", MUG)
	Fx.fling(self.box, {
		n = 8,
		at = MUG + v3(0, 0.8, 0),
		speed = { 2, 5 },
		cone = 0.6,
		size = { 0.25, 0.6 },
		color = { c(236, 210, 186), c(190, 160, 146) },
		life = { 0.6, 1.1 },
		fall = -4,
		grow = 1.8,
		clear = 0.25,
		shape = "smoke",
	})
end
function Fire.pop(self: any)
	self.kit.sound("danger_fire_pop", TOP)
	local inside = self.kit.bus and self.kit.bus.inside
	if inside and inside.hop then
		inside:hop(1.6)
	end
	Fx.fling(self.box, {
		n = 20,
		at = TOP + v3(0.6, 0.4, -0.6),
		spread = v3(1.4, 0.8, 1.4),
		dir = v3(0.35, 0.5, -1),
		speed = { 4, 17 },
		cone = 0.55,
		size = { 1, 2.3 },
		color = SMOKE,
		shape = "smoke",
		life = { 1.1, 2.2 },
		drag = 2.2,
		grow = 1.6,
	})
	self.volley = 0
end
-- where a tongue stands on the lid, how wide and how high it is at most
local TONGUES = {
	{ v3(0, -0.45, 0), 1.5, 3.7 },
	{ v3(-0.7, -0.65, -0.35), 1.2, 2.5 },
	{ v3(0.75, -0.65, -0.3), 1.25, 2.8 },
	{ v3(0.15, -0.75, -0.95), 1.05, 2 },
	{ v3(-0.3, -0.65, 0.75), 1, 2.3 },
	{ v3(1.2, -1.1, -0.95), 0.7, 1.4 },
	{ v3(-1.1, -1.1, -1), 0.66, 1.2 },
}
local function flames(self: any, dt: number, want: number)
	self.high += (want - self.high) * math.min(1, dt * (if want == 0 then 11 else 3))
	if self.high < 0.02 and want == 0 then
		for _, p in self.flames do
			p:Destroy()
		end
		table.clear(self.flames)
		return
	end
	local t = os.clock()
	for i, o in TONGUES do
		local at, wide, tall = o[1] :: Vector3, o[2] :: number, o[3] :: number
		local p = self.flames[i]
		if not p then
			p = Fx.shape("flame", Vector3.one, cf(TOP), Color3.new(1, 1, 1), self.box)
			Surface.put(p, "glow")
			self.flames[i] = p
		end
		-- each one shoots up quickly, holds, and starts again lower: that reads as fire even in a still picture
		local beat = (t * (1.5 + i * 0.17) + i * 0.37) % 1
		local k = self.high * (0.62 + 0.38 * math.min(1, beat * 3.2) * (1 - 0.5 * beat) + 0.06 * sin(t * 21 + i * 2))
		local size = v3(wide * (1.12 - 0.2 * beat), tall * k, wide * 0.8 * (1.12 - 0.2 * beat))
			* math.min(1, self.high * 2)
		p.Size = size
		p.CFrame = cf(TOP + at + v3(0, size.Y / 2, 0))
			* CFrame.Angles(sin(t * 5 + i) * 0.1, i * 1.3 + t * 0.7, sin(t * 6.3 + i * 2) * 0.13)
	end
end
function Fire.step(self: any, dt: number): boolean?
	self.t += dt
	flames(self, dt, if self.mode == "burn" then math.min(1, 0.55 + self.t * 0.06) else 0)
	self.next -= dt
	local t, mode = self.t :: number, self.mode :: string
	if mode == "sign" then
		-- the milk climbs over the edge, a little more every second
		if self.next < 0 then
			self.next = math.max(0.12, 0.5 - t * 0.09)
			Fx.fling(self.box, {
				n = 2,
				at = TOP + v3(0, 0.1, -0.7),
				spread = v3(2.2, 0.1, 0.8),
				dir = v3(0.1, 1, -0.3),
				speed = { 0.6, 1.8 },
				cone = 0.4,
				size = { 0.35, 0.8 },
				color = MILK,
				life = { 0.9, 1.7 },
				fall = 3.4,
				grow = 1.4,
				spin = 1,
			})
			Fx.fling(self.box, {
				n = 1,
				at = TOP + v3(0.4, 1, -0.4),
				dir = v3(0.2, 1, -0.3),
				speed = { 1, 2 },
				size = { 0.4, 0.8 },
				color = { c(196, 180, 172), c(176, 160, 160) },
				shape = "smoke",
				life = { 1.4, 2.4 },
				grow = 2.4,
				drag = 0.3,
			})
		end
	elseif mode == "burn" then
		-- smoke goes up, meets the ceiling and wanders forward over the heads of the kids
		if self.next < 0 then
			self.next = math.max(0.1, 0.26 - t * 0.012)
			Fx.fling(self.box, {
				n = 1,
				at = TOP + v3(0.5, 0.8, -0.4),
				spread = v3(1, 0.2, 1),
				speed = { 5, 7 },
				cone = 0.14,
				size = { 0.7, 1.2 },
				color = SMOKE,
				shape = "smoke",
				life = { 0.9, 1.2 },
				drag = 0.6,
				grow = 2,
			})
			Fx.fling(self.box, {
				n = 2,
				at = TOP + v3(0, 1.4, -0.3),
				spread = v3(1.4, 0.6, 1),
				speed = { 3, 9 },
				cone = 0.5,
				size = { 0.07, 0.15 },
				color = { c(196, 120, 48), c(200, 150, 70) },
				material = Enum.Material.Neon,
				shape = "drop",
				life = { 0.4, 0.9 },
				fall = 5,
			})
			local far = math.min(26, t * 2.6)
			Fx.fling(self.box, {
				n = 1,
				at = v3(-2 + sin(t * 5) * 4.4, 11.2, 21 - math.random() * far),
				spread = v3(3, 0.5, 2),
				dir = v3(0, 0.1, -1),
				speed = { 1, 2.6 },
				cone = 0.3,
				size = { 1.2, 2.2 },
				flat = v3(1.3, 0.6, 1.3),
				color = SMOKE,
				shape = "smoke",
				life = { 1.6, 2.6 },
				grow = 1.4,
				spin = 0.5,
			})
		end
	elseif mode == "foam" then
		if self.cake then
			-- swells up like dough, stands, sinks down
			local k = Fx.over(t / 0.55, 2.2)
			local sink = Fx.ease((t - 4.5) / 3)
			local wob = sin(t * 9) * 0.05 * math.exp(-t)
			local size = (foam :: MeshPart).Size
				* v3(k + sink * 0.35 + wob, math.max(0.03, k * (1 - sink) - wob), k + sink * 0.35 + wob)
			self.cake.Size = size
			self.cake.CFrame = cf(TOP.X + 0.2, TOP.Y - 1.2, TOP.Z - 0.7)
				* cf(self.cakeOff * (size / (foam :: MeshPart).Size))
		end
		return t > 7.6
	elseif mode == "breath" then
		-- half a second of nothing. That is the joke
		if t > 0.65 and not self.volley then
			self:pop()
		end
		if self.volley and self.volley < 7 and t > 0.65 + self.volley * 0.13 then
			self.volley += 1
			self.kit.sound("danger_marshmallow", TOP, 0.6)
			Fx.fling(self.box, {
				n = 3,
				at = TOP + v3(0.8, 0.6, -0.8),
				spread = v3(0.8, 0.3, 0.6),
				dir = v3(0.42, 0.72, -1),
				speed = { 12, 27 },
				cone = 0.3,
				size = { 0.62, 0.86 },
				color = { c(196, 134, 78), c(240, 214, 170), c(120, 78, 54), c(250, 236, 212) },
				life = { 4, 6 },
				fall = 26,
				floor = 0,
				bounce = 0.52,
				shape = "marsh",
				spin = 8,
			})
		end
		return t > 7.5
	end
	return false
end
function Fire.destroy(_: any) end

return Fire
