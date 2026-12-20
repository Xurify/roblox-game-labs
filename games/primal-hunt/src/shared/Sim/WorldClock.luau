--!strict
-- Hourly world events from a shared clock: every server agrees without messaging.
-- Blood Moon at :00 (faster evolution, triple mutation odds), Stampede at :30 (extra wildlife).
-- `t` is unix seconds (os.time() + any tester offset), passed in by the caller.

local WorldClock = {}

export type EventState = {
	id: string,
	active: boolean,
	endsIn: number, -- seconds left while active
	startsIn: number, -- seconds until next start
}

local function phase(t: number, minute: number): number
	return (t - minute * 60) % 3600
end

function WorldClock.event(cfg: any, id: string, t: number): EventState
	local e = cfg.Events
	local minute, length
	if id == "BloodMoon" then
		minute, length = e.BloodMoonMinute, e.BloodMoonSeconds
	else
		minute, length = e.StampedeMinute, e.StampedeSeconds
	end
	local p = phase(t, minute)
	local active = p < length
	return {
		id = id,
		active = active,
		endsIn = if active then length - p else 0,
		startsIn = 3600 - p,
	}
end

WorldClock.Events = { "BloodMoon", "Stampede" }

-- Active events, with tester-forced overrides: forced[id] = unix time it ends.
function WorldClock.active(cfg: any, t: number, forced: { [string]: number }?): { [string]: number }
	local out: { [string]: number } = {}
	for _, id in WorldClock.Events do
		local s = WorldClock.event(cfg, id, t)
		if s.active then
			out[id] = s.endsIn
		end
		local f = forced and forced[id]
		if f and f > t then
			out[id] = math.max(out[id] or 0, f - t)
		end
	end
	return out
end

-- The soonest upcoming event and how long until it starts.
function WorldClock.next(cfg: any, t: number): (string, number)
	local bestId, best = "BloodMoon", math.huge
	for _, id in WorldClock.Events do
		local s = WorldClock.event(cfg, id, t)
		if s.startsIn < best then
			bestId, best = id, s.startsIn
		end
	end
	return bestId, best
end

function WorldClock.format(seconds: number): string
	seconds = math.max(0, math.floor(seconds))
	local h = math.floor(seconds / 3600)
	local m = math.floor((seconds % 3600) / 60)
	local s = seconds % 60
	if h > 0 then
		return string.format("%dh %02dm", h, m)
	end
	return string.format("%d:%02d", m, s)
end

return WorldClock
