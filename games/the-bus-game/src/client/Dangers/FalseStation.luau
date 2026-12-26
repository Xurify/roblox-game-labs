--!strict
--[[ The station that is none: it looks like every petrol station, but the price is in socks and the hose wags. Stay left.
  right: it puts its lamps out, one after the other, offended.
  wrong: the hose comes over and licks the windscreen. ]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Words = require(ReplicatedStorage.Shared.Words) :: any
local Surface = require(script.Parent.Parent.Kit.Surface)
local Station = (require :: any)(script.Parent.Parent.Station)
local Fx = require(script.Parent.Parent.Trouble.Fx)

local It = {}
It.__index = It
local v3, cf, ang = Vector3.new, CFrame.new, CFrame.Angles
local sin = math.sin
local OFF = Color3.fromRGB(62, 56, 78)

function It.new(kit: any, d: any, box: Instance): any
	local self: any = setmetatable({}, It)
	self.kit, self.box, self.dist = kit, box, d.dist or Fx.dist(kit) + 600
	self.t, self.mode, self.dark = 0, "wait", 0
	if kit.road and kit.road.halt then
		pcall(kit.road.halt, kit.road, self.dist, "far")
	end
	return self
end
function It.sign(self: any)
	self.kit.sound("danger_falsestation", v3(16, 8, -90))
	task.spawn(function()
		Station.load()
		if self.gone then
			return
		end
		local st = Station.new(self.kit)
		st.model.Parent = self.box
		self.rest = st.rest
		self.lights = {}
		for _, x in st.model:GetDescendants() do
			if x:IsA("TextLabel") then
				x.Text = Words.get("dng_stn_price")
			elseif x:IsA("PointLight") then
				-- the wrong colour: a little too green
				x.Color = x.Color:Lerp(Color3.fromRGB(170, 236, 160), 0.45)
				table.insert(self.lights, x)
			elseif x:IsA("BasePart") and x.Material == Enum.Material.Neon then
				table.insert(self.lights, x)
			end
		end
		self.st = st
	end)
end
function It.here(self: any)
	self.mode = "wait"
end
function It.right(self: any)
	self.mode, self.t = "off", 0
	self.kit.sound("danger_station_off", v3(16, 8, -10))
end
function It.wrong(self: any)
	self.mode, self.t = "lick", 0
	self.kit.sound("danger_station_lick", v3(2, 7, -22))
end
function It.lick(self: any, t: number, dt: number)
	-- once across the glass, from right to left
	if not self.tongue then
		local parts = {}
		for i = 1, 16 do
			parts[i] =
				Fx.shape("drop", Vector3.one * (0.8 - i * 0.016), cf(0, -400, 0), Color3.fromRGB(94, 78, 104), self.box)
		end
		local tip = Fx.shape("drop", v3(1.7, 1, 1.2), cf(0, -400, 0), Color3.fromRGB(226, 118, 118), self.box)
		self.tongue, self.tip = parts, tip
	end
	local k = Fx.ease((t - 0.3) / 1.2)
	local out = Fx.ease(t / 0.3) * (1 - Fx.ease((t - 1.6) / 0.5))
	local to = v3(16, 3, -24):Lerp(v3(5.4 - 10.8 * k, 7.2 + sin(k * math.pi) * 1.4, -21.4), out)
	local from = v3(18, 2, -26)
	for i, p in self.tongue do
		local q = i / #self.tongue
		p.CFrame = cf(from:Lerp(to, q) + v3(0, sin(q * math.pi) * 2.6, -sin(q * math.pi) * 1.5))
	end
	self.tip.CFrame = cf(to)
	self.wet = (self.wet or 0) - dt
	if out > 0.9 and k < 1 and self.wet < 0 then
		self.wet = 0.05
		Fx.fling(self.box, {
			n = 2,
			at = to + v3(0, 0, 0.5),
			spread = v3(0.4, 0.6, 0),
			speed = { 0, 0.6 },
			cone = 1,
			size = { 0.14, 0.34 },
			color = { Color3.fromRGB(204, 226, 226), Color3.fromRGB(176, 206, 212) },
			life = { 1.4, 2.4 },
			fall = 1.4,
			shape = "drop",
		})
	end
end
function It.step(self: any, dt: number): boolean?
	self.t += dt
	local t, mode = self.t, self.mode :: string
	local st = self.st
	if not st then
		return mode ~= "wait" and t > 6
	end
	local at = Fx.frame(self.kit, self.dist)
	st.model:PivotTo(at)
	-- the hose wags like a tail
	st.rest = self.rest * ang(0.2 * sin(t * 5), 0.55 * sin(t * 7), 0)
	if mode == "off" then
		self.dark = math.clamp((t - 0.1) / 1.3, 0, 1)
	end
	st:step(dt)
	local n = math.floor(self.dark * #self.lights)
	for i = 1, n do
		local x = self.lights[i]
		if x:IsA("PointLight") then
			x.Brightness = 0
		else
			x.Color = OFF
			Surface.put(x, "plain")
		end
	end
	if mode == "lick" then
		It.lick(self, t, dt)
	end
	return mode ~= "wait" and (at.Position.Z > 150 or t > 9)
end
function It.destroy(self: any)
	self.gone = true
	if self.st then
		self.st:destroy()
	end
end

return It
