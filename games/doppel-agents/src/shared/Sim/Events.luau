--!strict
-- Clock-driven world schedule. All functions take `now` (unix seconds, possibly shifted
-- by the Tester Panel) so every hook can be fast-forwarded.

export type Tuning = {
	GalaPeriodSeconds: number,
	GalaWindowSeconds: number,
	WeekSeconds: number,
	WeekEpoch: number,
	LayerUnlockDay: number,
}
export type Contract = { id: string, name: string, stat: string, target: number, cred: number }

local Events = {}

function Events.isGala(now: number, t: Tuning, forcedUntil: number?): boolean
	if forcedUntil and now < forcedUntil then
		return true
	end
	return (now % t.GalaPeriodSeconds) < t.GalaWindowSeconds
end

-- Seconds until the next Gala starts (0 while one is running).
function Events.galaIn(now: number, t: Tuning): number
	local phase = now % t.GalaPeriodSeconds
	if phase < t.GalaWindowSeconds then
		return 0
	end
	return t.GalaPeriodSeconds - phase
end

function Events.galaLeft(now: number, t: Tuning, forcedUntil: number?): number
	if forcedUntil and now < forcedUntil then
		return forcedUntil - now
	end
	return math.max(0, t.GalaWindowSeconds - (now % t.GalaPeriodSeconds))
end

function Events.merchantIndex(now: number, rotate: number): number
	return math.floor(now / rotate)
end

function Events.merchantLeft(now: number, rotate: number): number
	return rotate - (now % rotate)
end

function Events.weekIndex(now: number, t: Tuning): number
	return math.floor((now - t.WeekEpoch) / t.WeekSeconds)
end

function Events.weekLeft(now: number, t: Tuning): number
	return t.WeekSeconds - ((now - t.WeekEpoch) % t.WeekSeconds)
end

function Events.accountDay(now: number, firstJoin: number): number
	return math.max(0, math.floor((now - firstJoin) / 86400))
end

function Events.layerUnlocked(now: number, firstJoin: number, t: Tuning): boolean
	return Events.accountDay(now, firstJoin) >= t.LayerUnlockDay
end

-- Weekly Case File: one contract per week, same for every server.
Events.Contracts = {
	{ id = "extract", name = "Case File: Clean Getaways", stat = "extracts", target = 3, cred = 1200 },
	{ id = "intel", name = "Case File: Paper Trail", stat = "intel", target = 45, cred = 1000 },
	{ id = "tranq", name = "Case File: Lights Out", stat = "takedowns", target = 18, cred = 1000 },
	{ id = "copy", name = "Case File: Thousand Faces", stat = "copies", target = 80, cred = 900 },
	{ id = "crack", name = "Case File: Safecracker", stat = "cracks", target = 5, cred = 1200 },
	{ id = "gala", name = "Case File: Black Tie", stat = "galaHeists", target = 4, cred = 1100 },
} :: { Contract }

function Events.contract(week: number, hash: (...number) -> number): Contract
	local i = (hash(week, 7177) % #Events.Contracts) + 1
	return Events.Contracts[i]
end

return Events
