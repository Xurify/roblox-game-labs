--!strict
-- Stand-in for src/client/Storm: a dark wall behind the bus that comes nearer when the lead shrinks, and greener light.
local Lighting = game:GetService("Lighting")
local Make = require(script.Parent.Make)
local Storm = {}
Storm.__index = Storm
function Storm.new(kit: any): any
	local self: any = setmetatable({}, Storm)
	self.wall =
		Make.part(kit.parent, Vector3.new(700, 260, 4), CFrame.new(0, 100, 400), "2C3A38", { Transparency = 0.1 })
	self.far, self.shown, self.k, self.kShown, self.inside = 75, 75, 0, 0, 0
	self.tone = Instance.new("ColorCorrectionEffect")
	self.tone.Parent = Lighting
	return self
end
function Storm.lead(self: any, seconds: number)
	self.far = seconds
end
function Storm.wave(self: any, k: number)
	self.k = k
end
function Storm.caught(self: any, k: number)
	self.inside = k
end
function Storm.bridge(_: any, _: number?) end
function Storm.strike(_: any, _: Vector3?) end
function Storm.step(self: any, dt: number)
	self.shown += (self.far - self.shown) * math.min(1, dt)
	self.kShown += (math.max(self.k, self.inside) - self.kShown) * math.min(1, dt * 0.8)
	self.wall.CFrame = CFrame.new(0, 100, 40 + math.max(self.shown, 0) * 6)
	self.tone.TintColor = Color3.new(1, 1, 1):Lerp(Color3.fromHex("A9C8B4"), self.kShown)
	self.tone.Brightness = -0.08 * self.kShown
end
return Storm
