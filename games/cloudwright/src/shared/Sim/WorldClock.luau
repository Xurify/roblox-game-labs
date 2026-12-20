--!strict
-- Wall-clock schedules: hourly Storm Surge, whale pods, leviathans, the 2-hour
-- merchant rotation and the weekly charter. Time is unix seconds plus any Tester
-- offset, always passed in. The Rng module is injected for seeded rotations.

export type Offer = { id: string, kind: string, item: string, qty: number, price: number, label: string }
export type Charter = {
	week: number,
	zone: string,
	zoneName: string,
	featured: string,
	featuredName: string,
	goal: number,
	rewardGleam: number,
	rewardDye: string,
	title: string,
}

local WorldClock = {}

function WorldClock.minuteOfHour(t: number): number
	return (t % 3600) / 60
end

-- Storm Surge runs for the first N minutes of every hour.
function WorldClock.surge(ev: any, t: number): (boolean, number)
	local period = ev.SurgeEveryMinutes * 60
	local into = t % period
	local dur = ev.SurgeDurationMinutes * 60
	if into < dur then
		return true, dur - into
	end
	return false, period - into
end

-- True when a periodic boundary falls inside (prev, now].
function WorldClock.crossed(prev: number, now: number, periodSeconds: number): boolean
	return math.floor(now / periodSeconds) > math.floor(prev / periodSeconds)
end

function WorldClock.untilNext(t: number, periodSeconds: number): number
	return periodSeconds - (t % periodSeconds)
end

function WorldClock.merchantSlot(econ: any, t: number): number
	return math.floor(t / (econ.MerchantSlotHours * 3600))
end

function WorldClock.week(ev: any, t: number): number
	return math.floor(t / (ev.WeekLengthDays * 86400))
end

-- Merchant stock for a 2-hour slot: material packs at a convenience markup,
-- one dye, and sometimes a rare prismatic dye. Same slot = same stock everywhere.
function WorldClock.merchantStock(cfg: any, Rng: any, slot: number): { Offer }
	local r = Rng.new(Rng.hash(slot, 7))
	local offers: { Offer } = {}
	local mats = { "timber", "brass", "silk", "stormglass", "voidsteel", "skyglow" }
	local used: { [string]: boolean } = {}
	for i = 1, 3 do
		local m
		repeat
			m = mats[Rng.int(r, 1, if i == 1 then 3 else #mats)]
		until not used[m]
		used[m] = true
		local qty = if cfg.ReferencePrice[m] >= 40 then 3 else 10
		local price = math.floor(cfg.ReferencePrice[m] * qty * Rng.range(r, 1.15, 1.35))
		table.insert(offers, {
			id = string.format("s%d_%d", slot, i),
			kind = "material",
			item = m,
			qty = qty,
			price = price,
			label = string.format("%d %s", qty, cfg.MaterialNames[m]),
		})
	end
	local isHull = Rng.next(r) < 0.5
	local list = if isHull then cfg.Styles.HullColors else cfg.Styles.SailColors
	local idx = Rng.int(r, 2, #list)
	local rare = Rng.next(r) < 0.2
	local dyeId = if rare
		then (if isHull then "hull_prism" else "sail_prism")
		else string.format("%s_%d", if isHull then "hull" else "sail", idx)
	table.insert(offers, {
		id = string.format("s%d_dye", slot),
		kind = "dye",
		item = dyeId,
		qty = 1,
		price = if rare then 900 else 180,
		label = (if rare then "Prismatic " else "") .. (if isHull then "Hull Dye" else "Sail Dye"),
	})
	return offers
end

local ZONES = { "calm", "gale", "abyss", "gale" }

function WorldClock.charter(cfg: any, Rng: any, week: number): Charter
	local r = Rng.new(Rng.hash(week, 99))
	local zoneId = ZONES[Rng.int(r, 1, #ZONES)]
	local zoneName = zoneId
	for _, z in cfg.World.Zones :: { any } do
		if z.id == zoneId then
			zoneName = z.name
		end
	end
	local muts = cfg.Mutations.List :: { any }
	local featured = muts[Rng.int(r, 1, 4)]
	local titles = { "Salvage Rush", "Wreck Week", "Deep Haul", "Sky Harvest", "Storm Season" }
	return {
		week = week,
		zone = zoneId,
		zoneName = zoneName,
		featured = featured.id,
		featuredName = featured.name,
		goal = if zoneId == "calm" then 60 elseif zoneId == "gale" then 45 else 30,
		rewardGleam = if zoneId == "calm" then 400 elseif zoneId == "gale" then 1200 else 3000,
		rewardDye = string.format("weekly_%d", week % 6 + 1),
		title = titles[Rng.int(r, 1, #titles)],
	}
end

return WorldClock
