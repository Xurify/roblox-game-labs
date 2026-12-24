--!strict
-- A wardrobe to hide in: one wide door with three real gaps at the height of your eyes. From inside you see the room
-- through them, nothing is painted.
--   local w = Wardrobe.new(parent, origin, place, colour, floor)     place = Contract wardrobe; floor(x, z) = height there
--   w:swing(seconds)      the door opens and shuts again
--   w:dark(on)            you are in it: black inside, only the gaps are bright
--   w.eye                 CFrame of your eyes in there, looking out
--   w.knob                Vector3, where the button hangs
--   w:step(dt)
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared", 10)
local Fit = require(Shared.Sim.Fit)
local House = require(Shared.Sim.House)
local Make = require(script.Parent.Make)
local Wood = require(script.Parent.Wood)

local Wardrobe = {}
Wardrobe.__index = Wardrobe
local v3, cf = Vector3.new, CFrame.new
local BLACK = Color3.fromRGB(3, 3, 5)
local W, D, H = Fit.W, Fit.D, Fit.H
local EYE = 4.75
local GAP, SLAT = 0.17, 0.15 -- the three gaps and the two slats between them

export type Wardrobe = typeof(setmetatable(
	{} :: {
		folder: Model,
		leaf: { { part: BasePart, off: CFrame } },
		hinge: CFrame,
		eye: CFrame,
		knob: Vector3,
		all: { { part: BasePart, colour: Color3, mat: Enum.Material } },
		open: number,
		till: number,
		solid: BasePart,
	},
	Wardrobe
))

function Wardrobe.new(parent: Instance, origin: Vector3, place: any, colour: Color3, floor: number): Wardrobe
	local f = House.face[place.face]
	local at = origin + v3(place.x, floor, place.z)
	local out = v3(f[1], 0, f[2])
	local base = CFrame.lookAt(at, at + out) * cf(0, 0, -0.5) -- its back stands on the wall
	local into = Instance.new("Model")
	into.Name = "Hide" .. place.id
	local dark = colour:Lerp(Color3.new(), 0.3)
	local all: { any } = {}
	local function box(x0: number, x1: number, y0: number, y1: number, z0: number, z1: number, c: Color3): BasePart
		local p = Wood.box(into, base, x0, x1, y0, y1, z0, z1, c)
		table.insert(all, { part = p, colour = c, mat = p.Material })
		return p
	end
	local h = W / 2
	-- foot, sides, back, top; the cornice stands out
	box(-h - 0.06, h + 0.06, 0, 0.6, 0, D + 0.06, dark)
	box(-h, -h + 0.22, 0.6, H - 0.7, 0, D - 0.02, colour)
	box(h - 0.22, h, 0.6, H - 0.7, 0, D - 0.02, colour)
	box(-h + 0.22, h - 0.22, 0.6, H - 0.7, 0, 0.17, dark)
	box(-h - 0.04, h + 0.04, H - 0.7, H - 0.3, 0, D + 0.04, colour)
	box(-h - 0.16, h + 0.16, H - 0.3, H, 0, D + 0.18, dark)
	-- the door, built round the gaps
	local leaf: { any } = {}
	local hinge = base * cf(-h + 0.24, 0, -(D - 0.1))
	local function door(x0: number, x1: number, y0: number, y1: number, z0: number, z1: number, c: Color3)
		local p = box(x0, x1, y0, y1, z0, z1, c)
		p.CastShadow = true
		table.insert(leaf, { part = p, off = hinge:ToObjectSpace(p.CFrame) })
	end
	local x0, x1 = -h + 0.24, h - 0.24
	local z0, z1 = D - 0.2, D
	local low = EYE - (GAP * 3 + SLAT * 2) / 2
	local top = low + GAP * 3 + SLAT * 2
	door(x0, x0 + 0.42, 0.64, H - 0.74, z0, z1, colour)
	door(x1 - 0.42, x1, 0.64, H - 0.74, z0, z1, colour)
	door(x0 + 0.42, x1 - 0.42, 0.64, low, z0, z1 - 0.03, colour)
	door(x0 + 0.42, x1 - 0.42, top, H - 0.74, z0, z1 - 0.03, colour)
	for i = 1, 2 do
		local y = low + GAP * i + SLAT * (i - 1)
		door(x0 + 0.42, x1 - 0.42, y, y + SLAT, z0 + 0.04, z1 - 0.06, dark)
	end
	door(x0 + 0.8, x1 - 0.8, 1.2, low - 0.5, z1 - 0.05, z1 + 0.05, dark)
	door(x0 + 0.8, x1 - 0.8, top + 0.5, H - 1.3, z1 - 0.05, z1 + 0.05, dark)
	local knob = Wood.box(
		into,
		base,
		x1 - 0.34,
		x1 - 0.08,
		3.7,
		3.96,
		z1,
		z1 + 0.26,
		Color3.fromRGB(204, 158, 82),
		Enum.Material.Metal
	)
	knob.Shape = Enum.PartType.Ball
	table.insert(leaf, { part = knob, off = hinge:ToObjectSpace(knob.CFrame) })
	local solid = Make.part(into, v3(W, H, D), base * cf(0, H / 2, -D / 2), colour, nil, true)
	solid.Transparency = 1
	solid.CastShadow = false
	solid.Name = "HideBlock"
	into.Parent = parent
	return setmetatable({
		folder = into,
		leaf = leaf,
		hinge = hinge,
		eye = base * cf(0, EYE, -(D - 1.15)),
		knob = (base * cf(x1 - 0.3, 4, -D - 0.5)).Position,
		all = all,
		open = 0,
		till = 0,
		solid = solid,
	}, Wardrobe) :: any
end

function Wardrobe.swing(self: Wardrobe, seconds: number)
	self.till = os.clock() + seconds
end

function Wardrobe.dark(self: Wardrobe, on: boolean)
	for _, a in self.all do
		a.part.Color = if on then BLACK else a.colour
		a.part.Material = if on then Enum.Material.SmoothPlastic else a.mat
	end
end

function Wardrobe.step(self: Wardrobe, dt: number)
	local want = if os.clock() < self.till then 1 else 0
	if want == self.open then
		return
	end
	local by = dt / 0.28
	self.open = if want > self.open then math.min(1, self.open + by) else math.max(0, self.open - by)
	local k = self.open * self.open * (3 - 2 * self.open)
	local at = self.hinge * CFrame.Angles(0, k * math.rad(105), 0)
	for _, l in self.leaf do
		l.part.CFrame = at * l.off
	end
end

return Wardrobe
