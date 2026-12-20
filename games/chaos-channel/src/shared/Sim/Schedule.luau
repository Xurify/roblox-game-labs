--!strict
-- Every clock-driven hook reads one number, `now` (unix seconds + tester offset):
-- hourly Prime Time, the 2-hour Prop Cart rotation, weekly challenges and account-day gates.

local HOUR = 3600
local DAY = 86400
local WEEK = 604800

type RngModule = { new: (seed: number) -> any }

export type StockSlot = { outfit: string, mutation: string?, price: number }

local Schedule = {}

Schedule.HOUR = HOUR
Schedule.DAY = DAY
Schedule.WEEK = WEEK

function Schedule.isPrimeTime(now: number, windowMinutes: number): boolean
	return (now % HOUR) < windowMinutes * 60
end

-- Seconds until the next Prime Time starts (0 while it is live).
function Schedule.secondsToPrimeTime(now: number, windowMinutes: number): number
	if Schedule.isPrimeTime(now, windowMinutes) then
		return 0
	end
	return HOUR - (now % HOUR)
end

function Schedule.primeTimeLeft(now: number, windowMinutes: number): number
	return math.max(0, windowMinutes * 60 - (now % HOUR))
end

function Schedule.merchantEpoch(now: number, rotationSeconds: number): number
	return now // rotationSeconds
end

function Schedule.merchantSecondsLeft(now: number, rotationSeconds: number): number
	return rotationSeconds - (now % rotationSeconds)
end

-- Deterministic stock for an epoch: every server shows the same Prop Cart.
function Schedule.merchantStock(
	Rng: RngModule,
	epoch: number,
	pool: { string },
	outfits: { [string]: { rarity: string } },
	priceByRarity: { [string]: number },
	mutations: { { id: string, valueMult: number } },
	slots: number,
	mutationChance: number
): { StockSlot }
	local rng = Rng.new(epoch * 7919 + 17)
	local stock: { StockSlot } = {}
	local used: { [string]: boolean } = {}
	local guard = 0
	while #stock < slots and guard < 200 do
		guard += 1
		local id = pool[1 + math.floor(rng:next() * #pool)]
		if not used[id] then
			used[id] = true
			local price = priceByRarity[outfits[id].rarity] or 100
			local mutation: string? = nil
			if rng:next() < mutationChance then
				-- skew toward common mutations: last entries are the most common
				local idx = math.max(1, #mutations - math.floor(rng:next() ^ 2 * #mutations))
				local m = mutations[idx]
				mutation = m.id
				price = math.floor(price * math.max(1, m.valueMult / 2))
			end
			table.insert(stock, { outfit = id, mutation = mutation, price = price })
		end
	end
	return stock
end

function Schedule.weekEpoch(now: number, epochOffset: number): number
	return (now - epochOffset) // WEEK
end

function Schedule.weekSecondsLeft(now: number, epochOffset: number): number
	return WEEK - ((now - epochOffset) % WEEK)
end

function Schedule.weeklyFeatured(featured: { string }, week: number): string
	return featured[1 + (week % #featured)]
end

-- Account day: 1 on the first day played.
function Schedule.accountDay(firstJoin: number, now: number): number
	return math.max(1, (now - firstJoin) // DAY + 1)
end

-- Calendar day index used for daily resets.
function Schedule.dayIndex(now: number): number
	return now // DAY
end

return Schedule
