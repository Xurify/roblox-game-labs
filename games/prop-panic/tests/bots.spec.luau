local Config = require("../src/shared/Config")
local HunterBrain = require("../src/shared/Sim/HunterBrain")
local PropBrain = require("../src/shared/Sim/PropBrain")
local Rng = require("../src/shared/Sim/Rng")

return function(t, _ctx)
	t.test("bot hunter swings at a visible moving prop nearby", function()
		local d = HunterBrain.decide(Config, {
			{ id = "chair", distance = 8, visible = true, moving = false, noise = 0, unfamiliar = false },
			{ id = "prop", distance = 9, visible = true, moving = true, noise = 0, unfamiliar = false },
		}, Rng.new(1), false)
		t.eq(d.action, "swing")
		t.eq(d.id, "prop")
	end)

	t.test("bot hunter investigates distant noise instead of swinging", function()
		local d = HunterBrain.decide(Config, {
			{ id = "far", distance = 60, visible = false, moving = false, noise = 1, unfamiliar = false },
		}, Rng.new(2), false)
		t.eq(d.action, "investigate")
	end)

	t.test("bot hunter does not re-swing at what it just checked", function()
		local fresh = HunterBrain.score(
			Config,
			{ id = "x", distance = 5, visible = true, moving = false, noise = 0, unfamiliar = true }
		)
		local checked = HunterBrain.score(
			Config,
			{ id = "x", distance = 5, visible = true, moving = false, noise = 0, unfamiliar = true, checkedAgo = 2 }
		)
		t.ok(checked < fresh - 3, "checked penalty applies")
	end)

	t.test("rookie bots remember less of the map", function()
		local rng = Rng.new(3)
		local vet, rook = 0, 0
		for _ = 1, 2000 do
			if HunterBrain.remembers(Config, rng, false) then
				vet += 1
			end
			if HunterBrain.remembers(Config, rng, true) then
				rook += 1
			end
		end
		t.ok(vet > rook + 300, ("veteran %d vs rookie %d"):format(vet, rook))
	end)

	t.test("bot props never move while a hunter can see them", function()
		local rng = Rng.new(4)
		for _ = 1, 500 do
			local a = PropBrain.decide(Config, {
				hunterVisible = true,
				hunterDistance = 30 + rng:next() * 40,
				exposed = false,
				keysAvailable = true,
				boxedAllies = 1,
				hideTimer = 0,
				moving = false,
			}, rng)
			t.eq(a, "stay")
		end
	end)

	t.test("bot props flee when exposed and the hunter is close", function()
		local a = PropBrain.decide(Config, {
			hunterVisible = true,
			hunterDistance = 6,
			exposed = true,
			keysAvailable = true,
			boxedAllies = 0,
			hideTimer = 10,
			moving = false,
		}, Rng.new(5))
		t.eq(a, "flee")
	end)

	t.test("bot props go for keys when unseen and rested", function()
		local a = PropBrain.decide(Config, {
			hunterVisible = false,
			hunterDistance = 80,
			exposed = false,
			keysAvailable = true,
			boxedAllies = 0,
			hideTimer = 0,
			moving = false,
		}, Rng.new(6))
		t.eq(a, "key")
	end)

	t.test("bot props blend in: common kinds are picked far more often", function()
		local rng = Rng.new(7)
		local hits = { Chair = 0, Barrel = 0 }
		for _ = 1, 2000 do
			local k = PropBrain.pickDisguise({ Chair = 4, Barrel = 1 }, rng)
			if k then
				hits[k] += 1
			end
		end
		t.ok(hits.Chair > hits.Barrel * 8, ("chair %d barrel %d"):format(hits.Chair, hits.Barrel))
	end)
end
