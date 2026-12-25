--!strict
--[[ The Big Eye: it gets quiet, and something very large swims beside the bus and would like to know what is in there. Draw the
curtains on its side.
  right: it waits a moment, shuts its eye and sinks away.
  wrong: it stays and looks, from window to window. Nobody can do anything while somebody looks like that. ]]
local Fx = require(script.Parent.Parent.Trouble.Fx)
local Pieces = require(script.Parent.Pieces)

local It = {}
It.__index = It
local v3, cf, ang = Vector3.new, CFrame.new, CFrame.Angles
local sin = math.sin

function It.new(kit: any, d: any, box: Instance): any
	local self: any = setmetatable({}, It)
	self.kit, self.box, self.side = kit, box, d.side or -1
	self.t, self.mode, self.out, self.z, self.shut, self.blink = 0, "near", 1, 14, 1, 1.4
	self.home = if d.at then d.at.Z else 4
	self.gaze = Vector3.zero
	return self
end
function It.sign(self: any)
	self.kit.sound("danger_eye", v3(self.side * 30, 6, 10))
	task.spawn(function()
		Pieces.load({ "Flank", "Iris", "Pupil", "Lid" })
		if self.gone then
			return
		end
		local lamp = Fx.part(self.box, Vector3.one * 0.1, cf(0, -400, 0), Color3.new(1, 1, 1))
		lamp.Transparency = 1
		local light = Instance.new("PointLight")
		light.Color, light.Range, light.Brightness, light.Shadows = Color3.fromRGB(255, 226, 176), 15, 1.5, false
		light.Parent = lamp
		self.lamp = lamp
		self.flank = Pieces.put("Flank", self.box)
		self.iris = Pieces.put("Iris", self.box)
		self.pupil = Pieces.put("Pupil", self.box)
		self.lids = { Pieces.put("Lid", self.box), Pieces.put("Lid", self.box) }
	end)
end
function It.here(self: any)
	self.mode, self.t = "here", 0
end
function It.right(self: any)
	self.mode, self.t = "leave", 0
	self.kit.sound("danger_eye_off", v3(self.side * 16, 6, self.z))
end
function It.wrong(self: any)
	self.mode, self.t = "stay", 0
	self.kit.sound("danger_eye_look", v3(self.side * 14, 6, self.z))
end
function It.step(self: any, dt: number): boolean?
	self.t += dt
	local t, mode = self.t, self.mode :: string
	if not self.flank then
		return mode ~= "near" and mode ~= "here" and t > 8
	end
	local now = os.clock()
	local open = 1
	if mode == "near" then
		-- first the hill comes, with its eye shut
		self.out = 1 - Fx.ease(t / 4.6)
		open = 0
	elseif mode == "here" or mode == "stay" then
		self.out *= math.max(0, 1 - dt * 3)
		open = Fx.ease(t / 1.1)
		if mode == "stay" and t > 6.5 then
			self.mode, self.t = "leave", 0
		end
	else
		open = 1 - Fx.ease((t - 0.8) / 0.9)
		self.out = Fx.ease((t - 1.6) / 3.4)
	end
	self.blink -= dt
	if self.blink < 0 then
		self.blink = 2.6 + (sin(now * 9) + 1) * 1.2
	end
	if self.blink < 0.36 then
		open *= math.abs(self.blink / 0.18 - 1)
	end
	self.shut += (1 - open - self.shut) * math.min(1, dt * 14)
	-- it slides from window to window
	local to = self.home + sin(now * (if mode == "stay" then 0.9 else 0.5)) * (if mode == "near" then 0 else 5.4)
	self.z += (to - self.z) * math.min(1, dt * 1.6)
	-- its own frame: -X is where the bus is
	local base = cf(self.side * (12.6 + self.out * 34), 6.4 - self.out * 16 + sin(now * 0.8) * 0.25, self.z)
		* ang(0, if self.side > 0 then 0 else math.pi, 0)
	Pieces.move(self.flank, base * cf(0.6, 0, 0))
	-- a ball that sits deep in the hill: its middle
	base *= cf(1.2, 0, 0)
	Pieces.move(self.iris, base)
	local cam = workspace.CurrentCamera
	if cam then
		local d = base:PointToObjectSpace(cam.CFrame.Position)
		local way = if d.Magnitude > 0.1 then d.Unit else -Vector3.xAxis
		self.gaze = self.gaze:Lerp(v3(0, way.Y, way.Z) * 0.72, math.min(1, dt * 5))
	end
	Pieces.move(self.pupil, base * ang(0, self.gaze.Z * 0.55, -self.gaze.Y * 0.55) * cf(-1.68, 0, 0))
	-- sleepy: the upper one never goes up all the way
	local up = 1 - self.shut
	Pieces.move(self.lids[1], base * ang(0, 0, 0.04 - up * 0.62))
	Pieces.move(self.lids[2], base * ang(math.pi, 0, 0) * ang(0, 0, 0.04 - up * 0.8))
	-- the light of the bus on it: out there it is dark
	self.lamp.CFrame = base * cf(-5.7, 1.5, 0)
	return mode == "leave" and t > 5.2
end
function It.destroy(self: any)
	self.gone = true
end

return It
