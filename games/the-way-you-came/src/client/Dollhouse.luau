--!strict
-- A small open model of the floor you just left. Two pegs walk through it: you, and the one behind you.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared", 10)
local RoomsSim = require(Shared.Sim.Rooms)
local Make = require(script.Parent.House.Make)
local Moods = require(script.Parent.House.Moods)
local Furniture = require(script.Parent.House.Furniture)

local Dollhouse = {}
Dollhouse.__index = Dollhouse

local part, pace = Make.part, Make.pace
local v3, cf = Vector3.new, CFrame.new
local OUT = { [0] = v3(0, 0, 1), [1] = v3(1, 0, 0), [2] = v3(0, 0, -1), [3] = v3(-1, 0, 0) }
local Mat = Enum.Material
local OFF = Color3.fromRGB(150, 118, 84)

export type Peg = { model: Model, tall: number }
export type Dollhouse = typeof(setmetatable(
	{} :: {
		model: Model,
		place: (number, number) -> Vector3, -- house studs to a spot in the model
		scale: number,
		pegs: { [string]: Peg },
		lights: { [number]: BasePart },
		mood: Moods.Mood,
		tall: number,
	},
	Dollhouse
))

local function peg(parent: Instance, tall: number, body: Color3, head: Color3, scarf: Color3): Peg
	local m = Instance.new("Model")
	local b = part(
		m,
		v3(tall * 0.62, tall * 0.36, tall * 0.36),
		cf(0, tall * 0.33, 0) * CFrame.Angles(0, 0, math.pi / 2),
		body,
		Mat.SmoothPlastic
	)
	b.Shape = Enum.PartType.Cylinder
	local n = part(
		m,
		v3(tall * 0.09, tall * 0.42, tall * 0.42),
		cf(0, tall * 0.6, 0) * CFrame.Angles(0, 0, math.pi / 2),
		scarf,
		Mat.Fabric
	)
	n.Shape = Enum.PartType.Cylinder
	local h = part(m, Vector3.one * tall * 0.4, cf(0, tall * 0.8, 0), head, Mat.SmoothPlastic)
	h.Shape = Enum.PartType.Ball
	b.PivotOffset = b.CFrame:Inverse()
	m.PrimaryPart = b
	m.Parent = parent
	return { model = m, tall = tall }
end

function Dollhouse.new(house: any, at: CFrame, size: number, parent: Instance): Dollhouse
	local mood = Moods[house.mood] or Moods.moss
	local model = Instance.new("Model")
	model.Name = "Dollhouse"
	local x0: number = math.huge
	local z0: number = math.huge
	local x1: number = -math.huge
	local z1: number = -math.huge
	for _, r in house.rooms do
		x0 = math.min(x0, r.x)
		z0 = math.min(z0, r.z)
		x1 = math.max(x1, r.x + r.w)
		z1 = math.max(z1, r.z + r.d)
	end
	local span = math.max(x1 - x0, z1 - z0) * 10
	local s = size / span
	local cx, cz = (x0 + x1) * 5, (z0 + z1) * 5
	local function place(x: number, z: number): Vector3
		-- seen from the south, so east stays on the right hand of somebody looking north
		return at * v3((x - cx) * s, 0, (z - cz) * s)
	end
	local tall = math.max(7.5 * s, 0.34)
	local base = part(
		model,
		v3((x1 - x0) * 10 * s + 0.5, 0.18, (z1 - z0) * 10 * s + 0.5),
		at * cf(0, 0.09, 0),
		mood.dark,
		Mat.Wood
	)
	base.Name = "Base"
	local top = 0.18
	local grid: { [number]: any } = {}
	for i, r in house.rooms do
		for x = r.x, r.x + r.w - 1 do
			for z = r.z, r.z + r.d - 1 do
				grid[x * 1000 + z] = r
			end
		end
		local c
		if r.kind == "hall" then
			c = mood.rugA:Lerp(mood.floor, 0.35)
		elseif r.kind == "court" then
			c = Color3.fromRGB(96, 116, 150)
		elseif r.kind == "stairwell" then
			c = mood.trim
		else
			local f = RoomsSim.kinds[r.kind].floor
			c = if f == "tiles"
				then mood.trim:Lerp(mood.wall, 0.45)
				else mood.floor:Lerp(mood.trim, 0.12 + (i % 3) * 0.1)
		end
		local p = place((r.x + r.w / 2) * 10, (r.z + r.d / 2) * 10)
		part(
			model,
			v3(r.w * 10 * s, 0.06, r.d * 10 * s),
			at.Rotation + p + v3(0, top, 0),
			c,
			if r.kind == "court" then Mat.Slate else Mat.Wood
		)
		if r.kind == "court" and r.w * r.d >= 9 then
			local tree = place((r.x + r.w * 0.66) * 10, (r.z + r.d * 0.62) * 10)
			Furniture.mini("tree", mood, at.Rotation + tree + v3(0, top + 0.03, 0), model, s)
		end
		if r.kind == "stairwell" then
			for k = 0, 5 do
				local q = place((r.x + 0.5 + k * 0.42) * 10, (r.z + 3.5) * 10)
				part(
					model,
					v3(4 * s, (k + 1) * 2 * s, 8 * s),
					at.Rotation + q + v3(0, top + (k + 1) * s, 0),
					mood.trim,
					Mat.Wood
				)
			end
		else
			for _, it in r.items do
				local d = RoomsSim.items[it.what]
				local q = place(it.x, it.z)
				if d then
					local spot = at.Rotation * CFrame.lookAt(Vector3.zero, OUT[it.face]).Rotation
						+ q
						+ v3(0, top + 0.03, 0)
					Furniture.mini(it.what, mood, spot, model, s)
				end
			end
		end
		pace()
	end
	-- walls: runs of cell edges between different rooms, with gaps where the doors are
	local gaps: { [string]: number } = {}
	for _, d in house.doors do
		gaps[string.format("%d_%d", d.x, d.z)] = if d.style == "open" then 5 elseif d.style == "arch" then 3 else 2.2
	end
	local thick = math.max(0.9 * s, 0.05)
	local function run(ax: number, az: number, bx: number, bz: number)
		local p, q = place(ax, az), place(bx, bz)
		local len = (q - p).Magnitude
		if len > 0.01 then
			local mid = (p + q) / 2 + v3(0, top + tall / 2, 0)
			local along = ax ~= bx
			part(
				model,
				if along then v3(len + thick, tall, thick) else v3(thick, tall, len + thick),
				at.Rotation + mid,
				mood.wall,
				Mat.SmoothPlastic
			)
			part(
				model,
				if along then v3(len + thick, 0.04, thick * 1.5) else v3(thick * 1.5, 0.04, len + thick),
				at.Rotation + mid + v3(0, tall / 2, 0),
				mood.trim,
				Mat.Wood
			)
			pace()
		end
	end
	for z = z0, z1 do
		local from: number? = nil
		for x = x0, x1 do
			local a, b = grid[x * 1000 + z - 1], grid[x * 1000 + z]
			local wall = x < x1 and a ~= b and (a == nil or b == nil or a.kind ~= "court" or b.kind ~= "court")
			local gap = wall and gaps[string.format("%d_%d", x * 10 + 5, z * 10)]
			if wall and from == nil then
				from = x * 10
			end
			if from and (not wall or gap) then
				run(from, z * 10, if gap then x * 10 + 5 - gap else x * 10, z * 10)
				from = if gap then x * 10 + 5 + gap else nil
			end
		end
	end
	for x = x0, x1 do
		local from: number? = nil
		for z = z0, z1 do
			local a, b = grid[(x - 1) * 1000 + z], grid[x * 1000 + z]
			local wall = z < z1 and a ~= b and (a == nil or b == nil or a.kind ~= "court" or b.kind ~= "court")
			local gap = wall and gaps[string.format("%d_%d", x * 10, z * 10 + 5)]
			if wall and from == nil then
				from = z * 10
			end
			if from and (not wall or gap) then
				run(x * 10, from, x * 10, if gap then z * 10 + 5 - gap else z * 10)
				from = if gap then z * 10 + 5 + gap else nil
			end
		end
	end
	local lights = {}
	for _, l in house.lamps do
		local b = part(
			model,
			Vector3.one * math.max(1.7 * s, 0.12),
			at.Rotation + place(l.x, l.z) + v3(0, top + tall * 0.75, 0),
			OFF,
			Mat.SmoothPlastic
		)
		b.Shape = Enum.PartType.Ball
		b.CastShadow = false
		lights[l.id] = b
	end
	if house.key then
		local k = part(
			model,
			Vector3.one * math.max(2 * s, 0.16),
			at.Rotation + place(house.key.x, house.key.z) + v3(0, top + tall * 0.4, 0),
			Color3.fromRGB(224, 176, 84),
			Mat.Metal
		)
		k.Shape = Enum.PartType.Ball
	end
	-- the tall furniture of the narrow pieces
	for i, b in house.blocks or {} do
		local high = math.min(b.h, 8.5) * s
		local colour = ({
			bookcase = Color3.fromRGB(126, 78, 48),
			wardrobe = Color3.fromRGB(104, 62, 44),
			dresser = Color3.fromRGB(146, 96, 60),
			crates = Color3.fromRGB(176, 134, 86),
		} :: { [string]: Color3 })[b.what] or Color3.fromRGB(126, 78, 48)
		local p = place(b.x, b.z)
		part(
			model,
			v3(b.w * s, high, b.d * s),
			at.Rotation + p + v3(0, top + high / 2, 0),
			colour:Lerp(mood.dark, (i % 3) * 0.12),
			Mat.Wood
		)
		part(
			model,
			v3(b.w * s + 0.05, 0.04, b.d * s + 0.05),
			at.Rotation + p + v3(0, top + high, 0),
			colour:Lerp(mood.trim, 0.35),
			Mat.Wood
		)
		pace()
	end
	if house.gate then
		-- the needles, always up in the model
		local g = house.gate
		for i = -2, 2 do
			local p = place(g.x + g.nz * i * 1.6, g.z + g.nx * i * 1.6)
			local n = part(
				model,
				Vector3.one * 0.13,
				at.Rotation + p + v3(0, top + tall + 0.12, 0),
				Color3.fromHex("FFC94A"),
				Mat.Metal
			)
			n.Shape = Enum.PartType.Ball
		end
	end
	local h = math.clamp(9 * s, 0.5, 0.9)
	local self: Dollhouse = setmetatable({
		model = model,
		place = function(x: number, z: number): Vector3
			return place(x, z) + v3(0, top + 0.04, 0)
		end,
		scale = s,
		pegs = {
			you = peg(model, h, Color3.fromRGB(238, 226, 202), Color3.fromRGB(240, 206, 168), mood.rugA),
			it = peg(model, h, Color3.fromRGB(66, 52, 56), Color3.fromRGB(206, 164, 116), mood.rugA),
		},
		lights = lights,
		mood = mood,
		tall = tall,
	}, Dollhouse) :: any
	for _, p in self.pegs do
		p.model:PivotTo(cf(0, -500, 0))
	end
	model.Parent = parent
	return self
end

local function along(path: { { number } }, t: number, i: number): (number?, number?, number)
	local n = #path
	if n == 0 or t < path[1][1] then
		return nil, nil, 1
	end
	while i < n and path[i + 1][1] <= t do
		i += 1
	end
	local a, b = path[i], path[math.min(i + 1, n)]
	local k = if b[1] > a[1] then math.clamp((t - a[1]) / (b[1] - a[1]), 0, 1) else 0
	return a[2] + (b[2] - a[2]) * k, a[3] + (b[3] - a[3]) * k, i
end

-- Walks both pegs from the first step to the closest moment. each(k, spot) runs every frame; true stops it early.
function Dollhouse.replay(self: Dollhouse, result: any, seconds: number, each: (number, Vector3, Vector3?) -> boolean)
	local route = result.routes[1]
	if not route or #route.path == 0 then
		return
	end
	local last = route.path[#route.path][1]
	local stop = math.min(result.stopAt or last, last)
	local path, delay = route.path, result.delay
	local colours: { [string]: Color3 } = { you = self.mood.rugB, it = Color3.fromRGB(20, 16, 22) }
	for key, colour in colours do
		local p = self.pegs[key]
		local w = math.max(p.tall * 0.12, 0.05)
		local a, b = Instance.new("Attachment"), Instance.new("Attachment")
		a.Position, b.Position = v3(-w, 0, 0), v3(w, 0, 0)
		-- the body lies on its side: keep the ribbon flat on the floor
		a.CFrame = (p.model.PrimaryPart :: BasePart).CFrame:ToObjectSpace(p.model:GetPivot() * cf(0, 0.03, -w))
		b.CFrame = (p.model.PrimaryPart :: BasePart).CFrame:ToObjectSpace(p.model:GetPivot() * cf(0, 0.03, w))
		a.Parent, b.Parent = p.model.PrimaryPart, p.model.PrimaryPart
		local t = Instance.new("Trail")
		t.Attachment0, t.Attachment1 = a, b
		t.Lifetime = 20
		t.MinLength = 0.05
		t.LightEmission = if key == "you" then 0.3 else 0
		t.Color = ColorSequence.new(colour)
		t.Transparency = NumberSequence.new(if key == "you" then 0.25 else 0)
		t.Enabled = false
		t.Parent = p.model.PrimaryPart
	end
	local uses = route.lamps or {}
	local on: { [number]: boolean } = {}
	local done = 1
	local events: { { t: number, id: number } } = {}
	for _, u in uses do
		table.insert(events, { t = u[1], id = u[2] })
		table.insert(events, { t = u[1] + delay, id = u[2] })
	end
	table.sort(events, function(p: any, q: any)
		return p.t < q.t
	end)
	local t0 = os.clock()
	local ia, ib = 1, 1
	local spots: { [string]: Vector3 } = {}
	while true do
		local k = math.clamp((os.clock() - t0) / seconds, 0, 1)
		local t = stop * (1 - (1 - k) ^ 1.7)
		local offs: { [string]: number } = { you = 0, it = delay }
		for key, off in offs do
			local x, z, i = along(path, t - off, if off == 0 then ia else ib)
			if off == 0 then
				ia = i
			else
				ib = i
			end
			if x and z then
				local spot = self.place(x, z)
				local p = self.pegs[key]
				local before = spots[key]
				local bob = math.abs(math.sin(t * 5)) * p.tall * 0.06 * (1 - k)
				p.model:PivotTo(cf(spot + v3(0, bob, 0)))
				if before == nil then
					task.defer(function()
						for _, d in p.model:GetDescendants() do
							if d:IsA("Trail") then
								d.Enabled = true
							end
						end
					end)
				end
				spots[key] = spot
			end
		end
		while events[done] and events[done].t <= t do
			local id = events[done].id
			done += 1
			local b = self.lights[id]
			if b then
				on[id] = not on[id]
				b.Material = if on[id] then Mat.Neon else Mat.SmoothPlastic
				b.Color = if on[id] then self.mood.shade else OFF
			end
		end
		if each(k, spots.you or self.place(path[1][2], path[1][3]), spots.it) or k >= 1 then
			break
		end
		task.wait()
	end
end

return Dollhouse
