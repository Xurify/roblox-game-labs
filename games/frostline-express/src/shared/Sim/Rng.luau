--!strict
-- Deterministic PRNG (xorshift-style LCG mix) so Lune specs and the server share
-- reproducible randomness. No Roblox globals.

export type Rng = {
	float: () -> number,
	int: (lo: number, hi: number) -> number,
	chance: (p: number) -> boolean,
	seed: number,
}

local Rng = {}

function Rng.new(seed: number): Rng
	local s = math.floor(seed) % 2147483647
	if s <= 0 then
		s += 2147483646
	end
	local function float(): number
		-- Park-Miller minimal standard generator.
		s = (s * 48271) % 2147483647
		return (s - 1) / 2147483646
	end
	local function int(lo: number, hi: number): number
		return lo + math.floor(float() * (hi - lo + 1))
	end
	local function chance(p: number): boolean
		return float() < p
	end
	return { float = float, int = int, chance = chance, seed = seed }
end

function Rng.shuffle<T>(rng: Rng, list: { T }): { T }
	for i = #list, 2, -1 do
		local j = rng.int(1, i)
		list[i], list[j] = list[j], list[i]
	end
	return list
end

return Rng
