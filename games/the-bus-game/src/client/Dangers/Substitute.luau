--!strict
--[[ The Substitute: a very tall heron in a cardigan walks down the aisle, because a class without a teacher is no class. Stand
still, and nobody honks.
  right: at the back she nods twice and is gone in a cloud of chalk.
  wrong: the long neck turns round to you. She writes that down. Then she is gone as well. ]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Tune = require(ReplicatedStorage.Shared.Sim.Tune)
local Fx = require(script.Parent.Parent.Trouble.Fx)
local Pieces = require(script.Parent.Pieces)

local Her = {}
Her.__index = Her
local v3, cf, ang = Vector3.new, CFrame.new, CFrame.Angles
local sin, pi = math.sin, math.pi

function Her.new(kit: any, _: any, box: Instance): any
	local self: any = setmetatable({}, Her)
	self.kit, self.box = kit, box
	self.t, self.mode, self.z, self.feet = 0, "near", Tune.SUB_START, 0
	self.look, self.low = 0, 0
	return self
end
local function chalk(self: any, at: Vector3, n: number)
	Fx.fling(self.box, {
		n = n,
		at = at,
		spread = v3(1.2, 3.4, 1),
		speed = { 1, 5 },
		cone = 3,
		size = { 0.9, 2.1 },
		color = { Color3.fromRGB(250, 246, 236), Color3.fromRGB(232, 226, 220) },
		life = { 0.8, 1.6 },
		drag = 2,
		fall = -0.6,
		grow = 1.7,
		clear = 0.28,
		shape = "smoke",
	})
end
function Her.sign(self: any)
	self.kit.sound("danger_substitute", v3(0, 6, Tune.SUB_START - 2))
	Fx.blink(self.kit, 0.4)
	task.spawn(function()
		Pieces.load({ "Heron", "HeronFoot", "HeronNeck", "HeronHead" })
		if self.gone then
			return
		end
		self.body = Pieces.put("Heron", self.box)
		self.legs = { Pieces.put("HeronFoot", self.box), Pieces.put("HeronFoot", self.box) }
		self.head = Pieces.put("HeronHead", self.box)
		self.neck = Pieces.put("HeronNeck", self.box)
	end)
end
function Her.here(self: any)
	self.mode, self.t = "here", 0
	chalk(self, v3(0, 5, Tune.SUB_START), 16)
	self.kit.sound("danger_sub_in", v3(0, 5, Tune.SUB_START))
end
function Her.right(self: any)
	self.mode, self.t = "nod", 0
	self.kit.sound("danger_sub_nod", v3(0, 8, self.z))
end
function Her.wrong(self: any)
	self.mode, self.t = "turn", 0
	self.kit.sound("danger_sub_turn", v3(0, 8, self.z))
end
function Her.step(self: any, dt: number): boolean?
	self.t += dt
	local t, mode = self.t, self.mode :: string
	if mode == "near" or not self.body then
		return mode ~= "near" and mode ~= "here" and t > 4
	end
	local nod, back = 0, 0
	if mode == "here" then
		local k = math.clamp(t / Tune.SUB_WALK, 0, 1)
		local last = self.z
		self.z = Tune.SUB_START + (Tune.SUB_END - Tune.SUB_START) * k
		self.feet += math.abs(self.z - last) * 1.5
		-- she looks at every bench, left, right, left
		local to = sin(t * 1.5) * 1.05
		self.look += (to - self.look) * math.min(1, dt * 5)
		self.low += (0.5 + 0.5 * sin(t * 3 + 1) - self.low) * math.min(1, dt * 3)
		local step = self.feet // pi
		if step ~= self.stepped then
			self.stepped = step
			self.kit.sound("danger_sub_step", v3(0, 0.4, self.z))
		end
	elseif mode == "nod" then
		self.look *= math.max(0, 1 - dt * 6)
		nod = math.abs(sin(math.clamp(t, 0, 1.5) / 1.5 * pi * 2)) * 0.5
	else
		-- to whoever sees this
		local cam = workspace.CurrentCamera
		if cam then
			local d = cam.CFrame.Position - v3(0, 9, self.z)
			local to = math.atan2(-d.X, d.Z)
			self.look += (to - self.look) * math.min(1, dt * 4)
			back = Fx.ease(t / 0.6)
			nod = Fx.ease((t - 1.1) / 0.3) * 0.35
		end
	end
	local over = if mode == "nod" then 1.9 else 3
	if mode ~= "here" and t > over then
		if not self.puffed then
			self.puffed = true
			chalk(self, v3(0, 5, self.z), 20)
			self.kit.sound("danger_sub_out", v3(0, 5, self.z))
		end
		if t > over + 0.16 then
			return true
		end
	end
	-- she walks to the back of the bus: her front is +Z
	local bob = math.abs(sin(self.feet)) * 0.1
	local at = cf(0, bob, self.z) * ang(0, pi, 0)
	Pieces.move(self.body, at * ang(0, sin(self.feet) * 0.04, sin(self.feet) * 0.025))
	for i, leg in self.legs do
		local a = self.feet + (if i == 1 then 0 else pi)
		Pieces.move(leg, at * cf(if i == 1 then -0.5 else 0.5, math.max(0, sin(a)) * 0.26 - bob, -math.cos(a) * 0.5))
	end
	-- the neck turns in the scarf and bows down to the kids. The head stays level, as it does with birds
	local bow = 0.05 + self.low * 0.26 - back * 0.2
	local neck = cf((at * cf(0, 6.1, 0)).Position) * ang(0, self.look + pi, 0) * ang(-bow, 0, 0)
	Pieces.move(self.neck, neck)
	Pieces.move(
		self.head,
		neck * cf(0, 2.86, -1.34) * ang(bow - 0.16 - nod, 0, if mode == "turn" then 0.2 * back else 0)
	)
	return false
end
function Her.destroy(self: any)
	self.gone = true
end

return Her
