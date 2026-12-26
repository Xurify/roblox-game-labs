--!strict
-- Smoke: the quiet smoke of a chimney.   Smoke.new(parent, k) -> emitter      k: how much of it, 1 = a house
local Smoke = {}

function Smoke.new(parent: Instance, k: number?): ParticleEmitter
	local e = Instance.new("ParticleEmitter")
	local q = k or 1
	e.Texture = "rbxasset://textures/particles/smoke_main.dds"
	e.Color = ColorSequence.new(Color3.fromRGB(255, 232, 206), Color3.fromRGB(206, 190, 206))
	e.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.7 * q),
		NumberSequenceKeypoint.new(0.4, 2.6 * q),
		NumberSequenceKeypoint.new(1, 5.4 * q),
	})
	e.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.12, 0.55),
		NumberSequenceKeypoint.new(1, 1),
	})
	e.Lifetime = NumberRange.new(4, 6)
	e.Rate = 2.6
	e.Speed = NumberRange.new(2.2, 3.2)
	e.SpreadAngle = Vector2.new(9, 9)
	e.Acceleration = Vector3.new(0.5, 0.25, 0.9)
	e.Rotation = NumberRange.new(0, 360)
	e.RotSpeed = NumberRange.new(-14, 14)
	e.LightEmission, e.LightInfluence = 0.1, 0.8
	e.Parent = parent
	return e
end

return Smoke
