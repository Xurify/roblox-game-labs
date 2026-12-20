--!strict
-- Deterministic Park-Miller PRNG. Sim code never touches Roblox's Random or math.random,
-- so the same seed gives the same voyage in Lune and in the server.

export type Rng = {
	float: () -> number,
	range: (lo: number, hi: number) -> number,
	int: (lo: number, hi: number) -> number,
	chance: (p: number) -> boolean,
	weighted: (weights: { number }) -> number,
}

local Rng = {}

local MOD = 2147483647

function Rng.new(seed: number): Rng
	local state = math.floor(math.abs(seed)) % MOD
	if state == 0 then
		state = 1234567
	end
	local function float(): number
		state = (state * 48271) % MOD
		return (state - 1) / (MOD - 1)
	end
	local function range(lo: number, hi: number): number
		return lo + (hi - lo) * float()
	end
	local function int(lo: number, hi: number): number
		return math.min(hi, lo + math.floor(float() * (hi - lo + 1)))
	end
	local function chance(p: number): boolean
		return float() < p
	end
	local function weighted(weights: { number }): number
		local total = 0
		for _, w in weights do
			total += w
		end
		local roll = float() * total
		for i, w in weights do
			roll -= w
			if roll < 0 then
				return i
			end
		end
		return #weights
	end
	-- warm up so close seeds diverge
	for _ = 1, 3 do
		float()
	end
	return { float = float, range = range, int = int, chance = chance, weighted = weighted }
end

-- Mix several integers into one seed (for per-window merchant stock etc.).
function Rng.hash(a: number, b: number?, c: number?): number
	local h = 2166136261
	for _, v in { a, b or 0, c or 0 } do
		h = (h * 16777619 + math.floor(v) + 97) % 4294967291
	end
	return h % MOD
end

return Rng
