--!strict
-- Weather: rain, low mist or dust around the bus, never inside it. Four flat boxes stand around the bus and let it fall.
local Types = require(script.Parent.Types)
local Paint = require(script.Parent.Kit.Paint)
local Quality = require(script.Parent.Parent.Quality)

local Weather = {}
Weather.__index = Weather

type Box = { part: Part, emitter: ParticleEmitter, share: number }
export type Weather = typeof(setmetatable(
	{} :: {
		rain: { Box },
		mist: { Box },
		milk: { Box },
		now: Types.Weather,
		tilt: number,
		covered: boolean,
		soft: number,
	},
	Weather
))

local BOXES = {
	{ Vector3.new(34, 0.2, 60), Vector3.new(-26, 27, -2), 1 },
	{ Vector3.new(34, 0.2, 60), Vector3.new(26, 27, -2), 1 },
	{ Vector3.new(44, 0.2, 44), Vector3.new(0, 27, -50), 1.2 },
	{ Vector3.new(30, 0.2, 30), Vector3.new(0, 27, 42), 0.4 },
}

local function box(parent: Instance, size: Vector3, at: Vector3, name: string): (Part, ParticleEmitter)
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = false, false, false, false
	p.Transparency = 1
	p.Size = size
	p.CFrame = CFrame.new(at)
	p.Name = name
	p.Parent = parent
	local e = Instance.new("ParticleEmitter")
	e.EmissionDirection = Enum.NormalId.Bottom
	e.Enabled = false
	e.Parent = p
	return p, e
end

function Weather.new(parent: Instance): Weather
	local rain, mist = {}, {}
	for i, b in BOXES do
		local p, e = box(parent, b[1] :: Vector3, b[2] :: Vector3, "Rain" .. i)
		e.Speed = NumberRange.new(66, 80)
		e.Lifetime = NumberRange.new(0.42, 0.5)
		e.SpreadAngle = Vector2.new(1.5, 1.5)
		e.Orientation = Enum.ParticleOrientation.VelocityParallel
		e.Size = NumberSequence.new(1.5)
		e.Squash = NumberSequence.new(-1.5)
		e.Transparency = NumberSequence.new(0.5)
		e.LightEmission = 0.15
		e.LightInfluence = 0.55
		rain[i] = { part = p, emitter = e, share = b[3] :: number }
	end
	for i, at in { Vector3.new(-46, 0, -120), Vector3.new(46, 0, -120) } do
		local p, e = box(parent, Vector3.new(60, 1, 110), at, "Mist" .. i)
		e.Speed = NumberRange.new(0, 1)
		e.Lifetime = NumberRange.new(4, 6)
		e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 26), NumberSequenceKeypoint.new(1, 40) })
		e.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.3, 0.93),
			NumberSequenceKeypoint.new(0.8, 0.94),
			NumberSequenceKeypoint.new(1, 1),
		})
		e.Texture = "rbxasset://textures/particles/smoke_main.dds"
		e.Rotation = NumberRange.new(0, 360)
		e.RotSpeed = NumberRange.new(-4, 4)
		e.LightInfluence = 0.4
		mist[i] = { part = p, emitter = e, share = 1 }
	end
	-- milk: mist that lies on the stones to both sides of the road and is drawn along by the bus
	local milk = {}
	for i, at in { Vector3.new(-15, -1.2, -60), Vector3.new(15, -1.2, -60), Vector3.new(0, -1.4, -120) } do
		local p, e =
			box(parent, Vector3.new(if i == 3 then 26 else 12, 0.2, if i == 3 then 90 else 130), at, "Milk" .. i)
		e.EmissionDirection = Enum.NormalId.Top
		e.Speed = NumberRange.new(0.1, 0.5)
		e.Lifetime = NumberRange.new(4, 7)
		e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 7), NumberSequenceKeypoint.new(1, 15) })
		e.Squash = NumberSequence.new(-1.1)
		e.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.3, 0.86),
			NumberSequenceKeypoint.new(0.75, 0.88),
			NumberSequenceKeypoint.new(1, 1),
		})
		e.Texture = "rbxasset://textures/particles/smoke_main.dds"
		e.Rotation = NumberRange.new(-14, 14)
		e.RotSpeed = NumberRange.new(-3, 3)
		e.LightInfluence = 0.5
		milk[i] = { part = p, emitter = e, share = if i == 3 then 0.5 else 1 }
	end
	task.spawn(function()
		local streak = Paint.image(128, 16, function(px: number, py: number)
			-- drawn lying down: the engine turns the long side into the direction of the fall
			local x, y = math.abs(py / 8 - 1), px / 128
			return 0.86, 0.92, 1, math.max(0, 1 - x * 5) * math.sin(y * math.pi) ^ 0.6 * 0.8
		end)
		if streak then
			for _, b in rain do
				(b.emitter :: any).TextureContent = streak
			end
		end
	end)
	return setmetatable(
		{ rain = rain, mist = mist, milk = milk, now = {}, tilt = -1, covered = false, soft = 1 },
		Weather
	)
end

function Weather.set(self: Weather, now: Types.Weather?)
	self.now = now or {}
	local kind, rate = self.now.kind, self.now.rate or 1
	for _, b in self.rain do
		b.emitter.Enabled = kind == "rain" and not self.covered
		Quality.trackEmitter(b.emitter, 120 * rate * b.share * self.soft)
		b.emitter.Color = ColorSequence.new(self.now.color or Color3.fromRGB(190, 208, 255))
	end
	for _, b in self.mist do
		b.emitter.Enabled = kind == "mist"
		Quality.trackEmitter(b.emitter, 7 * rate)
		b.emitter.Color = ColorSequence.new(self.now.color or Color3.fromRGB(120, 146, 220))
	end
	for _, b in self.milk do
		b.emitter.Enabled = kind == "milk"
		Quality.trackEmitter(b.emitter, 9 * rate * b.share)
		b.emitter.Color = ColorSequence.new(self.now.color or Color3.fromRGB(150, 152, 204))
	end
	self.tilt = -1
end

-- 1 as the landscape wants it, less in the quiet stretch
function Weather.soften(self: Weather, k: number)
	self.soft = k
	for _, b in self.rain do
		Quality.trackEmitter(b.emitter, 120 * (self.now.rate or 1) * b.share * k)
	end
end

-- Under a roof nothing falls.
function Weather.cover(self: Weather, on: boolean)
	if on ~= self.covered then
		self.covered = on
		for _, b in self.rain do
			b.emitter.Enabled = self.now.kind == "rain" and not on
			if on then
				b.emitter:Clear()
			end
		end
	end
end

-- The faster the bus, the more the rain comes from the front.
function Weather.step(self: Weather, _: number, speed: number)
	local tilt = math.floor(math.atan2(speed * 0.8, 72) * 40) / 40
	if tilt ~= self.tilt then
		self.tilt = tilt
		for i, b in self.rain do
			b.part.CFrame = CFrame.new((BOXES[i][2] :: Vector3) - Vector3.new(0, 0, math.tan(tilt) * 14))
				* CFrame.Angles(-tilt, 0, 0)
		end
		for _, b in self.mist do
			b.emitter.Acceleration = Vector3.new(0, 0, speed * 0.35)
		end
		for _, b in self.milk do
			b.emitter.Speed = NumberRange.new(0.1, 0.5)
			b.emitter.Acceleration = Vector3.new(0, 0, speed * 0.6)
		end
	end
end

return Weather
