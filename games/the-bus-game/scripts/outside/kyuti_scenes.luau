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
	for i, q in { "bowl_crack", "bowl_tape", "family", "ship", "proof", "notebook", "boxwindow", "boxblanket" } do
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
			ship.scale = 2
			ship:place(cf(9, 21, -46) * ang(0, math.pi, 0))
			ship:wave(9)
			for _ = 1, 60 do
				ship:step(1 / 60)
			end
			table.insert(models, ship.model)
		end
		scene(if mended then "wreck-whole" else "wreck", cf(0, -1.5, 0), models, place.figures)
	end
end
fs.writeFile(OUT, "const FIGURES=" .. serde.encode("json", result))
