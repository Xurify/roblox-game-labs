--!strict
-- Small helpers for building with parts, and a pause that keeps long builds from holding up a frame.
local Make = {}

Make.slice = 0.004 -- seconds of building per frame while somebody is walking
local clock = os.clock()

function Make.pace()
	if os.clock() - clock > Make.slice then
		task.wait()
		clock = os.clock()
	end
end

function Make.part(
	parent: Instance,
	size: Vector3,
	cf: CFrame,
	color: Color3,
	material: Enum.Material?,
	solid: boolean?
): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = solid == true
	p.CanTouch = false
	p.CanQuery = solid == true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Material = material or Enum.Material.SmoothPlastic
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Parent = parent
	return p
end

function Make.shape(p: Part, shape: Enum.PartType): Part
	p.Shape = shape
	return p
end

function Make.texture(
	part: BasePart,
	face: Enum.NormalId,
	image: Content?,
	studs: number,
	tint: Color3,
	u: number?,
	v: number?
): Texture?
	if not image then
		return nil
	end
	local t = Instance.new("Texture")
	t.Face = face
	t.StudsPerTileU = studs
	t.StudsPerTileV = studs
	t.OffsetStudsU = u or 0
	t.OffsetStudsV = v or 0
	t.Color3 = tint;
	(t :: any).ColorMapContent = image
	t.Parent = part
	return t
end

function Make.decal(part: BasePart, face: Enum.NormalId, image: Content?, tint: Color3?): Decal?
	if not image then
		return nil
	end
	local d = Instance.new("Decal")
	d.Face = face
	d.Color3 = tint or Color3.new(1, 1, 1);
	(d :: any).ColorMapContent = image
	d.Parent = part
	return d
end

return Make
