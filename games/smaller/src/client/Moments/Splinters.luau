--!strict
-- What the camera squeezes past in the wall behind the little door: broken wood on every side, a shred of wool, and dust
-- that the draught out of the hall blows towards the town.
--   local s = Splinters.new(root)     s.step(camera)   once a frame: the dust only blows while somebody is in there
local Look = require(script.Parent.Parent.Look)

local Splinters = {}
local v3, cf, ang = Vector3.new, CFrame.new, CFrame.Angles
local WOOD = { Color3.fromRGB(206, 160, 108), Color3.fromRGB(176, 128, 84), Color3.fromRGB(226, 186, 134) }

function Splinters.new(root: Instance)
	local f = Instance.new("Folder")
	f.Name = "Splinters"
	f.Parent = root
	local r = Random.new(7)
	-- a sliver: two wedges back to back, so that it runs out into a point. foot = where it broke off, to = its tip
	local function sliver(foot: Vector3, to: Vector3, thick: number, n: number)
		local long = (to - foot).Magnitude
		local at = CFrame.lookAt(foot, to) * ang(0, 0, r:NextNumber(-0.7, 0.7))
		local c = WOOD[n % 3 + 1]
		local one = Look.part(
			f,
			"wedge",
			v3(thick * 0.55, thick, long),
			at * cf(0, thick / 2, -long / 2) * ang(0, math.pi, 0),
			c,
			Enum.Material.Wood
		)
		local two = Look.part(
			f,
			"wedge",
			v3(thick * 0.55, thick * 0.6, long * 0.82),
			at * cf(0, -thick * 0.3, -long * 0.41) * ang(0, math.pi, 0) * ang(0, 0, math.pi),
			c:Lerp(Color3.fromRGB(110, 74, 48), 0.35),
			Enum.Material.Wood
		)
		one.CastShadow, two.CastShadow = true, false
	end
	-- the way through is at the middle, 1.6 high. Nothing comes nearer to it than half a stud
	local n = 0
	for x = 449, 470, 0.85 do
		for _, side in { -1, 1 } do
			n += 1
			local deep = r:NextNumber(0.75, 1.75)
			local y = r:NextNumber(0.1, 2.5)
			local foot = v3(x + r:NextNumber(-0.4, 0.4), y, 150 + side * 3.3)
			sliver(
				foot,
				foot + v3(r:NextNumber(0.5, 1.7), r:NextNumber(-0.35, 0.35), -side * deep),
				r:NextNumber(0.12, 0.3),
				n
			)
		end
		if n % 4 ~= 0 then
			local foot = v3(x, 2.85, 150 + r:NextNumber(-2.2, 2.2))
			sliver(
				foot,
				foot + v3(r:NextNumber(0.3, 1), -r:NextNumber(0.35, 0.75), r:NextNumber(-0.2, 0.2)),
				r:NextNumber(0.1, 0.22),
				n
			)
		end
	end
	-- wool that got caught on the way
	for i, at in { v3(453.4, 1.1, 148.5), v3(461.2, 2.1, 151.6), v3(466.3, 0.9, 148.6) } do
		for k = 1, 4 do
			local p = Look.part(
				f,
				"egg",
				v3(0.42 - k * 0.05, 0.05, 0.05),
				cf(at + v3(k * 0.05, -k * 0.05, k * 0.03)) * ang(k, k * 0.8, k * 1.7),
				if i == 2 then Color3.fromRGB(96, 140, 150) else Color3.fromRGB(196, 72, 66),
				Enum.Material.Fabric
			)
			p.CastShadow = false
		end
	end
	local box = Look.part(f, "box", v3(24, 2.4, 5), cf(460, 1.4, 150), Color3.new(), nil, 1)
	local dust = Instance.new("ParticleEmitter")
	dust.Shape = Enum.ParticleEmitterShape.Box
	dust.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
	dust.EmissionDirection = Enum.NormalId.Right
	dust.Speed = NumberRange.new(1.2, 4)
	dust.SpreadAngle = Vector2.new(24, 24)
	dust.Lifetime = NumberRange.new(1.4, 2.4)
	dust.Rate = 90
	dust.Size = NumberSequence.new(0.07)
	dust.LightEmission = 0.5
	dust.LightInfluence = 0.6
	dust.Color = ColorSequence.new(Color3.fromRGB(255, 226, 178))
	dust.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.25, 0.35),
		NumberSequenceKeypoint.new(0.7, 0.5),
		NumberSequenceKeypoint.new(1, 1),
	})
	dust.Enabled = false
	dust.Parent = box
	return {
		step = function(at: Vector3)
			local on = at.X > 400 and at.X < 482 and at.Y < 14
			if dust.Enabled ~= on then
				dust.Enabled = on
			end
		end,
	}
end
return Splinters
