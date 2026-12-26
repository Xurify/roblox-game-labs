local Config = require("../src/shared/Config")
local Boo = require("../src/shared/Sim/Boo")
local Events = require("../src/shared/Sim/Events")
local Merchant = require("../src/shared/Sim/Merchant")
local Mutations = require("../src/shared/Sim/Mutations")
local Profile = require("../src/shared/Sim/Profile")
local Progression = require("../src/shared/Sim/Progression")
local Rng = require("../src/shared/Sim/Rng")
local Tickle = require("../src/shared/Sim/Tickle")
local Trade = require("../src/shared/Sim/Trade")

local T0 = 1767225600

return function(t, _ctx)
	t.test("boo: only while his back is turned, only from close by, and the risk is real", function()
		local B = Config.Boo
		t.ok(Boo.allowed(Config, 10, 10 + B.Window, 6), "open and near")
		t.ok(not Boo.allowed(Config, 10, 0, 6), "never without a clean sniff")
		t.ok(not Boo.allowed(Config, 16, 15.9, 6), "too late")
		t.ok(not Boo.allowed(Config, 10, 12, B.Reach + 1), "too far")
		t.ok(Boo.dizzy(Config, true) < Boo.dizzy(Config, false), "a person is let go sooner")
		-- fast feet for as long as he is dizzy: the lead is a head start, not an escape
		local lead = Config.Prop.ExposedBoostSpeed * B.Dash
		t.ok(lead > Config.Hunter.TagRange * 3 and lead < 120, `head start {lead}`)
		t.ok(B.ClockCut * Config.Rewards.CloseCallMax <= Config.Round.KeyClockCut, "worth less than a key")
	end)

	t.test("boo: bot toys only jump out behind a person, and not all the time", function()
		t.ok(Boo.dares(Config, 6, -0.9, 99, 0, 0.1), "close behind him")
		t.ok(not Boo.dares(Config, 6, 0.9, 99, 0, 0.1), "never in his face")
		t.ok(not Boo.dares(Config, 20, -0.9, 99, 0, 0.1), "not from across the room")
		t.ok(not Boo.dares(Config, 6, -0.9, 3, 1, 0.1), "not twice in a row")
		t.ok(not Boo.dares(Config, 6, -0.9, 99, Config.Boo.BotMax, 0.1), "not all night")
	end)

	t.test("sneeze meter: a newcomer's first sniff is a near miss, later ones need pinching", function()
		local function sniff(cap: number?, rookie: boolean, pinch: boolean): (boolean, number)
			local s = Tickle.new()
			local top = 0
			for i = 1, math.floor(Config.Bot.SniffSeconds * 30) do
				if Tickle.step(Config, s, 1 / 30, 3, true, rookie, cap) then
					return true, 1
				end
				if pinch and i % 10 == 0 then
					Tickle.pinch(Config, s, i / 30)
				end
				top = math.max(top, s.level)
			end
			return false, top
		end
		local sneezed, top = sniff(Config.Tickle.FirstCap, true, false)
		t.ok(not sneezed and top > 0.85, `first sniff peaks at {top}`)
		t.ok((sniff(nil, true, false)), "an idle rookie sneezes on the next one")
		t.ok((sniff(nil, false, false)), "an idle veteran sneezes")
		t.ok(not sniff(nil, false, true), "three pinches a second hold it")
	end)

	t.test("rare forms: pity timer guarantees a hit, rate near config", function()
		local rng = Rng.new(9)
		local pity = { dry = 0 }
		local hits, longest, dry = 0, 0, 0
		for _ = 1, 20000 do
			local m = Mutations.roll(Config, rng, pity, "Teapot", nil)
			if m then
				hits += 1
				dry = 0
			else
				dry += 1
				longest = math.max(longest, dry)
			end
		end
		t.ok(longest < Config.Mutations.PityAfter, "dry streak " .. longest)
		local rate = hits / 20000
		t.ok(rate > Config.Mutations.HitChance and rate < 0.06, "rate " .. rate)
		t.eq(Mutations.displayName(Config, "Golden", "Teapot"), "Golden Teapot", "display name")
	end)

	t.test("merchant rotates every 2 h and is stable within a slot", function()
		local a = Merchant.stock(Config, Rng.new, T0)
		local b = Merchant.stock(Config, Rng.new, T0 + 60)
		local c = Merchant.stock(Config, Rng.new, T0 + 2 * 3600)
		t.eq(#a, Config.Merchant.Slots, "slots")
		local same, diff = true, false
		for i = 1, #a do
			same = same and a[i].id == b[i].id
			diff = diff or a[i].id ~= c[i].id
		end
		t.ok(same, "stable inside a 2 h slot")
		t.ok(diff, "changes after 2 h")
	end)

	t.test("trades swap atomically and reject stale offers", function()
		local a = { Golden = 1, Candy = 2 }
		local b = { Neon = 1 }
		local ok = Trade.apply(Config, { give = "Candy", ask = "Neon" }, a, b)
		t.ok(ok, "valid trade")
		t.eq(a.Neon, 1, "a got neon")
		t.eq(b.Candy, 1, "b got candy")
		t.eq(a.Candy, 1, "a kept one candy")
		local stale = Trade.apply(Config, { give = "Candy", ask = "Neon" }, a, b)
		t.ok(not stale, "b no longer owns neon")
		t.eq(a.Candy, 1, "unchanged after rejection")
		t.ok(not Trade.apply(Config, { give = "Classic", ask = "Candy" }, { Classic = 1 }, a), "classic untradeable")
		t.ok(Trade.botAccepts(Config, { give = "Golden", ask = "Neon" }), "bot takes a good deal")
		t.ok(not Trade.botAccepts(Config, { give = "Candy", ask = "Golden" }), "bot refuses a lowball")
	end)

	t.test("hourly Lights Out and weekly reset schedule", function()
		local h = Events.hourIndex(Config, T0)
		t.ok(not Events.lightsOutDue(Config, T0 + 10, h), "not twice in an hour")
		t.ok(Events.lightsOutDue(Config, T0 + 3600, h), "due next hour")
		local w = Events.weekIndex(Config, T0)
		t.eq(Events.weekIndex(Config, T0 + 7 * 86400), w + 1, "week rolls after 7 days")
		local ch = Events.weeklyChallenges(Config, Rng.new, w)
		t.eq(#ch, 3, "three weekly challenges")
		t.ok(ch[1].id ~= ch[2].id and ch[2].id ~= ch[3].id, "distinct challenges")
	end)

	t.test("day-4 layer unlocks the Warden and Moonlit Manor", function()
		local p = Profile.new(T0)
		local d0 = Profile.unlockedByDay(Config, p, T0)
		t.eq(#d0.hunters, 1, "one hunter on day 0")
		local d4 = Profile.unlockedByDay(Config, p, T0 + 4 * 86400)
		t.eq(#d4.hunters, 2, "two hunters on day 4")
		t.eq(#d4.maps, 2, "two maps on day 4")
	end)

	t.test("overnight crate hatches after 8 h, and only then", function()
		local p = Profile.new(T0)
		p.coins = 100
		t.ok(Profile.startCrate(Config, p, T0), "start crate")
		t.ok(not Profile.startCrate(Config, p, T0), "single slot busy")
		t.eq(Profile.collectCrates(Config, p, T0 + 3600), 0, "not ready at 1 h")
		t.eq(Profile.collectCrates(Config, p, T0 + 8 * 3600), 1, "ready at 8 h")
		local skin = Profile.openCrate(Config, p, Rng.new(1))
		t.ok(skin ~= nil and (p.skins[skin :: string] or 0) >= 1, "crate grants a skin")
	end)

	t.test("days played only ever count up, also after a week away", function()
		local p = Profile.new(T0)
		local c1 = Profile.login(Config, p, T0)
		t.eq(Profile.login(Config, p, T0 + 60), 0, "once per day")
		local c2 = Profile.login(Config, p, T0 + 86400)
		t.ok(c2 > c1, "day 2 pays more")
		Profile.login(Config, p, T0 + 9 * 86400)
		t.eq(p.streak, 3, "a gap costs nothing")
	end)

	t.test("levels apply rewards and saves reconcile without data loss", function()
		local p = Profile.new(T0)
		local grants = Profile.addXp(Config, Progression, p, Progression.totalXpFor(Config, 5))
		t.eq(p.level, 5, "level 5")
		t.ok(#grants == 4, "four level rewards")
		t.ok(p.classes.Shifter and p.classes.Smoke, "class rewards granted")
		local old = { coins = 77, skins = { Golden = 1 } }
		local r = Profile.reconcile(old, T0)
		t.eq(r.coins, 77, "coins kept")
		t.eq(r.skins.Golden, 1, "skins kept")
		t.ok(r.classes.Decoy, "new fields filled")
	end)

	t.test("hide clock waits for title curtain and each Collector pass offers distinct choices", function()
		local Boo = require("../src/shared/Sim/Boo")
		t.ok(not Boo.canStartHide(1, 0), "hide clock does not start under the title")
		t.ok(Boo.canStartHide(1, 1), "hide clock starts once title curtain rises")
		local still = Boo.passChoice(Config, "still", 2)
		local shift = Boo.passChoice(Config, "shift", 2)
		local boo = Boo.passChoice(Config, "boo", 2)
		t.ok(not still.reveals and still.coins < shift.coins, "staying still is safe")
		t.ok(not shift.reveals and shift.speedBoost > 1, "sly shift relocates silently")
		t.ok(boo.reveals and boo.stunsHunter and boo.coins >= shift.coins, "boo is highest risk/reward")
	end)
end
