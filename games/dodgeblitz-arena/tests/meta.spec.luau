local Config = require("../src/shared/Config")
local Economy = require("../src/shared/Sim/Economy")
local Profile = require("../src/shared/Sim/Profile")
local Progression = require("../src/shared/Sim/Progression")
local Trade = require("../src/shared/Sim/Trade")
local Crew = require("../src/shared/Sim/Crew")

local NOW = 1_800_000_000

return function(t, _ctx)
	t.test("profile sanitize survives garbage and keeps valid fields", function()
		local p =
			Profile.sanitize({ xp = -5, sparks = "lots", owned = { a = true, [3] = true }, vault = { 1, {} } }, NOW)
		t.eq(p.xp, 0)
		t.eq(p.sparks, 0)
		t.eq(p.owned.a, true)
		t.eq(#p.vault, 0)
		t.eq(Profile.sanitize(nil, NOW).v, 1)
	end)

	t.test("login streak grows day over day and resets after a gap", function()
		local p = Profile.new(NOW)
		local a = Profile.rollover(p, Config, Economy, NOW)
		local b = Profile.rollover(p, Config, Economy, NOW + 86400)
		local c = Profile.rollover(p, Config, Economy, NOW + 86400 * 3)
		t.eq(a.streakDays, 1)
		t.eq(b.streakDays, 2)
		t.eq(c.streakDays, 1)
		t.ok(b.sparks > a.sparks, "streak bonus")
	end)

	t.test("lockbox slots cap at 3 and overflow pays sparks", function()
		local p = Profile.new(NOW)
		for _ = 1, 3 do
			t.ok(Profile.grantBox(p, Config, Economy, "common", NOW), "slot")
		end
		local ok, paid = Profile.grantBox(p, Config, Economy, "epic", NOW)
		t.ok(not ok and paid > 0, "overflow")
	end)

	t.test("ranked unlocks on day 4, Skyway arena on day 5", function()
		t.eq(Progression.layers(Config, NOW, NOW + 3 * 86400, 10).ranked, false)
		t.eq(Progression.layers(Config, NOW, NOW + 4 * 86400, 10).ranked, true)
		t.eq(Progression.layers(Config, NOW, NOW + 4 * 86400, 10).skyway, false)
		t.eq(Progression.layers(Config, NOW, NOW + 5 * 86400, 1).skyway, true)
	end)

	t.test("unlock track never runs out (prestige past level 50)", function()
		local u = Progression.unlockAfter(Config, 73)
		t.eq(u.level, 80)
		t.ok(Progression.nextUnlock(Config, Progression.xpForLevel(Config, 200)).level > 200, "endless")
	end)

	t.test("trade moves vault balls and taxes sparks; rejects double-spend", function()
		local a, b = Profile.new(NOW), Profile.new(NOW)
		local ball = Profile.addVault(a, "sniper", "void")
		b.sparks = 1000
		local offer = { a = { vault = { ball.uid }, sparks = 0 }, b = { vault = {}, sparks = 1000 } }
		t.ok(Trade.apply(Config, offer, a, b), "applied")
		t.eq(#a.vault, 0)
		t.eq(#b.vault, 1)
		t.eq(a.sparks, 950)
		t.ok(not Trade.apply(Config, offer, a, b), "second apply rejected")
	end)

	t.test("co-play bonus beats solo; frenzy doubles", function()
		local base = {
			won = true,
			kos = 3,
			catches = 2,
			firstWin = false,
			coplay = 0,
			botCrew = false,
			frenzy = false,
			streak = 0,
		}
		local solo = Economy.roundReward(Config, base)
		base.coplay = 1
		local duo = Economy.roundReward(Config, base)
		base.frenzy = true
		local fr = Economy.roundReward(Config, base)
		t.ok(duo.sparks > solo.sparks, "co-play")
		t.ok(fr.sparks >= duo.sparks * 2 - 1, "frenzy")
	end)

	t.test("crew names and banners validate", function()
		t.ok(Crew.validName("Night Owls"), "ok name")
		t.ok(not Crew.validName("x"), "short")
		t.ok(not Crew.validName("bad<name>"), "symbols")
		t.eq(Crew.tagFrom("Night Owls Club"), "NOC")
		t.ok(Crew.validBanner(Config, { pattern = "star", c1 = 1, c2 = 2 }), "banner")
		t.ok(not Crew.validBanner(Config, { pattern = "skull", c1 = 1, c2 = 2 }), "bad pattern")
	end)

	t.test("rookie bracket covers the first sessions", function()
		t.ok(Progression.isRookie(Config, 0), "new")
		t.ok(not Progression.isRookie(Config, Config.RookieRounds), "graduated")
	end)
end
