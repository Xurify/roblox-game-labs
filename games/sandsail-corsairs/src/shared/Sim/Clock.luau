--!strict
-- World clock: one shared timeline for hourly convoys, merchant windows, weekly bounties and the
-- season. `now` is unix seconds plus the Tester Panel's skip offset, passed in by the server.

local Clock = {}

export type EventState = {
	caravanNext: number, -- seconds until the next hourly Caravan Convoy
	caravanLive: boolean,
	merchantWindow: number,
	merchantLeft: number,
	week: number,
	weekLeft: number,
	season: number,
	seasonDay: number,
}

function Clock.dayIndex(now: number): number
	return math.floor(now / 86400)
end

-- 1-based account day: the day of first join is day 1.
function Clock.accountDay(firstJoin: number, now: number): number
	return math.max(1, Clock.dayIndex(now) - Clock.dayIndex(firstJoin) + 1)
end

function Clock.week(cfg: any, now: number): number
	return math.floor((now + cfg.Season.EpochOffset) / (cfg.Season.WeekDays * 86400))
end

function Clock.season(cfg: any, now: number): number
	return math.floor((now + cfg.Season.EpochOffset) / (cfg.Season.LengthDays * 86400))
end

function Clock.state(cfg: any, now: number): EventState
	local E = cfg.Events
	local into = now % E.CaravanEverySeconds
	local weekLen = cfg.Season.WeekDays * 86400
	local seasonLen = cfg.Season.LengthDays * 86400
	local shifted = now + cfg.Season.EpochOffset
	return {
		caravanNext = E.CaravanEverySeconds - into,
		caravanLive = into < E.CaravanDuration,
		merchantWindow = math.floor(now / cfg.Merchant.WindowSeconds),
		merchantLeft = cfg.Merchant.WindowSeconds - (now % cfg.Merchant.WindowSeconds),
		week = math.floor(shifted / weekLen),
		weekLeft = weekLen - (shifted % weekLen),
		season = math.floor(shifted / seasonLen),
		seasonDay = math.floor((shifted % seasonLen) / 86400) + 1,
	}
end

-- Daily login streak: returns the new streak and whether today is a fresh day.
function Clock.touchDaily(lastDay: number, streak: number, now: number): (number, number, boolean)
	local today = Clock.dayIndex(now)
	if today == lastDay then
		return today, streak, false
	elseif today == lastDay + 1 then
		return today, streak + 1, true
	end
	return today, 1, true
end

function Clock.format(seconds: number): string
	seconds = math.max(0, math.floor(seconds))
	local h = math.floor(seconds / 3600)
	local m = math.floor((seconds % 3600) / 60)
	local s = seconds % 60
	if h > 0 then
		return string.format("%dh %02dm", h, m)
	end
	return string.format("%d:%02d", m, s)
end

return Clock
