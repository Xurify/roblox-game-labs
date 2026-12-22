-- The loop after the voyage: the wreck holds exactly what was lost, once, for one voyage.
local W = require("./_deps")
local Config, deps = W.Config, W.deps
local Wreck, Hangar = deps.Wreck, deps.Hangar

local function cargo(scrap: number, cores: number, glass: number, relics: { number }?)
	local list = {}
	for i, v in relics or {} do
		table.insert(list, { id = "r" .. i, value = v })
	end
	return { scrap = scrap, cores = cores, rawGlass = glass, relics = list, xp = 0 }
end

local function fate(over: any?)
	local f = {
		sector = "shallows",
		x = 200,
		z = 500,
		from = { x = -100, z = -600 },
		seconds = 640,
		cause = "guns",
		captain = "Capt. Mire",
		side = -1,
		sail = "sail_canvas",
	}
	for k, v in over or {} do
		(f :: any)[k] = v
	end
	return f
end

return function(t, _ctx)
	t.test("a wreck holds exactly what was lost, and empty holds leave none", function()
		local lost = cargo(300, 2, 1, { 90 })
		local r = Wreck.record(lost, fate())
		t.eq(r.value, 300 + 120 + 25 + 90, "value")
		t.eq(r.cargo.scrap, 300, "scrap")
		t.eq(#r.cargo.relics, 1, "relic")
		lost.scrap = 0
		t.eq(r.cargo.scrap, 300, "a copy, not the live hold")
		t.eq(Wreck.record(cargo(0, 0, 0), fate()), nil, "nothing lost, no wreck")
	end)

	t.test("one voyage, then gone; a newer loss replaces it; the score runs on", function()
		local p = Hangar.new(Config, 0)
		Wreck.after(p.loop, Wreck.record(cargo(100, 0, 0), fate()))
		t.eq(p.loop.wreck.value, 100, "waits")
		Wreck.after(p.loop, Wreck.record(cargo(40, 0, 0), fate()))
		t.eq(p.loop.wreck.value, 40, "replaced")
		local them, you = Wreck.beat(p.loop, "Capt. Mire")
		t.eq(them, 2, "them")
		t.eq(you, 1, "you")
		Wreck.after(p.loop, nil)
		t.eq(p.loop.wreck, nil, "gone after one voyage")
		t.eq((Wreck.tally(p.loop, "Capt. Mire")), 2, "score stays")
	end)

	t.test("a wreck survives save and load, and old saves get an empty one", function()
		local p = Hangar.new(Config, 0)
		Wreck.after(p.loop, Wreck.record(cargo(100, 1, 0), fate()))
		local back = Hangar.migrate(Config, Hangar.copy(p), 10)
		t.eq(back.loop.wreck.value, 160, "loaded")
		t.eq(back.loop.captains["Capt. Mire"].them, 1, "score loaded")
		local old: any = Hangar.copy(p)
		old.loop = nil
		t.eq(Hangar.migrate(Config, old, 10).loop.wreck, nil, "old save")
	end)

	t.test("turning back keeps half and loses nothing in the count", function()
		local kept, left = Wreck.half(cargo(101, 3, 2, { 10, 90, 40 }))
		t.eq(kept.scrap + left.scrap, 101, "scrap adds up")
		t.eq(kept.scrap, 51, "kept scrap")
		t.eq(kept.cores, 2, "kept cores")
		t.eq(#kept.relics, 2, "kept relics")
		t.eq(kept.relics[1].value, 90, "the best relic comes home")
		t.eq(#left.relics, 1, "left relic")
		local p = Hangar.new(Config, 0)
		local before = p.scrap
		local s = Hangar.settle(Config, p, kept, "turned", 1, left)
		t.eq(p.scrap - before, 51, "banked")
		t.eq(s.value, 51 + 120 + 25 + 0 + 25 * 0 + 130 - 0, "true value")
		t.eq(p.stats.bestHaul, s.value, "counts as a haul")
		t.eq(p.stats.extractions, 0, "but is not a full voyage home")
	end)

	t.test("the number: first voyage, a best, not a best, and always a mark above", function()
		local first = Wreck.result(0, 420, 0)
		t.ok(first.first and not first.isBest, "first session stays clean")
		t.eq(first.mark, 500, "next mark")
		t.ok(Wreck.result(420, 610, 3).isBest, "new best")
		t.eq(Wreck.result(420, 610, 3).mark, 1000, "mark above the best")
		local miss = Wreck.result(980, 200, 4)
		t.ok(not miss.isBest, "not a best")
		t.eq(miss.best, 980, "best stands")
		for _, v in { 0, 99, 100, 2500, 123456 } do
			t.ok(Wreck.nextMark(v) > v, "a mark above " .. v)
		end
	end)

	t.test("the way back is in reach and the words match the ground", function()
		local r = Wreck.record(cargo(640, 0, 0), fate())
		local x, z, heading = Wreck.start(r)
		local away = Wreck.where(x, z, r.x, r.z)
		t.ok(away >= Wreck.NEAR - 1 and away <= Wreck.FAR + 1, "distance " .. away)
		t.ok(math.abs(x + math.sin(heading) * away - r.x) < 1, "heading points at it")
		t.ok(math.abs(z + math.cos(heading) * away - r.z) < 1, "heading points at it")
		local _, n = Wreck.where(0, 0, 0, 100)
		t.eq(n, "north", "north")
		local _, e = Wreck.where(0, 0, -100, 0)
		t.eq(e, "east", "east")
		local next = Wreck.next({ wreck = r, captains = {} }, 0, "shallows")
		t.eq(next.kind, "wreck", "next is the wreck")
		t.eq(next.value, 640, "its true cargo")
		t.eq(Wreck.next({ captains = {} }, 640, "shallows").value, 1000, "else the next mark")
		t.eq(Wreck.truth(r), "Minute 11. The guns of Capt. Mire took the left legs.", "truth")
		t.eq(Wreck.record(cargo(5, 0, 0), fate({ cause = "storm" })).captain, nil, "nobody waits after a storm")
	end)

	t.test("coming back: one line with a number, only when something happened", function()
		local loop = { captains = {} }
		t.eq(Wreck.returning(loop, 0, 0, 90000, 2), nil, "never played")
		t.eq(Wreck.returning(loop, 3, 400, 60, 2), nil, "just stepped out")
		t.ok(string.find(Wreck.returning(loop, 3, 400, 90000, 2), "400"), "best haul")
		Wreck.after(loop, Wreck.record(cargo(640, 0, 0), fate()))
		t.ok(string.find(Wreck.returning(loop, 3, 400, 90000, 2), "640"), "the wreck")
	end)
end
