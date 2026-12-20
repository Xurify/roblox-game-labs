--!strict
-- Seeded Park-Miller PRNG. Pure: works in Lune and Roblox, reproducible sims.

export type Rng = {
	state: number,
	next: (self: Rng) -> number,
	range: (self: Rng, lo: number, hi: number) -> number,
	int: (self: Rng, lo: number, hi: number) -> number,
	chance: (self: Rng, p: number) -> boolean,
	pick: <T>(self: Rng, list: { T }) -> T,
}

local MOD = 2147483647
local MUL = 48271

local Rng = {}

local function nextValue(self: Rng): number
	self.state = (self.state * MUL) % MOD
	return self.state / MOD
end

function Rng.new(seed: number): Rng
	local s = math.floor(math.abs(seed)) % MOD
	if s == 0 then
		s = 1
	end
	local rng = {
		state = s,
		next = nextValue,
		range = function(self: Rng, lo: number, hi: number): number
			return lo + (hi - lo) * self:next()
		end,
		int = function(self: Rng, lo: number, hi: number): number
			return lo + math.floor(self:next() * (hi - lo + 1))
		end,
		chance = function(self: Rng, p: number): boolean
			return self:next() < p
		end,
		pick = function<T>(self: Rng, list: { T }): T
			return list[1 + math.floor(self:next() * #list)]
		end,
	}
	-- Warm up so close seeds diverge.
	for _ = 1, 3 do
		rng:next()
	end
	return rng
end

return Rng
