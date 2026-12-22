--!strict
-- Thirty disguisable object kinds, built from engine primitives only.
-- Every model's pivot sits at its bottom centre, so PivotTo(floorCFrame) places it.

local CollectionService = game:GetService("CollectionService")

local PropCatalog = {}

type Spec = {
	shape: string, -- B block, V upright cylinder, S ball, W wedge, H horizontal cylinder
	size: Vector3,
	pos: Vector3,
	color: Color3,
	mat: Enum.Material?,
	rot: Vector3?, -- degrees
}

local function rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end

local WOOD = rgb(150, 105, 65)
local DARKWOOD = rgb(95, 62, 40)
local METAL = rgb(160, 165, 172)
local WHITE = rgb(240, 236, 228)
local RED = rgb(205, 70, 60)
local GREEN = rgb(80, 150, 75)
local BLUE = rgb(70, 120, 200)
local YELLOW = rgb(240, 200, 70)
local ORANGE = rgb(235, 130, 45)
local BLACK = rgb(40, 40, 46)

local function B(sx, sy, sz, x, y, z, c, m: Enum.Material?, rot: Vector3?): Spec
	return { shape = "B", size = Vector3.new(sx, sy, sz), pos = Vector3.new(x, y, z), color = c, mat = m, rot = rot }
end
local function V(d, h, x, y, z, c, m: Enum.Material?): Spec
	return { shape = "V", size = Vector3.new(h, d, d), pos = Vector3.new(x, y, z), color = c, mat = m }
end
local function H(d, len, x, y, z, c, m: Enum.Material?, rot: Vector3?): Spec
	return { shape = "H", size = Vector3.new(len, d, d), pos = Vector3.new(x, y, z), color = c, mat = m, rot = rot }
end
local function S(d, x, y, z, c, m: Enum.Material?): Spec
	return { shape = "S", size = Vector3.new(d, d, d), pos = Vector3.new(x, y, z), color = c, mat = m }
end

local W = Enum.Material.Wood
local P = Enum.Material.SmoothPlastic
local M = Enum.Material.Metal
local F = Enum.Material.Fabric
local G = Enum.Material.Glass
local N = Enum.Material.Neon

-- y values are part centres above the floor.
local SPECS: { [string]: { Spec } } = {
	Chair = {
		B(3, 0.4, 3, 0, 2, 0, WOOD, W),
		B(3, 3, 0.4, 0, 3.7, -1.3, WOOD, W),
		B(0.4, 1.8, 0.4, -1.2, 0.9, -1.2, DARKWOOD, W),
		B(0.4, 1.8, 0.4, 1.2, 0.9, -1.2, DARKWOOD, W),
		B(0.4, 1.8, 0.4, -1.2, 0.9, 1.2, DARKWOOD, W),
		B(0.4, 1.8, 0.4, 1.2, 0.9, 1.2, DARKWOOD, W),
	},
	Stool = { V(2.6, 0.4, 0, 2.6, 0, RED, P), V(0.6, 2.4, 0, 1.2, 0, METAL, M), V(2, 0.2, 0, 0.1, 0, METAL, M) },
	Barrel = {
		V(3.2, 4.2, 0, 2.1, 0, WOOD, W),
		V(3.35, 0.3, 0, 0.8, 0, BLACK, M),
		V(3.35, 0.3, 0, 3.4, 0, BLACK, M),
	},
	Crate = { B(3.6, 3.6, 3.6, 0, 1.8, 0, rgb(185, 140, 85), W), B(3.7, 0.4, 3.7, 0, 1.8, 0, DARKWOOD, W) },
	Lamp = {
		V(1.6, 0.3, 0, 0.15, 0, BLACK, M),
		V(0.3, 4, 0, 2.2, 0, BLACK, M),
		V(2.4, 1.6, 0, 4.8, 0, rgb(250, 230, 180), F),
	},
	Teapot = {
		S(2.6, 0, 1.4, 0, WHITE, P),
		V(1.2, 0.5, 0, 2.7, 0, WHITE, P),
		S(0.5, 0, 3.05, 0, BLUE, P),
		H(0.45, 1.6, 1.6, 1.6, 0, WHITE, P, Vector3.new(0, 0, 35)),
		H(0.4, 1.2, -1.45, 1.5, 0, BLUE, P, Vector3.new(0, 90, 0)),
	},
	Mug = {
		V(1.6, 2, 0, 1, 0, rgb(120, 190, 220), P),
		H(0.4, 1, 1.05, 1, 0, rgb(120, 190, 220), P, Vector3.new(0, 90, 0)),
	},
	Plant = {
		V(2, 1.8, 0, 0.9, 0, rgb(185, 95, 60), Enum.Material.Brick),
		S(2.8, 0, 2.9, 0, GREEN, Enum.Material.Grass),
		S(1.8, 0.6, 4, 0.3, rgb(95, 170, 85), Enum.Material.Grass),
	},
	Bucket = { V(2.2, 2.2, 0, 1.1, 0, METAL, M), H(0.15, 2.4, 0, 2.5, 0, BLACK, M, Vector3.new(0, 0, 0)) },
	Cone = {
		B(2.4, 0.3, 2.4, 0, 0.15, 0, ORANGE, P),
		V(1.6, 1.4, 0, 1, 0, ORANGE, P),
		V(1.1, 1.2, 0, 2.3, 0, WHITE, P),
		V(0.7, 0.8, 0, 3.3, 0, ORANGE, P),
	},
	Ball = { S(2.6, 0, 1.3, 0, RED, P), H(0.2, 2.65, 0, 1.3, 0, WHITE, P, Vector3.new(0, 0, 90)) },
	Books = {
		B(2.6, 0.7, 1.9, 0, 0.35, 0, BLUE, P),
		B(2.4, 0.6, 1.8, 0.1, 1.0, 0, RED, P, Vector3.new(0, 12, 0)),
		B(2.2, 0.6, 1.7, -0.1, 1.6, 0, GREEN, P, Vector3.new(0, -8, 0)),
	},
	Toaster = {
		B(2.6, 1.9, 1.5, 0, 0.95, 0, METAL, M),
		B(0.3, 0.3, 0.6, 1.4, 1.2, 0, BLACK, P),
		B(1.8, 0.2, 0.3, 0, 1.95, -0.3, BLACK, P),
		B(1.8, 0.2, 0.3, 0, 1.95, 0.3, BLACK, P),
	},
	Pot = { V(2.6, 1.6, 0, 0.8, 0, BLACK, M), H(0.3, 4.4, 0, 1.3, 0, BLACK, M), V(2.4, 0.2, 0, 1.7, 0, METAL, M) },
	Vase = {
		V(1.4, 1, 0, 0.5, 0, BLUE, Enum.Material.Glass),
		S(2, 0, 1.9, 0, BLUE, P),
		V(0.9, 1.4, 0, 3.4, 0, BLUE, P),
	},
	Cushion = { B(3, 1, 3, 0, 0.5, 0, rgb(170, 90, 160), F), S(0.5, 0, 1.0, 0, YELLOW, F) },
	Clock = {
		B(1.8, 5, 1.2, 0, 2.5, 0, DARKWOOD, W),
		V(1.4, 0.2, 0, 4.1, -0.62, WHITE, P),
		B(0.1, 0.5, 0.05, 0, 4.2, -0.7, BLACK, P),
		B(0.6, 1.2, 0.1, 0, 1.6, -0.6, YELLOW, M),
	},
	Tv = {
		B(3.6, 2.6, 2.2, 0, 2.2, 0, rgb(70, 60, 55), W),
		B(2.8, 2, 0.1, 0, 2.2, -1.12, rgb(60, 80, 90), G),
		B(0.1, 1.2, 0.1, 0.6, 4.0, 0, BLACK, M, Vector3.new(0, 0, 25)),
		B(2.6, 0.9, 1.8, 0, 0.45, 0, DARKWOOD, W),
	},
	Bin = { V(2.2, 3, 0, 1.5, 0, rgb(90, 110, 100), M), V(2.4, 0.3, 0, 3.1, 0, rgb(70, 90, 80), M) },
	Teddy = {
		S(2.2, 0, 1.2, 0, rgb(160, 110, 70), F),
		S(1.6, 0, 2.8, 0, rgb(160, 110, 70), F),
		S(0.6, -0.65, 3.5, 0, rgb(140, 95, 60), F),
		S(0.6, 0.65, 3.5, 0, rgb(140, 95, 60), F),
		S(0.5, 0, 2.6, -0.7, rgb(230, 200, 160), F),
	},
	Blocks = {
		B(1.4, 1.4, 1.4, -0.7, 0.7, 0, RED, P),
		B(1.4, 1.4, 1.4, 0.75, 0.7, 0.1, BLUE, P),
		B(1.4, 1.4, 1.4, 0, 2.1, 0, YELLOW, P, Vector3.new(0, 20, 0)),
	},
	Drum = {
		V(2.8, 1.8, 0, 0.9, 0, RED, P),
		V(2.9, 0.15, 0, 1.85, 0, WHITE, F),
		H(0.15, 2.2, 0.4, 2.3, 0, WOOD, W, Vector3.new(0, 30, 30)),
	},
	Toolbox = {
		B(3, 1.5, 1.5, 0, 0.75, 0, RED, M),
		B(2, 0.2, 0.2, 0, 1.9, 0, BLACK, M),
		B(0.2, 0.5, 0.2, -0.9, 1.6, 0, BLACK, M),
		B(0.2, 0.5, 0.2, 0.9, 1.6, 0, BLACK, M),
	},
	Tire = {
		H(3.4, 1.4, 0, 0.7, 0, BLACK, Enum.Material.Rubber, Vector3.new(0, 0, 90)),
		H(1.6, 1.45, 0, 0.7, 0, METAL, M, Vector3.new(0, 0, 90)),
	},
	PaintCan = {
		V(1.8, 2, 0, 1, 0, METAL, M),
		V(1.85, 0.8, 0, 1.0, 0, BLUE, P),
		V(1.6, 0.1, 0, 2.05, 0, rgb(120, 200, 255), P),
	},
	Pumpkin = {
		S(2.8, 0, 1.3, 0, ORANGE, P),
		S(2.0, 0.7, 1.2, 0, rgb(225, 120, 35), P),
		S(2.0, -0.7, 1.2, 0, rgb(225, 120, 35), P),
		V(0.3, 0.7, 0, 2.8, 0, GREEN, W),
	},
	Candelabra = {
		V(1.4, 0.3, 0, 0.15, 0, YELLOW, M),
		V(0.3, 3, 0, 1.6, 0, YELLOW, M),
		B(2.4, 0.25, 0.25, 0, 3.0, 0, YELLOW, M),
		V(0.3, 0.8, -1.1, 3.5, 0, WHITE, P),
		V(0.3, 0.8, 0, 3.5, 0, WHITE, P),
		V(0.3, 0.8, 1.1, 3.5, 0, WHITE, P),
	},
	Bust = {
		B(1.8, 2.4, 1.8, 0, 1.2, 0, rgb(200, 200, 205), Enum.Material.Marble),
		B(1.6, 0.9, 1.0, 0, 2.85, 0, rgb(220, 220, 225), Enum.Material.Marble),
		S(1.2, 0, 3.8, 0, rgb(220, 220, 225), Enum.Material.Marble),
	},
	Globe = {
		V(1.4, 0.3, 0, 0.15, 0, DARKWOOD, W),
		V(0.25, 1.2, 0, 0.9, 0, YELLOW, M),
		S(2.2, 0, 2.6, 0, rgb(70, 140, 210), P),
		S(1.0, 0.6, 3.0, -0.55, GREEN, P),
	},
	Kettle = {
		V(2.2, 1.6, 0, 0.8, 0, RED, M),
		S(1.6, 0, 1.6, 0, RED, M),
		H(0.3, 1.6, 0, 2.5, 0, BLACK, P),
		H(0.35, 1.2, 1.3, 1.2, 0, RED, M, Vector3.new(0, 0, 40)),
	},
}

local function spin(rot: Vector3?): CFrame
	if rot == nil then
		return CFrame.identity
	end
	return CFrame.Angles(math.rad(rot.X), math.rad(rot.Y), math.rad(rot.Z))
end

function PropCatalog.kinds(): { string }
	local list = {}
	for k in SPECS do
		table.insert(list, k)
	end
	table.sort(list)
	return list
end

function PropCatalog.has(kind: string): boolean
	return SPECS[kind] ~= nil
end

-- Builds a model of `kind` with its bottom centre at `at`. Parts are anchored.
function PropCatalog.build(kind: string, at: CFrame, parent: Instance?): Model
	local specs = SPECS[kind] or SPECS.Crate
	local model = Instance.new("Model")
	model.Name = kind
	local top = 0
	local main: BasePart? = nil
	for i, s in specs do
		local part: BasePart
		if s.shape == "S" then
			local p = Instance.new("Part")
			p.Shape = Enum.PartType.Ball
			part = p
		elseif s.shape == "V" or s.shape == "H" then
			local p = Instance.new("Part")
			p.Shape = Enum.PartType.Cylinder
			part = p
		elseif s.shape == "W" then
			part = Instance.new("WedgePart")
		else
			part = Instance.new("Part")
		end
		part.Name = if i == 1 then "Main" else "Piece" .. i
		part.Size = s.size
		part.Color = s.color
		part.Material = s.mat or P
		part.Anchored = true
		part.TopSurface = Enum.SurfaceType.Smooth
		part.BottomSurface = Enum.SurfaceType.Smooth
		local rot = spin(s.rot)
		if s.shape == "V" then
			rot = CFrame.Angles(0, 0, math.rad(90)) * rot
		end
		part.CFrame = at * CFrame.new(s.pos) * rot
		part.Parent = model
		top = math.max(top, s.pos.Y + math.max(s.size.X, s.size.Y, s.size.Z) / 2)
		if i == 1 then
			main = part
		end
	end
	model.PrimaryPart = main
	if main then
		main.PivotOffset = main.CFrame:ToObjectSpace(at)
	end
	model:SetAttribute("Kind", kind)
	model:SetAttribute("Height", top)
	CollectionService:AddTag(model, "PP_Prop") -- the client swaps in the sculpted shape
	model.Parent = parent
	return model
end

-- Glow and particles for a rare form ("Golden Teapot").
function PropCatalog.applyMutation(model: Model, mutation: string)
	local looks: { [string]: { color: Color3, mat: Enum.Material, fx: Color3 } } = {
		Frosted = { color = rgb(190, 230, 255), mat = Enum.Material.Ice, fx = rgb(220, 245, 255) },
		Volcanic = { color = rgb(90, 30, 20), mat = Enum.Material.CrackedLava, fx = rgb(255, 120, 30) },
		Glitched = { color = rgb(170, 60, 255), mat = N, fx = rgb(60, 255, 220) },
		VoidForged = { color = rgb(25, 10, 40), mat = Enum.Material.Slate, fx = rgb(150, 60, 255) },
		Golden = { color = rgb(255, 205, 60), mat = Enum.Material.Foil, fx = rgb(255, 230, 120) },
	}
	local look = looks[mutation]
	if look == nil then
		return
	end
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			d.Color = look.color
			d.Material = look.mat
		end
	end
	local main = model.PrimaryPart
	if main then
		local fx = Instance.new("ParticleEmitter")
		fx.Name = "RareFx"
		fx.Color = ColorSequence.new(look.fx)
		fx.LightEmission = 1
		fx.Rate = 8
		fx.Lifetime = NumberRange.new(0.6, 1.2)
		fx.Speed = NumberRange.new(1, 3)
		fx.Size = NumberSequence.new(0.35, 0)
		fx.SpreadAngle = Vector2.new(180, 180)
		fx.Parent = main
		local light = Instance.new("PointLight")
		light.Color = look.fx
		light.Range = 8
		light.Brightness = 1.5
		light.Parent = main
	end
	model:SetAttribute("Mutation", mutation)
end

-- Hub-only cosmetic: tint the main piece with the equipped skin colour.
function PropCatalog.skinColor(skin: string): Color3?
	local colors: { [string]: Color3 } = {
		Candy = rgb(255, 140, 190),
		Polka = rgb(90, 200, 255),
		Plaid = rgb(200, 60, 60),
		Marble = rgb(230, 230, 235),
		Neon = rgb(60, 255, 160),
		Frosted = rgb(190, 230, 255),
		Aurora = rgb(140, 120, 255),
		Volcanic = rgb(255, 100, 30),
		Glitched = rgb(170, 60, 255),
		VoidForged = rgb(60, 20, 90),
		Golden = rgb(255, 205, 60),
	}
	return colors[skin]
end

return PropCatalog
