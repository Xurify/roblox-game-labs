--!strict
--[[ A hand lantern that throws its light forwards: you can see where somebody looks. season = whose light it is.

  local l = Lantern.new(season, parent, mine)     mine = your own: no visible beam in your face
  l:place(cframe)  l:on(true)  l:fall()  l:destroy() ]]
local Make = require(script.Parent.Make)
local Paint = require(script.Parent.Paint)

local Lantern = {}
Lantern.__index = Lantern

local V, C, A = Vector3.new, CFrame.new, CFrame.Angles
local M = Enum.Material

export type Lantern = typeof(setmetatable(
	{} :: {
		rig: Make.Rig,
		spot: SpotLight,
		glow: PointLight,
		flame: BasePart,
		beam: Beam?,
		lit: boolean,
		cf: CFrame,
		drop: number,
	},
	Lantern
))

function Lantern.new(season: number, parent: Instance, mine: boolean?): Lantern
	local rig = Make.rig("Lantern", C(0, -500, 0), parent)
	local k = if mine then 0.5 else 1 -- your own is close to your eyes
	local function add(
		size: Vector3,
		at: Vector3,
		color: Color3,
		material: Enum.Material,
		shape: Enum.PartType?
	): BasePart
		return rig.add(nil, size * k, C(at * k), color, material, shape)
	end
	add(V(0.75, 0.1, 0.75), V(0, -0.45, 0), Paint.Iron, M.Metal)
	add(V(0.75, 0.12, 0.75), V(0, 0.42, 0), Paint.Iron, M.Metal)
	add(V(0.35, 0.3, 0.35), V(0, 0.6, 0), Paint.Iron, M.Metal)
	if not mine then
		add(V(0.75, 0.85, 0.08), V(0, 0, 0.36), Paint.Brass, M.Metal)
	end
	for _, x in { -0.34, 0.34 } do
		add(V(0.07, 0.85, 0.07), V(x, 0, -0.34), Paint.Iron, M.Metal)
		add(V(0.07, 0.85, 0.07), V(x, 0, 0.34), Paint.Iron, M.Metal)
		add(V(0.07, 0.6, 0.07), V(x * 0.8, 0.98, 0), Paint.Iron, M.Metal)
	end
	add(V(0.6, 0.07, 0.07), V(0, 1.28, 0), Paint.Iron, M.Metal)
	local flame = add(V(0.32, 0.5, 0.32), V(0, -0.05, 0), Paint.Flame[season], M.Neon, Enum.PartType.Ball)
	for _, d in rig.model:GetDescendants() do
		if d:IsA("BasePart") then
			d.CastShadow = false
		end
	end
	local spot = Instance.new("SpotLight")
	spot.Face = Enum.NormalId.Front
	spot.Angle = 62
	spot.Range = 46
	spot.Brightness = if mine then 2.2 else 3
	spot.Color = Paint.Glow[season]
	spot.Shadows = true
	spot.Parent = flame
	local glow = Instance.new("PointLight")
	glow.Range = if mine then 9 else 13
	glow.Brightness = if mine then 0.5 else 0.9
	glow.Color = Paint.Glow[season]
	glow.Parent = flame
	local beam: Beam? = nil
	if not mine then
		local a, b = Instance.new("Attachment"), Instance.new("Attachment")
		b.Position = V(0, -0.8, -13)
		a.Parent, b.Parent = flame, flame
		local n = Instance.new("Beam")
		n.Attachment0, n.Attachment1 = a, b
		n.Width0, n.Width1 = 0.5, 11
		n.FaceCamera = true
		n.LightEmission = 1
		n.LightInfluence = 0
		n.Segments = 1
		n.Color = ColorSequence.new(Paint.Flame[season])
		n.Transparency = NumberSequence.new(0.72, 1)
		n.Parent = flame
		beam = n
	end
	return setmetatable(
		{ rig = rig, spot = spot, glow = glow, flame = flame, beam = beam, lit = true, cf = C(0, -500, 0), drop = 0 },
		Lantern
	) :: Lantern
end

function Lantern.on(self: Lantern, on: boolean)
	self.lit = on
	self.spot.Enabled = on
	self.glow.Enabled = on
	self.flame.Transparency = if on then 0 else 1
	if self.beam then
		self.beam.Enabled = on
	end
end

function Lantern.place(self: Lantern, cf: CFrame)
	self.cf = cf
	self.rig.place(cf)
end

-- it falls out of the hand, goes out and lies there for a moment
function Lantern.fall(self: Lantern, floor: number, done: () -> ())
	local start = self.cf
	self.spot.Enabled = false
	if self.beam then
		self.beam.Enabled = false
	end
	task.spawn(function()
		local t, height = 0, math.max(start.Y - floor - 0.5, 0.5)
		local time = math.sqrt(height / 24)
		while t < 1.6 do
			t += task.wait()
			if not self.rig.model.Parent then
				return
			end
			local f = math.min(t / time, 1)
			self.rig.place(C(start.Position - V(0, height * f * f, 0)) * start.Rotation * A(f * 1.5, 0, f * 0.5))
			self.glow.Brightness = math.max(0, 1.6 * (1 - t / 0.7))
			self.flame.Transparency = math.clamp(t / 0.7, 0, 1)
		end
		done()
	end)
end

function Lantern.destroy(self: Lantern)
	self.rig.model:Destroy()
end

return Lantern
