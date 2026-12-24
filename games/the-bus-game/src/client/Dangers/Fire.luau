--!strict
--!native
--[[ Fire in the cocoa machine. The flames on it belong to the machine (Bus/Inside); this is the milk that boils over before,
the smoke that gathers under the ceiling, and how it ends.
  right: foam. Far too much foam, and it sets like a cake with two mugs on it.
  wrong: the machine takes a deep breath and throws burnt marshmallows through the whole bus.
  kind:  a mug held under it first (docs/what-connects.md, 3). kind() lets the last flame blow itself out over the mug. ]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local BusPlan = require(ReplicatedStorage.Shared.BusPlan)
local Mesh = require(script.Parent.Parent.Kit.Mesh)
local Fx = require(script.Parent.Parent.Trouble.Fx)

local Fire = {}
Fire.__index = Fire
local v3, cf = Vector3.new, CFrame.new
local c = Color3.fromRGB
local sin = math.sin

local TOP = v3(BusPlan.TEA.Position.X, 6.2, 22)
local MILK, SMOKE = { c(255, 246, 228), c(244, 226, 200) }, { c(120, 106, 116), c(96, 84, 98), c(146, 130, 134) }
local foam: MeshPart? = nil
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
end

function Fire.new(kit: any, _d: any, box: Instance): any
	local self: any = setmetatable({}, Fire)
	self.kit, self.box = kit, box
	self.t, self.mode, self.next, self.cloud = 0, "sign", 0, {}
	task.spawn(Fire.load)
	return self
end
function Fire.sign(self: any)
	self.kit.sound("danger_fire_hiss", TOP)
end
function Fire.here(self: any)
	self.mode, self.t = "burn", 0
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
	self.mode, self.t = "kind", 0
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
		life = { 1.1, 2.2 },
		drag = 2.2,
		grow = 1.6,
	})
	self.volley = 0
end
function Fire.step(self: any, dt: number): boolean?
	self.t += dt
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
				color = { c(178, 160, 150), c(156, 138, 136) },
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
				life = { 0.9, 1.2 },
				drag = 0.6,
				grow = 2,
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
	elseif mode == "kind" then
		return t > 3
	end
	return false
end
function Fire.destroy(_: any) end

return Fire
