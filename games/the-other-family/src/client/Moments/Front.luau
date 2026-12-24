--!strict
--[[ The front of the house on two hinges, like a doll's house. Takes whatever lies in the world's folder "Front", cuts
what crosses the middle in two and turns both halves. The front door is cut in two as well: that makes it a double door,
which can also open by itself when somebody runs out.

  local f = Front.new(world)   f:open(0 to 1)   f:door(0 to 1)   f.angle ]]
local Make = require(script.Parent.Parent.Look.Make)
local World = require(script.Parent.Parent.Look.World)

local Front = {}
Front.__index = Front

local V, C, A = Vector3.new, CFrame.new, CFrame.Angles
local WIDE = math.rad(118)
local DOOR = math.rad(104)
local MIDDLE = 43 -- house studs

type Half = { hinge: CFrame, side: number, parts: { BasePart }, home: { CFrame } }
type Leaf = { hinge: CFrame, side: number, parts: { BasePart }, home: { CFrame }, half: Half }
export type Front = typeof(setmetatable(
	{} :: { halves: { Half }, leaves: { Leaf }, amount: number, doors: number, lights: { PointLight }, glow: number },
	Front
))

local function leaf(folder: Instance, side: number): { BasePart }
	-- half of the front door: boards, three panels, brass. side -1 = small x
	local o = World.Origin + V(MIDDLE + side * 1.25, 0, -0.75)
	local green, dark = Color3.fromRGB(58, 92, 80), Color3.fromRGB(38, 62, 56)
	local gold = Color3.fromRGB(196, 150, 70)
	local parts: { BasePart } = {}
	local function add(size: Vector3, at: Vector3, color: Color3, m: Enum.Material, shape: Enum.PartType?)
		local p = Make.part(folder, size, C(o + at), color, m, shape)
		p.Name = "Door"
		table.insert(parts, p)
	end
	add(V(2.44, 8.9, 0.32), V(0, 4.45, 0), green, Enum.Material.Wood)
	for _, z in { -0.2, 0.2 } do
		for _, y in { 1.5, 4.3, 7.2 } do
			add(V(1.7, if y > 7 then 2 else 2.3, 0.12), V(0, y, z), dark, Enum.Material.Wood)
		end
		add(V(0.3, 0.3, 0.3), V(-side * 0.85, 3.9, z * 1.8), gold, Enum.Material.Metal, Enum.PartType.Ball)
		add(V(0.34, 1, 0.06), V(-side * 0.85, 3.8, z * 1.25), gold, Enum.Material.Metal)
	end
	return parts
end

-- a lantern on an iron arm beside the door
local function lantern(folder: Instance, x: number): PointLight
	local o = World.Origin + V(x, 7.2, -2)
	local iron = Color3.fromRGB(38, 34, 40)
	local function add(size: Vector3, at: Vector3, color: Color3, m: Enum.Material): BasePart
		local p = Make.part(folder, size, C(o + at), color, m)
		p.Name = "Lantern"
		return p
	end
	add(V(0.16, 0.16, 1), V(0, 1.15, 0.3), iron, Enum.Material.Metal)
	add(V(0.16, 0.5, 0.16), V(0, 0.95, 0), iron, Enum.Material.Metal)
	add(V(0.95, 0.16, 0.95), V(0, 0.7, 0), iron, Enum.Material.Metal)
	add(V(0.5, 0.2, 0.5), V(0, 0.86, 0), iron, Enum.Material.Metal)
	add(V(0.86, 0.14, 0.86), V(0, -0.72, 0), iron, Enum.Material.Metal)
	for _, sx in { -1, 1 } do
		for _, sz in { -1, 1 } do
			add(V(0.1, 1.35, 0.1), V(sx * 0.36, 0, sz * 0.36), iron, Enum.Material.Metal)
		end
	end
	local flame = add(V(0.34, 0.62, 0.34), V(0, -0.28, 0), Color3.fromRGB(255, 190, 104), Enum.Material.Neon)
	local l = Instance.new("PointLight")
	l.Color, l.Range, l.Brightness, l.Enabled = Color3.fromRGB(255, 176, 92), 24, 0, false
	l.Parent = flame
	return l
end

function Front.new(world: World.World): Front
	local o = World.Origin
	local lights = { lantern(world.open, 38.6), lantern(world.open, 47.4) }
	local halves: { Half } = {}
	for i, side in { -1, 1 } do
		halves[i] = {
			hinge = C(o + V(if side < 0 then -1.1 else 87.1, 0, -1)),
			side = side,
			parts = {},
			home = {},
		}
	end
	local mid = o.X + MIDDLE
	for _, d in world.open:GetDescendants() do
		if d:IsA("BasePart") then
			local cf, s = d.CFrame, d.Size
			local wide = math.abs(cf.RightVector.X) * s.X / 2
			if
				d:IsA("Part")
				and wide > 0.2
				and math.abs(cf.RightVector.X) > 0.999
				and math.abs(cf.X - mid) < wide - 0.1
			then
				-- lies across the middle: two pieces
				local x0, x1 = cf.X - wide, cf.X + wide
				for i, piece in { { x0, mid }, { mid, x1 } } do
					local p = d:Clone()
					p.Size = V(piece[2] - piece[1], s.Y, s.Z)
					p.CFrame = cf - V(cf.X - (piece[1] + piece[2]) / 2, 0, 0)
					p.Parent = d.Parent
					table.insert(halves[i].parts, p)
				end
				d:Destroy()
			else
				table.insert(halves[if cf.X < mid then 1 else 2].parts, d)
			end
		end
	end
	local leaves: { Leaf } = {}
	for i, side in { -1, 1 } do
		local parts = leaf(world.open, side)
		leaves[i] = {
			hinge = C(o + V(MIDDLE + side * 2.5, 0, -0.75)),
			side = side,
			parts = parts,
			home = {},
			half = halves[i],
		}
		for j, p in parts do
			leaves[i].home[j] = p.CFrame
		end
	end
	for _, h in halves do
		for j, p in h.parts do
			h.home[j] = p.CFrame
		end
	end
	return setmetatable(
			{ halves = halves, leaves = leaves, amount = 0, doors = 0, lights = lights, glow = 0 },
			Front
		) :: Front
end

local function turn(self: Front)
	local parts: { BasePart }, to: { CFrame } = {}, {}
	local moves: { CFrame } = {}
	for i, h in self.halves do
		local m = h.hinge * A(0, -h.side * WIDE * self.amount, 0) * h.hinge:Inverse()
		moves[i] = m
		for j, p in h.parts do
			table.insert(parts, p)
			table.insert(to, m * h.home[j])
		end
	end
	for i, l in self.leaves do
		local m = moves[i] * l.hinge * A(0, l.side * DOOR * self.doors, 0) * l.hinge:Inverse()
		for j, p in l.parts do
			table.insert(parts, p)
			table.insert(to, m * l.home[j])
		end
	end
	workspace:BulkMoveTo(parts, to, Enum.BulkMoveMode.FireCFrameChanged)
end

function Front.open(self: Front, amount: number)
	if math.abs(amount - self.amount) > 0.0001 then
		self.amount = amount
		turn(self)
	end
end
-- the lanterns burn only while somebody sees them, because their light would come through the wall
function Front.lamps(self: Front, on: boolean, dt: number)
	local to = if on then 1 else 0
	if self.glow ~= to then
		self.glow = if on then math.min(1, self.glow + dt * 1.6) else math.max(0, self.glow - dt * 1.6)
		for _, l in self.lights do
			l.Enabled, l.Brightness = self.glow > 0, 2.2 * self.glow
		end
	end
end
-- opens inwards, 0 to 1
function Front.door(self: Front, amount: number)
	if math.abs(amount - self.doors) > 0.0001 then
		self.doors = amount
		turn(self)
	end
end

return Front
