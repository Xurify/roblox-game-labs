-- Economy: 28 simulated days for a casual (20 min/day) and a heavy (2 h/day) player.
local Config = require("../src/shared/Config")
local Profile = require("../src/shared/Sim/Profile")
local Progression = require("../src/shared/Sim/Progression")
local Session = require("../src/shared/Sim/Session")
local Spark = require("../src/shared/Sim/Spark")

local DAY = 86400

local function run(minutesPerDay: number)
	local p = Profile.new(0, Config.GauntletOrder, Config.StarterGauntlets, Config.Ranked.StartRating)
	local log = {}
	for day = 1, 28 do
		local now = (day - 1) * DAY + 18 * 3600
		-- Overnight forge: collect yesterday's infusion, start a new one (shard sink).
		if Progression.islandIndex(Config, p.renown) >= 4 then
			if #p.forge > 0 and p.forge[1] <= now then
				table.remove(p.forge, 1)
				p.relics.ember_idol = (p.relics.ember_idol or 0) + 1
			end
		end
		local report = Session.play(Config, Progression, p, minutesPerDay, now, day == 1)
		if Progression.islandIndex(Config, p.renown) >= 4 and #p.forge == 0 and p.shards >= Config.Forge.Cost then
			p.shards -= Config.Forge.Cost
			table.insert(p.forge, now + Config.Forge.InfusionSeconds)
		end
		log[day] = {
			earned = report.shardsEarned,
			minBalance = report.minBalance,
			balance = p.shards,
			done = Progression.finiteContentDone(Config, p),
			goal = Progression.nextGoal(Config, p),
			island = Progression.islandIndex(Config, p.renown),
		}
	end
	return p, log
end

return function(t, _ctx)
	t.test("casual player (20 min/day) still has a next goal on day 28", function()
		local p, log = run(20)
		t.ok(not log[28].done, "finite content not exhausted")
		t.ok(#log[28].goal > 0, "next goal: " .. log[28].goal)
		t.ok(log[28].island >= 4, `casual reaches island 4+ by day 28 (got {log[28].island})`)
		t.ok(p.awakened, "casual reaches the awakening layer within 28 days")
	end)

	t.test("heavy player (2 h/day) cannot finish all content before day 14", function()
		local _, log = run(120)
		for day = 1, 13 do
			t.ok(not log[day].done, `content finished on day {day}`)
		end
		t.ok(#log[28].goal > 0, "heavy still has a goal on day 28: " .. log[28].goal)
	end)

	t.test("no negative balances and no runaway inflation", function()
		for _, minutes in { 20, 120 } do
			local _, log = run(minutes)
			local peak = 0
			for day = 1, 28 do
				t.ok(log[day].minBalance >= 0 and log[day].balance >= 0, `negative balance day {day}`)
				peak = math.max(peak, log[day].balance)
			end
			-- Income stays roughly flat (no compounding multipliers) and balances don't pile up.
			local ratio = log[28].earned / math.max(1, log[2].earned)
			t.ok(ratio <= 2, `income growth x{ratio} for {minutes} min/day`)
			t.ok(peak <= log[28].earned * 3, `balance peak {peak} vs daily income {log[28].earned}`)
		end
	end)

	t.test("One Spark never pays better than a normal match", function()
		local W = Config.Rewards
		-- Somebody who never misses, with a new court every four seconds.
		local save, now = Spark.load(nil), 1000
		local function earn(seconds: number): number
			local sum = 0
			for _ = 1, seconds / 4 do
				now += 4
				sum += Spark.pay(save, now, W.SparkCourtShards, W.SparkHourShards)
			end
			return sum
		end
		local duel = Config.Session.RankedMinutes * 60 + Config.Session.TransitionSeconds
		local first = earn(duel)
		t.ok(first < W.RankedLossShards, `as long as a duel: {first} against {W.RankedLossShards} for a lost one`)
		local rest = earn(3600 - duel)
		t.ok(first + rest <= W.SparkHourShards, `a whole hour pays {first + rest}`)
		local ten = earn(36000)
		t.ok(ten <= W.SparkHourShards * 10, `ten more hours pay {ten}`)
		-- The same hour spent on nothing but lost duels, and the same hour of ordinary play.
		local lost = math.floor(3600 / duel) * W.RankedLossShards
		local p = Profile.new(0, Config.GauntletOrder, Config.StarterGauntlets, Config.Ranked.StartRating)
		local normal = Session.play(Config, Progression, p, 60, 1000, false).shardsEarned
		print(`  one spark: at most {W.SparkHourShards} shards an hour; lost duels {lost}, ordinary play {normal}`)
		t.ok(W.SparkHourShards * 10 < math.min(lost, normal), "ten times less than either")
	end)

	t.test("the hour's share comes back after an hour, also when the clock is set back", function()
		local s = Spark.load(nil)
		for _ = 1, 40 do
			Spark.pay(s, 5000, 2, 24)
		end
		t.eq(s.paid, 24)
		t.eq(Spark.pay(s, 5000 + 3599, 2, 24), 0)
		t.eq(Spark.pay(s, 5000 + 3600, 2, 24), 2)
		t.eq(Spark.pay(s, 10, 2, 24), 2)
	end)
end
