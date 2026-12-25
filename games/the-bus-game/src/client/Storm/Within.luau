--!strict
--!native
--[[ Within: inside the bear on trip 20 (docs/decisions-storm.md). It is afraid of the dark and has collected lamps: they hang all
around in the light cloud. When the second bus is mended and the crew has decided, one more goes up to it, and it falls asleep.

  Within.new(box) -> w      w:step(dt, k, given)   k = how far we are inside, given = its own lamp goes up      w:remove()
  w.asleep   0 to 1 ]]
local Fx = require(script.Parent.Parent.Trouble.Fx)
local Clouds = require(script.Parent.Clouds)

local Within = {}
Within.__index = Within
local v3, cf = Vector3.new, CFrame.new
local c = Color3.fromRGB
local sin, cos, clamp = math.sin, math.cos, math.clamp

local LAMPS = 11
local FROM, TO = v3(-13, 5, -14), v3(-64, 62, -186) -- from our door side up between its eyes
local RISES = 9 -- seconds

local function lamp(box: Instance, size: number): any
	local glass = Fx.part(box, v3(1.5, 1.9, 1.5) * size, cf(0, -900, 0), c(255, 206, 122), Enum.Material.Neon)
	glass.Shape = Enum.PartType.Ball
	local cap = Fx.part(box, v3(1.1, 0.3, 1.1) * size, cf(0, -900, 0), c(58, 92, 96))
	local foot = Fx.part(box, v3(0.9, 0.25, 0.9) * size, cf(0, -900, 0), c(58, 92, 96))
	local g = Instance.new("BillboardGui")
	g.Size, g.LightInfluence, g.MaxDistance, g.Adornee = UDim2.fromScale(11 * size, 11 * size), 0, 1500, glass
	local picture = Clouds.glow()
	local glow = Instance.new("ImageLabel")
	glow.BackgroundTransparency, glow.ImageTransparency, glow.Size = 1, 1, UDim2.fromScale(1, 1)
	glow.ImageColor3 = c(255, 190, 104)
	if picture then
		glow.ImageContent = picture
	else
		glow.Visible = false
	end
	glow.Parent = g
	g.Parent = glass
	return { size = size, glass = glass, cap = cap, foot = foot, glow = glow }
end
local function put(l: any, at: CFrame, k: number)
	local h: number = l.size
	l.glass.CFrame, l.cap.CFrame, l.foot.CFrame = at, at * cf(0, 0.95 * h, 0), at * cf(0, -0.92 * h, 0)
	for _, p in { l.glass, l.cap, l.foot } do
		p.Transparency = 1 - k
	end
	l.glow.ImageTransparency = 1 - k * 0.7
end

function Within.new(box: Instance): any
	local folder = Instance.new("Folder")
	folder.Name = "Within"
	folder.Parent = box
	local self: any = setmetatable({ box = folder, t = 0, asleep = 0, up = 0, lamps = {} }, Within)
	for i = 1, LAMPS do
		self.lamps[i] = lamp(folder, 1.2 + (i * 0.618 % 1) * 1.4)
	end
	return self
end

function Within.step(self: any, dt: number, k: number, given: boolean)
	self.t += dt
	local t: number = self.t
	for i, l in self.lamps do
		local a = i / LAMPS * 2 * math.pi + t * 0.02
		local r = 58 + (i * 0.382 % 1) * 80
		put(
			l,
			cf(sin(a) * r, 24 + (i * 0.73 % 1) * 44 + sin(t * 0.5 + i * 2) * 2, cos(a) * r)
				* CFrame.Angles(0, a, sin(t * 0.7 + i) * 0.12),
			clamp(k * 2 - 1, 0, 1)
		)
	end
	if given then
		self.own = self.own or lamp(self.box, 1.7)
		self.up = math.min(1, self.up + dt / RISES)
		local u: number = self.up
		local soft = u * u * (3 - 2 * u)
		local at = FROM:Lerp(TO, soft) + v3(sin(u * 9) * 5 * (1 - u), sin(t * 0.6) * 1.5, 0)
		put(self.own, cf(at) * CFrame.Angles(0, t * 0.3, sin(t * 0.9) * 0.1), k)
		if u >= 1 then
			self.asleep = math.min(1, self.asleep + dt / 6)
		end
	end
end

function Within.remove(self: any)
	self.box:Destroy()
end

return Within
