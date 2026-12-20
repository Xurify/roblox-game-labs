--!strict
-- 28-day economy model for a casual and a heavy player, on top of Session.
-- Daily routine: collect smelter → fight highest open boss once → Wave Pit for the rest →
-- spend surplus scrap (merchant ore, then tempers) above a reserve.

export type DayLog = {
	day: number,
	level: number,
	scrap: number,
	earned: number,
	spent: number,
	tempers: number,
	bossTier: number,
	materials: number,
	complete: boolean,
	goal: string,
}

local Economy = {}

function Economy.complete(st: any, cfg: any): boolean
	if st.level < cfg.Xp.LevelCap then
		return false
	end
	for _, b in cfg.Bosses do
		if not st.bossKills[b.id] then
			return false
		end
	end
	for _, id in cfg.MaterialOrder do
		if not st.materials[id] then
			return false
		end
	end
	return true
end

function Economy.simulate(minutesPerDay: number, days: number, cfg: any, deps: any): { DayLog }
	local S, P, C, R = deps.Session, deps.Progression, deps.Combat, deps.Rolls
	local s = S.newState(false)
	local st = {
		level = 1,
		bossKills = {} :: { [string]: boolean },
		materials = { iron = true } :: { [string]: boolean },
		ores = {} :: { [string]: number },
		smelt = nil :: string?,
	}
	local logs: { DayLog } = {}
	local clock = 0
	for day = 1, days do
		s.day = day
		local startScrap = s.scrap
		local spent, tempers = 0, 0
		-- Overnight smelter.
		if st.smelt then
			st.materials[cfg.Ores[st.smelt].material] = true
			st.smelt = nil
		end
		clock = s.t
		local dayEnd = clock + minutesPerDay * 60
		-- Boss attempt: highest open tier; skip if the fight would exceed 3 minutes.
		local tier = P.highestBoss(s.level, day, cfg)
		if tier > 0 then
			local stats = S.refBuild(s.level, cfg, deps)
			local squad = (stats.damage / stats.cooldown) * (1 + 2 * cfg.Bots.AllyDpsMult)
			local b = C.boss(tier, cfg.Waves.SquadSize, cfg)
			local dur = b.hp / (squad * 0.75)
			if dur <= 180 then
				s.t += dur + 10
				local sc, xp = C.bossReward(tier, cfg)
				s.scrap += sc
				s.xp += xp
				st.bossKills[cfg.Bosses[tier].id] = true
				st.ores[b.ore] = (st.ores[b.ore] or 0) + 1
			end
		end
		S.playWaves(s, dayEnd, cfg, deps)
		s.level = P.info(s.xp, cfg).level
		st.level = s.level
		-- Start a smelt with any ore whose material we lack.
		for oreId, n in st.ores do
			if n > 0 and not st.smelt and not st.materials[cfg.Ores[oreId].material] then
				st.ores[oreId] = n - 1
				st.smelt = oreId
			end
		end
		-- Merchant: copper when affordable (one shelf visit per day).
		local reserve = R.temperCost(s.level, cfg) * 2
		if not st.materials.copper and s.scrap - 300 >= reserve then
			s.scrap -= 300
			spent += 300
			st.materials.copper = true
		end
		-- Tempers with the surplus (the main scrap sink), at most 30 a day.
		while s.scrap - R.temperCost(s.level, cfg) >= reserve and tempers < 30 do
			local cost = R.temperCost(s.level, cfg)
			s.scrap -= cost
			spent += cost
			tempers += 1
		end
		table.insert(logs, {
			day = day,
			level = s.level,
			scrap = s.scrap,
			earned = s.scrap - startScrap + spent,
			spent = spent,
			tempers = tempers,
			bossTier = tier,
			materials = (function()
				local n = 0
				for _ in st.materials do
					n += 1
				end
				return n
			end)(),
			complete = Economy.complete(st, cfg),
			goal = P.nextGoal(s.level, day, cfg),
		})
	end
	return logs
end

return Economy
