-- The one that got away: names, scars, scores and the marked beast that comes back.
local deps = require("./deps")
local Engine = require("../src/shared/Sim/Engine")
local Economy = deps.Economy
local Quarry = deps.Quarry
local Config = deps.Config

local function hunt(over)
	local info = {
		side = "hunter",
		won = false,
		species = "Thornmaw",
		mutation = nil,
		stage = 2,
		hpLeft = 0.12,
		hits = { leftFlank = 700, snout = 300 },
		packHits = { leftFlank = 900, tail = 1100 },
		plate = 200,
		flesh = 800,
		pack = 2000,
		duration = 200,
		now = 1000,
		spot = 3,
		seed = 11,
	}
	for k, v in over or {} do
		info[k] = v
	end
	return info
end

return function(t, _ctx)
	t.test("Quarry: the first loss names the beast from its worst wound and shows no best", function()
		local q = Quarry.new()
		local r = Quarry.report(q, hunt())
		t.ok(r.isNew and #r.name > 3, "named")
		t.eq(r.name, Quarry.nameFor(11, "leftFlank", nil, {}), "stable for the same wounds and seed")
		t.eq(r.truth, "It could barely stand.", "truth")
		t.eq(r.number .. " " .. r.label, "12% left when it walked", "number")
		t.eq(r.detail, "70% of your damage hit its left flank.", "detail")
		t.eq(r.best, false, "no best on a first try")
		t.eq(r.next, "Next mark: leave it with 10%", "next mark")
		t.eq(#q.Open, 1, "one open file")
		t.near(r.scars.leftFlank, 0.7, 0.011, "scar matches damage")
		t.near(r.scars.snout, 0.3, 0.011, "scar matches damage")
	end)

	t.test("Quarry: a closer hunt stamps a best, a worse one does not", function()
		local q = Quarry.new()
		local name = Quarry.report(q, hunt()).name
		local worse = Quarry.report(q, hunt({ name = name, hpLeft = 0.4 }))
		t.eq(worse.best, false, "not a best")
		t.eq(worse.beast, 2, "score counts up")
		t.eq(worse.next, "Next mark: leave it with 10%", "mark stays at the closest")
		local close = Quarry.report(q, hunt({ name = name, hpLeft = 0.04 }))
		t.eq(close.best, true, "new best")
		t.eq(close.next, "Next mark: bring it down", "nothing left but the kill")
		t.eq(close.name, name, "same name")
		t.eq(#q.Open, 1, "still one file")
	end)

	t.test("Quarry: a win closes the file and keeps the scars", function()
		local q = Quarry.new()
		local name = Quarry.report(q, hunt()).name
		Quarry.report(q, hunt({ name = name }))
		local r = Quarry.report(q, hunt({ name = name, won = true, hpLeft = 0, duration = 78, hits = { tail = 10 } }))
		t.eq(r.truth, "It took 3 hunts. It is over.", "truth")
		t.eq(r.number, "1:18", "number")
		t.eq(#q.Open, 0, "file closed")
		t.eq(q.Closed[1].Name, name, "on the wall")
		t.eq(q.Closed[1].Hunts, 3, "after three hunts")
		t.ok(q.Closed[1].Scars.leftFlank ~= nil and q.Closed[1].Scars.tail ~= nil, "old and new scars")
		t.eq(r.next, "Next mark: under 1:15", "next mark under the best")
		t.eq(r.best, false, "a first kill has nothing to beat")
		t.eq(Quarry.report(q, hunt({ won = true, duration = 60 })).best, true, "a faster one does")
		t.eq(Quarry.report(q, hunt({ won = true, duration = 90 })).best, false, "a slower one does not")
	end)

	t.test("Quarry: names never repeat, open or closed", function()
		local q = Quarry.new()
		local seen = {}
		for i = 1, 60 do
			local zone = Quarry.Zones[i % 6 + 1]
			local r = Quarry.report(q, hunt({ seed = i * 7, hits = { [zone] = 5 } }))
			t.ok(not seen[r.name], "fresh name " .. r.name)
			seen[r.name] = true
		end
		t.eq(#q.Open, Quarry.MaxOpen, "a short list of open files")
	end)

	t.test("Quarry: truth is honest when you never hit it, or only its plates", function()
		local q = Quarry.new()
		t.eq(
			Quarry.report(q, hunt({ hits = {}, plate = 0, flesh = 0 })).detail,
			"You never hit it. The pack did the rest.",
			"no hits"
		)
		t.eq(
			Quarry.report(q, hunt({ plate = 710, flesh = 290 })).detail,
			"71% of your damage went into its armour plates.",
			"plates"
		)
	end)

	t.test("Quarry: zones follow where the shooter stands", function()
		local face, at = { x = 0, z = 1 }, { x = 0, z = 0 }
		t.eq(Quarry.zone(face, at, { x = 0, z = 9 }), "snout", "ahead")
		t.eq(Quarry.zone(face, at, { x = 0, z = -9 }), "tail", "behind")
		-- facing +Z, the beast's right hand is -X
		t.eq(Quarry.zone(face, at, { x = -9, z = -1 }), "rightFlank", "right")
		t.eq(Quarry.zone(face, at, { x = 9, z = -1 }), "leftFlank", "left")
	end)

	t.test("Quarry: playing the beast earns a name of your own", function()
		local q = Quarry.new()
		local a = Quarry.report(q, hunt({ side = "monster", won = true }))
		t.ok(a.isNew and a.number == "1" and not a.best, "named on the first escape")
		local b = Quarry.report(q, hunt({ side = "monster", won = true }))
		t.eq(b.name, a.name, "they keep calling you that")
		t.eq(b.best, true, "two in a row is a best")
		Quarry.report(q, hunt({ side = "monster", won = false }))
		local c = Quarry.report(q, hunt({ side = "monster", won = true }))
		t.ok(c.name ~= a.name, "a new beast gets a new name")
		t.eq(c.best, false, "one is not a best")
		t.eq(#q.Open, 0, "your own beast is not your quarry")
	end)

	t.test("Quarry: coming back says one thing, once, and nothing when nothing happened", function()
		local q = Quarry.new()
		t.eq(Quarry.comeback(q, 5000, 60), nil, "nothing open, nothing said")
		local r = Quarry.report(q, hunt())
		local o = Quarry.comeback(q, 5000, 60)
		t.eq(o and o.Name, r.name, "the open beast")
		t.eq(Quarry.comeback(q, 5010, 60), nil, "once per visit")
		t.ok(Quarry.comeback(q, 9000, 60) ~= nil, "again next time")
	end)

	t.test("Quarry: old saves get an empty file", function()
		local p = Economy.migrate({ Bones = 5, Benches = {} }, 100)
		local q = Quarry.mend(p.Quarry)
		t.eq(#q.Open, 0, "empty")
		t.eq(Quarry.newest(q), nil, "nobody waiting")
	end)

	t.test("Quarry: the marked beast is the same beast, and hunts stay fair", function()
		local plain, marked, n = 0, 0, 300
		for seed = 1, n do
			for _, scar in { "", "leftFlank" } do
				local S = Engine.new(deps.MatchDeps, {
					seed = seed,
					species = "Thornmaw",
					monsterSpawn = 2,
					mutation = "Volcanic",
					scar = if scar ~= "" then scar else nil,
				})
				local m = S.monsters[1]
				if seed == 1 then
					t.eq(m.f.mutation, "Volcanic", "mutation")
					t.eq(m.spot, 2, "same ground")
					t.eq(m.f.maxHp, Config.Species.Thornmaw.Stages[1].Hp, "same strength")
				end
				while not Engine.step(S, 0.25) do
				end
				if S.winner == "monster" then
					if scar == "" then
						plain += 1
					else
						marked += 1
					end
				end
				if seed == 1 then
					local all = 0
					for _, h in S.hunters do
						for _, v in h.hits do
							all += v
						end
					end
					t.ok(all > 0, "hits were recorded")
				end
			end
		end
		print(string.format("  beast wins %.1f%% plain, %.1f%% when marked", plain / n * 100, marked / n * 100))
		t.ok(marked <= plain, "an open wound helps")
		t.ok(marked / n >= 0.3, "it is still a beast")
		t.ok(plain / n <= 0.65, "within bounds")
	end)
end
