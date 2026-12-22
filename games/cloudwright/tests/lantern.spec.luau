--!strict
-- The lantern trail and the voyage page: what gathers, who passed, what was flown past and what comes next.
local D = require("./support/deps")
local Lantern = require("../src/shared/Sim/Lantern")
local Voyage = require("../src/shared/Sim/Voyage")

local cfg = D.cfg.Lantern
local HOUR = 3600

return function(t: any, _ctx: any)
	t.test("a lantern gathers 0, 1, 2 then 3 crates by time away and never more", function()
		local l = Lantern.leave(0, 150, 0, "calm", 1000)
		for _, case in { { 0, 0 }, { 119, 0 }, { 120, 1 }, { 1200, 2 }, { 3 * HOUR, 3 }, { 90 * 24 * HOUR, 3 } } do
			local n = Lantern.crates(cfg, l, 1000 + case[1])
			t.ok(n == case[2], `after {case[1]} s: {n}, wanted {case[2]}`)
		end
		t.ok(Lantern.crates(cfg, Lantern.none(), 1e9) == 0, "an unlit lantern gathers nothing")
		t.ok(Lantern.nextIn(cfg, l, 1000 + 100) == 20, "next crate time")
		t.ok(Lantern.nextIn(cfg, l, 1000 + 9 * HOUR) == nil, "a full lantern waits for nothing")
	end)

	t.test("one lantern per captain, kept in the save", function()
		local p = D.Progression.new(D.cfg, 0)
		p.lantern = Lantern.leave(1, 2, 3, "calm", 10)
		p.lantern = Lantern.leave(9, 8, 7, "gale", 500)
		t.ok(p.lantern.x == 9 and p.lantern.at == 500, "the new one replaces the old")
		t.ok(Lantern.crates(cfg, p.lantern, 520) == 0, "and starts again from nothing")
	end)

	t.test("old and damaged saves load", function()
		local old: any = { v = 1, wallet = { gleam = 5 }, owned = { Hull = 1 }, loadout = { Hull = 1 }, xp = 40 }
		local p = D.Progression.migrate(D.cfg, old, 100)
		t.ok(p.best == 0 and not Lantern.sane(p.lantern).lit, "defaults for a save from before lanterns")
		t.ok(not Lantern.sane({ lit = true, x = "?" }).lit, "a broken lantern is simply not lit")
		local back = Lantern.sane({ lit = true, x = 1, y = 2, z = 3, at = 4, flames = { { name = "Rook Vane" }, 7 } })
		t.ok(back.lit and #back.flames == 1 and not back.flames[1].real, "good parts are kept")
	end)

	t.test("flames: once each, players counted, rivals named", function()
		local l = Lantern.leave(0, 0, 0, "calm", 0)
		t.ok(Lantern.who(l) == "", "nobody yet")
		t.ok(Lantern.flame(cfg, l, "Marrow Gull", false), "first pass counts")
		t.ok(not Lantern.flame(cfg, l, "Marrow Gull", false), "second pass does not")
		t.ok(Lantern.who(l) == "Marrow Gull", Lantern.who(l))
		Lantern.flame(cfg, l, "ana", true)
		Lantern.flame(cfg, l, "bo", true)
		t.ok(Lantern.who(l) == "2 skippers and Marrow Gull", Lantern.who(l))
		for i = 1, 20 do
			Lantern.flame(cfg, l, "x" .. i, true)
		end
		t.ok(#l.flames == cfg.MaxFlames, "flames are capped")
		t.ok(Lantern.worth(cfg, 100, 2) == 130 and Lantern.worth(cfg, 100, 99) == 190, "what flames are worth")
	end)

	t.test("coming back: one line when something happened, silence when not", function()
		local l = Lantern.leave(0, 0, 0, "calm", 0)
		t.ok(Lantern.news(cfg, l, 60) == nil, "nothing yet, nothing said")
		Lantern.flame(cfg, l, "Rook Vane", false)
		Lantern.flame(cfg, l, "Tinker Wren", false)
		t.ok(Lantern.news(cfg, l, 3 * HOUR) == "Your lantern drew 3 crates and 2 passing flames", "the line")
		t.ok(Lantern.news(cfg, l, 4 * HOUR) == nil, "said once")
		t.ok(Lantern.news(cfg, Lantern.none(), 9 * HOUR) == nil, "no lantern, no line")
	end)

	t.test("hauls: the first sets the mark, only a better one is a best", function()
		local best, new = Voyage.best(0, 100)
		t.ok(best == 100 and not new, "first haul: nothing to beat")
		best, new = Voyage.best(100, 90)
		t.ok(best == 100 and not new, "a poorer haul")
		best, new = Voyage.best(100, 100)
		t.ok(not new, "a tie is not a best")
		best, new = Voyage.best(100, 140)
		t.ok(best == 140 and new, "a new best")
	end)

	t.test("the next mark up is the closest haul really banked above mine", function()
		local board = { ["Marrow Gull"] = 180, ["Rook Vane"] = 420, me = 900 }
		local m = Voyage.above(board, "me", 150)
		t.ok(m ~= nil and m.name == "Marrow Gull", "closest above")
		t.ok(Voyage.above(board, "me", 420) == nil, "nobody above: say nothing")
		t.ok(Voyage.above({}, "me", 1) == nil, "empty board: say nothing")
	end)

	t.test("flown past: only in range, only if still there, gilded first", function()
		local v = Voyage.new(0, 0)
		local range = D.cfg.Voyage.Sight
		Voyage.sight(v, range, "far", "gilded", { 0, 0, -range - 1 }, { 0, 0, 0 }, 0)
		t.ok(Voyage.missed(v, function()
			return true
		end) == nil, "out of range was not passed")
		Voyage.sight(v, range, "a", "gilded", { 0, -140, 0 }, { 0, 0, 0 }, 0)
		Voyage.sight(v, range, "a", "gilded", { 0, -140, 0 }, { 200, 0, 0 }, 0)
		local m = Voyage.missed(v, function()
			return true
		end)
		t.ok(m ~= nil and m.where == "140 m below you", "closest approach, honest words")
		t.ok(Voyage.missed(v, function()
			return false
		end) == nil, "gone since: not shown")
		Voyage.took(v, "a")
		Voyage.sight(v, range, "a", "gilded", { 0, -140, 0 }, { 0, 0, 0 }, 0)
		t.ok(Voyage.missed(v, function()
			return true
		end) == nil, "taken is not missed")
		t.ok(Voyage.where(80, 0, 0, 0) == "80 m off your right side", Voyage.where(80, 0, 0, 0))
		t.ok(Voyage.where(-80, 0, 0, 0) == "80 m off your left side", Voyage.where(-80, 0, 0, 0))
	end)

	t.test("the route stays short however long the voyage", function()
		local v = Voyage.new(0, 0)
		for i = 1, 5000 do
			Voyage.step(v, i * 10, math.sin(i) * 40)
		end
		t.ok(#v.route <= 142 and #v.route % 2 == 0, `{#v.route} numbers`)
	end)

	t.test("the page offers one specific voyage, in order of what is at stake", function()
		local box = { x = 5, y = 5, z = 5, d = 240 }
		local lost = { x = 1, y = 2, z = 3, n = 3 }
		local full = { x = 1, y = 2, z = 3, crates = 3 }
		local empty = { x = 1, y = 2, z = 3, crates = 0 }
		local missed: any = { id = "a", kind = "gilded", d = 9, x = 1, y = 2, z = 3, where = "9 m below you" }
		local function kind(o: any): string
			local n = Voyage.next(o)
			return if n then n.kind else "none"
		end
		t.ok(kind({ lost = lost, lantern = full, missed = missed, box = box, carrying = false }) == "lost", "lost")
		t.ok(kind({ lantern = full, missed = missed, box = box, carrying = false }) == "lantern", "lantern")
		t.ok(kind({ lantern = empty, missed = missed, box = box, carrying = false }) == "missed", "missed")
		t.ok(kind({ box = box, carrying = true }) == "carry", "carry")
		t.ok(kind({ lantern = empty, box = box, carrying = false }) == "box", "box")
		t.ok(kind({ carrying = true }) == "none", "nothing real to offer")
	end)

	t.test("days at sea only count up", function()
		local p = D.Progression.new(D.cfg, 0)
		for _, day in { 1, 2, 9, 40 } do
			D.Progression.login(p, day * 86400)
		end
		t.ok(p.streak == 4, `4 days sailed, whatever the gaps: {p.streak}`)
	end)
end
