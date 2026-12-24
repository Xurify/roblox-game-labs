--!strict
--[[ Leaves and snow that go through the house: at the end they pour in from both sides, room by room, through the doors,
and meet in the middle. Also the heap you land in when you run out of the house. Real little pieces that turn in the light,
moved all at once.

  local d = Drift.pour()   d:step(clock)   Drift.heap(where, season)   :step(clock)   :destroy() ]]
local Make = require(script.Parent.Parent.Look.Make)
local World = require(script.Parent.Parent.Look.World)

local Drift = {}
Drift.__index = Drift

local V, C, A = Vector3.new, CFrame.new, CFrame.Angles
local FAR = C(0, -900, 0)
local LEAVES = {
	Color3.fromRGB(226, 132, 46),
	Color3.fromRGB(196, 74, 40),
	Color3.fromRGB(238, 178, 66),
	Color3.fromRGB(148, 52, 58),
	Color3.fromRGB(206, 104, 34),
}

Drift.Leaves = LEAVES

type Bit = {
	part: BasePart,
	from: Vector3,
	to: Vector3,
	start: number,
	time: number,
	seed: number,
	spin: Vector3,
	floor: number,
	high: number,
}
export type Drift = typeof(setmetatable(
	{} :: { folder: Folder, bits: { Bit }, parts: { BasePart }, to: { CFrame }, kind: string },
	Drift
))

local function ease(t: number): number
	t = math.clamp(t, 0, 1)
	return t * t * (3 - 2 * t)
end

-- a leaf is a flat oval, not a square
function Drift.leaf(parent: Instance, size: number, at: CFrame, color: Color3): BasePart
	local p = Make.part(parent, V(size, 0.05, size * 0.58), at, color, Enum.Material.SmoothPlastic)
	local round = Instance.new("SpecialMesh")
	round.MeshType = Enum.MeshType.Sphere
	round.Parent = p
	p.CastShadow = false
	return p
end

local function bit(folder: Folder, season: number, rng: Random): BasePart
	local p
	if season == 1 then
		local s = rng:NextNumber(0.42, 0.9)
		p = Drift.leaf(folder, s, FAR, LEAVES[rng:NextInteger(1, #LEAVES)])
	else
		local s = rng:NextNumber(0.18, 0.42)
		p = Make.part(
			folder,
			V(s, s, s),
			FAR,
			Color3.fromRGB(240, 247, 255),
			Enum.Material.SmoothPlastic,
			Enum.PartType.Ball
		)
	end
	p.CastShadow = false
	return p
end

local function new(kind: string): (Drift, Folder)
	local folder = Instance.new("Folder")
	folder.Name = "Drift"
	folder.Parent = workspace
	return setmetatable({ folder = folder, bits = {}, parts = {}, to = {}, kind = kind }, Drift) :: Drift, folder
end

local FLOORS = { { 0, 0, 86 }, { 13, 0, 86 }, { 26, 29, 57 } } -- height, x from, x to
-- autumn comes in at small x, winter at large x
function Drift.pour(): Drift
	local self, folder = new("pour")
	local rng = Random.new(4)
	for i = 1, 380 do
		local season = if i % 5 < 2 then 1 else 2
		local f = FLOORS[if i % 9 < 4 then 1 elseif i % 9 < 8 then 2 else 3]
		local wide = f[3] - f[2]
		-- most of them go far, so that the middle is where they meet
		local reach = (0.06 + 0.5 * rng:NextNumber() ^ 0.75) * wide
		local x0, x1 = f[2] - 5, f[2] + reach
		if season == 2 then
			x0, x1 = f[3] + 5, f[3] - reach
		end
		local z = rng:NextNumber(1.5, 20)
		self.bits[i] = {
			part = bit(folder, season, rng),
			from = V(x0, 0, rng:NextNumber(8, 13)),
			to = V(x1, 0, z),
			start = rng:NextNumber() ^ 1.2 * 1.3,
			time = 0.9 + math.abs(x1 - x0) / 24 + rng:NextNumber(0, 0.7),
			seed = rng:NextNumber(0, 100),
			spin = V(rng:NextNumber(2, 7), rng:NextNumber(1, 5), rng:NextNumber(-4, 4)),
			floor = f[1] + 0.06,
			high = rng:NextNumber(1.2, 9),
		}
	end
	return self
end

-- you landed: it flies up round you and comes down again
function Drift.heap(where: Vector3, season: number): Drift
	local self, folder = new("heap")
	local rng = Random.new()
	-- the light of the evening or of the snow round you, or you would sit in the dark
	local lit = Make.part(folder, V(0.2, 0.2, 0.2), C(where + V(0, 7, 3)), Color3.new(1, 1, 1))
	lit.Transparency = 1
	local l = Instance.new("PointLight")
	l.Color = if season == 1 then Color3.fromRGB(255, 160, 96) else Color3.fromRGB(150, 186, 255)
	l.Range, l.Brightness = 30, 2
	l.Parent = lit
	for i = 1, 150 do
		local a, r = rng:NextNumber(0, math.pi * 2), 1.4 + rng:NextNumber() ^ 0.7 * 5.4
		local lies = i > 95
		self.bits[i] = {
			part = bit(folder, season, rng),
			from = where + V(math.cos(a), 0, math.sin(a)) * (if lies then r else 1.3),
			to = where + V(math.cos(a), 0, math.sin(a)) * r,
			start = if lies then -9 else rng:NextNumber(0, 0.12),
			time = rng:NextNumber(1.7, 3.6),
			seed = rng:NextNumber(0, 100),
			spin = V(rng:NextNumber(2, 7), rng:NextNumber(1, 5), rng:NextNumber(-4, 4)),
			floor = where.Y + rng:NextNumber(0.05, 0.5) * math.clamp(1.6 - r / 4.5, 0.1, 1),
			high = rng:NextNumber(3, 8),
		}
	end
	return self
end

function Drift.step(self: Drift, clock: number)
	local o = World.Origin
	for i, b in self.bits do
		local t = clock - b.start
		local cf = FAR
		if t > 0 then
			local u = math.clamp(t / b.time, 0, 1)
			local wild = 1 - u ^ 3
			local s = b.seed
			local turn = A(b.spin.X * t * wild + s, b.spin.Y * t * wild + s * 2, b.spin.Z * t * wild)
			if u >= 1 then
				turn = A(math.sin(s) * 0.2, s, math.cos(s * 3) * 0.2)
			end
			if self.kind == "pour" then
				local w = 1 - (1 - u) ^ 1.7
				local x = b.from.X + (b.to.X - b.from.X) * w
				local z = b.from.Z + (b.to.Z - b.from.Z) * ease(u * 1.3)
				local y = b.high * (0.55 + 0.45 * math.sin(u * 5 + s)) * (1 - ease((u - 0.62) / 0.38))
				-- through the doors, not through the walls
				for _, wall in { 28.5, 57.5 } do
					local near = 1 - ease(math.abs(x - wall) / 5)
					if near > 0 then
						z += (10.5 + math.sin(s) * 1.8 - z) * near
						y = math.min(y, 11 - 4 * near)
					end
				end
				z += math.noise(t * 1.3, s) * 3 * wild
				y += math.noise(t * 1.7, s, 4) * 2 * wild
				cf = C(o + V(x, b.floor + math.max(0, y), math.clamp(z, 0.6, 21.4))) * turn
			else
				local out = 1 - (1 - math.min(1, u * 2.2)) ^ 2
				local p = b.from:Lerp(b.to, out)
				local y = b.high * math.sin(math.min(1, u ^ 0.62) * math.pi)
				local sway = V(math.noise(t, s), 0, math.noise(s, t)) * 2.2 * wild
				if b.start < 0 then
					y, sway = 0, Vector3.zero
				end
				cf = C(V(p.X, b.floor + math.max(0, y), p.Z) + sway) * turn
			end
		end
		self.parts[i], self.to[i] = b.part, cf
	end
	workspace:BulkMoveTo(self.parts, self.to, Enum.BulkMoveMode.FireCFrameChanged)
end

function Drift.destroy(self: Drift)
	self.folder:Destroy()
end

return Drift
