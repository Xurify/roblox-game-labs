--!strict
-- Weekly bounty (the weekly update hook) and the seasonal leaderboard ranking.

local Season = {}

-- The bounty for a given week rotates through the config list.
function Season.bounty(cfg: any, week: number): any
	local list = cfg.Bounties
	return list[(week % #list) + 1]
end

-- Reset weekly progress when the week rolls over. Returns true if it reset.
function Season.rollWeek(p: any, week: number): boolean
	if p.weekly.id ~= week then
		p.weekly = { id = week, progress = 0, claimed = false }
		return true
	end
	return false
end

function Season.rollSeason(p: any, season: number): boolean
	if p.season.id ~= season then
		p.season = { id = season, points = 0 }
		return true
	end
	return false
end

-- Add progress for a bounty kind; returns the reward cosmetic id when it completes now.
function Season.progress(cfg: any, p: any, week: number, kind: string, amount: number): string?
	local b = Season.bounty(cfg, week)
	if b.id ~= kind or p.weekly.claimed then
		return nil
	end
	p.weekly.progress += amount
	if p.weekly.progress >= b.goal then
		p.weekly.claimed = true
		for _, c in cfg.Cosmetics do
			if c.name == b.reward then
				p.cosmetics[c.id] = true
				return c.id
			end
		end
		p.cosmetics["bounty_" .. b.id] = true
		return "bounty_" .. b.id
	end
	return nil
end

export type Entry = { name: string, points: number, bot: boolean }

function Season.rank(entries: { Entry }, limit: number): { Entry }
	local sorted = table.clone(entries)
	table.sort(sorted, function(a: Entry, b: Entry)
		if a.points == b.points then
			return a.name < b.name
		end
		return a.points > b.points
	end)
	local out = {}
	for i = 1, math.min(limit, #sorted) do
		out[i] = sorted[i]
	end
	return out
end

return Season
