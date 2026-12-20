--!strict
-- Token buckets for client intents. The server keeps one bucket per (player, action).

export type Bucket = { tokens: number, at: number }

local RateLimit = {}

-- spec: { capacity, refillPerSecond }
function RateLimit.take(buckets: { [string]: Bucket }, key: string, spec: { number }, now: number): boolean
	local b = buckets[key]
	if not b then
		b = { tokens = spec[1], at = now }
		buckets[key] = b
	end
	b.tokens = math.min(spec[1], b.tokens + (now - b.at) * spec[2])
	b.at = now
	if b.tokens >= 1 then
		b.tokens -= 1
		return true
	end
	return false
end

return RateLimit
