--!strict
-- Clock-driven world events: hourly Forge Fever, Meteor Shower, weekly modifier, merchant slot.
-- `forced` lets the Tester Panel start an event now: { fever = untilTime, meteor = untilTime }.

local Events = {}

local function inWindow(now: number, startMin: number, minutes: number): (boolean, number)
	local sec = now % 3600
	local s, e = startMin * 60, (startMin + minutes) * 60
	if sec >= s and sec < e then
		return true, e - sec
	end
	local untilStart = (s - sec) % 3600
	return false, untilStart
end

-- Returns active, secondsLeft (if active) or secondsUntil (if not).
function Events.fever(now: number, cfg: any, forcedUntil: number?): (boolean, number)
	if forcedUntil and now < forcedUntil then
		return true, forcedUntil - now
	end
	return inWindow(now, cfg.Events.FeverMinuteStart, cfg.Events.FeverMinutes)
end

function Events.meteor(now: number, cfg: any, forcedUntil: number?): (boolean, number)
	if forcedUntil and now < forcedUntil then
		return true, forcedUntil - now
	end
	return inWindow(now, cfg.Events.MeteorMinuteStart, cfg.Events.MeteorMinutes)
end

function Events.weekIndex(now: number, cfg: any): number
	-- Weeks start Monday 00:00 UTC (epoch was a Thursday: +3 days).
	return math.floor((now + 3 * 86400) / cfg.Events.WeekSeconds)
end

function Events.weekly(now: number, cfg: any): any
	local list = cfg.Events.Weekly
	return list[(Events.weekIndex(now, cfg) % #list) + 1]
end

function Events.merchantSlot(now: number, cfg: any): (number, number)
	local r = cfg.Events.MerchantRotateSeconds
	return math.floor(now / r), r - (now % r)
end

return Events
