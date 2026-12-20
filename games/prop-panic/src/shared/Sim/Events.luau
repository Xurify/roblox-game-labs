--!strict
-- World event schedule: hourly Lights Out, weekly reset and challenges. Pure.

export type Challenge = { id: string, text: string, goal: number }
export type RngFactory = (seed: number) -> any

local Events = {}

function Events.hourIndex(cfg: any, now: number): number
	return math.floor(now / cfg.Events.LightsOutEverySeconds)
end

function Events.secondsToLightsOut(cfg: any, now: number): number
	local p = cfg.Events.LightsOutEverySeconds
	return p - (now % p)
end

-- True when the hour has rolled since the last Lights Out this server ran.
function Events.lightsOutDue(cfg: any, now: number, lastHour: number?): boolean
	return lastHour == nil or Events.hourIndex(cfg, now) > lastHour
end

function Events.weekIndex(cfg: any, now: number): number
	return math.floor((now - cfg.Events.WeekAnchor) / cfg.Events.WeekSeconds)
end

function Events.secondsToWeekReset(cfg: any, now: number): number
	local w = cfg.Events.WeekSeconds
	return w - ((now - cfg.Events.WeekAnchor) % w)
end

function Events.weeklyChallenges(cfg: any, newRng: RngFactory, week: number): { Challenge }
	local rng = newRng(week * 104729 + 3)
	local pool = table.clone(cfg.WeeklyChallenges)
	local out: { Challenge } = {}
	for _ = 1, 3 do
		local def = table.remove(pool, rng:int(1, #pool))
		local goal = def.goals[rng:int(1, #def.goals)]
		table.insert(out, { id = def.id, text = string.format(def.text, goal), goal = goal })
	end
	return out
end

-- The weekly featured form: its rare-roll odds are boosted all week.
function Events.featuredKind(cfg: any, week: number): string
	local kinds = cfg.PropKinds
	return kinds[(week * 7) % #kinds + 1]
end

return Events
