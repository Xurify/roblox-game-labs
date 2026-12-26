-- (read by kyuti.luau, not run by itself) one block a picture
local cf, v3, ang = R.CFrame.new, R.Vector3.new, R.CFrame.Angles
local function want(name)
	return next(WANTS) == nil or WANTS[name]
end
local Places = req(node(SRC .. "/client/Places"))
local FRAME = Places.FRAME
local function kid(kind, look, home, at, opt)
	local o = opt or {}
	o.home = home
	local f = Folk.new(PARENT, kind, look, o)
	f:place(at)
	return f
end
local NIKA, LANA, ELFI, JOSIE, BENNO = 374, 395, 402, 416, 409
if want("dock") then
	local place = Places.new(KIT, { kind = "home", home = "fam_16", place = "plc_11", seed = 4, level = "dry", waiting = {} }, nil)
	place:arrived()
	local nika = kid("shark", NIKA, "fam_16", FRAME * cf(-1.5, 0, 1.2) * ang(0, math.pi + 0.2, 0))
	local lana = kid("hare", LANA, "fam_16", FRAME * cf(1.4, 0, 1.6) * ang(0, math.pi - 0.2, 0), { bowl = true })
	lana:bowl(true, nil, true)
	place:greet({})
	for _ = 1, 150 do
		place:step(1 / 60)
		nika:step(1 / 60)
		lana:step(1 / 60)
	end
	scene("dock", FRAME, { place.model }, { nika, lana, place.family })
end
if want("ship") then
	local Ship = req(node(SRC .. "/client/Stories/Ship"))
	local ship = Ship.new(PARENT)
	ship:place(cf(0, 0, 0))
	ship:wave(9)
	for _ = 1, 100 do
		ship:step(1 / 60)
	end
	scene("ship", cf() * ang(0, math.pi, 0), { ship.model }, {})
end
if want("rescue") then
	for _, lamp in { false, true } do
		local plan = { trip = 14, legs = {}, town = { sill = 1, lamp = lamp or nil } }
		local place = Places.new(KIT, { kind = "rescue", place = "plc_08", seed = 4, level = "dry", waiting = {} }, plan)
		for _ = 1, 30 do
			place:step(1 / 60)
		end
		scene(if lamp then "rescue-lit" else "rescue", FRAME, { place.model }, {})
	end
end
if want("things") then
	local Things = req(node(SRC .. "/client/Stories/Things"))
	local list = {}
	for i, q in { "bowl_crack", "bowl_tape", "proof", "notebook", "boxwindow", "boxblanket" } do
		local m = assert(Things.get(q), q)
		m:PivotTo(cf(((i - 1) % 4 - 1.5) * 3, if i <= 4 then 2.6 else 0, 0) * ang(if q == "proof" then 0.9 else 0, 0, 0))
		m.Parent = PARENT
		table.insert(list, m)
	end
	scene("things", cf() * ang(0, math.pi, 0), list, {})
	list = {}
	for i, q in { "farmsign", "bale", "burned" } do
		local m = assert(Things.get(q), q)
		m:PivotTo(cf(({ -14, 0, 16 })[i], if q == "bale" then 5 else 0, 0) * ang(0, if q == "farmsign" then 0 else 0.4, 0))
		m.Parent = PARENT
		table.insert(list, m)
	end
	scene("bigthings", cf(), list, {})
end
if want("wreck") then
	local w = { step = "broken", done = { 0, 0, 0 } }
	KIT.state = function()
		return { wreck = w }
	end
	for _, mended in { false, true } do
		local place = Places.new(KIT, { kind = "wreck", place = "plc_08", seed = 4, level = "dry", waiting = {} }, nil)
		place:arrived()
		w.done = if mended then { 1, 1, 1 } else { 0, 0, 0 }
		w.step = if mended then "choose" else "broken"
		for _ = 1, 120 do
			place:step(1 / 60)
		end
		local models = { place.model }
		if mended then
			local Ship = req(node(SRC .. "/client/Stories/Ship"))
			local ship = Ship.new(PARENT)
			ship.scale = 1.5
			ship:place(cf(5, 10, -76) * ang(0, math.pi, 0))
			ship:wave(9)
			for _ = 1, 60 do
				ship:step(1 / 60)
			end
			table.insert(models, ship.model)
		end
		scene(if mended then "wreck-whole" else "wreck", cf(0, -1.5, 0), models, place.figures)
	end
end
-- inside our bus: the shell, everything in it, and whoever sits there
local BusPlan = req(node(SRC .. "/shared/BusPlan"))
local bus
local function inside()
	if not bus then
		bus = obj("Model")
		req(node(SRC .. "/client/Bus/Shell")).build(bus)
		local room = req(node(SRC .. "/client/Bus/Inside")).new(bus)
		pcall(room.step, room, 0.001)
	end
	return bus
end
local function sits(kind, look, home, n)
	local f = Folk.new(PARENT, kind, look, { home = home })
	f:sit(BusPlan.SEATS[n].at, true)
	return f
end
local function alive(list, seconds, each)
	for _ = 1, seconds * 60 do
		for _, f in list do
			f:step(1 / 60)
		end
		if each then
			each()
		end
	end
end
if want("talk") then
	for name, lean in { ["talk"] = 0, ["talk-give"] = 1, ["talk-keep"] = -1 } do
		local nika, bo = sits("shark", NIKA, "fam_16", 7), sits("hedgehog", 24, "lantern", 11)
		alive({ nika, bo }, 1)
		nika:walkie("hands", true, lean, -1)
		alive({ nika, bo }, 2.2)
		scene(name, cf(), { inside() }, { nika, bo })
	end
end
if want("wall") then
	local Things = req(node(SRC .. "/client/Stories/Things"))
	local Stories = req(node(SRC .. "/client/Stories"))
	local list = { inside() }
	for name, at in Stories.HOME do
		local m = Things.get(name)
		if m then
			m:PivotTo(at)
			m.Parent = PARENT
			table.insert(list, m)
		end
	end
	scene("wall", cf(), list, {})
end
-- the real client/Stories with the real rules of time, seen from the driver's seat
local function play(id, n, seconds, name, more)
	local Stories = req(node(SRC .. "/client/Stories"))
	local m = more or {}
	local seats = { kid_53 = 7, kid_56 = 5, kid_57 = 1, kid_59 = 2, kid_51 = 9 }
	local cast = {}
	for kid, q in { kid_53 = { "shark", NIKA, "fam_16" }, kid_56 = { "hare", LANA, "fam_16" }, kid_57 = { "cow", ELFI, "fam_17" }, kid_59 = { "cow", JOSIE, "fam_17" }, kid_51 = { "hedgehog", 360, "lantern" } } do
		cast[kid] = sits(q[1], q[2], q[3], seats[kid])
	end
	local riders = {}
	for kid, s in seats do
		table.insert(riders, { rider = { kid = kid, id = s }, seat = s })
	end
	local home = obj("Model")
	local kit = { folk = Folk, parent = home, sound = function() end, ask = function() end, bus = {} }
	local tale = Stories.new(kit, {
		here = function() end,
		away = function()
			return v3(0, 0, 40)
		end,
		odo = function()
			return 0
		end,
		start = function()
			return 0
		end,
		rider = function(kid)
			return cast[kid]
		end,
		visitor = function() end,
		trip = function()
			return m.trip or 9
		end,
		someone = function() end,
		seat = function() end,
		shop = function() end,
	})
	local state = { phase = "road", leg = 3, crew = { {} }, stories = {}, guests = 0, riders = riders, waving = false, lit = true, lean = m.lean or 0 }
	tale:sync(state)
	if id then
		state.story = { id = id, n = n }
		tale:hear({ step = "on", id = id, n = n, back = m.back })
	else
		m.start(tale, state)
	end
	local t = 0
	alive({}, seconds, function()
		t += 1 / 60
		if m.each then
			m.each(tale, state, t)
		end
		tale:step(1 / 60, m.speed or 46)
		for _, f in cast do
			f:step(1 / 60)
		end
	end)
	local models = { inside(), home }
	local people = {}
	for _, f in cast do
		table.insert(people, f)
	end
	scene(name, cf(), models, people)
	for _, f in cast do
		f:destroy()
	end
end
if want("ends") then
	local Things = req(node(SRC .. "/client/Stories/Things"))
	local list = {}
	for i, q in { "lever1", "lever2" } do
		local m = assert(Things.get(q), q)
		m:PivotTo(cf(-6 + i * 2.4, 0.4, 0))
		m.Parent = PARENT
		table.insert(list, m)
	end
	for i, q in { "cap_run_13", "cap_run_14", "cap_run_11" } do
		local m = assert(Things.photo(q, "x"), q)
		m:PivotTo(cf(-0.4 + i * 2.4, 1.8, 0))
		m.Parent = PARENT
		table.insert(list, m)
	end
	scene("ends", cf(), list, {})
end
if want("farm") then
	-- it is a year late: Benno before his own door. The others are there by the rules of the game (Town.little)
	local plan = { trip = 21, legs = {}, town = { sill = 2, away = "kid_58" } }
	local place = Places.new(KIT, { kind = "home", home = "fam_17", place = "plc_08", seed = 4, level = "dry", waiting = {} }, plan)
	place:arrived()
	place:greet({})
	local benno = kid("cow", BENNO, "fam_17", FRAME * cf(2.6, 0, 6) * ang(0, 0.3, 0))
	task.wait(1.2) -- they come to the door one after the other
	for _ = 1, 200 do
		place:step(1 / 60)
		benno:step(1 / 60)
	end
	local people = { benno }
	for _, f in place.figures do
		table.insert(people, f)
	end
	scene("farm", FRAME, { place.model }, people)
end
-- every door with its number: doors_fam_01 ...
for home in req(node(SRC .. "/shared/Town")).HOMES do
	local id = "doors_" .. home
	if WANTS[id] or WANTS.doors then
		local h = req(node(SRC .. "/shared/Town")).HOMES[home]
		local place = Places.new(KIT, { kind = if home == "lantern" then "lantern" else "home", home = home, place = h.place, seed = 4, level = if h.wet then "dive" else "dry", waiting = {} }, { trip = 3, legs = {} })
		place:arrived()
		for _ = 1, 60 do
			place:step(1 / 60)
		end
		scene(id, FRAME, { place.model }, place.figures)
	end
end
if want("bins") then
	local b, g = req(node(SRC .. "/client/Road/Low/Things")).bins()
	local list = obj("Model")
	for i, q in { b, g } do
		local part = q:build({ smooth = 50, name = "Bins" .. i })
		part.CFrame = cf(part.mid)
		part.Parent = list
	end
	list.Parent = PARENT
	scene("bins", cf(), { list }, {})
end
print("house", #(req(node(SRC .. "/client/Stories/Things")).get("darkhouse") or obj("Model")):GetDescendants())
for name, q in
	{
		tripend = { nil, nil, 5, { trip = 20, start = function(tale, state)
			state.phase, state.wreck = "stop", { step = "choose", done = { 1, 1, 1 } }
			tale:wreck({ step = "choose" })
		end } },
		sky1 = { "sky", 1, 4 },
		sky1off = { "sky", 1, 7 },
		sky2 = { "sky", 2, 4.2 },
		sky3 = { "sky", 3, 4.6 },
		sky4 = { "sky", 4, 4.4 },
		lana2 = { "lana", 2, 5.5 },
		nika4 = { "nika", 4, 3.4 },
		greta2 = { "greta", 2, 5, { each = function(_, state, t)
			state.lit = t < 1
		end } },
	}
do
	if want(name) or want("seen") then
		play(q[1], q[2], q[3], name, q[4])
	end
end
fs.writeFile(OUT, "const FIGURES=" .. serde.encode("json", result))
