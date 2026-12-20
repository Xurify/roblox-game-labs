--!strict
-- Deterministic Park-Miller PRNG. Works in Lune and Roblox; callers own the seed.
export type Rng = {
	state: number,
	next: (self: Rng) -> number,
	int: (self: Rng, lo: number, hi: number) -> number,
	pick: <T>(self: Rng, list: { T }) -> T,
}

local Rng = {}
local MOD = 2147483647

local function nextFloat(self: Rng): number
	self.state = (self.state * 48271) % MOD
	return (self.state - 1) / (MOD - 1)
end

local function int(self: Rng, lo: number, hi: number): number
	return lo + math.floor(self:next() * (hi - lo + 1) - 1e-9)
end

local function pick<T>(self: Rng, list: { T }): T
	return list[self:int(1, #list)]
end

function Rng.new(seed: number): Rng
	local s = math.floor(math.abs(seed)) % MOD
	if s == 0 then
		s = 1
	end
	return { state = s, next = nextFloat, int = int, pick = pick } :: any
end

return Rng
