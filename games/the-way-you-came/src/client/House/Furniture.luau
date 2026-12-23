--!strict
-- Everything that stands in a room. Each piece is carved once (Carve) and then copied and painted in the floor's
-- colours. A piece that is not carved yet is put in place later, so a floor never waits for it.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared", 10)
local Finds = require(Shared.Sim.Finds)
local Items = require(Shared.Sim.Rooms).items
local Mesh = require(script.Parent.Parent.Kit.Mesh)
local Carve = require(script.Parent.Carve)
local Make = require(script.Parent.Make)
local Moods = require(script.Parent.Moods)

local Furniture = {}
local part = Make.part
local v3, cf = Vector3.new, CFrame.new
local Mat = Enum.Material
local WHITE, BLACK = Color3.new(1, 1, 1), Color3.new(0, 0, 0)

type Set = { [string]: MeshPart }
type Paints = { paint: Color3?, wood: Color3?, cloth: Color3?, plain: Color3? }
local ready: { [string]: Set } = {}
local waiting: { [string]: { (Set) -> () } } = {}
local MATS = { paint = Mat.Wood, wood = Mat.Wood, cloth = Mat.Plaster, plain = Mat.SmoothPlastic }

-- Many pieces are carved side by side, and together they get this many seconds of a frame.
Furniture.slice = 0.012
Furniture.longest = 0 -- the longest anybody held up a frame, for the tests
local frame, used, slice = 0, -1, os.clock()
RunService.Heartbeat:Connect(function()
	frame += 1
end)
local function pace()
	while used == frame and os.clock() - slice > Furniture.slice do
		Furniture.longest = math.max(Furniture.longest, os.clock() - slice)
		task.wait()
	end
	if used ~= frame then
		used, slice = frame, os.clock()
	end
end

local function carve(name: string)
	local k: any = { paint = Mesh.new(), wood = Mesh.new(), cloth = Mesh.new(), plain = Mesh.new() }
	Carve.recipes[name](k)
	pace()
	local set: Set, left = {}, 0
	for mat, b in k do
		if #b.f > 0 then
			left += 1
			task.spawn(function()
				b:shade({ low = 0.74, high = 1.06, grain = 0.035, under = 0.4 })
				local made = b:build({ smooth = 38, material = MATS[mat], name = name, uv = 5 })
				if made then
					set[mat] = made
				end
				left -= 1
			end)
		end
	end
	while left > 0 do
		task.wait()
	end
	ready[name] = set
	for _, f in waiting[name] or {} do
		f(set)
	end
	waiting[name] = nil
end

local function with(name: string, f: (Set) -> ())
	local set = ready[name]
	if set then
		f(set)
	elseif waiting[name] then
		table.insert(waiting[name], f)
	else
		waiting[name] = { f }
		task.spawn(carve, name)
	end
end

local function put(name: string, at: CFrame, into: Instance, paints: Paints, each: ((MeshPart, string) -> ())?)
	local touch: (MeshPart, string) -> () = each or function() end
	with(name, function(set: Set)
		for mat, t in set do
			local p = Mesh.place(t, at, nil)
			p.Color = (paints :: any)[mat] or WHITE
			touch(p, mat)
			p.Parent = into
		end
	end)
end

-- Shrinks a copy about the origin it was carved around.
local function smaller(at: CFrame, k: number): (MeshPart, string) -> ()
	return function(p)
		p.Size *= k
		p.CFrame = at * cf((p:GetAttribute("Offset") :: Vector3) * k)
	end
end

local function paints(m: Moods.Mood, what: string): Paints
	local pale = what == "crib" or what == "toyhouse" or what == "statue" or what == "stove"
	return {
		paint = if pale then m.trim else m.dark:Lerp(m.wall, 0.62):Lerp(m.trim, 0.08),
		wood = m.floor:Lerp(BLACK, 0.12),
		cloth = if what == "sofa" or what == "armchair" then m.rugA:Lerp(m.rugB, 0.12) else m.rugA:Lerp(WHITE, 0.06),
	}
end

function Furniture.place(what: string, size: any, m: Moods.Mood, at: CFrame, into: Instance, _seed: number)
	local solid =
		part(into, v3(size.w, size.h, size.d), at * cf(0, size.h / 2, 0), m.dark:Lerp(m.trim, 0.3), Mat.Wood, true)
	solid.Name = what
	solid.CastShadow = false
	if Carve.recipes[what] then
		solid.Transparency = 1
		put(what, at, into, paints(m, what))
		with(what, function(set: Set)
			if next(set) == nil then
				solid.Transparency = 0 -- carving is not allowed here: a plain block is better than nothing
			end
		end)
	end
end

-- A piece stretched to a given size (w, h, d) and painted: for the tall furniture that makes a hall narrow.
function Furniture.fit(what: string, m: Moods.Mood, at: CFrame, into: Instance, size: Vector3, paint: Color3)
	local from = Items[what]
	if not from or not Carve.recipes[what] then
		part(into, size, at * cf(0, size.Y / 2, 0), paint, Mat.Wood)
		return
	end
	local k = v3(size.X / from.w, size.Y / from.h, size.Z / from.d)
	local coat = paints(m, what)
	coat.paint = paint
	put(what, at, into, coat, function(p)
		p.Size *= k
		p.CFrame = at * cf((p:GetAttribute("Offset") :: Vector3) * k)
	end)
end

-- The same piece in the dollhouse, k times its size.
function Furniture.mini(what: string, m: Moods.Mood, at: CFrame, into: Instance, k: number)
	if Carve.recipes[what] then
		put(what, at, into, paints(m, what), function(p, mat)
			smaller(at, k)(p, mat)
			p.CastShadow = p.Size.Y > 0.15
		end)
	end
end

-- at: middle of the rod. half: from there to its end. tall: rod to hem
function Furniture.curtains(at: CFrame, half: number, tall: number, m: Moods.Mood, into: Instance)
	local kx, ky = half / 2, tall / 8
	for _, name in { "drape_l", "drape_r" } do
		put(name, at, into, { cloth = m.rugA:Lerp(WHITE, 0.08) }, function(p)
			local o = p:GetAttribute("Offset") :: Vector3
			p.Size *= v3(kx, ky, 1)
			p.CFrame = at * cf(o.X * kx, o.Y * ky, o.Z)
		end)
	end
end

-- Returns the model, the part that glows and the part that holds the light.
function Furniture.lamp(look: string, m: Moods.Mood, at: CFrame, _height: number): (Model, BasePart, BasePart)
	local model = Instance.new("Model")
	model.Name = "Lamp"
	local wall = look == "wall"
	local colours = paints(m, "lamp")
	put(if wall then "wall_arm" else "table_foot", at, model, colours)
	-- one plain cone stands in for the glow, the pleated shade goes round it
	local shade = part(
		model,
		if wall then v3(0.5, 0.5, 0.5) else v3(0.6, 0.6, 0.6),
		at * (if wall then cf(0, 0.85, -1.05) else cf(0, 1.75, 0)),
		m.shade,
		Mat.SmoothPlastic
	)
	shade.Shape = Enum.PartType.Ball
	shade.CastShadow = false
	local bulb = part(
		model,
		v3(0.2, 0.2, 0.2),
		at * (if wall then cf(0, 0.6, -1.9) else cf(0, 2.6, -0.3)),
		m.shade,
		Mat.SmoothPlastic
	)
	bulb.Transparency = 1
	return model, shade, bulb
end

-- The pleated shade itself: Build colours it when the lamp goes on or off.
function Furniture.shade(look: string, at: CFrame, model: Instance, done: (BasePart) -> ())
	put(if look == "wall" then "wall_shade" else "table_shade", at, model, {}, function(p)
		p.CastShadow = false
		done(p)
	end)
end

local function flame(into: Instance, at: Vector3, m: Moods.Mood, reach: number)
	local f = part(into, v3(0.13, 0.34, 0.13), cf(at), Color3.fromRGB(255, 176, 92), Mat.Neon)
	f.Shape = Enum.PartType.Ball
	f.CastShadow = false
	f.Name = "Flame"
	local l = Instance.new("PointLight")
	l.Color = m.light
	l.Range = reach
	l.Brightness = 1.1
	l.Shadows = true
	l.Parent = f
end

function Furniture.find(index: number, at: CFrame, m: Moods.Mood): Model
	local model = Instance.new("Model")
	model.Name = "Find" .. index
	put("stool", at, model, paints(m, "stool"))
	local spot = part(model, v3(0.6, 0.6, 0.6), at * cf(0, 2.05, 0), m.trim, Mat.Wood)
	spot.Transparency = 1
	model.PrimaryPart = spot
	local thing = "find_" .. Finds.list[index].id
	put(thing, at * cf(0, 1.8, 0) * CFrame.Angles(0, index, 0), model, {})
	-- just enough light to notice it from the door
	local l = Instance.new("PointLight")
	l.Color = m.light
	l.Range = 7
	l.Brightness = 0.5
	l.Parent = spot
	return model
end

-- The key. On most floors it hangs beside a clock and a candle. On floor 1 a little lift has to bring it up first.
function Furniture.key(house: any, spotAt: CFrame, m: Moods.Mood, into: Instance): (Model, any)
	-- the clock looks at the door you come in by
	local home = house.rooms[house.key.room]
	local door = house.doors[home.doors[1]]
	local at = spotAt
	if house.plan ~= "first" then
		at *= CFrame.lookAt(Vector3.zero, v3(door.x - house.key.x, 0, door.z - house.key.z + 1e-3)).Rotation
	end
	local model = Instance.new("Model")
	model.Name = "Key"
	local colours = paints(m, "key")
	local spot = part(model, v3(0.6, 1.2, 0.4), at * cf(0, 4.1, -0.1), m.trim, Mat.Wood)
	spot.Transparency = 1
	model.PrimaryPart = spot
	model.Parent = into
	local glint = Instance.new("PointLight")
	glint.Color = Color3.fromRGB(255, 210, 130)
	glint.Range = 5
	glint.Brightness = 0.7
	glint.Parent = spot
	local first = house.plan == "first"
	local solid = part(into, if first then v3(2.7, 8, 2.7) else v3(2.4, 3, 2.4), at, m.dark, Mat.Wood, true)
	solid.CFrame = at * cf(0, solid.Size.Y / 2, 0)
	solid.Transparency = 1
	solid.CastShadow = false
	if not first then
		put("keystand", at, into, colours)
		put("key", at * cf(0, 3.86, -0.1), model, {}, smaller(at * cf(0, 3.86, -0.1), 0.62))
		flame(into, (at * cf(0.82, 3.93, 0.1)).Position, m, 22)
		return model, nil
	end
	-- its front faces the middle of the room
	local side = (home.x + home.w / 2) * 10 - house.key.x
	local base = at * CFrame.lookAlong(Vector3.zero, v3(if side < 0 then -1 else 1, 0, 0))
	put("shaft", base, into, colours)
	flame(into, (base * cf(0, 7.2, 0)).Position, m, 24)
	-- light on the side you stand on, so that the cord is the first thing you see
	local front = part(into, v3(0.2, 0.2, 0.2), base * cf(0, 6, -3.2), m.shade)
	front.Transparency = 1
	local wash = Instance.new("PointLight")
	wash.Color = m.light
	wash.Range = 11
	wash.Brightness = 0.9
	wash.Parent = front
	local wheel: BasePart? = nil
	local hub = base * cf(1.62, 6.4, 0)
	put("wheel", hub, into, {}, function(p)
		wheel = p
	end)
	local car = Instance.new("Model")
	local floorOf = part(car, v3(1.9, 0.14, 1.9), base, m.floor, Mat.Wood)
	floorOf.Transparency = 1
	car.PrimaryPart = floorOf
	put("car", base, car, colours, function(p)
		p.CFrame = floorOf.CFrame * cf(p:GetAttribute("Offset") :: Vector3)
	end)
	put("key", base * cf(0, 1.2, 0), model, {}, function(p)
		smaller(model:GetPivot() * cf(0, -0.24, 0), 0.62)(p, "")
	end)
	car.Parent = into
	local ropes = {}
	for i = 1, 2 do
		local r = part(into, v3(0.05, 1, 0.05), base, Color3.fromRGB(206, 180, 130), Mat.Plaster)
		r.CastShadow = false
		ropes[i] = r
	end
	-- the cord you pull: a tassel at the front
	local cordAt = base * cf(0.85, 4.5, -1.75)
	local cord = Instance.new("Model")
	part(cord, v3(0.07, 3.2, 0.07), cordAt * cf(0, 1.6, 0), m.rugB, Mat.Plaster)
	local tassel = part(cord, v3(0.3, 0.3, 0.3), cordAt * cf(0, 0, 0), m.rugB, Mat.Plaster)
	tassel.Shape = Enum.PartType.Ball
	local fringe =
		part(cord, v3(0.55, 0.3, 0.3), cordAt * cf(0, -0.4, 0) * CFrame.Angles(0, 0, math.pi / 2), m.rugA, Mat.Plaster)
	fringe.Shape = Enum.PartType.Cylinder
	part(cord, v3(0.2, 0.2, 0.9), cordAt * cf(0, 3.2, 0.35), Color3.fromRGB(196, 150, 74), Mat.Metal)
	cord.PrimaryPart = tassel
	cord.Parent = into
	local rest = cord:GetPivot()
	local LOW, HIGH = -2.4, 3
	local lift = {
		cord = cordAt.Position,
		pulled = false,
		here = false,
		from = 0,
		due = 0,
		click = 0,
		onTick = nil :: ((number) -> ())?,
	}
	local function show(k: number)
		local y = LOW + (HIGH - LOW) * k
		car:PivotTo(base * cf(0, y, 0))
		model:PivotTo(base * cf(0, y + 0.98, 0))
		local top = 6.4
		local len = math.max(top - y - 2.4, 0.1)
		ropes[1].Size = v3(0.05, len, 0.05)
		ropes[1].CFrame = base * cf(0, y + 2.4 + len / 2, 0)
		ropes[2].Size = v3(0.05, 0.1 + (HIGH - y) * 0.4, 0.05)
		ropes[2].CFrame = base * cf(1.62, 6.4 - (HIGH - y) * 0.2, -0.55)
		if wheel then
			wheel.CFrame = hub * CFrame.Angles(-k * 24, 0, 0) * cf(wheel:GetAttribute("Offset") :: Vector3)
		end
	end
	show(0)
	function lift.start(due: number, now: number)
		lift.pulled = true
		lift.from, lift.due = now, due
	end
	function lift.step(now: number, _dt: number)
		if not lift.pulled or lift.here then
			return
		end
		-- it waits a little, then climbs notch by notch
		local k = math.clamp((now - lift.from) / math.max(lift.due - lift.from, 0.1), 0, 1)
		local pull = math.clamp((now - lift.from) / 0.5, 0, 1)
		cord:PivotTo(rest * cf(0, -0.9 * math.sin(pull * math.pi), 0))
		local notches = 26
		local n = math.floor(k * notches)
		local into2 = k * notches - n
		show((n + math.clamp((into2 - 0.7) / 0.3, 0, 1) ^ 2) / notches)
		if n ~= lift.click then
			lift.click = n
			if lift.onTick then
				lift.onTick(k)
			end
		end
		if k >= 1 then
			show(1)
			lift.here = true
		end
	end
	return model, lift
end

function Furniture.frame(at: CFrame, size: number, m: Moods.Mood): BasePart
	local model = Instance.new("Model")
	model.Name = "Picture"
	local w, h = size, size * 1.25
	local gilt = Color3.fromRGB(190, 146, 78)
	for s = -1, 1, 2 do
		part(model, v3(0.42, h + 0.84, 0.3), at * cf(s * (w / 2 + 0.2), 0, 0.05), gilt, Mat.Wood)
		part(model, v3(w + 0.1, 0.42, 0.28), at * cf(0, s * (h / 2 + 0.2), 0.06), gilt, Mat.Wood)
		part(model, v3(0.12, h + 0.12, 0.34), at * cf(s * (w / 2 + 0.03), 0, 0.03), m.dark, Mat.Wood)
	end
	part(model, v3(0.05, 1.2, 0.05), at * cf(0, h / 2 + 0.9, 0.12), m.dark, Mat.Fabric)
	return part(model, v3(w, h, 0.1), at * cf(0, 0, 0.06), m.dark, Mat.SmoothPlastic)
end

-- The table on the landing.
function Furniture.stand(m: Moods.Mood, at: CFrame, into: Instance)
	local solid = part(into, v3(12, 3, 12), at * cf(0, 1.5, 0), m.floor, Mat.Wood, true)
	solid.Transparency = 1
	solid.CastShadow = false
	put("stand", at, into, paints(m, "stand"))
end

function Furniture.hanging(glow: BasePart, m: Moods.Mood)
	local into = glow.Parent :: Instance
	put("hanging", glow.CFrame, into, { cloth = m.shade }, function(p)
		p.CastShadow = false
		p.Material = Mat.Neon
		p.Color = m.shade
	end)
end

-- Carves everything while the title is open. What floor 1 needs comes first.
function Furniture.load()
	Mesh.pace = pace
	local first = {
		"wall_arm",
		"wall_shade",
		"drape_l",
		"drape_r",
		"shaft",
		"car",
		"wheel",
		"key",
		"console",
		"chair",
		"clock",
		"bookcase",
		"stacks",
		"desk",
		"armchair",
		"table_foot",
		"table_shade",
		"statue",
		"tree",
		"stand",
		"hanging",
		"stool",
		"keystand",
	}
	local names = {}
	for name in Carve.recipes do
		if not table.find(first, name) then
			table.insert(names, name)
		end
	end
	table.sort(names)
	table.move(names, 1, #names, #first + 1, first)
	task.spawn(function()
		for i, name in first do
			with(name, function() end)
			if i > 1 then
				-- a few at a time
				while not ready[first[math.max(1, i - 3)]] do
					task.wait()
				end
			end
		end
		Furniture.loaded = true
	end)
end
Furniture.loaded = false

return Furniture
