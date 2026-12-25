--!strict
-- Turns a floor from the generator into something you can walk through. Runs on the client only; the server
-- knows the plan and needs no walls.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared", 10)
local HouseSim = require(Shared.Sim.House)
local RoomsSim = require(Shared.Sim.Rooms)
local Make = require(script.Parent.Make)
local Moods = require(script.Parent.Moods)
local Patterns = require(script.Parent.Patterns)
local Furniture = require(script.Parent.Furniture)

local Build = {}
Build.__index = Build

local H = 11
local T = 0.5
local WAINSCOT = 3.2
local Mat = Enum.Material
local part, pace = Make.part, Make.pace
local v3, cf = Vector3.new, CFrame.new

export type Lamp = {
	at: Vector3,
	light: Light,
	shade: BasePart, -- the bulb
	pleats: BasePart?, -- the shade round it
	on: boolean,
	out: boolean?, -- on, but the house has gone dark while you are being asked
	base: number,
	warm: Color3,
	cold: Color3,
}

export type Built = typeof(setmetatable(
	{} :: {
		folder: Folder,
		house: any,
		origin: Vector3,
		mood: Moods.Mood,
		lamps: { [number]: Lamp },
		rooms: { [number]: Folder },
		frames: { { room: number, part: BasePart, size: number } },
		strength: number,
		rugs: { { x: number, z: number, w: number, d: number } }, -- 0.1 higher than the floor
	},
	Build
))

local OUT = { [0] = v3(0, 0, 1), [1] = v3(1, 0, 0), [2] = v3(0, 0, -1), [3] = v3(-1, 0, 0) }

type Gap = { x: number, half: number, low: number, high: number, what: string, ref: any }

-- One side of a room: wall, panelling, skirting, frames. `f` looks into the room, x runs along the wall.
local function wall(
	b: Built,
	into: Instance,
	f: CFrame,
	length: number,
	gaps: { Gap },
	paper: Content?,
	shift: number,
	tall: number,
	plain: boolean?
)
	local m = b.mood
	local dado = m.dark:Lerp(m.wall, 0.3)
	table.sort(gaps, function(p: Gap, q: Gap)
		return p.x < q.x
	end)
	local function piece(x0: number, x1: number, y0: number, y1: number, low: boolean)
		if x1 - x0 < 0.02 or y1 - y0 < 0.02 then
			return
		end
		local w =
			part(into, v3(x1 - x0, y1 - y0, T), f * cf((x0 + x1) / 2, (y0 + y1) / 2, -T / 2), m.wall, Mat.Plaster, true)
		if not plain then
			Make.texture(w, Enum.NormalId.Front, paper, 4, m.wall, (x1 + shift) % 4, (tall - y1) % 4)
			w.Color = m.wall:Lerp(Color3.new(0, 0, 0), 0.25)
		end
		if low then
			local top = math.min(WAINSCOT, y1)
			part(into, v3(x1 - x0, top - y0, 0.14), f * cf((x0 + x1) / 2, (y0 + top) / 2, -T - 0.07), dado, Mat.Wood)
			-- raised fields in the panelling
			local n = math.max(1, math.floor((x1 - x0) / 2.6))
			if x1 - x0 > 1.4 and top > 2 then
				local each = (x1 - x0) / n
				for i = 1, n do
					part(
						into,
						v3(each - 0.7, top - 1.5, 0.1),
						f * cf(x0 + (i - 0.5) * each, 0.75 + (top - 0.6) / 2, -T - 0.17),
						dado:Lerp(m.trim, 0.1),
						Mat.Wood
					)
				end
			end
			part(
				into,
				v3(x1 - x0, 0.7, 0.26),
				f * cf((x0 + x1) / 2, 0.35, -T - 0.13),
				dado:Lerp(Color3.new(0, 0, 0), 0.3),
				Mat.Wood
			)
			if top == WAINSCOT then
				part(into, v3(x1 - x0, 0.22, 0.34), f * cf((x0 + x1) / 2, WAINSCOT, -T - 0.17), m.trim, Mat.Wood)
			end
		end
		pace()
	end
	local at = -length / 2
	for _, g in gaps do
		local a, z = g.x - g.half, g.x + g.half
		piece(at, a, 0, tall, true)
		if g.low > 0 then
			piece(a, z, 0, g.low, true)
		end
		piece(a, z, g.high, tall, false)
		at = z
	end
	piece(at, length / 2, 0, tall, true)
	-- cornice
	part(into, v3(length, 0.4, 0.7), f * cf(0, tall - 0.2, -T - 0.35), m.trim, Mat.Wood)
	part(into, v3(length, 0.35, 0.36), f * cf(0, tall - 0.55, -T - 0.18), m.trim:Lerp(m.dark, 0.18), Mat.Wood)
	for _, g in gaps do
		local w = g.half
		if g.what == "open" then
			-- halls run into each other: only a beam, so that you can see all the way down
			part(into, v3(w * 2, 0.7, 0.9), f * cf(g.x, g.high + 0.1, -0.45), m.trim, Mat.Wood)
		elseif g.what == "window" or g.what == "court" then
			local h = g.high - g.low
			local y = (g.high + g.low) / 2
			local c = m.trim
			for s = -1, 1, 2 do
				part(into, v3(0.42, h + 0.8, 0.3), f * cf(g.x + s * (w + 0.1), y, -T - 0.12), c, Mat.Wood)
			end
			part(into, v3(w * 2 + 1.1, 0.5, 0.4), f * cf(g.x, g.high + 0.2, -T - 0.16), c, Mat.Wood)
			part(into, v3(w * 2 + 1.3, 0.24, 0.95), f * cf(g.x, g.low, -T - 0.3), c, Mat.Wood)
			local n = if g.what == "court" then 4 else 2
			for i = 1, n - 1 do
				part(into, v3(0.16, h, 0.18), f * cf(g.x - w + i * w * 2 / n, y, -T / 2), c, Mat.Wood)
			end
			for i = 1, 2 do
				part(into, v3(w * 2, 0.16, 0.18), f * cf(g.x, g.low + i * h / 3, -T / 2), c, Mat.Wood)
			end
			local glass =
				part(into, v3(w * 2, h, 0.08), f * cf(g.x, y, -T / 2), Color3.fromRGB(170, 196, 230), Mat.Glass, true)
			glass.Transparency = 1 -- the panes only stop you: any gloss on them hides who is walking on the other side
			glass.CanQuery = false
			glass.CastShadow = false
			if g.what == "window" then
				Furniture.curtains(f * cf(g.x, g.high + 0.7, -T - 0.5), w + 0.7, h + 1.7, m, into)
				part(
					into,
					v3(w * 2 + 2.4, 0.2, 0.2),
					f * cf(g.x, g.high + 0.72, -T - 0.5),
					Color3.fromRGB(150, 112, 58),
					Mat.Metal
				)
			end
		else
			local c = m.trim
			for s = -1, 1, 2 do
				part(
					into,
					v3(0.62, g.high + 0.3, 0.3),
					f * cf(g.x + s * (w + 0.26), (g.high + 0.3) / 2, -T - 0.13),
					c,
					Mat.Wood
				)
				part(into, v3(0.2, g.high, T), f * cf(g.x + s * (w - 0.1), g.high / 2, -T / 2), c, Mat.Wood)
				part(into, v3(0.8, 0.9, 0.42), f * cf(g.x + s * (w + 0.26), 0.45, -T - 0.18), c, Mat.Wood)
			end
			part(into, v3(w * 2 + 1.7, 0.62, 0.36), f * cf(g.x, g.high + 0.3, -T - 0.16), c, Mat.Wood)
			part(into, v3(w * 2 + 2.1, 0.2, 0.6), f * cf(g.x, g.high + 0.7, -T - 0.24), c, Mat.Wood)
			part(into, v3(w * 2, 0.2, T), f * cf(g.x, g.high - 0.1, -T / 2), c, Mat.Wood)
		end
		pace()
	end
end
Build.wall = wall

local function dress(l: Lamp)
	local on = l.on and not l.out
	l.shade.Material = if on then Mat.Neon else Mat.SmoothPlastic
	l.shade.Color = if on then l.warm:Lerp(Color3.new(1, 1, 1), 0.35) else l.cold
	local p = l.pleats
	if p then
		p.Material = if on then Mat.Neon else Mat.Plaster
		p.Color = if on then l.warm else l.cold
	end
end

local function lamp(b: Built, into: Instance, l: any): Lamp
	local base = cf(b.origin + v3(l.x, l.y, l.z)) * CFrame.lookAt(Vector3.zero, OUT[l.face]).Rotation
	local model, shade, bulb = Furniture.lamp(l.look, b.mood, base, l.y)
	model.Parent = into
	local light = Instance.new("PointLight")
	light.Color = b.mood.light
	light.Range = if l.look == "wall" then 25 else 28
	light.Brightness = 0
	light.Shadows = true
	light.Enabled = false
	light.Parent = bulb
	local out: Lamp = {
		at = shade.Position,
		light = light,
		shade = shade,
		on = false,
		base = if l.look == "wall" then 1.4 else 1.6,
		warm = b.mood.shade,
		cold = b.mood.shade:Lerp(Color3.fromRGB(60, 62, 80), 0.55),
	}
	Furniture.shade(l.look, base, model, function(p)
		out.pleats = p
		dress(out)
	end)
	return out
end

local function sides(room: any): { { cf: CFrame, len: number, face: number } }
	local x0, z0, w, d = room.x * 10, room.z * 10, room.w * 10, room.d * 10
	local function look(x: number, z: number, face: number, len: number)
		local p = v3(x, 0, z)
		return { cf = CFrame.lookAt(p, p + OUT[face]), len = len, face = face }
	end
	return {
		look(x0 + w / 2, z0, 0, w),
		look(x0, z0 + d / 2, 1, d),
		look(x0 + w / 2, z0 + d, 2, w),
		look(x0 + w, z0 + d / 2, 3, d),
	}
end
Build.sides = sides

local function room(b: Built, r: any)
	local house = b.house
	local m = b.mood
	local o = cf(b.origin)
	local kind = RoomsSim.kinds[r.kind]
	local into = Instance.new("Folder")
	into.Name = r.kind .. "_" .. r.id
	b.rooms[r.id] = into
	if r.bare then
		return -- client/Rooms builds it
	end
	local high = r.tall or H
	local W, D = r.w * 10, r.d * 10
	local mid = o * cf(r.x * 10 + W / 2, 0, r.z * 10 + D / 2)
	local paper = Patterns.paper(house.papers[1 + (if r.kind == "hall" then 0 else r.id) % #house.papers])
	if r.kind == "hall" or r.kind == "entry" then
		paper = Patterns.paper(house.papers[1])
	end
	for _, s in sides(r) do
		local gaps: { Gap } = {}
		for _, id in r.doors do
			local d = house.doors[id]
			local p = s.cf:PointToObjectSpace(v3(d.x, 0, d.z))
			local n = v3(d.nx, 0, d.nz)
			if math.abs(p.Z) < 0.1 and math.abs(n:Dot(OUT[s.face])) > 0.5 then
				table.insert(gaps, {
					x = p.X,
					half = HouseSim.gap(d.style),
					low = 0,
					high = if d.style == "open" then 9.8 elseif d.style == "arch" then 8.6 else 9.3,
					what = d.style,
					ref = d,
				})
			end
		end
		for _, w in house.windows do
			if w.room == r.id and w.face == s.face then
				local p = s.cf:PointToObjectSpace(v3(w.x, 0, w.z))
				if w.court then
					table.insert(gaps, { x = p.X, half = 4.1, low = 2.2, high = 9.2, what = "court", ref = w })
				else
					table.insert(gaps, { x = p.X, half = 2.4, low = 2.6, high = 8.6, what = "window", ref = w })
				end
			end
		end
		if r.id == house.start.room and s.face == 0 then
			local p = s.cf:PointToObjectSpace(v3(house.start.x, 0, 0))
			table.insert(gaps, { x = p.X, half = 2.2, low = 0, high = 7.7, what = "door", ref = nil })
		end
		local loop = house.loop
		if loop and loop.kind ~= "mirrors" and r.id == loop.room and s.face == 0 then
			s.cf += v3(0, 0, 10) -- the passages lie behind it
			for _, e in loop.exits do
				local p = s.cf:PointToObjectSpace(v3(e.x, 0, e.z))
				table.insert(gaps, { x = p.X, half = 2.2, low = 0, high = 7.7, what = "door", ref = nil })
			end
		end
		if loop and r.id == loop.room and s.face == 2 then
			s.cf -= v3(0, 0, 10)
			table.insert(gaps, { x = 0, half = 2.2, low = 0, high = 7.7, what = "door", ref = nil })
		end
		wall(b, into, o * s.cf, s.len, gaps, paper, 0, high)
	end
	-- floor and ceiling
	local f = part(into, v3(W, 1, D), mid * cf(0, -0.5, 0), m.floor, Mat.Wood, true)
	if kind.floor == "tiles" then
		f.Color = m.trim:Lerp(m.wall, 0.3)
		f.Material = Mat.SmoothPlastic
		Make.texture(f, Enum.NormalId.Top, Patterns.tiles(), 8, m.trim:Lerp(m.wall, 0.35))
	else
		Make.texture(f, Enum.NormalId.Top, Patterns.boards(), 7, m.floor)
	end
	part(into, v3(W, 1, D), mid * cf(0, high + 0.5, 0), m.ceiling, Mat.Plaster, true)
	local cx, cz = r.x * 10 + W / 2, r.z * 10 + D / 2
	if r.kind == "hall" then
		local along = W >= D
		local long = math.max(W, D)
		local rug = part(
			into,
			if along then v3(long - 1.4, 0.1, 5) else v3(5, 0.1, long - 1.4),
			mid * cf(0, 0.05, 0),
			m.rugA,
			Mat.Fabric
		)
		local far, wide = math.max(W, D) - 1.4, 5
		table.insert(b.rugs, { x = cx, z = cz, w = if along then far else wide, d = if along then wide else far })
		local t = Make.texture(
			rug,
			Enum.NormalId.Top,
			Patterns.rug("run_" .. house.mood, m.rugA, m.rugB, true),
			5,
			Color3.new(1, 1, 1)
		)
		if along and t then
			-- turn the strip itself so that its borders run along the hall
			rug.Size = v3(5, 0.1, long - 1.4)
			rug.CFrame = mid * cf(0, 0.05, 0) * CFrame.Angles(0, math.pi / 2, 0)
		end
	elseif kind.floor == "boards" and r.kind ~= "storeroom" then
		local rw, rd = W * 0.56, D * 0.56
		local rug = part(
			into,
			v3(math.min(rw, rd), 0.1, math.max(rw, rd)),
			mid * cf(0, 0.05, 0) * CFrame.Angles(0, if rw > rd then math.pi / 2 else 0, 0),
			m.rugA,
			Mat.Fabric
		)
		table.insert(b.rugs, { x = cx, z = cz, w = rw, d = rd })
		Make.decal(rug, Enum.NormalId.Top, Patterns.rug("mat_" .. house.mood, m.rugA, m.rugB, false))
	end
	for _, it in r.items do
		local size = RoomsSim.items[it.what]
		local c = o * cf(it.x, 0, it.z) * CFrame.lookAt(Vector3.zero, OUT[it.face]).Rotation
		Furniture.place(it.what, size, m, c, into, house.seed + math.floor(it.x * 7 + it.z * 13))
		pace()
	end
	into.Parent = b.folder
end

-- The same room as somebody else would have it: other colours, other paper, everything in the same place. Not in the world.
function Build.look(self: Built, r: any, mood: string, shift: number): { Instance }
	local house = table.clone(self.house)
	house.papers = {}
	for i = 1, #self.house.papers do
		house.papers[i] = self.house.papers[(i - 1 + shift * 2) % #self.house.papers + 1]
	end
	local away = Instance.new("Folder")
	local b: Built = setmetatable({
		folder = away,
		house = house,
		origin = self.origin,
		mood = Moods[mood] or self.mood,
		lamps = {},
		rooms = {},
		frames = {},
		strength = 1,
		rugs = {},
	}, Build) :: any
	room(b, r)
	return b.rooms[r.id]:GetChildren()
end

-- The tall furniture that makes a hall narrow: pieces side by side, their fronts to the aisle.
local function tall(b: Built, k: any)
	local m = b.mood
	local r = b.house.rooms[k.room]
	local into: Instance = if r then b.rooms[r.id] or b.folder else b.folder
	local at = b.origin + v3(k.x, 0, k.z)
	local alongX = if r then r.w > r.d else k.w > k.d
	local front = if alongX then v3(0, 0, 1) else v3(1, 0, 0)
	if r then
		local mid = b.origin + v3((r.x + r.w / 2) * 10, 0, (r.z + r.d / 2) * 10)
		front *= if (mid - at):Dot(front) < 0 then -1 else 1
	end
	local long, deep = if alongX then k.w else k.d, if alongX then k.d else k.w
	local face = CFrame.lookAt(at, at + front)
	local solid = part(into, v3(long, k.h, deep), face * cf(0, k.h / 2, 0), m.dark, Mat.Wood, true)
	solid.Transparency = 1
	solid.CastShadow = false
	solid.Name = "Tall"
	local seed = math.floor(k.x * 3 + k.z * 5)
	local coats = {
		m.dark:Lerp(m.wall, 0.62):Lerp(m.trim, 0.08),
		m.trim:Lerp(m.wall, 0.12),
		m.rugA:Lerp(Color3.new(1, 1, 1), 0.22),
		m.floor:Lerp(m.dark, 0.25),
	}
	local n = math.max(1, math.round(long / 5))
	for i = 1, n do
		local x = (i - 0.5 - n / 2) * long / n
		local paint = coats[(seed + i * 7) % #coats + 1]
		if k.what == "crates" then
			-- trunks on trunks, the top ones smaller and not quite straight
			local y, layer = 0, 0
			while y < k.h - 1.2 do
				local h = math.min(k.h - y, 2.5)
				local slim = 1 - layer * 0.07
				local turn = ((seed + i * 3 + layer * 5) % 7 - 3) * 0.02 * math.min(layer, 1)
				Furniture.fit(
					"trunk",
					m,
					face * cf(x, y, 0) * CFrame.Angles(0, turn, 0),
					into,
					v3(long / n * slim, h, deep * slim),
					coats[(seed + i + layer * 3) % #coats + 1]
				)
				y += h
				layer += 1
			end
		else
			Furniture.fit(k.what, m, face * cf(x, 0, 0), into, v3(long / n - 0.04, k.h, deep), paint)
		end
	end
	pace()
end

local function court(b: Built, r: any)
	local into = Instance.new("Folder")
	into.Name = "court_" .. r.id
	b.rooms[r.id] = into
	local W, D = r.w * 10, r.d * 10
	local mid = cf(b.origin + v3(r.x * 10 + W / 2, 0, r.z * 10 + D / 2))
	local f = part(into, v3(W, 1, D), mid * cf(0, -0.5, 0), Color3.fromRGB(120, 134, 150), Mat.Slate, true)
	Make.texture(f, Enum.NormalId.Top, Patterns.paving(), 16, Color3.fromRGB(150, 164, 186))
	-- the roof edge all the way round, so that the opening has a frame
	for _, s in sides(r) do
		local c = cf(b.origin) * s.cf
		part(into, v3(s.len + 1, 0.9, 1.4), c * cf(0, H + 0.5, 0.2), b.mood.trim, Mat.Wood)
		part(into, v3(s.len, H, 0.12), c * cf(0, H / 2, 0.02), b.mood.trim:Lerp(b.mood.wall, 0.35), Mat.WoodPlanks).Transparency =
			1
	end
	Furniture.place("tree", { w = 6, d = 6, h = 14 }, b.mood, mid * cf(W * 0.16, 0, D * 0.12), into, b.house.seed)
	into.Parent = b.folder
end

local function frames(b: Built)
	local house, o = b.house, cf(b.origin)
	for _, p in house.pictures do
		local at = o * cf(p.x, p.y, p.z) * CFrame.lookAt(Vector3.zero, OUT[p.face]).Rotation
		local canvas = Furniture.frame(at, p.size, b.mood)
		local model = canvas.Parent :: Model
		model.Parent = b.rooms[p.room]
		table.insert(b.frames, { room = p.room, part = canvas, size = p.size })
		pace()
	end
end

function Build.new(pack: any, parent: Instance): Built
	local house = pack.house
	local folder = Instance.new("Folder")
	folder.Name = "Floor"
	local b: Built = setmetatable({
		folder = folder,
		house = house,
		origin = pack.origin,
		mood = Moods[house.mood] or Moods.moss,
		lamps = {},
		rooms = {},
		frames = {},
		strength = 1,
		rugs = {},
	}, Build) :: any
	folder.Parent = parent
	-- the rooms nearest the way in first
	local order = {}
	for _, r in house.rooms do
		table.insert(order, r)
	end
	table.sort(order, function(p: any, q: any)
		return (p.x - house.start.x / 10) ^ 2 + p.z ^ 2 < (q.x - house.start.x / 10) ^ 2 + q.z ^ 2
	end)
	for _, r in order do
		if r.kind == "court" then
			court(b, r)
		elseif not r.closed then
			room(b, r)
		end
	end
	for _, k in house.blocks or {} do
		tall(b, k)
	end
	-- the front door is Front.luau's, the things to find are Things.luau's
	for _, l in house.lamps do
		b.lamps[l.id] = lamp(b, folder, l)
		pace()
	end
	frames(b)
	return b
end

function Build.setLamp(self: Built, id: number, on: boolean)
	local l = self.lamps[id]
	if not l then
		return
	end
	l.on = on
	l.light.Enabled = on
	l.light.Brightness = l.base * self.strength
	dress(l)
end

-- k: 0 every lamp burns, 1 all are out. They go out one after the other. World sets how bright the light itself is.
function Build.dim(self: Built, k: number)
	for id, l in self.lamps do
		local out = k > 0.3 + (id * 7 % 10) / 10 * 0.6
		if (l.out or false) ~= out then
			l.out = out
			dress(l)
		end
	end
end

-- How high you stand at a place in the house: rugs lie on top of the floor.
function Build.height(self: Built, x: number, z: number): number
	for _, r in self.rugs do
		if math.abs(x - r.x) < r.w / 2 and math.abs(z - r.z) < r.d / 2 then
			return 0.1
		end
	end
	return 0
end

function Build.destroy(self: Built)
	self.folder:Destroy()
end

return Build
