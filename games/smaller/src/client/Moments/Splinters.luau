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
	-- one sliver runs out into a point. foot = where it broke off, way = where it points
	local function sliver(foot: Vector3, way: Vector3, long: number, thick: number, n: number)
		local p = Look.part(
			f,
			"box",
			v3(thick * 0.5, long, thick),
			-- its own y looks along the way
			CFrame.lookAt(foot, foot + way)
				* ang(-math.pi / 2, 0, 0)
				* cf(0, long / 2, 0)
				* ang(0, r:NextNumber(0, 6), 0),
			WOOD[n % 3 + 1]:Lerp(Color3.fromRGB(120, 82, 54), r:NextNumber(0, 0.5)),
			Enum.Material.Wood
		)
		p.Shape = Enum.PartType.CornerWedge
		p.CastShadow = thick > 0.12
	end
	-- the boards they broke off: a low lid all the way, and both sides up to where the planks of the house begin
	local function board(size: Vector3, at: CFrame)
		local c = Color3.fromRGB(126, 88, 62):Lerp(Color3.new(), r:NextNumber(0.1, 0.4))
		local p = Look.part(f, "box", size, at, c, Enum.Material.Wood)
		p.CastShadow = false
	end
	for i = 0, 11 do
		local x = 451.4 + i * 1.62
		board(v3(1.5, 0.4, 7), cf(x, 3.92 + r:NextNumber(0, 0.12), 150) * ang(r:NextNumber(-0.02, 0.02), 0, 0))
	end
	for _, side in { 1, -1 } do
		for i = 0, 1 do
			board(v3(6.4, 1.85, 0.5), cf(453, 0.9 + i * 1.93, 150 + side * 3.3) * ang(0, r:NextNumber(-0.02, 0.02), 0))
		end
	end
	-- the way through is in the middle, 1.6 high. Nothing comes nearer to it than one stud
	local n = 0
	-- a board broke here: a bunch of slivers from one crack, the longest in the middle
	local function crack(at: Vector3, out: Vector3, long: number)
		local along = v3(0, 1, 0):Cross(out).Unit
		for i = -4, 4 do
			n += 1
			local k = 1 - math.abs(i) * 0.16
			sliver(
				at + v3(0, i * 0.1, 0) + along * r:NextNumber(-0.12, 0.12) - out * 0.12,
				(out + v3(0.45, i * 0.1 + r:NextNumber(-0.12, 0.12), 0)).Unit,
				long * k * r:NextNumber(0.6, 1.15),
				r:NextNumber(0.1, 0.26),
				n
			)
		end
	end
	for i, x in { 451.6, 453.2, 456.2, 458.4, 461.6, 464.2, 467, 469.6 } do
		local side = if i % 2 == 0 then 1 else -1
		crack(v3(x, r:NextNumber(0.5, 2.1), 150 + side * 3), v3(0, 0, -side), r:NextNumber(1.2, 1.9))
		crack(v3(x + 0.9, r:NextNumber(0.3, 2.3), 150 - side * 3), v3(0, 0, side), r:NextNumber(0.8, 1.5))
		-- and thin ones that hang from above
		for _ = 1, 5 do
			n += 1
			sliver(
				v3(x + r:NextNumber(-1, 1), 3.74, 150 + (if n % 2 == 0 then 1 else -1) * r:NextNumber(0.75, 2.6)),
				v3(r:NextNumber(0.1, 0.8), -1, r:NextNumber(-0.3, 0.3)).Unit,
				r:NextNumber(0.4, 1.25),
				r:NextNumber(0.08, 0.17),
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
