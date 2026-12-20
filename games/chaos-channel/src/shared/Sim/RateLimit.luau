--!strict
-- Token buckets for remote intents. `now` is passed in (os.clock on the server).

export type Bucket = { tokens: number, capacity: number, refill: number, at: number }

local RateLimit = {}

function RateLimit.new(capacity: number, refill: number, now: number): Bucket
	return { tokens = capacity, capacity = capacity, refill = refill, at = now }
end

function RateLimit.take(b: Bucket, now: number, cost: number?): boolean
	local c = cost or 1
	b.tokens = math.min(b.capacity, b.tokens + (now - b.at) * b.refill)
	b.at = now
	if b.tokens >= c then
		b.tokens -= c
		return true
	end
	return false
end

-- Simple per-action cooldown map: returns true and stamps when `cooldown` has elapsed.
function RateLimit.cooldown(map: { [string]: number }, key: string, now: number, cooldown: number): boolean
	local last = map[key]
	if last and now - last < cooldown then
		return false
	end
	map[key] = now
	return true
end

return RateLimit
