--!strict
--[[ Small helpers for everything built out of parts. A figure is one anchored root with the rest welded on, so moving the
root moves all of it.
  local m = Make.figure("Sheep")           Model with .PrimaryPart
  Make.part(m, "ball", size, cframe, colour, material?) -> Part      cframe from the root; shapes: block ball rod wedge
  Make.light(part, colour, brightness, range, shadows?)
  Make.move(m, cframe)                     Make.scale(m, k)          Make.see(m, 0..1)
]]
local Make = {}

export type Shape = "block" | "ball" | "rod" | "wedge"

function Make.quiet(p: BasePart)
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = true
end

function Make.figure(name: string): Model
	local m = Instance.new("Model")
	m.Name = name
	local root = Instance.new("Part")
	root.Name = "Root"
	root.Size = Vector3.one * 0.2
	root.Transparency = 1
	Make.quiet(root)
	root.CastShadow = false
	root.Anchored = true
	root.Parent = m
	m.PrimaryPart = root
	return m
end

function Make.weld(m: Model, p: BasePart, cf: CFrame)
	local root = m.PrimaryPart :: BasePart
	p.CFrame = root.CFrame * cf
	p.Anchored = false
	p.Massless = true
	local w = Instance.new("Weld")
	w.Part0 = root
	w.Part1 = p
	w.C0 = cf
	w.Parent = p
	p.Parent = m
end

function Make.part(
	m: Model,
	shape: Shape,
	size: Vector3,
	cf: CFrame,
	colour: Color3,
	material: Enum.Material?
): BasePart
	local p: BasePart
	if shape == "wedge" then
		p = Instance.new("WedgePart")
	else
		local q = Instance.new("Part")
		q.Shape = if shape == "rod" then Enum.PartType.Cylinder else Enum.PartType.Block
		p = q
	end
	p.Size = size
	p.Color = colour
	p.Material = material or Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	if shape == "ball" then
		local mesh = Instance.new("SpecialMesh") -- any ellipsoid, not only round balls
		mesh.MeshType = Enum.MeshType.Sphere
		mesh.Parent = p
	end
	Make.quiet(p)
	Make.weld(m, p, cf)
	return p
end

function Make.light(p: BasePart, colour: Color3, brightness: number, range: number, shadows: boolean?): PointLight
	local l = Instance.new("PointLight")
	l.Color = colour
	l.Brightness = brightness
	l.Range = range
	l.Shadows = shadows == true
	l.Parent = p
	return l
end

function Make.move(m: Model, cf: CFrame)
	(m.PrimaryPart :: BasePart).CFrame = cf
end

function Make.scale(m: Model, k: number)
	if math.abs(m:GetScale() - k) > 1e-3 then
		m:ScaleTo(k)
	end
end

function Make.see(m: Model, k: number)
	for _, d in m:GetDescendants() do
		if d:IsA("BasePart") then
			d.LocalTransparencyModifier = 1 - k
		end
	end
end

return Make
