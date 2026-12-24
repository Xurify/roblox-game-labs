--!strict
--!native
--[[ Floats: what makes a boat of the bus. A ring of fat rubber beads, red and cream like a life belt, that hangs rolled up
under the skirt and swells bead by bead from the nose to the back; a funnel that pushes out of the roof; a rope round it all.
  local f = Floats.build(skin, model)
  f:set(k, time)     0 rolled up, 1 a boat. Gives back how many beads swelled just now (for the sound) ]]
local Road = script.Parent.Parent.Road
local Carve = require(Road.Kit.Carve)
local Mesh = require(Road.Kit.Mesh)
local BusPlan = require(game:GetService("ReplicatedStorage").Shared.BusPlan)
local Paints = require(script.Parent.Paints)
local Skin = require(script.Parent.Skin)

local Floats = {}
Floats.__index = Floats

local v3, v2, cf, ang = Vector3.new, Vector2.new, CFrame.new, CFrame.Angles
local C = Paints.colour
local SIZE = v3(2.75, 3, 3.75) -- across, high, along
local ROLL = v3(0.62, 0.62, 3)
Floats.FUNNEL = v3(-4.8, 0, 14.5) -- left of the aisle and behind the place of the second floor's benches

type Bead = { part: BasePart, small: CFrame, big: CFrame, size: Vector3, from: number, full: boolean }
export type Floats = typeof(setmetatable(
	{} :: {
		beads: { Bead },
		rope: BasePart?,
		funnel: BasePart?,
		funnelHome: CFrame,
		funnelSize: Vector3,
		smoke: ParticleEmitter?,
		k: number,
	},
	Floats
))

local function bounce(t: number): number
	if t <= 0 then
		return 0
	elseif t >= 1 then
		return 1
	end
	local u = t - 1
	return 1 + 2.9 * u * u * u + 1.9 * u * u
end

function Floats.build(s: Skin.Skin, model: Model): Floats
	local folder = Instance.new("Folder")
	folder.Name = "Floats"
	folder.Parent = model
	-- one bead: a cushion with a seam round it and a valve
	local b = Mesh.new()
	local rings = {}
	local n = 12
	for i = 0, n do
		local t = i / n * 2 - 1
		local r = (1 - math.abs(t) ^ 3.4) ^ 0.5
		r = math.max(r, 0.02) * (1 - 0.05 * math.exp(-(t / 0.08) ^ 2))
		rings[i + 1] = Mesh.ring(cf(0, 0, -t * SIZE.Z / 2), SIZE.X * r, SIZE.Y * r, 18, 2.2)
	end
	b:loft(rings, Color3.new(1, 1, 1))
	b:shade({ low = 0.72, high = 1, under = 0.25, grain = 0.04 })
	local template = b:build({ smooth = 70, name = "Bead" })

	-- the way of the ring: the outline of the bus, pushed out
	local count = 40
	local beads: { Bead } = {}
	local rope: { Vector3 } = {}
	local function out(a: number, off: number, y: number): (Vector3, Vector3)
		local p, nn = s:at(a, -0.2)
		local flat = v3(nn.X, 0, nn.Z).Unit
		return v3(p.X, y, p.Z) + flat * off, flat
	end
	-- equal steps on the outer line, not on the skin: the corners are longer out there
	local marks, length = {}, 0
	local last: Vector3? = nil
	for i = 0, 400 do
		local p = out(s.total * i / 400, 1.2, 0)
		if last then
			length += (p - last).Magnitude
		end
		last = p
		marks[i] = length
	end
	for i = 0, count - 1 do
		local want = length * (i + 0.5) / count
		local k = 0
		while k < 400 and marks[k] < want do
			k += 1
		end
		local a = s.total * k / 400
		local p, flat = out(a, 1.12, -2.08)
		local small = out(a, 0.1, -0.95)
		local size = SIZE
		-- in front of the door it lies lower, so that one can step over it
		if p.X > 0 and math.abs(p.Z - BusPlan.DOOR.Position.Z) < 5.2 then
			p -= v3(0, 0.42, 0)
			size = v3(SIZE.X, 2.15, SIZE.Z)
		end
		local look = CFrame.lookAt(Vector3.zero, v3(-flat.Z, 0, flat.X))
		if template then
			local part = template:Clone()
			part.Color = if i % 4 < 2 then Color3.fromRGB(226, 74, 54) else Color3.fromRGB(250, 236, 206)
			part.Reflectance = 0.04
			part.Transparency = 1 -- on the road nobody sees that it can swim
			part.Parent = folder
			beads[#beads + 1] = {
				part = part,
				small = cf(small) * look,
				big = cf(p) * look,
				size = size,
				from = 0.28 + 0.44 * (p.Z + 26) / 52,
				full = false,
			}
		end
		local q = out(a, 2.42, p.Y + 0.2 + (if i % 2 == 0 then -0.5 else 0.1))
		table.insert(rope, q)
	end
	table.insert(rope, rope[1])
	local r = Mesh.new()
	r:tube(Mesh.curve(rope, 4), 0.09, 6, C.honey)
	r:shade({ low = 0.8, high = 1.05 })
	local line = Carve.set(r, folder, CFrame.identity, { smooth = 60, name = "Rope" })

	-- the funnel: three rings that slide out of each other
	local f = Mesh.new()
	f:lathe({ v2(1.5, 0), v2(1.45, 0.3), v2(1.2, 0.4) }, 24, nil, C.brass)
	f:lathe({ v2(1.12, 0.2), v2(1.08, 2), v2(1.2, 2.04), v2(1.2, 2.24), v2(1.06, 2.3) }, 24, nil, C.coral)
	f:lathe({ v2(1.03, 2.2), v2(1, 3.4) }, 24, nil, C.cream)
	f:lathe(
		{ v2(1.06, 3.4), v2(1.04, 4.5), v2(1.24, 4.62), v2(1.24, 4.86), v2(0.94, 4.9), v2(0.9, 4) },
		24,
		nil,
		C.coral
	)
	for side = 0, 1 do
		local star = {}
		for i = 0, 9 do
			local t = i / 10 * 2 * math.pi
			local rr = if i % 2 == 0 then 0.46 else 0.2
			star[i + 1] = v2(math.sin(t) * rr, math.cos(t) * rr)
		end
		f:extrude(star, 0.1, 0.03, ang(0, math.pi / 2 + side * math.pi, 0) * cf(0, 2.82, -1.02), C.teal)
	end
	f:shade({ low = 0.84, high = 1.04, under = 0.25, grain = 0.05 })
	local home = cf(Floats.FUNNEL.X, s:roof(Floats.FUNNEL.X) - 0.25, Floats.FUNNEL.Z)
	local funnel = f:build({ smooth = 45, name = "Funnel" })
	local smoke: ParticleEmitter? = nil
	if funnel then
		funnel.Parent = folder
		local mouth = Instance.new("Attachment")
		mouth.Position = v3(0, funnel.Size.Y / 2, 0)
		mouth.Parent = funnel
		local e = Instance.new("ParticleEmitter")
		e.Texture = "rbxasset://textures/particles/smoke_main.dds"
		e.Color = ColorSequence.new(Color3.fromRGB(255, 246, 232))
		e.LightInfluence = 0.8
		e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.8), NumberSequenceKeypoint.new(1, 4.5) })
		e.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.35),
			NumberSequenceKeypoint.new(0.5, 0.65),
			NumberSequenceKeypoint.new(1, 1),
		})
		e.Lifetime = NumberRange.new(1.6, 2.6)
		e.Speed = NumberRange.new(4, 6)
		e.SpreadAngle = Vector2.new(8, 8)
		e.Rotation = NumberRange.new(0, 360)
		e.RotSpeed = NumberRange.new(-30, 30)
		e.Acceleration = v3(0, 1, 5)
		e.Rate = 9
		e.Enabled = false
		e.Parent = mouth
		smoke = e
	end
	local self: Floats = setmetatable({
		beads = beads,
		rope = line,
		funnel = funnel,
		funnelHome = home,
		funnelSize = if funnel then funnel.Size else Vector3.one,
		smoke = smoke,
		k = -1,
	}, Floats)
	self:set(0, 0)
	return self
end

function Floats.set(self: Floats, k: number, time: number): number
	local pops = 0
	if k == self.k and k == 0 then
		return 0
	end
	self.k = k
	for i, bead in self.beads do
		local t = bounce((k - bead.from) / 0.13)
		local full = k > bead.from + 0.05
		if full and not bead.full then
			pops += 1
		end
		bead.full = full
		bead.part.Transparency = if k > 0.01 then 0 else 1
		-- rolled up it is thin and nearly as long: a sausage under the skirt
		local size = ROLL:Lerp(bead.size, t)
		-- a boat is never quite still: a breath goes round the ring
		local breath = if t >= 1 then 1 + math.sin(time * 1.7 + i * 0.7) * 0.012 else 1
		bead.part.Size = size * v3(breath, breath, 1)
		bead.part.CFrame = bead.small:Lerp(bead.big, math.clamp(t, 0, 1.15))
	end
	if self.rope then
		self.rope.Transparency = if k > 0.9 then 0 else 1
	end
	local funnel = self.funnel
	if funnel then
		local t = bounce((k - 0.7) / 0.26)
		funnel.Transparency = if t <= 0 then 1 else 0
		local h = self.funnelSize.Y * math.max(t, 0.02)
		local wide = 1 + (1 - math.min(t, 1)) * 0.1 + math.max(t - 1, 0) * -0.6
		funnel.Size = v3(self.funnelSize.X * wide, h, self.funnelSize.Z * wide)
		funnel.CFrame = self.funnelHome * cf(0, h / 2, 0)
	end
	if self.smoke then
		self.smoke.Enabled = k > 0.96
	end
	return pops
end

return Floats
