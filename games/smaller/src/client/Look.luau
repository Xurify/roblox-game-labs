--!strict
-- Colours, materials and the few shapes everything is made of. Replace this and the *Look* files to change how the game
-- looks: nothing in here is asked by the rules.
local Look = {}

local M = Enum.Material
local rgb = Color3.fromRGB
type Kind = { Color3 | Enum.Material | number }

-- what each kind of Room.Solids is painted with
Look.kinds = {
	wall = { rgb(150, 78, 66), M.Plaster },
	hallwall = { rgb(74, 88, 112), M.Plaster },
	townwall = { rgb(66, 50, 74), M.Plaster },
	door = { rgb(96, 62, 42), M.Wood },
	flap = { rgb(196, 148, 92), M.Wood },
	glass = { rgb(170, 200, 230), M.Glass, 0.75 },
	cupboard = { rgb(104, 66, 46), M.Wood },
	board = { rgb(122, 80, 54), M.Wood },
	tabletop = { rgb(140, 92, 58), M.Wood },
	tableleg = { rgb(110, 70, 46), M.Wood },
	sofa = { rgb(46, 104, 100), M.Fabric },
	sofaback = { rgb(40, 92, 90), M.Fabric },
	sofaarm = { rgb(54, 116, 110), M.Fabric },
	sofaleg = { rgb(80, 52, 38), M.Wood },
	chair = { rgb(196, 132, 58), M.Fabric },
	chairback = { rgb(182, 118, 50), M.Fabric },
	chairarm = { rgb(206, 144, 68), M.Fabric },
	chairleg = { rgb(80, 52, 38), M.Wood },
	pot = { rgb(150, 72, 48), M.Slate },
	trunk = { rgb(92, 62, 42), M.Wood },
	present = { rgb(178, 52, 60), M.SmoothPlastic },
	chimney = { rgb(126, 76, 62), M.Brick },
	hearth = { rgb(104, 98, 98), M.Slate },
	sideboard = { rgb(100, 64, 46), M.Wood },
	tank = { rgb(120, 196, 220), M.Glass, 0.55 },
	clock = { rgb(88, 54, 40), M.Wood },
	toybox = { rgb(72, 118, 168), M.Wood },
	chest = { rgb(150, 106, 70), M.Wood },
	drawer = { rgb(166, 120, 80), M.Wood },
	wool = { rgb(214, 92, 84), M.Fabric },
	sill = { rgb(214, 204, 188), M.Wood },
	ruler = { rgb(232, 190, 108), M.Wood },
	cushion = { rgb(196, 96, 92), M.Fabric },
	basket = { rgb(170, 122, 74), M.WoodPlanks },
	platform = { rgb(196, 74, 62), M.Wood },
	inwall = { rgb(92, 72, 58), M.WoodPlanks },
	stair = { rgb(108, 78, 60), M.Wood },
	coatshelf = { rgb(120, 84, 60), M.Wood },
	hat = { rgb(86, 70, 104), M.Fabric },
	shoe = { rgb(120, 66, 48), M.Leather },
	boot = { rgb(58, 74, 64), M.Leather },
	bag = { rgb(150, 98, 60), M.Leather },
	umbrellas = { rgb(120, 128, 140), M.Metal },
} :: { [string]: Kind }

function Look.part(
	parent: Instance,
	shape: string,
	size: Vector3,
	at: CFrame,
	colour: Color3,
	material: Enum.Material?,
	clear: number?
): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Size = size
	p.CFrame = at
	p.Color = colour
	p.Material = material or M.SmoothPlastic
	p.Transparency = clear or 0
	if shape == "egg" then
		local m = Instance.new("SpecialMesh")
		m.MeshType = Enum.MeshType.Sphere
		m.Parent = p
	elseif shape == "ball" then
		p.Shape = Enum.PartType.Ball
	elseif shape == "tube" then -- upright: size.Y is the length
		p.Shape = Enum.PartType.Cylinder
		p.Size = Vector3.new(size.Y, size.X, size.Z)
		p.CFrame = at * CFrame.Angles(0, 0, math.pi / 2)
	elseif shape == "wedge" then
		p.Shape = Enum.PartType.Wedge
	end
	p.Parent = parent
	return p
end

-- a box from corner to corner, painted as its kind. The camera and the eyes may hit it
function Look.box(parent: Instance, kind: string, a: Vector3, b: Vector3): Part
	local k = Look.kinds[kind] or { rgb(200, 0, 200), M.SmoothPlastic }
	local p = Look.part(
		parent,
		"box",
		b - a,
		CFrame.new((a + b) / 2),
		k[1] :: Color3,
		k[2] :: Enum.Material,
		(k[3] or 0) :: number
	)
	p.Name = kind
	p.CanQuery = kind ~= "glass"
	return p
end

function Look.light(parent: Instance, colour: Color3, bright: number, range: number, shadows: boolean?): PointLight
	local l = Instance.new("PointLight")
	l.Color = colour
	l.Brightness = bright
	l.Range = range
	l.Shadows = shadows == true
	l.Parent = parent
	return l
end

function Look.model(parent: Instance?, name: string): Model
	local m = Instance.new("Model")
	m.Name = name
	m.Parent = parent
	return m
end

return Look
