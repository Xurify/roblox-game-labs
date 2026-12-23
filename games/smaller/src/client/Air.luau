--!strict
-- What makes you feel your size without a word: dust in the air that falls slower the smaller you are, and haze that
-- turns the other end of the room into the far away.
local Lighting = game:GetService("Lighting")
local Size = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared", 10).Sim.Size)
local Look = require(script.Parent.Look)

local Air = {}

function Air.new(parent: Instance)
	local box = Look.part(parent, "box", Vector3.new(60, 40, 60), CFrame.new(), Color3.new(), nil, 1)
	local e = Instance.new("ParticleEmitter")
	e.Shape = Enum.ParticleEmitterShape.Box
	e.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
	e.Rate = 26
	e.Lifetime = NumberRange.new(5, 8)
	e.Speed = NumberRange.new(0.6, 1.6)
	e.SpreadAngle = Vector2.new(180, 180)
	e.Acceleration = Vector3.new(0, -0.35, 0)
	e.LightEmission = 0.6
	e.Color = ColorSequence.new(Color3.fromRGB(255, 220, 160))
	e.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.3, 0.45),
		NumberSequenceKeypoint.new(0.7, 0.45),
		NumberSequenceKeypoint.new(1, 1),
	})
	e.Size = NumberSequence.new(0.16)
	e.Parent = box
	local haze = Instance.new("Atmosphere")
	haze.Color, haze.Decay = Color3.fromRGB(196, 130, 96), Color3.fromRGB(84, 50, 54)
	haze.Density, haze.Offset, haze.Haze, haze.Glare = 0, 0, 0, 0
	haze.Parent = Lighting
	local was = -1
	return {
		step = function(focus: Vector3, h: number)
			local down = Size.down(h)
			box.CFrame = CFrame.new(focus + Vector3.new(0, 8, 0))
			if math.abs(down - was) > 0.004 then
				was = down
				box.Size = Vector3.new(1, 0.6, 1) * (90 - 50 * down)
				e.TimeScale = 1 - 0.72 * down
				e.Rate = 26 + 30 * down
				haze.Density = 0.3 * down * down
			end
		end,
	}
end

return Air
