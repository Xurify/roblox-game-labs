--!strict
-- Time-driven hooks: hourly Scrapstorm and Colossus Rampage, the 2-hour merchant,
-- the weekly update, the day-4 Lab gate and the overnight Refinery. Pure.

export type EventsCfg = {
	StormMinuteStart: number,
	StormMinutes: number,
	RampageMinuteStart: number,
	RampageMinutes: number,
	LabDay: number,
	LabRank: number,
	WeeklyWinGoal: number,
	WeeklyReward: number,
}

export type Job = { id: string, label: string, seconds: number, scrap: number, mutationRoll: boolean }

local Calendar = {}

local function window(now: number, startMin: number, minutes: number): (boolean, number)
	local intoHour = now % 3600
	local s, e = startMin * 60, (startMin + minutes) * 60
	if intoHour >= s and intoHour < e then
		return true, e - intoHour
	end
	local untilStart = (s - intoHour) % 3600
	return false, untilStart
end

-- Returns active and seconds until it ends (if active) or starts (if not).
function Calendar.storm(cfg: EventsCfg, now: number, forcedUntil: number): (boolean, number)
	if now < forcedUntil then
		return true, forcedUntil - now
	end
	return window(now, cfg.StormMinuteStart, cfg.StormMinutes)
end

function Calendar.rampage(cfg: EventsCfg, now: number, forcedUntil: number): (boolean, number)
	if now < forcedUntil then
		return true, forcedUntil - now
	end
	return window(now, cfg.RampageMinuteStart, cfg.RampageMinutes)
end

function Calendar.merchantSlot(rotateSeconds: number, now: number): (number, number)
	local slot = now // rotateSeconds
	return slot, (slot + 1) * rotateSeconds - now
end

function Calendar.week(now: number): number
	-- Weeks start Monday 00:00 UTC (epoch was a Thursday: shift by 3 days).
	return (now + 3 * 86400) // (7 * 86400)
end

function Calendar.secondsToNextWeek(now: number): number
	local w = Calendar.week(now)
	return (w + 1) * 7 * 86400 - 3 * 86400 - now
end

-- Day number since first join, 1-based.
function Calendar.dayNumber(firstJoin: number, now: number): number
	return math.max(0, now - firstJoin) // 86400 + 1
end

function Calendar.labOpen(cfg: EventsCfg, firstJoin: number, now: number, rank: number): (boolean, string)
	local day = Calendar.dayNumber(firstJoin, now)
	if day < cfg.LabDay then
		local secs = (cfg.LabDay - 1) * 86400 - (now - firstJoin)
		return false, `Opens on day {cfg.LabDay} (in {Calendar.fmt(secs)})`
	end
	if rank < cfg.LabRank then
		return false, `Reach rank {cfg.LabRank}`
	end
	return true, "Open"
end

-- Deterministic LCG so every server shows the same merchant stock for a slot.
function Calendar.seeded(seed: number): () -> number
	local state = (seed * 1103515245 + 12345) % 2147483648
	return function(): number
		state = (state * 1103515245 + 12345) % 2147483648
		return state / 2147483648
	end
end

export type Offer = {
	id: string,
	kind: string,
	block: string?,
	mut: string?,
	paint: string?,
	scrap: number?,
	price: number,
	label: string,
}

function Calendar.merchantStock(
	slot: number,
	count: number,
	blocks: { string },
	muts: { string },
	paints: { string }
): { Offer }
	local rng = Calendar.seeded(slot)
	local offers: { Offer } = {}
	for i = 1, count do
		local r = rng()
		if i == 1 or r < 0.5 then
			local b = blocks[math.floor(rng() * #blocks) + 1] or blocks[1]
			local m = muts[math.floor(rng() * #muts) + 1] or muts[1]
			table.insert(offers, {
				id = `{slot}-{i}`,
				kind = "mutation",
				block = b,
				mut = m,
				price = 90 + math.floor(rng() * 8) * 15,
				label = `{m} {b}`,
			})
		elseif r < 0.75 then
			local p = paints[math.floor(rng() * #paints) + 1] or paints[1]
			table.insert(offers, { id = `{slot}-{i}`, kind = "paint", paint = p, price = 60, label = `Paint: {p}` })
		else
			local s = 300 + math.floor(rng() * 5) * 100
			table.insert(offers, {
				id = `{slot}-{i}`,
				kind = "scrap",
				scrap = s,
				price = math.floor(s / 10),
				label = `{s} Scrap crate`,
			})
		end
	end
	return offers
end

-- Weekly update hook: a featured mutation plus a weekly challenge.
function Calendar.weekly(week: number, muts: { string }): { featured: string, title: string }
	local m = muts[(week % #muts) + 1] or muts[1]
	return { featured = m, title = `Week {week % 52 + 1}: {m} Surge` }
end

export type RefineState = { job: string, startedAt: number, seconds: number }

function Calendar.refineStatus(state: RefineState?, now: number): (string, number)
	if state == nil then
		return "idle", 0
	end
	local left = state.startedAt + state.seconds - now
	if left <= 0 then
		return "done", 0
	end
	return "running", left
end

function Calendar.fmt(seconds: number): string
	local s = math.max(0, math.floor(seconds))
	if s >= 86400 then
		return `{s // 86400}d {(s % 86400) // 3600}h`
	elseif s >= 3600 then
		return `{s // 3600}h {(s % 3600) // 60}m`
	elseif s >= 60 then
		return `{s // 60}m {s % 60}s`
	end
	return `{s}s`
end

return Calendar
