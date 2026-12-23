--!strict
--[[ Builds the house and the garden from Sim/House. Plain shapes; the next builder replaces this file and keeps the functions:

  local w = World.new(season)
  w:at(x, z, height) -> Vector3           house studs to the world (height is over the ground floor)
  w.props[id]                             see Things
  w:reset(things, moved, extras)          everything as a round starts
  w:print(x, z, yaw, left, family) w:breath(window, family) w:creak(board)
  w:step(dt)                              moving things only
  w:front(alpha)                          the front wall fades: 0 = there, 1 = open like a stage
  World.room(cell, parent, origin)        only one room, for the stage at the end
]]
local TweenService = game:GetService("TweenService")

local House = require(game:GetService("ReplicatedStorage").Shared.Sim.House)
local Make = require(script.Parent.Make)
local Paint = require(script.Parent.Paint)
local Things = require(script.Parent.Things)

local World = {}
World.__index = World

local V, C, A = Vector3.new, CFrame.new, CFrame.Angles
local M = Enum.Material
local ORIGIN = V(-43, 2, 0)
local TALL = House.Tall

export type World = typeof(setmetatable(
	{} :: {
		folder: Folder,
		open: Folder, -- all that hides the rooms from the front
		garden: Folder,
		props: { [string]: Things.Prop },
		moving: { [string]: boolean },
		season: number,
		marks: Folder,
		breaths: { [string]: BasePart },
		strips: { { part: BasePart, x: number, kind: string } },
		snow: { ParticleEmitter },
		doorOpen: number,
	},
	World
))

-- where a thing stands: foot on the floor, except what hangs on a wall
local HANGS = { picture = true, bell = true }
function World.foot(t: House.Thing, x: number, z: number, h: number, yaw: number, origin: Vector3): CFrame
	local foot = if HANGS[t.kind] then h elseif t.model == "candle" then h - 0.75 else h - t.y
	local y = House.floor(t.cell, x)
	return C(origin + V(x, y + foot, z)) * A(0, yaw, 0)
end

local function windows(cell: string): { Make.Hole }
	local list = {}
	local y = House.cells[cell].y
	for _, w in House.windows do
		if w.cell == cell then
			table.insert(list, { a0 = w.x - 2.4, a1 = w.x + 2.4, y0 = y + 3.2, y1 = y + 9 })
		end
	end
	return list
end

-- one room with its own half of every wall. front = where the front wall goes; clip = only this piece of it (for the stage)
function World.room(id: string, parent: Instance, front: Instance, origin: Vector3, clip: { x0: number, x1: number }?)
	local whole = House.cells[id]
	local k = whole
	if clip then
		k = table.clone(whole)
		k.x0, k.x1 = clip.x0, clip.x1
	end
	local paint = Paint.Rooms[id]
	local y0, y1 = k.y, k.y + TALL
	Make.part(
		parent,
		V(k.x1 - k.x0 + 1, 0.5, k.z1 - k.z0 + 1),
		C(origin + V((k.x0 + k.x1) / 2, y0 - 0.25, (k.z0 + k.z1) / 2)),
		paint.floor,
		M.WoodPlanks
	)
	Make.part(
		parent,
		V(k.x1 - k.x0 + 1, 0.5, k.z1 - k.z0 + 1),
		C(origin + V((k.x0 + k.x1) / 2, y1 + 0.25, (k.z0 + k.z1) / 2)),
		Paint.Ceiling,
		M.WoodPlanks
	)
	for i = 1, 3 do
		Make.part(
			parent,
			V(0.7, 0.7, k.z1 - k.z0),
			C(origin + V(k.x0 + (k.x1 - k.x0) * i / 4, y1 - 0.35, (k.z0 + k.z1) / 2)),
			Paint.WoodDark,
			M.Wood
		)
	end
	for _, side in { { "x", -1 }, { "x", 1 }, { "z", -1 }, { "z", 1 } } do
		local axis, s = side[1] :: string, side[2] :: number
		local into = if axis == "z" and s < 0 then front else parent
		local at = if axis == "x"
			then (if s < 0 then k.x0 - 0.25 else k.x1 + 0.25)
			else (if s < 0 then k.z0 - 0.25 else k.z1 + 0.25)
		local a0, a1 = k.x0 - 0.5, k.x1 + 0.5
		if axis == "x" then
			a0, a1 = k.z0 - 0.5, k.z1 + 0.5
		end
		local holes: { Make.Hole } = if axis == "z" and s < 0 then windows(id) else {}
		local cut = clip and axis == "x" and (if s < 0 then k.x0 > whole.x0 + 0.1 else k.x1 < whole.x1 - 0.1)
		for _, w in k.ways do
			if
				w.axis == axis
				and w.side == s
				and not cut
				and (axis == "x" or (w.lo > k.x0 - 1 and w.hi < k.x1 + 1))
			then
				local tall = if w.walk then 9 else TALL
				local low = if not w.walk and id == "landing" then 3 else 0
				table.insert(holes, { a0 = w.lo, a1 = w.hi, y0 = y0 + low, y1 = y0 + tall })
				if w.walk then
					-- a frame round the doorway
					local mid = (w.lo + w.hi) / 2
					local inside = at - s * 0.35
					local function trim(size: Vector3, along: number, y: number)
						local pos = if axis == "x" then V(inside, y, along) else V(along, y, inside)
						local sz = if axis == "x" then size else V(size.Z, size.Y, size.X)
						Make.part(into, sz, C(origin + pos), Paint.WoodDark, M.Wood)
					end
					trim(V(0.3, 9.3, 0.5), w.lo - 0.25, y0 + 4.65)
					trim(V(0.3, 9.3, 0.5), w.hi + 0.25, y0 + 4.65)
					trim(V(0.35, 0.6, w.hi - w.lo + 1.4), mid, y0 + 9.3)
				end
			end
		end
		Make.wall(into, origin, axis, at, 0.5, a0, a1, y0 + 3.2, y1, holes, paint.wall)
		Make.wall(into, origin, axis, at - s * 0.06, 0.6, a0, a1, y0, y0 + 3.2, holes, paint.low, M.Wood)
		Make.wall(into, origin, axis, at - s * 0.18, 0.7, a0, a1, y0 + 3.1, y0 + 3.4, holes, Paint.WoodDark, M.Wood)
		Make.wall(into, origin, axis, at - s * 0.12, 0.7, a0, a1, y0, y0 + 0.5, holes, Paint.WoodDark, M.Wood)
	end
	-- windows: frame, bars, glass, curtains
	for _, w in House.windows do
		if w.cell == id then
			local base = origin + V(w.x, y0 + 6.1, -0.3)
			Make.part(front, V(5.4, 0.35, 1), C(base + V(0, -3, 0.2)), Paint.WoodDark, M.Wood)
			Make.part(front, V(5.4, 0.35, 0.8), C(base + V(0, 3, 0.2)), Paint.WoodDark, M.Wood)
			for _, x in { -2.5, 2.5 } do
				Make.part(front, V(0.35, 6, 0.8), C(base + V(x, 0, 0.2)), Paint.WoodDark, M.Wood)
				Make.part(front, V(1, 6.4, 0.3), C(base + V(x * 1.15, -0.1, 0.6)), Paint.Red, M.Fabric)
			end
			Make.part(front, V(0.2, 5.8, 0.25), C(base), Paint.Wood, M.Wood)
			Make.part(front, V(4.8, 0.2, 0.25), C(base + V(0, 0.4, 0)), Paint.Wood, M.Wood)
			local glass =
				Make.part(front, V(4.8, 5.8, 0.08), C(base + V(0, 0, 0.05)), Color3.fromRGB(190, 215, 235), M.Glass)
			glass.Transparency = 0.8
			glass.CastShadow = false
		end
	end
	for _, f in House.furniture do
		if f.cell == id and f.x > k.x0 and f.x < k.x1 then
			local base = C(origin + V(f.x, y0, f.z)) * A(0, f.yaw, 0)
			local w, d = f.w, f.d
			if math.abs(math.sin(f.yaw)) > 0.5 then
				w, d = f.d, f.w
			end
			if f.model == "sofa" then
				Make.part(parent, V(w, 1.5, d), base * C(0, 1.1, 0), Paint.Green, M.Fabric)
				Make.part(parent, V(w, 3.6, 0.9), base * C(0, 2.2, d / 2 - 0.4), Paint.Green, M.Fabric)
				for _, s in { -1, 1 } do
					Make.part(parent, V(0.8, 2.6, d), base * C(s * (w / 2 - 0.4), 1.6, 0), Paint.Green, M.Fabric)
				end
			else
				Make.part(parent, V(w, 0.35, d), base * C(0, f.h - 0.18, 0), Paint.WoodLight, M.Wood)
				if f.model == "table" then
					for _, x in { -1, 1 } do
						for _, z in { -1, 1 } do
							Make.part(
								parent,
								V(0.4, f.h, 0.4),
								base * C(x * (w / 2 - 0.4), f.h / 2, z * (d / 2 - 0.4)),
								Paint.Wood,
								M.Wood
							)
						end
					end
				else
					Make.part(parent, V(w - 0.2, f.h - 0.3, d - 0.2), base * C(0, f.h / 2 - 0.1, 0), Paint.Wood, M.Wood)
				end
			end
		end
	end
	-- a rug
	if id ~= "kitchen" and id ~= "attic" then
		local mid = origin + V((k.x0 + k.x1) / 2, y0 + 0.03, 12)
		Make.part(parent, V(13, 0.06, 9), C(mid), Paint.Red:Lerp(paint.low, 0.35), M.Fabric)
		Make.part(parent, V(11.6, 0.07, 7.6), C(mid), Paint.Cream:Lerp(paint.low, 0.35), M.Fabric)
		Make.part(parent, V(10.6, 0.08, 6.6), C(mid), Paint.Red:Lerp(paint.low, 0.5), M.Fabric)
	end
	-- boards that creak lie a little proud
	for _, b in House.boards do
		if b.cell == id then
			Make.part(
				parent,
				V(4.4, 0.1, 1),
				C(origin + V(b.x, y0 + 0.06, b.z)) * A(0, 0.03, 0.015),
				paint.floor:Lerp(Paint.Cream, 0.18),
				M.Wood
			)
		end
	end
end

-- a set for the stage: a piece of a room, open at the front
function World.set(id: string, parent: Instance, origin: Vector3, x0: number, x1: number)
	local gone = Instance.new("Folder")
	if House.cells[id].stairs then
		-- a flight of stairs: floor, wall behind, the steps as solid blocks
		local k = House.cells[id]
		local paint = Paint.Rooms.mainstairs
		local wide, mid = x1 - x0, (x0 + x1) / 2
		Make.part(parent, V(wide, 0.5, 9), C(origin + V(mid, k.y - 0.25, 25)), Paint.WoodDark, M.WoodPlanks)
		Make.part(parent, V(wide, House.Up + TALL, 0.5), C(origin + V(mid, k.y + 12, 29.5)), paint.wall)
		local x = x0 + 0.25
		while x < x1 do
			local h = House.floor(id, x) - k.y
			if h > 0.05 then
				Make.part(parent, V(0.5, h, 6), C(origin + V(x, k.y + h / 2, 26)), Paint.WoodLight, M.Wood)
			end
			x += 0.5
		end
	else
		World.room(id, parent, gone, origin, { x0 = x0, x1 = x1 })
		-- what one sees through the openings to the stairs: a floor and a wall, not a black hole
		local k = House.cells[id]
		local wide, mid = x1 - x0, (x0 + x1) / 2
		local paint = Paint.Rooms.mainstairs
		Make.part(parent, V(wide, 0.5, 7), C(origin + V(mid, k.y - 0.25, 26)), Paint.WoodDark, M.WoodPlanks)
		Make.part(parent, V(wide, TALL + 1, 0.5), C(origin + V(mid, k.y + TALL / 2, 29.5)), paint.wall)
	end
	gone:Destroy()
end

local function stairs(parent: Instance, origin: Vector3)
	for _, col in { { "mainstairs", 0, 39 }, { "backstairs", 0, 26 }, { "sidestairs", 0, 26 } } do
		local id = col[1] :: string
		local k = House.cells[id]
		local paint = Paint.Rooms[id]
		local top = col[3] :: number
		-- back and sides
		Make.wall(parent, origin, "z", k.z1 + 0.25, 0.5, k.x0 - 0.5, k.x1 + 0.5, 0, top, {}, paint.wall)
		Make.wall(parent, origin, "x", k.x0 - 0.25, 0.5, k.z0 - 0.5, k.z1 + 0.5, 0, top, {}, paint.wall)
		Make.wall(parent, origin, "x", k.x1 + 0.25, 0.5, k.z0 - 0.5, k.z1 + 0.5, 0, top, {}, paint.wall)
		-- the wall towards the rooms, seen from the stairs
		local holes: { Make.Hole } = {}
		for _, c in House.list do
			if not c.stairs then
				for _, w in c.ways do
					if w.axis == "z" and w.side == 1 and w.at == 22.5 and w.lo >= k.x0 and w.hi <= k.x1 then
						local low = if not w.walk and c.id == "landing" then 3 else 0
						table.insert(
							holes,
							{ a0 = w.lo, a1 = w.hi, y0 = c.y + low, y1 = c.y + (if w.walk then 9 else TALL) }
						)
					end
				end
			end
		end
		Make.wall(parent, origin, "z", k.z0 - 0.25, 0.5, k.x0 - 0.5, k.x1 + 0.5, 0, top, holes, paint.wall)
		Make.part(
			parent,
			V(k.x1 - k.x0 + 1, 0.5, 7),
			C(origin + V((k.x0 + k.x1) / 2, -0.25, 26)),
			paint.floor,
			M.WoodPlanks
		)
		Make.part(
			parent,
			V(k.x1 - k.x0 + 1, 0.5, 7),
			C(origin + V((k.x0 + k.x1) / 2, top + 0.25, 26)),
			Paint.Ceiling,
			M.WoodPlanks
		)
	end
	for _, id in { "mainstairs", "atticstairs", "backstairs", "sidestairs" } do
		local k = House.cells[id]
		local paint = Paint.Rooms[id] or Paint.Rooms.mainstairs
		local low, high = k.low :: number, k.high :: number
		local dir = if high > low then 1 else -1
		-- landings
		local l0, l1 = math.min(low, if dir > 0 then k.x0 else k.x1), math.max(low, if dir > 0 then k.x0 else k.x1)
		local h0, h1 = math.min(high, if dir > 0 then k.x1 else k.x0), math.max(high, if dir > 0 then k.x1 else k.x0)
		Make.part(parent, V(l1 - l0, 0.5, 6), C(origin + V((l0 + l1) / 2, k.y - 0.25, 26)), paint.floor, M.WoodPlanks)
		Make.part(
			parent,
			V(h1 - h0, 0.5, 6),
			C(origin + V((h0 + h1) / 2, k.y + House.Up - 0.25, 26)),
			paint.floor,
			M.WoodPlanks
		)
		local n = 13
		local run = (high - low) / n
		for i = 1, n do
			local y = k.y + i * House.Up / n
			local x = low + (i - 0.5) * run
			Make.part(parent, V(math.abs(run) + 0.15, 0.25, 6), C(origin + V(x, y - 0.12, 26)), Paint.WoodLight, M.Wood)
			Make.part(parent, V(0.2, 1, 6), C(origin + V(x - run / 2, y - 0.5, 26)), paint.low, M.Wood)
			if id == "mainstairs" and i % 2 == 0 then
				Make.part(parent, V(0.25, 3, 0.25), C(origin + V(x, y + 1.5, 22.9)), Paint.Wood, M.Wood)
			end
		end
		local len = math.sqrt((high - low) ^ 2 + House.Up ^ 2)
		local tilt = math.atan2(House.Up * dir, math.abs(high - low))
		local mid = V((low + high) / 2, k.y + House.Up / 2, 0)
		Make.part(parent, V(len, 0.5, 6), C(origin + mid + V(0, -1.1, 26)) * A(0, 0, tilt), paint.low, M.Wood)
		if id == "mainstairs" then
			Make.part(
				parent,
				V(len, 0.35, 0.4),
				C(origin + mid + V(0, 3.4, 22.9)) * A(0, 0, tilt),
				Paint.WoodDark,
				M.Wood
			)
		end
	end
	-- the rail on the landing
	Make.part(parent, V(11.5, 0.4, 0.9), C(origin + V(45.75, 16.1, 22.5)), Paint.WoodDark, M.Wood)
end

local function roofs(front: Instance, garden: Instance, origin: Vector3)
	-- the outside of the front wall
	local holes: { Make.Hole } = {}
	for _, id in House.rooms do
		for _, h in windows(id) do
			table.insert(holes, h)
		end
	end
	table.insert(holes, { a0 = 40.5, a1 = 45.5, y0 = 0, y1 = 9 })
	Make.wall(front, origin, "z", -0.75, 0.5, -1, 87, -1.5, 26, holes, Paint.Front, M.WoodPlanks)
	Make.wall(front, origin, "z", -0.75, 0.5, 28, 58, 26, 39, holes, Paint.Front, M.WoodPlanks)
	for _, y in { 12.6, 25.6 } do
		Make.part(front, V(89, 0.9, 0.5), C(origin + V(43, y, -1.15)), Paint.WoodDark, M.Wood)
	end
	for _, x in { -0.8, 28.5, 57.5, 86.8 } do
		Make.part(front, V(1, 27.5, 0.6), C(origin + V(x, 12.2, -1.15)), Paint.WoodDark, M.Wood)
	end
	-- roofs stay when the front opens
	local function slope(x0: number, y0: number, x1: number, y1: number)
		local len = math.sqrt((x1 - x0) ^ 2 + (y1 - y0) ^ 2)
		local tilt = math.atan2(y1 - y0, x1 - x0)
		Make.part(
			garden,
			V(len + 0.6, 0.9, 34),
			C(origin + V((x0 + x1) / 2, (y0 + y1) / 2, 14.2)) * A(0, 0, tilt),
			Paint.Roof,
			M.Slate
		)
		Make.part(
			garden,
			V(len + 0.6, 1.2, 0.6),
			C(origin + V((x0 + x1) / 2, (y0 + y1) / 2 - 0.2, -3)) * A(0, 0, tilt),
			Paint.WoodDark,
			M.Wood
		)
	end
	slope(-4, 25, 28.6, 38)
	slope(57.4, 38, 90, 25)
	slope(25.5, 36.5, 43, 53)
	slope(43, 53, 60.5, 36.5)
	Make.part(garden, V(4, 14, 4), C(origin + V(15, 38, 16)), Make.hex("7D5146"), M.Brick)
	Make.part(garden, V(4, 12, 4), C(origin + V(71, 37, 20)), Make.hex("7D5146"), M.Brick)
	-- the gable over the attic, in steps behind the slopes
	for i = 0, 6 do
		local w = 28 - i * 4.2
		Make.part(front, V(w, 2, 0.5), C(origin + V(43, 40 + i * 2, -0.75)), Paint.Front, M.WoodPlanks)
	end
	-- gables of the side roofs
	for i = 0, 5 do
		local w = 27 - i * 4.8
		Make.part(front, V(w, 2, 0.5), C(origin + V(28 - w / 2, 27 + i * 2, -0.75)), Paint.Front, M.WoodPlanks)
		Make.part(front, V(w, 2, 0.5), C(origin + V(58 + w / 2, 27 + i * 2, -0.75)), Paint.Front, M.WoodPlanks)
	end
	-- outer side walls
	Make.wall(garden, origin, "x", -0.75, 0.5, -1, 30, -1.5, 26, {}, Paint.Front, M.WoodPlanks)
	Make.wall(garden, origin, "x", 86.75, 0.5, -1, 30, -1.5, 26, {}, Paint.Front, M.WoodPlanks)
end

function World.new(season: number): World
	local folder = Instance.new("Folder")
	folder.Name = "House"
	local open = Instance.new("Folder")
	open.Name = "Front"
	open.Parent = folder
	local garden = Instance.new("Folder")
	garden.Name = "Garden"
	garden.Parent = folder
	local marks = Instance.new("Folder")
	marks.Name = "Marks"
	marks.Parent = folder
	local self = setmetatable({
		folder = folder,
		open = open,
		garden = garden,
		props = {},
		moving = {},
		season = season,
		marks = marks,
		breaths = {},
		strips = {},
		snow = {},
		doorOpen = 0,
	}, World) :: World
	for _, id in House.rooms do
		World.room(id, folder, open, ORIGIN)
	end
	stairs(folder, ORIGIN)
	roofs(open, garden, ORIGIN)
	for _, t in House.things do
		local prop = Things.build(t, folder, World.foot(t, t.x, t.z, t.y, t.yaw, ORIGIN), season)
		self.props[t.id] = prop
	end
	-- garden: strips from left to right, so that the seasons can flow through them
	for i = 0, 15 do
		local x = -117 + i * 20 + 10
		local p = Make.part(garden, V(20, 4, 220), C(ORIGIN + V(x, -3.5, -40)), Paint.Ground[season], M.Grass)
		table.insert(self.strips, { part = p :: BasePart, x = x, kind = "ground" })
	end
	Make.part(garden, V(18, 1.2, 12), C(ORIGIN + V(43, -0.75, -7)), Paint.WoodLight, M.WoodPlanks)
	Make.part(garden, V(9, 0.8, 3), C(ORIGIN + V(43, -1.2, -14)), Paint.WoodLight, M.WoodPlanks)
	for _, x in { 35, 51 } do
		Make.part(garden, V(0.6, 4, 0.6), C(ORIGIN + V(x, 1.8, -12.4)), Paint.WoodDark, M.Wood)
	end
	local rng = Random.new(5)
	for i = 1, 30 do
		local a = i / 30 * math.pi * 2
		local x, z = 43 + math.cos(a) * rng:NextNumber(72, 105), 10 + math.sin(a) * rng:NextNumber(48, 80)
		if z < -20 and math.abs(x - 43) < 58 then
			x = 43 + (if x > 43 then 1 else -1) * rng:NextNumber(60, 90)
		end
		local h = rng:NextNumber(12, 20)
		Make.part(
			garden,
			V(h, 1.6, 1.6),
			C(ORIGIN + V(x, h / 2 - 1.5, z)) * A(0, 0, math.pi / 2),
			Paint.WoodDark,
			M.Wood,
			Enum.PartType.Cylinder
		)
		for j = 0, 2 do
			local s = rng:NextNumber(8, 12) - j * 2.4
			local crown = Make.part(
				garden,
				V(s, s * 0.9, s),
				C(ORIGIN + V(x + rng:NextNumber(-2, 2), h - 1 + j * 4, z + rng:NextNumber(-2, 2))),
				Paint.Tree[season]:Lerp(Paint.Ink, rng:NextNumber(0, 0.18)),
				M.Grass,
				Enum.PartType.Ball
			)
			table.insert(self.strips, { part = crown :: BasePart, x = x, kind = "tree" })
		end
	end
	-- what falls outside
	for i = 1, 2 do
		local sky =
			Make.part(garden, V(150, 1, 60), C(ORIGIN + V(43 + (if i == 1 then -80 else 80), 60, -38)), Paint.White)
		sky.Transparency = 1
		local e = Instance.new("ParticleEmitter")
		e.EmissionDirection = Enum.NormalId.Bottom
		e.Rate = 60
		e.Lifetime = NumberRange.new(9, 12)
		e.Speed = NumberRange.new(5, 8)
		e.SpreadAngle = Vector2.new(12, 12)
		e.RotSpeed = NumberRange.new(-120, 120)
		e.Rotation = NumberRange.new(0, 360)
		e.Parent = sky
		table.insert(self.snow, e)
	end
	self:fall(1, season)
	self:fall(2, season)
	folder.Parent = workspace
	return self
end

function World.at(_: World, x: number, z: number, h: number): Vector3
	return ORIGIN + V(x, h, z)
end

function World.fall(self: World, side: number, season: number)
	local e = self.snow[side]
	e.Color = ColorSequence.new(Paint.Shed[season])
	e.Size = NumberSequence.new(if season == 1 then 0.75 else 0.5)
	e.LightEmission = if season == 1 then 0.1 else 0.5
	e.Rate = if season == 1 then 26 else 110
end

function World.paint(self: World, season: number)
	self.season = season
	for _, s in self.strips do
		s.part.Color = if s.kind == "ground" then Paint.Ground[season] else Paint.Tree[season]
	end
	for _, p in self.props do
		p.season(season)
	end
	self:fall(1, season)
	self:fall(2, season)
end

function World.reset(self: World, things: { [string]: boolean }, moved: { [string]: { number } }, season: number)
	self.marks:ClearAllChildren()
	self.breaths = {}
	self:paint(season)
	self:front(0)
	for id, prop in self.props do
		local t = House.thing[id]
		local here = things[id] ~= nil
		prop.model.Parent = if here then self.folder else nil
		if here then
			prop.set(things[id], true)
			local m = moved[id]
			if m then
				prop.place(C(ORIGIN + V(m[1], m[2] - t.y, m[3])) * A(0, m[4], 0))
			else
				prop.place(World.foot(t, t.x, t.z, t.y, t.yaw, ORIGIN))
			end
		end
	end
	self.moving = {}
end

function World.wake(self: World, id: string)
	self.moving[id] = true
end

function World.step(self: World, dt: number)
	for id in self.moving do
		if not self.props[id].step(dt) then
			self.moving[id] = nil
		end
	end
end

function World.print(self: World, x: number, z: number, yaw: number, left: boolean, family: number)
	local side = if left then -0.35 else 0.35
	local cf = C(ORIGIN + V(x, 0.13, z)) * A(0, yaw, 0) * C(side, 0, 0)
	local tint = Paint.Ink:Lerp(Paint.Shed[family], 0.25)
	Make.part(self.marks, V(0.45, 0.02, 0.8), cf * C(0, 0, -0.25), tint, M.SmoothPlastic)
	Make.part(self.marks, V(0.4, 0.02, 0.4), cf * C(0, 0, 0.5), tint, M.SmoothPlastic)
	local list = self.marks:GetChildren()
	if #list > 90 then
		list[1]:Destroy()
		list[2]:Destroy()
	end
end

function World.breath(self: World, window: string, family: number)
	for _, w in House.windows do
		if w.id == window then
			local p = self.breaths[window]
			if not p then
				p = Make.part(
					self.marks,
					V(0.06, 2.6, 2.6),
					C(ORIGIN + V(w.x + 0.9, House.cells[w.cell].y + 5.3, -0.12)) * A(0, math.pi / 2, 0),
					Paint.White,
					M.SmoothPlastic,
					Enum.PartType.Cylinder
				)
				p.CastShadow = false
				self.breaths[window] = p
			end
			p.Color = Paint.Shed[family]:Lerp(Paint.White, 0.6)
			p.Transparency = 1
			TweenService:Create(p, TweenInfo.new(0.7), { Transparency = 0.35 }):Play()
			task.delay(5, function()
				if p.Parent then
					TweenService:Create(p, TweenInfo.new(3), { Transparency = 1 }):Play()
				end
			end)
			return
		end
	end
end

-- the front opens like a stage
function World.front(self: World, alpha: number)
	for _, d in self.open:GetChildren() do
		if d:IsA("BasePart") then
			local base = (d:GetAttribute("T") or d.Transparency) :: number
			d:SetAttribute("T", base)
			d.Transparency = base + (1 - base) * alpha
			d.CastShadow = alpha < 0.5
		end
	end
end

-- x of the house -> how much winter is there at the end (autumn left, winter right)
function World.blend(x: number): number
	local t = math.clamp((x - 18) / 50, 0, 1)
	return t * t * (3 - 2 * t)
end

-- both seasons flow into each other; wave 0 to 1
function World.merge(self: World, from: number, wave: number)
	local function mix(x: number): number
		local goal = World.blend(x)
		-- it comes in from the side of the others
		local d = if from == 1 then (140 - x) / 200 else (x + 60) / 200
		local w = math.clamp(wave * 2 - d, 0, 1)
		w = w * w * (3 - 2 * w)
		local start = if from == 1 then 0 else 1
		return start + (goal - start) * w
	end
	for _, s in self.strips do
		local list: { Color3 } = if s.kind == "ground" then Paint.Ground else Paint.Tree
		s.part.Color = list[1]:Lerp(list[2], mix(s.x))
	end
	for id, p in self.props do
		if p.light then
			local m = mix(House.thing[id].x)
			p.light.Color = Paint.Glow[1]:Lerp(Paint.Glow[2], m)
			for _, f in p.flame do
				f.Color = Paint.Flame[1]:Lerp(Paint.Flame[2], m)
			end
		end
	end
	if wave > 0.4 then
		self:fall(1, 1)
		self:fall(2, 2)
	end
end

World.Origin = ORIGIN
return World
