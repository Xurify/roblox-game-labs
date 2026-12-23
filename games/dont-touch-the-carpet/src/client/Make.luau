--!strict
-- Small helpers for parts and lights.
local Make = {}

function Make.part(
	parent: Instance,
	size: Vector3,
	at: CFrame,
	color: Color3,
	material: Enum.Material?,
	name: string?
): Part
	local p = Instance.new("Part")
	p.Name = name or "Part"
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Material = material or Enum.Material.SmoothPlastic
	p.Size = size
	p.CFrame = at
	p.Color = color
	p.Parent = parent
	return p
end

local function holder(parent: Instance, at: CFrame): Part
	local p = Make.part(parent, Vector3.one * 0.05, at, Color3.new(), nil, "Light")
	p.Transparency = 1
	p.CastShadow = false
	return p
end

function Make.point(
	parent: Instance,
	at: Vector3,
	color: Color3,
	brightness: number,
	range: number,
	shadows: boolean?
): PointLight
	local l = Instance.new("PointLight")
	l.Color = color
	l.Brightness = brightness
	l.Range = range
	l.Shadows = shadows == true
	l.Parent = holder(parent, CFrame.new(at))
	return l
end

function Make.spot(
	parent: Instance,
	from: Vector3,
	to: Vector3,
	color: Color3,
	brightness: number,
	range: number,
	angle: number,
	shadows: boolean?
): SpotLight
	local l = Instance.new("SpotLight")
	l.Color = color
	l.Brightness = brightness
	l.Range = range
	l.Angle = angle
	l.Face = Enum.NormalId.Front
	l.Shadows = shadows ~= false
	l.Parent = holder(parent, CFrame.lookAt(from, to))
	return l
end

return Make
