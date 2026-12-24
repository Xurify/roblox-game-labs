--!strict
--[[ Small helpers for everything built out of parts. A figure is one anchored root with the rest welded on, so moving the
root moves all of it.
  local m = Make.figure("Sheep")           Model with .PrimaryPart
  Make.part(m, "ball", size, cframe, colour, material?) -> Part      cframe from the root; shapes: block ball rod wedge
  Make.light(part, colour, brightness, range, shadows?)
  Make.move(m, cframe)                     Make.scale(m, k)          Make.see(m, 0..1)
Sculpted shapes are made once and copied from then on. Making one yields, copying does not:
  Make.shape(key, skin?, fn, smooth?, uv?) -> MeshPart?      fn(b) fills a Kit/Mesh builder; skin = a name from Cloth
  Make.sew(m, key, cframe?, size?) -> MeshPart?              a copy on a figure
  Make.copy(key, cframe, parent) -> MeshPart?                a copy that stands alone, anchored
  Make.cord(b, from, sides)                                 piping: ribs instead of a random corner of the quilt
  Make.dashes(b, points, colour, r?, on?, off?)              thread along a line
]]
local Mesh = require(script.Parent.Parent.Kit.Mesh)
local Cloth = require(script.Parent.Cloth)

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

local shapes: { [string]: MeshPart | false } = {}
function Make.shape(key: string, skin: string?, fn: (Mesh.Builder) -> (), smooth: number?, uv: number?): MeshPart?
	if shapes[key] == nil then
		local b = Mesh.new()
		fn(b)
		local p = b:build({ smooth = smooth or 50, uv = uv or 4, name = key })
		if p then
			p.CastShadow = true
			p:SetAttribute("Tris", #b.f // 3) -- scripts/lab/count adds them up
			p:SetAttribute("Shape", key)
			if skin then
				Cloth.wear(p, skin)
			end
		end
		shapes[key] = p or false
	end
	return shapes[key] or nil
end
function Make.copy(key: string, cf: CFrame, parent: Instance?): MeshPart?
	local t = shapes[key]
	if not t then
		return nil
	end
	local p = t:Clone()
	p.CFrame = cf * CFrame.new(t:GetAttribute("Offset") :: Vector3)
	p.Parent = parent
	return p
end
function Make.sew(m: Model, key: string, cf: CFrame?, size: Vector3?): MeshPart?
	local t = shapes[key]
	if not t then
		return nil
	end
	local p = t:Clone()
	local off = t:GetAttribute("Offset") :: Vector3
	if size then
		p.Size *= size
		off *= size
	end
	Make.weld(m, p, (cf or CFrame.identity) * CFrame.new(off))
	return p
end
function Make.dashes(b: Mesh.Builder, points: { Vector3 }, colour: Color3, r: number?, on: number?, off: number?)
	local long, gap, thick = on or 0.22, off or 0.16, r or 0.035
	local far, start, from = 0, 0, nil :: Vector3?
	for i = 1, #points - 1 do
		local a, d = points[i], points[i + 1] - points[i]
		local len = d.Magnitude
		local steps = math.max(1, math.ceil(len / 0.05))
		for k = 1, steps do
			local p = a + d * (k / steps)
			far += len / steps
			if not from then
				if far - start > gap then
					from, start = p, far
				end
			elseif far - start > long then
				b:tube({ from, from:Lerp(p, 0.5), p }, thick, 5, colour)
				from, start = nil, far
			end
		end
	end
end
-- piping on a shape that wears the quilt: everything added after point number `from` gets the ribs of the corduroy,
-- not a random corner of the big picture. sides = of the tube, 0 for thin thread
function Make.cord(b: Mesh.Builder, from: number, sides: number)
	local cell = Cloth.cell(1, false, 1, 1, 0)
	for id = from + 1, #b.p do
		local j, p = id - from - 1, b.p[id]
		if sides > 0 then
			local round, along = (j % sides) / sides, (j // sides) * 0.31
			b.u[id] = cell(0.05 + 0.36 * math.abs(round * 2 - 1), 0.62 + 0.36 * math.abs(along % 2 - 1))
		else
			b.u[id] = cell(0.2 + (p.X * 0.7 + p.Y) % 1 * 0.06, 0.7 + p.Z % 1 * 0.2)
		end
	end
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
