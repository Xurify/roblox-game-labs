-- Signature spec: the builder validity checker agrees with the assembler across 1,000
-- random blueprints; within budget => buildable, over budget => rejected; Rocket Hammer <= 6.
local Config = require("../src/shared/Config")
local Blueprint = require("../src/shared/Sim/Blueprint")
local Assembler = require("../src/shared/Sim/Assembler")
local Progression = require("../src/shared/Sim/Progression")
local Rng = require("../src/shared/Sim/Rng")

return function(t, _ctx)
	t.test("1,000 random blueprints: validator and assembler are consistent", function()
		local rng = Rng.new(20261219)
		local within, over, garbageRejected, accepted = 0, 0, 0, 0
		for i = 1, 1000 do
			local mode = if i % 5 < 3 then "structural" else "garbage"
			local bp = Blueprint.random(rng, Config, mode, 14)
			local budget = Progression.budget(rng:int(1, 30), Config)
			local r = Blueprint.validate(bp, budget, Config)
			local plan, why = Assembler.plan(bp, Config)
			local w, p = Blueprint.cost(bp, Config)
			local fits = w <= budget.weight and p <= budget.power
			-- Never accept what cannot be built.
			if r.ok then
				t.ok(plan ~= nil, `#{i} accepted but unbuildable: {why}`)
				accepted += 1
				t.near(plan.mass, Blueprint.stats(bp, Config).mass, 1e-6, `#{i} plan mass == stats mass`)
				t.eq(#plan.nodes, #bp.parts, `#{i} every part has a node`)
			end
			if plan == nil then
				t.ok(not r.ok, `#{i} unbuildable but accepted`)
				garbageRejected += 1
			else
				-- Buildable structure: budget alone decides.
				t.eq(
					r.ok,
					fits,
					`#{i} buildable: ok must equal within-budget ({w}/{budget.weight}, {p}/{budget.power}) errors={table.concat(
						r.errors,
						"|"
					)}`
				)
				if fits then
					within += 1
				else
					over += 1
					local budgetErr = false
					for _, e in r.errors do
						budgetErr = budgetErr or string.find(e, "budget") ~= nil
					end
					t.ok(budgetErr, `#{i} over-budget rejection names the budget`)
				end
			end
			-- Deterministic and stable across serialization.
			local again = Blueprint.validate(Blueprint.deserialize(Blueprint.serialize(bp)), budget, Config)
			if mode == "structural" then
				t.eq(again.ok, r.ok, `#{i} roundtrip agrees`)
			end
		end
		t.ok(within >= 150, "enough within-budget buildable samples: " .. within)
		t.ok(over >= 100, "enough over-budget buildable samples: " .. over)
		t.ok(garbageRejected >= 300, "enough unbuildable samples: " .. garbageRejected)
		print(`  blueprint fuzz: within={within} over={over} unbuildable={garbageRejected} accepted={accepted}`)
	end)

	t.test("Rocket Hammer preset: <= 6 placements, valid at level 1, rocket + hammer", function()
		local rh = Config.Presets.rocketHammer
		t.ok(#rh.parts <= 6, "placements: " .. #rh.parts)
		local unlocked = Progression.unlocked(1, 1, Config)
		local r = Blueprint.validate(rh, Progression.budget(1, Config), Config, unlocked)
		t.ok(r.ok, "valid at Lv1: " .. table.concat(r.errors, ","))
		local st = Blueprint.stats(rh, Config)
		t.ok(st.thrust > 0 and st.damage >= 12, "has rocket thrust and hammer damage")
		local starter = Blueprint.stats(Config.Presets.starter, Config)
		t.ok(st.damage / st.cooldown > 2 * starter.damage / starter.cooldown, "at least 2x starter DPS")
		-- Guided build: each placement is on a glowing socket of the partial build.
		local partial = { parts = {} }
		for _, pl in rh.parts do
			local legal = false
			for _, s in Blueprint.sockets(partial, Config) do
				legal = legal or (s.x == pl.x and s.y == pl.y)
			end
			t.ok(legal, `placement {pl.p} at {pl.x},{pl.y} is a snap socket`)
			table.insert(partial.parts, pl)
		end
	end)

	t.test("locked parts are rejected; storm family opens on day 4", function()
		local bp = { parts = { { p = "handle", x = 0, y = 0 }, { p = "coil", x = 0, y = 1 } } }
		local b = Progression.budget(10, Config)
		t.ok(not Blueprint.validate(bp, b, Config, (Progression.unlocked(10, 3, Config))).ok, "day 3 locked")
		t.ok(Blueprint.validate(bp, b, Config, (Progression.unlocked(10, 4, Config))).ok, "day 4 open")
	end)

	t.test("hostile client payloads are sanitised", function()
		t.eq(Blueprint.fromAny("x"), nil, "string")
		t.eq(Blueprint.fromAny({ parts = { { p = 5, x = 0, y = 0 } } }), nil, "bad id type")
		t.eq(Blueprint.fromAny({ parts = { { p = "handle", x = 0.5, y = 0 } } }), nil, "fractional cell")
		local ok = Blueprint.fromAny({ parts = { { p = "handle", x = 0, y = 0, evil = true } } })
		t.ok(ok and ok.parts[1].evil == nil, "extra fields dropped")
	end)
end
