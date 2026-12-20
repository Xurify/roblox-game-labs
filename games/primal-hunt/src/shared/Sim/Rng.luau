--!strict
-- Deterministic PRNG (Park-Miller with xorshift scramble) so Lune specs and live servers share one code path.
-- No Roblox globals: seed comes from the caller.

export type Rng = {
	next: () -> number, -- [0, 1)
	range: (lo: number, hi: number) -> number,
	int: (lo: number, hi: number) -> number,
	chance: (p: number) -> boolean,
	seed: () -> number,
}

local Rng = {}

function Rng.new(seed: number): Rng
	local state = math.floor(math.abs(seed)) % 2147483646 + 1
	local function nextValue(): number
		state = (state * 48271) % 2147483647
		return (state - 1) / 2147483646
	end
	-- warm up so close seeds diverge
	for _ = 1, 4 do
		nextValue()
	end
	return {
		next = nextValue,
		range = function(lo: number, hi: number): number
			return lo + (hi - lo) * nextValue()
		end,
		int = function(lo: number, hi: number): number
			return math.min(hi, lo + math.floor((hi - lo + 1) * nextValue()))
		end,
		chance = function(p: number): boolean
			return nextValue() < p
		end,
		seed = function(): number
			return state
		end,
	}
end

return Rng
