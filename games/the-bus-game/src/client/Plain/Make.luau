--!strict
-- Small helpers for the stand-ins and for simple things in the bus.
local Make = {}

function Make.hex(h: string): Color3
	return Color3.fromHex(h)
end

export type Look = { [string]: any }

function Make.part(parent: Instance, size: Vector3, at: CFrame, colour: string, look: Look?): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Material = Enum.Material.SmoothPlastic
	p.Color = Color3.fromHex(colour)
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Size = size
	p.CFrame = at
	for k, v in look or {} do
		(p :: any)[k] = v
	end
	p.Parent = parent
	return p
end

function Make.ball(parent: Instance, size: Vector3, at: CFrame, colour: string, look: Look?): Part
	local p = Make.part(parent, size, at, colour, look)
	local m = Instance.new("SpecialMesh")
	m.MeshType = Enum.MeshType.Sphere
	m.Parent = p
	return p
end

-- a round post, standing along the Y axis of its CFrame
function Make.post(parent: Instance, height: number, width: number, at: CFrame, colour: string, look: Look?): Part
	local p = Make.part(parent, Vector3.new(height, width, width), at * CFrame.Angles(0, 0, math.pi / 2), colour, look)
	p.Shape = Enum.PartType.Cylinder
	return p
end

function Make.light(parent: Instance, colour: string, range: number, brightness: number, shadows: boolean?): PointLight
	local l = Instance.new("PointLight")
	l.Color = Color3.fromHex(colour)
	l.Range = range
	l.Brightness = brightness
	l.Shadows = shadows == true
	l.Parent = parent
	return l
end

return Make
