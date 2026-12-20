--!strict
-- Seeded deterministic RNG (Park-Miller). Used for merchant rotation, loot and the Lune sims.

export type Rng = {
	next: (self: Rng) -> number,
	int: (self: Rng, lo: number, hi: number) -> number,
	pick: <T>(self: Rng, list: { T }) -> T,
	state: number,
}

local Rng = {}

local function nextFloat(self: Rng): number
	self.state = (self.state * 48271) % 2147483647
	return (self.state - 1) / 2147483646
end

local function int(self: Rng, lo: number, hi: number): number
	return lo + math.floor(self:next() * (hi - lo + 1))
end

local function pick<T>(self: Rng, list: { T }): T
	return list[int(self, 1, #list)]
end

function Rng.new(seed: number): Rng
	local s = math.floor(math.abs(seed)) % 2147483646 + 1
	local r = { state = s, next = nextFloat, int = int, pick = pick }
	-- warm up so close seeds diverge
	nextFloat(r :: any)
	nextFloat(r :: any)
	return r :: any
end

return Rng
