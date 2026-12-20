--!strict
-- Tiny helpers for building everything from engine primitives.
local Build = {}

export type PartOpts = {
	color: Color3?,
	material: Enum.Material?,
	shape: Enum.PartType?,
	anchored: boolean?,
	collide: boolean?,
	transparency: number?,
	query: boolean?,
	wedge: boolean?,
}

function Build.part(parent: Instance?, name: string, size: Vector3, cf: CFrame, opts: PartOpts?): BasePart
	local o: PartOpts = opts or {}
	local p: BasePart
	if o.wedge then
		p = Instance.new("WedgePart")
	else
		local part = Instance.new("Part")
		if o.shape then
			part.Shape = o.shape
		end
		p = part
	end
	p.Name = name
	p.Size = size
	p.CFrame = cf
	p.Anchored = if o.anchored == nil then true else o.anchored
	p.CanCollide = if o.collide == nil then true else o.collide
	p.CanQuery = if o.query == nil then true else o.query
	p.CanTouch = false
	p.Color = o.color or Color3.fromRGB(163, 162, 165)
	p.Material = o.material or Enum.Material.SmoothPlastic
	p.Transparency = o.transparency or 0
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.CastShadow = (o.transparency or 0) < 0.5
	p.Parent = parent
	return p
end

function Build.rgb(t: { number }): Color3
	return Color3.fromRGB(t[1], t[2], t[3])
end

function Build.billboard(
	adornee: BasePart,
	text: string,
	offsetY: number,
	color: Color3?,
	maxDistance: number?,
	width: number?
): (BillboardGui, TextLabel)
	local gui = Instance.new("BillboardGui")
	gui.Name = "Label"
	gui.Size = UDim2.fromOffset(width or 220, 44)
	gui.StudsOffsetWorldSpace = Vector3.new(0, offsetY, 0)
	gui.AlwaysOnTop = false
	gui.LightInfluence = 0
	gui.MaxDistance = maxDistance or 260
	gui.Adornee = adornee
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Text = text
	label.TextScaled = true
	label.Font = Enum.Font.GothamBold
	label.TextColor3 = color or Color3.fromRGB(255, 255, 255)
	label.TextStrokeTransparency = 0.35
	label.Parent = gui
	gui.Parent = adornee
	return gui, label
end

function Build.emitter(
	parent: Instance,
	color: Color3,
	rate: number,
	size: number,
	speed: number,
	life: number
): ParticleEmitter
	local e = Instance.new("ParticleEmitter")
	e.Color = ColorSequence.new(color)
	e.Rate = rate
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, size * 0.4), NumberSequenceKeypoint.new(1, size) })
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.3), NumberSequenceKeypoint.new(1, 1) })
	e.Speed = NumberRange.new(speed * 0.6, speed)
	e.Lifetime = NumberRange.new(life * 0.6, life)
	e.SpreadAngle = Vector2.new(25, 25)
	e.LightEmission = 0.3
	e.Parent = parent
	return e
end

-- Welds `part` to `root` at its current relative offset (used for ships and creatures).
function Build.weld(root: BasePart, part: BasePart)
	local w = Instance.new("WeldConstraint")
	w.Part0 = root
	w.Part1 = part
	w.Parent = part
	part.Anchored = false
	part.Massless = true
end

-- Simple blocky figure (crew, traders, rival captains). Returns model and torso.
function Build.figure(parent: Instance?, name: string, cf: CFrame, shirt: Color3, anchored: boolean): (Model, BasePart)
	local m = Instance.new("Model")
	m.Name = name
	local skin = Color3.fromRGB(234, 184, 146)
	local o: PartOpts = { color = shirt, anchored = anchored, collide = false, material = Enum.Material.SmoothPlastic }
	local torso = Build.part(m, "Torso", Vector3.new(2, 2, 1), cf, o)
	local function limb(n: string, size: Vector3, offset: Vector3, color: Color3)
		local p = Build.part(m, n, size, cf * CFrame.new(offset), {
			color = color,
			anchored = anchored,
			collide = false,
		})
		if not anchored then
			Build.weld(torso, p)
		end
	end
	limb("Head", Vector3.new(1.2, 1.2, 1.2), Vector3.new(0, 1.6, 0), skin)
	limb("Hat", Vector3.new(1.5, 0.35, 1.5), Vector3.new(0, 2.3, 0), Color3.fromRGB(60, 45, 35))
	limb("LeftArm", Vector3.new(0.8, 2, 0.8), Vector3.new(-1.4, 0, 0), shirt)
	limb("RightArm", Vector3.new(0.8, 2, 0.8), Vector3.new(1.4, 0, 0), shirt)
	limb("LeftLeg", Vector3.new(0.9, 2, 0.9), Vector3.new(-0.5, -2, 0), Color3.fromRGB(60, 55, 70))
	limb("RightLeg", Vector3.new(0.9, 2, 0.9), Vector3.new(0.5, -2, 0), Color3.fromRGB(60, 55, 70))
	m.PrimaryPart = torso
	m.Parent = parent
	return m, torso
end

function Build.folder(parent: Instance, name: string): Folder
	local existing = parent:FindFirstChild(name)
	if existing and existing:IsA("Folder") then
		return existing
	end
	local f = Instance.new("Folder")
	f.Name = name
	f.Parent = parent
	return f
end

return Build
