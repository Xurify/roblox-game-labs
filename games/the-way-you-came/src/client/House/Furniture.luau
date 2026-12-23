--!strict
-- Everything that stands in a room. Each piece is carved once (Carve) and then copied and painted in the floor's
-- colours. A piece that is not carved yet is put in place later, so a floor never waits for it.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared", 10)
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
