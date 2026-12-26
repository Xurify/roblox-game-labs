--!nocheck
--[[ The whole world without Studio: the real Road lays a landscape, the real Places put a stop beside it, and world.mjs draws it.
  lune run scripts/outside/world <out.js> <landscape> [distance] [stop]
    landscapes: HILL LOW RIVER SKY (names as in src/client/Road)      lune run scripts/outside/world hill.js HILL 480 School
    a stop: a file of Places/Spots, a family (fam_03), Workshop, Station, Hall, Yard, Trees or Street; NONE as landscape draws only the stop
    or our bus and what happens to it: bus, bus:boat, bus:sub, bus:parts, bus:deep, trouble:tree, danger:otherbus ... (a third
    word after it says how far it is: trouble:tyre:0.5; a danger: seconds)
    LIGHT=evening or LIGHT=storm before the command: the light of the game's own Road/Look, not that of the mock-ups
A shape is written once and placed many times, as in the game. Pictures, light and weather are missing. ]]
local fs = require("@lune/fs")
local process = require("@lune/process")
local R = require("@lune/roblox")
local serde = require("@lune/serde")
local OUT, KIND, AT, STOP =
	process.args[1], process.args[2] or "HILL", tonumber(process.args[3]) or 480, process.args[4]
local fake = require("../start/fake")(1280, 760, { world = true })
local nothing = fake.any
fake.replace["client/Kit/Pace"] = function()
	return {
		rest = function() end,
		fast = true,
		waiting = function()
			return 0
		end,
	}
end
fake.replace["client/Kit/Mesh"] = function()
	local Mesh = fake.load("client/Kit/Mesh")
	local Surface = fake.req("client/Kit/Surface")
	Mesh.build = function(b, options)
		if #b.f == 0 then
			return nil
		end
		local o = options or {}
		local lo, hi = R.Vector3.one * math.huge, R.Vector3.one * -math.huge
		for _, v in b.p do
			lo, hi = lo:Min(v), hi:Max(v)
		end
		local p = fake.make("MeshPart")
		p.geo, p.mid, p.full, p.smooth = { p = b.p, c = b.c, f = b.f }, (lo + hi) / 2, hi - lo, o.smooth or 35
		p.Size, p.Name, p.Color = p.full, o.name or "Sculpt", o.color or R.Color3.new(1, 1, 1)
		p:SetAttribute("Offset", p.mid)
		if o.material then
			p.Material = o.material
		else
			Surface.put(p, o.of or if (o.reflectance or 0) > 0 then "sweet" else "paint")
		end
		return p
	end
	return Mesh
end
for _, name in
	{
		"client/Sound",
		"client/SoundKit",
		"client/Sfx",
		"client/Road/Ears",
		"client/Hands",
		"client/Ui/Pictures",
		"client/Ui/Stages",
		"client/Depot/Sign",
		"client/Road/DepotLife",
	}
do
	fake.replace[name] = function()
		return nothing
	end
end
fake.replace["client/Road/Kit/Paint"] = function()
	local Paint = fake.load("client/Road/Kit/Paint")
	Paint.image = function()
		return nil
	end
	return Paint
end
-- every shape waits for its frame, and there are many
local wait_ = fake.env.task.wait
fake.env.task.wait = function(...)
	fake.waits = 0
	return wait_(...)
end
fake.replace["client/Road/Heaven"] = function()
	local Heaven = fake.load("client/Road/Heaven")
	Heaven.paint, Heaven.hang = function()
		return nil
	end, function() end
	return Heaven
end
local parent = fake.make("Folder")
parent.Name = "World"
local Road = fake.req("client/Road")
local road = Road.new(parent)
local from = os.clock()
if KIND ~= "NONE" then
	road:load({ KIND })
	local land = road.lands[KIND]
	assert(land, "no landscape " .. KIND)
	if land.loadMore then
		land.loadMore()
	end
	-- the ground of the river is carved for one length of the way only
	local long = if KIND == "RIVER" then fake.req("client/Road/River/Shore").LEG else 1500
	road:jump(KIND, 14, long, AT)
	if KIND == "RIVER" and AT / long > 0.41 then
		road.sinkTo, road.sinkT, road.sinkFor = -10, 0, 0.1 -- the lever has been pulled: the bus swims
	end
	for _ = 1, 40 do
		road:step(1 / 30)
	end
end
local stormy = process.env.LIGHT == "storm"
if process.env.LIGHT and KIND == "NONE" then
	fake.req("client/Road/Look").apply(fake.req("client/Road/Hill").light, 0) -- without a landscape: the light of the hill
end
if stormy then
	fake.req("client/Road/Look").storm(1)
end
print(string.format("%s laid after %.1f s", KIND, os.clock() - from))

local light = nil
do
	local L = fake.req("client/Road/Look")
	local lighting = fake.env.game:GetService("Lighting")
	light = {
		sun = if road.scene and road.scene.land.light.sun
			then { road.scene.land.light.sun.X, road.scene.land.light.sun.Y, road.scene.land.light.sun.Z }
			else { -0.4, 0.5, 0.4 },
		ambient = "#" .. (lighting.Ambient or R.Color3.new()):ToHex(),
		outdoor = "#" .. (lighting.OutdoorAmbient or R.Color3.new()):ToHex(),
		power = lighting.Brightness,
		sky = "#" .. (road.scene and road.sky or R.Color3.fromHex("F0B28E")):ToHex(),
		air = if road.scene then "#" .. road.scene.land.light.air:ToHex() else "#E9C48E",
		storm = stormy,
		exposure = lighting.ExposureCompensation,
		sunColor = if road.scene then "#" .. road.scene.land.light.moonColor:ToHex() else "#FFD9A0",
	}
end

if process.env.LIGHT then
	local lighting = fake.env.game:GetService("Lighting")
	local grade = lighting:FindFirstChild("RoadGrade")
	light.real = true
	if grade then
		light.sunColor = "#" .. lighting.ColorShift_Top:ToHex()
		light.contrast, light.saturation = grade.Contrast, grade.Saturation
	end
	-- the far hills and clouds of the photographs
	light.fog, light.back = if stormy then "#8A8296" else "#D8A79A", if stormy then "#6d6378" else "#CFA48F"
end
local shapes, known, list = {}, {}, {}
local triangles = 0
local function put(p)
	if (p.Transparency or 0) >= 0.97 or not p.CFrame or p.CFrame.Position.Magnitude > 4000 then
		return
	end
	local e = { n = p.Name, t = p.Transparency, col = "#" .. p.Color:ToHex(), k = p:GetAttribute("Surface"), at = {} }
	if tostring(p.Material) == "Neon" then
		e.k = "glow"
	end
	for i, x in { p.CFrame:GetComponents() } do
		e.at[i] = math.round(x * 1000) / 1000
	end
	local g = p.geo
	if g then
		local id = known[g]
		if not id then
			local pos, col = {}, {}
			for i, v in g.p do
				local q, c = v - p.mid, g.c[i]
				for _, x in { q.X, q.Y, q.Z } do
					table.insert(pos, math.round(x * 100))
				end
				for _, x in { c.R, c.G, c.B } do
					table.insert(col, math.clamp(math.round(x * 255), 0, 255))
				end
			end
			table.insert(shapes, { p = pos, c = col, f = g.f, s = p.smooth })
			id = #shapes
			known[g] = id
		end
		e.g = id
		local s = p.Size / p.full
		e.s = { if p.full.X > 0 then s.X else 1, if p.full.Y > 0 then s.Y else 1, if p.full.Z > 0 then s.Z else 1 }
		triangles += #g.f // 3
	else
		e.box = { p.Size.X, p.Size.Y, p.Size.Z }
		e.round = string.find(tostring(p.Shape), "Ball") ~= nil
	end
	table.insert(list, e)
end
for _, p in parent:GetDescendants() do
	if p:IsA("BasePart") then
		put(p)
	end
end
-- a landscape with its own water says where it stands (client/Water draws it in the game)
local land = road.lands and road.lands[KIND]
if land and land.surface then
	local y = land.surface(road)
	print("water at " .. y)
	local deep = string.match(fs.readFile("src/client/Water/init.luau"), "local DEEP, STORM = c(%b())")
	local r, g, b = string.match(deep, "(%d+), (%d+), (%d+)")
	table.insert(list, {
		n = "Water",
		t = 0.12,
		col = "#" .. R.Color3.fromRGB(tonumber(r), tonumber(g), tonumber(b)):ToHex(),
		k = "sweet",
		at = { 0, y - 0.5, -700, 1, 0, 0, 0, 1, 0, 0, 0, 1 },
		box = { 5000, 1, 5000 },
	})
end
local function all(root)
	for _, p in root:GetDescendants() do
		if p:IsA("BasePart") then
			put(p)
		end
	end
end
local WHOLE = {
	-- every kind of tree of the landscapes in one row, 22 studs apart: tree, apple tree, two poplars, lime, oak, bush
	Trees = function()
		local Green, Scenes = fake.req("client/Road/Hill/Green"), fake.req("client/Road/Hill/Scenes")
		local col = Green.LEAVES
		local row = {
			Green.tree(1, col[1], false),
			Green.tree(4, col[4], true),
			Green.poplar(1, col[2]),
			Green.poplar(2, col[4]),
			Scenes.lime(1, col[2]),
			(Scenes.oak()),
			Green.bush(1, R.Color3.fromRGB(120, 142, 66), R.Color3.fromRGB(230, 92, 80)),
		}
		for i, b in row do
			local p = b:build({ smooth = 60, of = "leaf" })
			p.CFrame = R.CFrame.new((i - 1) * 22 + (if i > 5 then 14 else 0) + (if i > 6 then 14 else 0), 0, 0)
				* R.CFrame.new(p:GetAttribute("Offset"))
			print("kind", i, #b.f // 3)
			put(p)
		end
		local floor = fake.make("Part")
		floor.Size, floor.Color = R.Vector3.new(600, 1, 600), R.Color3.fromRGB(146, 158, 70)
		floor.CFrame = R.CFrame.new(0, -0.5, 0)
		put(floor)
	end,
	Workshop = function()
		for _, p in fake.req("client/Places/Workshop").load().parts do
			put(p)
		end
	end,
	-- the houses of the hill road side by side, doors towards the eye
	Street = function()
		local ok, Brush = pcall(fake.req, "client/Kit/Brush")
		for i, make in fake.req("client/Road/Hill/Street").ALL do
			local h = make()
			if ok then
				Brush.paint(h.b)
			end
			for k, b in { h.b, h.lit } do
				local p = b:build({ smooth = 30, material = if k == 2 then fake.env.Enum.Material.Neon else nil })
				if p then
					p.Color = if k == 2 then R.Color3.fromRGB(255, 196, 110) else p.Color
					p.CFrame = R.CFrame.new((i - 1) % 6 * 27, 0, (i - 1) // 6 * -90)
						* R.CFrame.new(p:GetAttribute("Offset"))
					put(p)
				end
			end
			print("house", i, #h.b.f // 3)
		end
		local floor = fake.make("Part")
		floor.Size, floor.Color = R.Vector3.new(900, 1, 900), R.Color3.fromRGB(146, 158, 70)
		floor.CFrame = R.CFrame.new(0, -0.5, 0)
		put(floor)
	end,
	Station = function()
		for _, p in fake.req("client/Station").load().parts do
			put(p)
		end
	end,
	Hall = function()
		all(Road.depot())
	end,
	Yard = function()
		local folder = fake.make("Folder")
		local bus = { model = fake.make("Model") }
		-- three copies of our own bus stand there
		for name, fn in { ["client/Bus/Shell"] = "build", ["client/Bus/Inside"] = "new" } do
			local ok, why = pcall(function()
				fake.req(name)[fn](bus.model)
			end)
			if not ok then
				print("no " .. name .. ": " .. tostring(why))
			end
		end
		local yard = fake.req("client/Depot").new({ parent = folder, bus = bus })
		yard:build()
		local back = fake.req("shared/DepotPlan").ORIGIN:Inverse()
		for _, p in yard.model:GetDescendants() do
			if p:IsA("BasePart") then
				p.CFrame = back * p.CFrame
			end
		end
		all(yard.model)
		local Plan = fake.req("shared/DepotPlan")
		for bus = 1, 3 do
			local eye = back * Plan.before(bus, 1) * R.CFrame.new(0, 5, 0)
			print("one appears at", eye.Position, "and looks along", eye.LookVector)
		end
	end,
}
-- our bus with something on it or before it. The real modules run on the clock of the stand-ins
local function happens(what, kind, k)
	local box, whole, model = fake.make("Folder"), fake.make("Model"), fake.make("Model")
	whole.Name, whole.Parent, model.Name, model.Parent = "Bus", box, "Shell", whole
	local shell = fake.req("client/Bus/Shell").build(model)
	local room = fake.req("client/Bus/Inside").new(model)
	room:step(0.001)
	local loose = {
		__index = function()
			return fake.any
		end,
	}
	local kit = setmetatable({
		parent = box,
		road = road,
		bus = setmetatable({ model = model, shell = shell }, loose),
		plan = function()
			return nil
		end,
		state = function()
			return nil
		end,
	}, loose)
	if what == "bus" and kind == "boat" then
		local floats = fake.req("client/Bus/Floats").build(shell.outer, model)
		for i = 1, 40 do
			floats:set(1, i * 0.1)
		end
	elseif what == "bus" and kind == "sub" then
		local sub = fake.req("client/Bus/Sub").build(shell.outer, model)
		for _ = 1, 60 do
			sub:set(1)
			sub:step(0.05, 6, 0, 1)
		end
	elseif what == "bus" and kind == "parts" then
		for _, part in fake.req("client/Bus/Parts").build(shell) do
			part:set(1)
		end
	elseif what == "bus" and kind == "deep" then
		local deep = fake.req("client/Water/Deep").new(box, road)
		for _, step in
			{
				{ "leg", { trip = 5, legs = { { seconds = 40, stop = { level = "dive" }, water = "dive" } } }, 1 },
				{ "stand", 0 },
				{ "show" },
			}
		do
			local ok, why = pcall(function()
				if step[1] == "show" then
					for _ = 1, 30 do
						deep:step(0.05, 30, 1, 20)
					end
				else
					deep[step[1]](deep, step[2], step[3])
				end
			end)
			if not ok then
				print("deep " .. step[1] .. ": " .. tostring(why))
			end
		end
	elseif what == "trouble" then
		local t = fake.req("client/Trouble").new(kit, { id = kind, at = 0, seed = tonumber(k) and 1 or 2 })
		t:step(0.03)
		fake.run(0.2)
		t:work(tonumber(k) or 0.3, { 1 })
		for _ = 1, 40 do
			t:step(0.05)
			fake.run(0.05)
		end
	elseif what == "danger" then
		local d = fake.req("client/Dangers")
			.new(kit, { id = kind, dist = road.distance and road.distance + 60 or 60, kid = "kid_01" })
		d:sign()
		d:here(0)
		fake.run(tonumber(k) or 2)
	end
	all(box)
	if KIND == "NONE" and kind ~= "boat" and kind ~= "sub" and kind ~= "deep" then
		local ground = fake.make("Part")
		ground.Size, ground.Color = R.Vector3.new(400, 1, 400), R.Color3.fromHex("8E7C80")
		ground.CFrame = R.CFrame.new(0, fake.req("shared/BusPlan").GROUND - 0.5, 0)
		put(ground)
	end
end
local words = string.split(STOP or "", ":")
if words[1] == "bus" or words[1] == "trouble" or words[1] == "danger" then
	happens(words[1], words[2], words[3])
elseif WHOLE[STOP] then
	WHOLE[STOP]()
elseif STOP then
	-- a stop as Places carves it: the name of its file in Places/Spots, or a family
	local Craft, Town = fake.req("client/Places/Kit/Craft"), fake.req("shared/Town")
	local home = Town.HOMES[STOP]
	local OWN = { fam_01 = "Hares", fam_02 = "Hedgehogs", fam_09 = "Ducks", fam_16 = "Dock" }
	local spot = fake.req("client/Places/Spots/" .. if home then OWN[STOP] or "Street" else STOP)
	local set, frame = Craft.set(), fake.req("client/Places/Kit/Live").FRAME
	local colour, mark = R.Color3.fromHex(if home then home.colour else "E9B44C"), if home then home.mark else "lantern"
	spot.carve(set, colour, mark)
	for _, p in set:build(STOP).parts do
		p.CFrame = frame * p.CFrame
		put(p)
	end
end
fs.writeFile(OUT, "window.WORLD=" .. serde.encode("json", { shapes = shapes, parts = list, light = light }))
local most = 0
for _, s in shapes do
	most = math.max(most, #s.f // 3)
end
local leaves = 0
for _, p in list do
	if p.k == "leaf" and p.g then
		leaves = math.max(leaves, #shapes[p.g].f // 3)
	end
end
print("largest mesh of leaves " .. leaves .. " (the engine takes 9,000)")
print("largest shape " .. most .. ", " .. #list .. " parts, " .. #shapes .. " shapes, " .. triangles .. " triangles")
