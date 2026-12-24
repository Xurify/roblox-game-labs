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
local Wood = require(script.Parent.Wood)

local Build = {}
Build.__index = Build

local H = 11
local T = 0.5
local WAINSCOT = 3.15 -- its top is under the rail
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
-- odd: the walls on the left and right of a room end at the inside of the other two, so that no corner is built twice.
local function wall(
	b: Built,
	into: Instance,
	f: CFrame,
	length: number,
	gaps: { Gap },
	paper: Content?,
	shift: number,
	tall: number,
	odd: boolean
)
	local m = b.mood
	local dado = m.dark:Lerp(m.wall, 0.3)
	local wood = Wood.stain(m)
	local face = f * cf(0, 0, -T) -- on the wall itself
	local size = length / 2
	table.sort(gaps, function(p: Gap, q: Gap): boolean
		return p.x < q.x
	end)
	local function piece(x0: number, x1: number, y0: number, y1: number)
		local e = size - (if odd then T else 0)
		x0, x1 = math.max(x0, -e), math.min(x1, e)
		if x1 - x0 < 0.02 or y1 - y0 < 0.02 then
			return
		end
		local w =
			part(into, v3(x1 - x0, y1 - y0, T), f * cf((x0 + x1) / 2, (y0 + y1) / 2, -T / 2), m.wall, Mat.Plaster, true)
		Make.texture(w, Enum.NormalId.Front, paper, 4, m.wall, (x1 + shift) % 4, (tall - y1) % 4)
		w.Color = m.wall:Lerp(Color3.new(0, 0, 0), 0.25)
		pace()
	end
	-- the panelling: a sheet, and raised fields where nothing stands in front of it
	local function panel(x0: number, x1: number, top: number, left: number, right: number)
		local e = size - (if odd then T + 0.06 else T / 2)
		x0, x1 = math.max(x0, -e), math.min(x1, e)
		if x1 - x0 < 0.02 then
			return
		end
		Wood.box(into, face, x0, x1, 0, top, -0.02, 0.06, dado)
		local from: number = math.max(left, -size + T + 0.25)
		local to: number = math.min(right, size - T - 0.25)
		local n = math.max(1, math.floor((to - from) / 2.6))
		if to - from > 1.2 and top > 2.1 then
			local each = (to - from) / n
			for i = 1, n do
				local a = from + (i - 1) * each + 0.3
				Wood.box(into, face, a, a + each - 0.6, 1.24, top - 0.36, 0, 0.12, dado:Lerp(m.wall, 0.14))
			end
		end
		pace()
	end
	local edge = Wood.OUTER - 0.04 -- under the edge of the casing
	local at: number, bare: number, rail: number, skirt: number = -size, -size, -size, -size
	for _, g in gaps do
		local a, z = g.x - g.half, g.x + g.half
		local through = g.low == 0
		piece(at, a, 0, tall)
		panel(at, a - 0.02, WAINSCOT, bare, a - Wood.OUTER)
		Wood.run(into, face, rail, a - edge, "rail", wood, size, odd, T)
		if through then
			Wood.run(into, face, skirt, a - edge, "skirt", wood, size, odd, T)
			skirt = z + edge
		else
			piece(a, z, 0, g.low)
			panel(a, z, g.low - 0.5, a, z)
		end
		piece(a, z, g.high, tall)
		at, bare, rail = z + 0.02, z + Wood.OUTER, z + edge
	end
	piece(at, size, 0, tall)
	panel(at, size, WAINSCOT, bare, size)
	Wood.run(into, face, rail, size, "rail", wood, size, odd, T)
	Wood.run(into, face, skirt, size, "skirt", wood, size, odd, T)
	local plaster = m.ceiling:Lerp(m.wall, 0.12)
	Wood.run(into, face * cf(0, tall, 0), -size, size, "cornice", plaster, size, odd, T, Mat.Plaster)
	for _, g in gaps do
		local w = g.half
		local here = face * cf(g.x, 0, 0)
		if g.what == "window" or g.what == "court" then
			local h = g.high - g.low
			local y = (g.high + g.low) / 2
			Wood.casing(into, here, w, g.high, wood, { low = g.low, deep = T, odd = odd })
			local n = if g.what == "court" then 4 else 2
			for i = 1, n - 1 do
				part(into, v3(0.16, h - 0.3, 0.18), f * cf(g.x - w + i * w * 2 / n, y, -T / 2), wood, Mat.Wood)
			end
			for i = 1, 2 do
				part(into, v3(w * 2 - 0.3, 0.16, 0.12), f * cf(g.x, g.low + i * h / 3, -T / 2), wood, Mat.Wood)
			end
			local glass =
				part(into, v3(w * 2, h, 0.08), f * cf(g.x, y, -T / 2), Color3.fromRGB(170, 196, 230), Mat.Glass, true)
			glass.Transparency = 1 -- the panes only stop you: any gloss on them hides who is walking on the other side
			glass.CanQuery = false
			glass.CastShadow = false
			if g.what == "window" then
				Furniture.curtains(f * cf(g.x, g.high + 0.85, -T - 0.62), w + 0.7, h + 1.85, m, into)
				part(
					into,
					v3(w * 2 + 2.4, 0.2, 0.2),
					f * cf(g.x, g.high + 0.87, -T - 0.62),
					Color3.fromRGB(150, 112, 58),
					Mat.Metal
				)
			end
		else
			-- in a hall the opening is as wide as the hall: no posts, only the beam across
			local need = Wood.OUTER + 0.12 + T
			Wood.casing(into, here, w, g.high, wood, {
				deep = T,
				left = g.x - w + size > need,
				right = size - g.x - w > need,
				reach = w + 0.1,
				sill = g.what ~= "door",
				odd = odd,
			})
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
					high = if d.style == "open" then 9.2 elseif d.style == "arch" then 8.6 else 9.3,
					what = d.style,
					ref = d,
				})
			end
		end
		for _, w in house.windows do
			if w.room == r.id and w.face == s.face then
				local p = s.cf:PointToObjectSpace(v3(w.x, 0, w.z))
				if w.court then
					table.insert(gaps, { x = p.X, half = 3.7, low = 2.2, high = 9.2, what = "court", ref = w })
				else
					table.insert(gaps, { x = p.X, half = 2.4, low = 2.6, high = 8.6, what = "window", ref = w })
				end
			end
		end
		if r.id == house.start.room and s.face == 0 then
			local p = s.cf:PointToObjectSpace(v3(house.start.x, 0, 0))
			table.insert(gaps, { x = p.X, half = 2.2, low = 0, high = 7.7, what = "door", ref = nil })
		end
		wall(b, into, o * s.cf, s.len, gaps, paper, 0, H, s.face % 2 == 1)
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
	part(into, v3(W, 1, D), mid * cf(0, H + 0.5, 0), m.ceiling, Mat.Plaster, true)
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
		part(
			into,
			v3(s.len - (if s.face % 2 == 1 then 1.4 else 0), 0.9, 0.7),
			c * cf(0, H + 0.5, -0.35),
			Wood.stain(b.mood),
			Mat.Wood
		)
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
