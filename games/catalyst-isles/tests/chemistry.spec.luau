-- Signature spec: the reaction matrix covers every element pair plus world states, every reaction
-- is exercised, and any 6-element sequence resolves deterministically and terminates.
local Chemistry = require("../src/shared/Sim/Chemistry")
local Data = require("../src/shared/Sim/ReactionData")

local engine = Chemistry.new(Data)

local function target(aura: string?, surface: string?, source: string?)
	return { id = "t", aura = aura, auraSource = if aura then (source or "A") else nil, surface = surface or "None" }
end

local function ids(result)
	local out = {}
	for _, e in result.events do
		table.insert(out, e.reaction.id)
	end
	return out
end

return function(t, _ctx)
	t.test("matrix covers every element pair, both statuses and every core world state", function()
		for _, a in Data.Elements do
			for _, b in Data.Elements do
				t.ok(engine:lookupAura(a, b), `pair {a}+{b}`)
			end
			for _, s in Data.Statuses do
				t.ok(engine:lookupAura(a, s), `status {a}>{s}`)
			end
			for _, s in Data.CoreSurfaces do
				t.ok(engine:lookupSurface(a, s), `surface {a}@{s}`)
			end
		end
		t.ok(#Data.Reactions >= 15, "at least 15 reactions, got " .. #Data.Reactions)
		local seen = {}
		for _, r in Data.Reactions do
			t.ok(not seen[r.id], "unique id " .. r.id)
			seen[r.id] = true
			t.ok(r.power > 0 and r.tier >= 1 and r.tier <= 3, "sane numbers " .. r.id)
			if r.emit then
				t.ok(r.emitScope == "Self" or r.emitScope == "Area", "emit scope " .. r.id)
			end
			if r.kind == "Tornado" then
				t.ok(r.tornadoElement ~= nil, "tornado carries an element " .. r.id)
			end
		end
	end)

	-- Every reaction, one by one: build its trigger state and check it fires first with its effects.
	for _, r in Data.Reactions do
		t.test("reaction fires: " .. r.id, function()
			local tg
			if r.family == "surface" then
				tg = target(nil, r.on)
			else
				tg = target(r.on, "None", "A")
			end
			local targets = { tg, target(nil, "Water"), target(nil, "Grass") }
			local result = engine:resolve(targets, { { target = 1, element = r.incoming, source = "B" } }, function()
				return { 2, 3 }
			end)
			t.ok(not result.truncated, "not truncated")
			local first = result.events[1]
			t.ok(first ~= nil, "an event fired for " .. r.id)
			t.eq(first.reaction.id, r.id, "first reaction")
			t.eq(first.depth, 0, "first reaction depth")
			if r.setSurface and #result.events == 1 then
				t.eq(targets[1].surface, r.setSurface, "surface after " .. r.id)
			end
			if r.family ~= "surface" then
				t.ok(first.crossPlayer, "A primed, B detonated: shared credit on " .. r.id)
				t.eq(#first.contributors, 2, "two contributors")
				if r.keepAura then
					t.eq(targets[1].aura, r.on, "aura kept")
				elseif #result.events == 1 then
					t.eq(targets[1].aura, r.leaveAura, "aura left by " .. r.id)
				end
			end
			if r.emit and r.emitScope == "Area" then
				local spread = 0
				for _, e in result.events do
					if e.target ~= 1 then
						spread += 1
					end
				end
				t.ok(spread >= 1 or result.steps >= 3, "area emit reached neighbors for " .. r.id)
			end
		end)
	end

	t.test("headline: fire into a toxic cloud makes Dragonfire and sets the ground burning", function()
		local targets = { target("Toxic", "None", "A") }
		local result = engine:resolve(targets, { { target = 1, element = "Fire", source = "B" } })
		t.eq(ids(result)[1], "dragonfire", "dragonfire")
		t.eq(targets[1].surface, "Burning", "burning ground")
		t.ok(result.events[1].reaction.power >= 2, "dragonfire hits hard")
	end)

	t.test("headline: wind absorbs fire or storm into a roaming tornado", function()
		for _, aura in { "Fire", "Storm" } do
			local targets = { target(aura) }
			local result = engine:resolve(targets, { { target = 1, element = "Wind", source = "B" } })
			local r = result.events[1].reaction
			t.eq(r.kind, "Tornado", "tornado from " .. aura)
			t.eq(r.tornadoElement, aura, "tornado carries " .. aura)
			t.eq(targets[1].aura, nil, "aura absorbed")
		end
	end)

	t.test("headline: frost on water freezes a skate path", function()
		local targets = { target(nil, "Water") }
		local result = engine:resolve(targets, { { target = 1, element = "Frost", source = "A" } })
		t.eq(ids(result)[1], "skatepath", "skate path")
		t.eq(targets[1].surface, "Ice", "ice")
	end)

	t.test("headline: Freeze -> Shatter -> Conduct chain across players", function()
		local targets = { target(nil, "None"), target(nil, "None"), target(nil, "None") }
		local function near()
			return { 1, 2, 3 }
		end
		local all = {}
		for _, step in { { "Frost", "A" }, { "Frost", "A" }, { "Stone", "B" }, { "Storm", "C" } } do
			local result = engine:resolve(targets, { { target = 1, element = step[1], source = step[2] } }, near)
			for _, e in result.events do
				table.insert(all, e)
			end
		end
		t.eq(all[1].reaction.id, "freeze", "freeze")
		t.eq(all[2].reaction.id, "shatter", "shatter")
		t.eq(all[3].reaction.id, "conduct", "conduct")
		t.ok(all[2].crossPlayer and all[3].crossPlayer, "assist credit across A, B and C")
		-- Conduct and the puddle Shatter left both spread Storm: the bystander ends Overcharged.
		local bystander = targets[2].aura == "Storm"
		for _, e in all do
			bystander = bystander or (e.target == 2 and e.depth >= 1)
		end
		t.ok(bystander, "conduct spread storm to a bystander")
	end)

	t.test("headline: storm sparks oil, which chains into an inferno at depth 1", function()
		local targets = { target(nil, "Oil") }
		local result = engine:resolve(targets, { { target = 1, element = "Storm", source = "A" } })
		t.eq(ids(result)[1], "spark", "spark")
		local inferno = nil
		for _, e in result.events do
			if e.reaction.id == "inferno" then
				inferno = e
			end
		end
		t.ok(inferno and inferno.depth == 1, "inferno is a depth-1 follow-up")
		t.eq(targets[1].surface, "Burning", "oil burns")
	end)

	t.test("any sequence of 6 elements terminates and resolves deterministically", function()
		local elements = Data.Elements
		local n = #elements
		local surfaces = { "None", "Water", "Oil", "Grass" }
		local function neighbors(i: number)
			return if i == 1 then { 2, 3 } else { 1 }
		end
		local function run(seq: { string }, surface: string, batch: boolean, wantSig: boolean): (string, boolean)
			local targets = { target(nil, surface), target(nil, "Water"), target(nil, "Grass") }
			local sig = {}
			local truncated = false
			if batch then
				local apps = {}
				for i, el in seq do
					table.insert(apps, { target = 1, element = el, source = if i % 2 == 0 then "B" else "A" })
				end
				local result = engine:resolve(targets, apps, neighbors)
				truncated = result.truncated
				if wantSig then
					table.insert(sig, engine:signature(targets, result))
				end
			else
				for i, el in seq do
					local src = if i % 2 == 0 then "B" else "A"
					local result = engine:resolve(targets, { { target = 1, element = el, source = src } }, neighbors)
					truncated = truncated or result.truncated
					if wantSig then
						table.insert(sig, engine:signature(targets, result))
					end
				end
			end
			return table.concat(sig, "|"), truncated
		end
		local total, checked = 0, 0
		local seq = table.create(6, "")
		for code = 0, n ^ 6 - 1 do
			local c = code
			for i = 1, 6 do
				seq[i] = elements[c % n + 1]
				c = c // n
			end
			for si, surface in surfaces do
				-- Exhaustive termination for every sequence and surface, alternating per-cast and
				-- batched resolution. Determinism re-runs a rotating quarter (46656 runs).
				local batch = (code + si) % 2 == 0
				local check = (code + si) % 4 == 0
				local a, truncA = run(seq, surface, batch, check)
				if truncA then
					error(`did not terminate: {table.concat(seq, ",")} on {surface}`)
				end
				if check then
					local b = run(seq, surface, batch, true)
					if a ~= b then
						error(`not deterministic: {table.concat(seq, ",")} on {surface}`)
					end
					checked += 1
				end
				total += 1
			end
		end
		t.eq(total, 46656 * 4, "covered every sequence on every base surface")
		t.ok(checked >= 46656, "re-ran at least one full space for determinism")
	end)
end
