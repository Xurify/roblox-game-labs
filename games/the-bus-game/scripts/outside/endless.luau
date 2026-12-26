--!nocheck
--[[ Trips without an end, seen without Studio: the board of the next five trips, everybody who hands something over, Marge on board, the
second bus at the stop, the three stories, the sticker with the best trip. Our own models and the real Folk, as in `live.luau`, whose
stand-ins are used here: everything of that file above its SCENES.
  lune run scripts/outside/endless "$PWD/src" out.js <a name of SCENE>
Then `node scripts/outside/endless.mjs out.js shots.json <folder of three.min.js> <folder for the pictures>`. ]]
local fs, luau, process, R, serde =
	require("@lune/fs"),
	require("@lune/luau"),
	require("@lune/process"),
	require("@lune/roblox"),
	require("@lune/serde")
local live = fs.readFile("scripts/outside/live.luau")
local head = string.sub(live, 1, (string.find(live, "%-%- %-+ SCENES")) - 1)
local kit = luau.load(
	head .. "\nreturn { req = req, node = node, obj = obj, parts = parts, Folk = Folk, SRC = SRC }",
	{ debugName = "live", environment = { require = require, process = process } }
)()
local req, node, SRC = kit.req, kit.node, kit.SRC
local OUT, WHAT = process.args[2], process.args[3] or "hall"
local v3, cf, ang = R.Vector3.new, R.CFrame.new, R.CFrame.Angles
local function client(path)
	return req(node(SRC .. "/client/" .. path))
end
local function shared(path)
	return req(node(SRC .. "/shared/" .. path))
end
local out = {}
-- one part as it stands in the world now
local function put(part, group, by)
	if not part or not part.geo then
		return
	end
	local g, pos, col = part.geo, {}, {}
	local k = part.Size / part.full
	local at = (by or cf()) * (part.CFrame or cf())
	for i, q in g.p do
		local w = at * ((q - part.mid) * k)
		for _, x in { w.X, w.Y, w.Z } do
			table.insert(pos, math.round(x * 1000))
		end
		local c = g.c[i]
		for _, x in { c.R, c.G, c.B } do
			table.insert(col, math.clamp(math.round(x * 255), 0, 255))
		end
	end
	table.insert(out, {
		group = group,
		smooth = part.smooth,
		t = part.Transparency or 0,
		glow = string.find(part.Name or "", "glow") ~= nil or string.find(part.Name or "", "Dot") ~= nil,
		p = pos,
		c = col,
		f = g.f,
	})
end
local WORLD = { Name = "World" }
-- everything that lies in this model
local function model(m, group)
	for _, p in kit.parts do
		if p.Parent == m then
			put(p, group)
		end
	end
end
local function person(kind, look, at, o, seconds, before)
	local f = kit.Folk.new(WORLD, kind, look, o)
	f:place(at)
	if before then
		before(f)
	end
	for _ = 1, (seconds or 1.5) * 60 do
		f:step(1 / 60)
	end
	for _, p in f.pieces do
		if p.on then
			put(p.part, "folk")
		end
	end
	if f.cardModel then
		model(f.cardModel, "held")
	end
	return f
end
local function hall()
	local Craft = client("Places/Kit/Craft")
	local set = Craft.set()
	for _, name in { "Hall", "Nook", "Office" } do
		client("Places/Workshop/" .. name).carve(set)
	end
	for _, p in set:build("Hall").parts do
		put(p, "hall")
	end
end
local function shell()
	local m = kit.obj("Model")
	client("Bus/Shell").build(m)
	for _, p in kit.parts do
		if p.Parent and p.Parent.Name == "Shell" then
			put(p, "bus")
		end
	end
end
local SCENE = {}
-- the board over the counter as it is on this trip of a run
local function ahead(trip)
	local Ahead, Mesh = client("Places/Workshop/Ahead"), client("Kit/Mesh")
	local signs = shared("Sim/Twists").ahead(shared("Sim/Rng"), 977, trip)
	local m = { Name = "Ahead" }
	Mesh.place(Ahead.rack(signs), Ahead.AT, m)
	for _, q in Ahead.places(signs) do
		Mesh.place(Ahead.sign(), Ahead.AT * q.at, m, q.k)
	end
	model(m, "board")
end
function SCENE.hall()
	hall()
	shell()
	ahead(22)
end
-- everything that is handed over, in two rows, seen from the front
function SCENE.gifts()
	local Things = client("Stories/Things")
	local list = {}
	for _, g in shared("Sim/Hand").LIST do
		table.insert(list, g.id)
	end
	for _, name in { "plank", "board", "crumbs", "pigeon", "nest", "ticket" } do
		table.insert(list, name)
	end
	for i, name in list do
		local m = Things.get(name)
		m:PivotTo(cf(((i - 1) % 9 - 4) * 2.4, 3 - (i - 1) // 9 * 2.5, 0) * ang(0, math.pi, 0))
		model(m, "held")
	end
end
-- those who hand something over, each with one thing
function SCENE.people()
	local Things, Small = client("Stories/Things"), client("Stories/Small")({})
	for i, q in
		{
			{ "hound", 37, "list", "marge" },
			{ "tortoise", 31, "pump", "lou" },
			{ "beaver", 1, "thermos", "june" },
			{ "mole", 1, "pegs", "albert" },
			{ "teacher", 1, "pencils", "park" },
			{ "heron", 1, "stamp", "boss" },
			{ "shark", 1, "jug", "fish", "fam_16" },
		}
	do
		person(q[1], q[2], cf((i - 4) * 3.4, 0, 0) * ang(0, math.pi, 0), { grown = true, home = q[5] }, 1.6, function(f)
			f:card(Things.get(q[3], Small.BELLY[q[4]] or cf(0, 0, -0.12)))
			Small.puts(q[4], f, true)
		end)
	end
end
-- everybody who is painted on the small pictures of the trips (paintings/README.md), each a group of its own
function SCENE.posters()
	local Things, Small = client("Stories/Things"), client("Stories/Small")({})
	local function one(name, make)
		local from = #out
		make()
		for i = from + 1, #out do
			out[i].group = name
		end
	end
	for _, q in { { "marge", "hound", 37, "list" }, { "boss", "heron", 1, "stamp" } } do
		one(q[1], function()
			person(q[2], q[3], cf(), { grown = true }, 1.6, function(f)
				f:card(Things.get(q[4], Small.BELLY[q[1]] or cf(0, 0, -0.12)))
				Small.puts(q[1], f, true)
			end)
		end)
	end
	for _, q in
		{
			{ "hare", "hare", 10, 1 },
			{ "fox", "fox", 17, 2 },
			{ "duckling", "duckling", 24, 3 },
			{ "duck2", "duckling", 24, 3 },
			{ "hedgehog", "hedgehog", 31, 4 },
			{ "cat", "cat", 3, 11 },
			{ "cow", "cow", 2, 5 },
		}
	do
		one(q[1], function()
			person(q[2], q[3], cf(), { home = string.format("fam_%02d", q[4]) })
		end)
	end
end
-- somebody holds something out, seen by whoever has just arrived
function SCENE.handed()
	hall()
	shell()
	ahead(4)
	local Things = client("Stories/Things")
	local P = shared("BusPlan")
	person("tortoise", 31, R.CFrame.lookAt(P.HAND, v3(16, P.HAND.Y, -4.5)), { grown = true }, 1.6, function(f)
		local Small = client("Stories/Small")({})
		f:card(Things.get("key", Small.BELLY.lou))
		Small.puts("lou", f, true)
	end)
	person("hound", 37, client("Places/Workshop/Office").MARGE, { grown = true })
end
-- what the stories leave at the depot, and the numbers on the bus
function SCENE.stays()
	hall()
	shell()
	ahead(41)
	local Things, Best, Skin = client("Stories/Things"), client("Bus/Best"), client("Bus/Skin")
	for name, at in
		{
			board = cf(-19.2, 5.05, 17) * ang(0, -math.pi / 2, 0) * ang(-0.42, 0, 0),
			nest = cf(30.5, 4.7, -46.4) * ang(0, -math.pi / 2, 0),
		}
	do
		local m = Things.get(name)
		m:PivotTo(at)
		model(m, "held")
	end
	local m = kit.obj("Model")
	Best.paint(Skin.new(0, shared("BusPlan").ROOF_Y - 0.1, 0.5, 1.7), m, 57)
	model(m, "best")
	person("hound", 37, client("Places/Workshop/Office").MARGE, { grown = true })
end
-- the front of the bus from inside: Marge in her place, the pigeon on the board, Arthur Cole with his ticket
function SCENE.aboard()
	local m = kit.obj("Model")
	client("Bus/Shell").build(m)
	local ok, room = pcall(client("Bus/Inside").new, m)
	if ok then
		pcall(room.step, room, 0.001)
	else
		print("inside: " .. tostring(room))
	end
	local Things, P, Rules = client("Stories/Things"), shared("BusPlan"), shared("Sim/Stories")
	local spots = Rules.spots(P)
	local pigeon = Things.get("pigeon")
	pigeon:PivotTo(cf(spots.pigeon) * ang(0, 0.3, 0))
	local crumbs = Things.get("crumbs")
	crumbs:PivotTo(cf(spots.pigeon + v3(0.25, 0, 0.75)))
	local ticket = Things.get("ticket")
	ticket:PivotTo(client("Stories").HOME.ticket)
	person("hound", 37, R.CFrame.lookAt(v3(4.2, 0, -19.6), v3(1, 0, -8)), { grown = true })
	person("heron", 1, cf(spots.aboard) * ang(0, -math.pi / 2, 0), { grown = true }, 1.6, function(f)
		f:card(Things.get("ticket"), -1)
	end)
	for _, p in kit.parts do
		if p.Parent and p.Parent.Name ~= "World" and not p.gone and (p.Transparency or 0) < 1 and p.CFrame then
			put(p, "bus")
		end
	end
end
function SCENE.nine()
	shell()
	local Craft, Live, Nine = client("Places/Kit/Craft"), client("Places/Kit/Live"), client("Places/Spots/Nine")
	local set = Craft.set()
	Nine.carve(set)
	for _, p in set:build("Nine").parts do
		put(p, "land", Live.FRAME)
	end
	local pieces, list = {}, Nine.pieces()
	for name, make in list do
		pieces[name] = make()
	end
	local Mesh = client("Kit/Mesh")
	local m = { Name = "NineBus" }
	local l = {}
	function l:set(name, at)
		return Mesh.place(pieces[name], Live.FRAME * at, m)
	end
	function l:light() end
	function l:smoke() end
	Nine.live(l)
	model(m, "nine")
	local P = shared("BusPlan")
	for i, q in { { "hare", 10 }, { "fox", 17 }, { "duckling", 24 }, { "hedgehog", 31 } } do
		local at = if i <= 3 then P.CARD_SPOTS[i] else P.LINE_FROM
		person(q[1], q[2], cf(at) * ang(0, math.pi / 2, 0), { home = "fam_0" .. i })
	end
end

SCENE[WHAT]()
fs.writeFile(OUT, "window.SCENE=" .. serde.encode("json", out))
print(#out .. " parts")
