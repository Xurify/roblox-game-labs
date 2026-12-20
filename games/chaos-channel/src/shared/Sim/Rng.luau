--!strict
-- Seeded PRNG (xorshift32) so sims are reproducible without Roblox's Random.

export type Rng = {
	next: (self: Rng) -> number, -- [0, 1)
	int: (self: Rng, lo: number, hi: number) -> number, -- inclusive
	range: (self: Rng, lo: number, hi: number) -> number,
	pick: <T>(self: Rng, list: { T }) -> T,
	chance: (self: Rng, p: number) -> boolean,
	state: number,
}

local Rng = {}

local function nextValue(self: Rng): number
	local x = self.state
	x = bit32.bxor(x, bit32.lshift(x, 13))
	x = bit32.bxor(x, bit32.rshift(x, 17))
	x = bit32.bxor(x, bit32.lshift(x, 5))
	if x == 0 then
		x = 0x9E3779B9
	end
	self.state = x
	return x / 4294967296
end

function Rng.new(seed: number): Rng
	local s = bit32.band(math.floor(math.abs(seed)) * 2654435761 + 1013904223, 0xFFFFFFFF)
	if s == 0 then
		s = 0x12345678
	end
	local obj = {
		state = s,
		next = nextValue,
		int = function(self: Rng, lo: number, hi: number): number
			return lo + math.floor(nextValue(self) * (hi - lo + 1))
		end,
		range = function(self: Rng, lo: number, hi: number): number
			return lo + nextValue(self) * (hi - lo)
		end,
		pick = function<T>(self: Rng, list: { T }): T
			return list[1 + math.floor(nextValue(self) * #list)]
		end,
		chance = function(self: Rng, p: number): boolean
			return nextValue(self) < p
		end,
	}
	-- warm up
	for _ = 1, 4 do
		nextValue(obj :: any)
	end
	return obj :: any
end

return Rng
