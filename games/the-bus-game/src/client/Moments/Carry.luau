--!strict
--[[ Carry: the end of a shift. The storm takes the bus under its arm and carries it home to Lou: the bus hangs in the air and
sways, and everything the storm has picked up today sails past the windows, round and round.
  Carry.start(things, parent, bus)    Carry.stop()    Carry.on()    Carry.step(dt) -> 0 to 1, how much it hangs in the air ]]
local Carry = {}
local v3 = Vector3.new

type Flier = { model: Model, r: number, y: number, a: number, speed: number, turn: Vector3, size: number }
local fliers: { Flier } = {}
local leaves: ParticleEmitter? = nil
local cloud: Part? = nil
local on = false
local k = 0
local WHAT = { "umbrella", "lunchbox", "bag", "bell", "extinguisher", "umbrella", "bag", "lunchbox" }

function Carry.on(): boolean
	return on
end

function Carry.start(things: (string) -> Model, parent: Instance, _: any)
	if on then
		return
	end
	on = true
	for i, what in WHAT do
		local ok, m = pcall(things, what)
		if ok and typeof(m) == "Instance" and m:IsA("Model") then
			for _, d in m:GetDescendants() do
				if d:IsA("BasePart") then
					d.Anchored, d.CanCollide, d.CanQuery, d.CanTouch, d.CastShadow = true, false, false, false, false
				end
			end
			m.Parent = parent
			table.insert(fliers, {
				model = m,
				r = 15 + (i % 3) * 3.4,
				y = 3 + (i * 5 % 7),
				a = i / #WHAT * math.pi * 2,
				speed = 0.62 + (i % 4) * 0.08,
				turn = v3(1.1 + i * 0.13, 0.7, 0.9 - i * 0.1),
				size = 1.5,
			})
			pcall(m.ScaleTo, m, 1.5)
		end
	end
	-- leaves and paper, all around
	local p = Instance.new("Part")
	p.Name = "StormAir"
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
	p.Transparency = 1
	p.Size = v3(60, 14, 80)
	p.CFrame = CFrame.new(0, 6, 0)
	local e = Instance.new("ParticleEmitter")
	e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	e.Color = ColorSequence.new(Color3.fromRGB(214, 150, 70), Color3.fromRGB(150, 84, 48))
	e.LightInfluence = 1
	e.Size = NumberSequence.new(0.5)
	e.Squash = NumberSequence.new({
		NumberSequenceKeypoint.new(0, -1.4),
		NumberSequenceKeypoint.new(0.5, 1.2),
		NumberSequenceKeypoint.new(1, -1.4),
	})
	e.Rotation = NumberRange.new(0, 360)
	e.RotSpeed = NumberRange.new(-260, 260)
	e.Lifetime = NumberRange.new(1.6, 2.6)
	e.Rate = 46
	e.Speed = NumberRange.new(20, 34)
	e.SpreadAngle = Vector2.new(12, 12)
	e.EmissionDirection = Enum.NormalId.Back
	e.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.15, 0),
		NumberSequenceKeypoint.new(0.85, 0),
		NumberSequenceKeypoint.new(1, 1),
	})
	e.Parent = p
	p.Parent = parent
	leaves, cloud = e, p
end

function Carry.stop()
	on = false
	for _, f in fliers do
		f.model:Destroy()
	end
	table.clear(fliers)
	if cloud then
		cloud:Destroy()
	end
	cloud, leaves = nil, nil
end

function Carry.step(dt: number): number
	k += ((if on then 1 else 0) - k) * (1 - math.exp(-dt * (if on then 1.2 else 5)))
	if k < 0.004 and not on then
		k = 0
		return 0
	end
	local t = os.clock()
	for i, f in fliers do
		f.a += dt * f.speed
		local at = v3(math.cos(f.a) * f.r, f.y + math.sin(t * 0.9 + i) * 1.6, math.sin(f.a) * (f.r + 12))
		f.model:PivotTo(CFrame.new(at) * CFrame.Angles(t * f.turn.X, t * f.turn.Y, t * f.turn.Z))
	end
	return k
end

return Carry
