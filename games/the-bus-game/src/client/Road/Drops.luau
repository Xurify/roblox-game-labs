--!strict
--!native
--[[ Drops: rain you can see. Streaks that shine where a lamp stands behind them, rings on water, splashes on stone, and soft
pictures of light. All pictures are painted once.
  Drops.fall(parent, at, size, rate, lean)   a flat box high up, rain falls out of it   -> ParticleEmitter
  Drops.rings(parent, at, size, rate, big)   rings that open on water             -> ParticleEmitter
  Drops.splash(parent, at, size, rate)       small crowns on the ground           -> ParticleEmitter
  Drops.picture("ring" | "streak" | "soft" | "shaft") -> Content? ]]
local Kit = script.Parent.Kit
local Paint = require(Kit.Paint)
local Carve = require(Kit.Carve)

local Drops = {}
local smooth = Paint.smooth

local PICTURES: { [string]: { any } } = {
	ring = {
		96,
		96,
		function(px: number, py: number)
			local x, y = px / 48 - 1, py / 48 - 1
			local d = math.sqrt(x * x + y * y)
			local a = math.exp(-((d - 0.82) * 17) ^ 2) + math.exp(-((d - 0.5) * 15) ^ 2) * 0.45
			return 1, 1, 1, math.min(a, 1) * (1 - smooth(0.94, 1, d))
		end,
	},
	streak = {
		128,
		32,
		function(px: number, py: number)
			-- thin: it is the number of drops that makes rain. The head of the drop is brighter than its tail
			local x, y = math.abs(py / 16 - 1), px / 128
			return 0.9, 0.95, 1, math.max(0, 1 - x * 6.5) * math.sin(y * math.pi) ^ 0.8
		end,
	},
	soft = {
		96,
		96,
		function(px: number, py: number)
			local x, y = px / 48 - 1, py / 48 - 1
			local d = 1 - math.min(1, math.sqrt(x * x + y * y))
			return 1, 1, 1, d * d * (3 - 2 * d)
		end,
	},
	-- light that falls through a window: soft at the sides and at both ends, with paler bars in it
	shaft = {
		128,
		128,
		function(px: number, py: number)
			local x, y = px / 128, math.abs(py / 64 - 1)
			local side = (1 - smooth(0.35, 1, y)) ^ 1.3
			local bars = 0.78 + 0.22 * math.sin(py / 128 * math.pi * 7) ^ 2
			local dust = 0.85 + Paint.fbm(px * 0.03, py * 0.05, 3, 3) * 0.45
			return 1, 1, 1, math.clamp(side * bars * dust * smooth(0, 0.12, x) * (1 - smooth(0.4, 1, x)), 0, 1)
		end,
	},
	splash = {
		64,
		64,
		function(px: number, py: number)
			local x, y = px / 32 - 1, 1 - py / 64
			local a = 0
			for i = -2, 2 do
				local lean = i * 0.3
				local top = 0.72 - math.abs(i) * 0.13
				local off = math.abs(x - lean * y * 1.6)
				a = math.max(a, (1 - smooth(0.02, 0.09, off)) * (1 - smooth(top - 0.2, top, y)) * smooth(0, 0.1, y))
			end
			return 0.95, 0.98, 1, a
		end,
	},
}

local made: { [string]: Content } = {}
local busy: { [string]: boolean } = {}
function Drops.picture(name: string): Content?
	while busy[name] do
		task.wait()
	end
	if not made[name] then
		busy[name] = true
		local p = PICTURES[name]
		local image = Paint.image(p[1], p[2], p[3])
		if image then
			made[name] = image
		end
		busy[name] = nil
	end
	return made[name]
end

local function emitter(parent: Instance, at: CFrame, size: Vector3, picture: string): ParticleEmitter
	local p = Carve.part(parent, size, at, Color3.new(1, 1, 1))
	p.Transparency = 1
	p.CastShadow = false
	p.Name = "Drops"
	local e = Instance.new("ParticleEmitter")
	e.Shape = Enum.ParticleEmitterShape.Box
	e.Color = ColorSequence.new(Color3.fromRGB(206, 222, 255))
	e.Parent = p
	task.spawn(function()
		local image = Drops.picture(picture)
		if image then
			(e :: any).TextureContent = image
		end
	end)
	return e
end

-- lean: how the wind pushes it, in studs for every stud it falls
function Drops.fall(parent: Instance, at: CFrame, size: Vector3, rate: number, lean: Vector3?): ParticleEmitter
	local push = lean or Vector3.zero
	local down = (push - Vector3.yAxis).Unit
	local e = emitter(parent, CFrame.fromMatrix(at.Position, down:Cross(Vector3.zAxis).Unit, -down), size, "streak")
	local fast = 82
	e.EmissionDirection = Enum.NormalId.Bottom
	e.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
	e.Orientation = Enum.ParticleOrientation.VelocityParallel
	e.Speed = NumberRange.new(fast * 0.9, fast * 1.1)
	local long = (at.Y + 1.6) / -down.Y / fast
	e.Lifetime = NumberRange.new(long * 0.92, long)
	e.SpreadAngle = Vector2.new(1, 1)
	e.Rate = rate
	e.Size = NumberSequence.new(1.1)
	e.Squash = NumberSequence.new(-1.6)
	e.Transparency = NumberSequence.new(0.42)
	e.LightEmission = 0.4
	e.LightInfluence = 0.85 -- it shines in the lamps and is hardly there in the dark
	return e
end

-- a few very large soft puffs that drift: mist between what is near and what is far
function Drops.mist(
	parent: Instance,
	at: CFrame,
	size: Vector3,
	rate: number,
	big: number,
	color: Color3
): ParticleEmitter
	local e = emitter(parent, at, size, "soft")
	e.Color = ColorSequence.new(color)
	e.Speed = NumberRange.new(0.6, 1.6)
	e.EmissionDirection = Enum.NormalId.Back
	e.SpreadAngle = Vector2.new(20, 4)
	e.Lifetime = NumberRange.new(14, 20)
	e.Rate = rate
	e.Size = NumberSequence.new(big)
	e.Squash = NumberSequence.new(-0.9)
	e.Rotation = NumberRange.new(-12, 12)
	e.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.3, 0.86),
		NumberSequenceKeypoint.new(0.7, 0.86),
		NumberSequenceKeypoint.new(1, 1),
	})
	e.LightEmission = 0.2
	e.LightInfluence = 0
	return e
end

-- the soft light round a lamp
function Drops.halo(lamp: BasePart, size: number, color: Color3, clear: number)
	local g = Instance.new("BillboardGui")
	g.Name = "Halo"
	g.Size = UDim2.fromScale(size, size)
	g.LightInfluence = 0
	g.Brightness = 1
	g.MaxDistance = 400
	g.Adornee = lamp
	local i = Instance.new("ImageLabel")
	i.BackgroundTransparency = 1
	i.Size = UDim2.fromScale(1, 1)
	i.ImageColor3 = color
	i.ImageTransparency = clear
	i.Parent = g
	g.Parent = lamp
	task.spawn(function()
		local image = Drops.picture("soft")
		if image then
			(i :: any).ImageContent = image
		end
	end)
end

function Drops.rings(parent: Instance, at: CFrame, size: Vector3, rate: number, big: number?): ParticleEmitter
	local e = emitter(parent, at, size, "ring")
	local k = big or 1
	e.EmissionDirection = Enum.NormalId.Top
	e.Orientation = Enum.ParticleOrientation.VelocityPerpendicular
	e.Speed = NumberRange.new(0.01)
	e.Lifetime = NumberRange.new(0.55, 0.85)
	e.Rate = rate
	e.SpreadAngle = Vector2.new(0, 0)
	e.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.1 * k),
		NumberSequenceKeypoint.new(0.35, 0.95 * k),
		NumberSequenceKeypoint.new(1, 1.7 * k),
	})
	e.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.35),
		NumberSequenceKeypoint.new(0.4, 0.66),
		NumberSequenceKeypoint.new(1, 1),
	})
	e.LightEmission = 0.25
	e.LightInfluence = 0.8
	return e
end

function Drops.splash(parent: Instance, at: CFrame, size: Vector3, rate: number): ParticleEmitter
	local e = emitter(parent, at, size, "splash")
	e.EmissionDirection = Enum.NormalId.Top
	e.Orientation = Enum.ParticleOrientation.FacingCameraWorldUp
	e.Speed = NumberRange.new(0.01)
	e.Lifetime = NumberRange.new(0.12, 0.2)
	e.Rate = rate
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.3), NumberSequenceKeypoint.new(1, 0.62) })
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.25), NumberSequenceKeypoint.new(1, 0.9) })
	e.LightEmission = 0.3
	e.LightInfluence = 1
	return e
end

return Drops
