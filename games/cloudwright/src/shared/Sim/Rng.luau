--!strict
-- Deterministic Lehmer RNG (48271 mod 2^31-1). Seeds come from the caller.

export type Rng = { seed: number }

local Rng = {}

local M = 2147483647

function Rng.new(seed: number): Rng
	local s = math.floor(math.abs(seed)) % (M - 1) + 1
	return { seed = s }
end

-- Uniform in [0, 1).
function Rng.next(r: Rng): number
	r.seed = (r.seed * 48271) % M
	return (r.seed - 1) / (M - 1)
end

function Rng.int(r: Rng, lo: number, hi: number): number
	return lo + math.floor(Rng.next(r) * (hi - lo + 1))
end

function Rng.range(r: Rng, lo: number, hi: number): number
	return lo + (hi - lo) * Rng.next(r)
end

function Rng.pick<T>(r: Rng, list: { T }): T
	return list[Rng.int(r, 1, #list)]
end

-- Mixes integers into one seed (used for merchant slots and weekly charters).
function Rng.hash(a: number, b: number?): number
	local h = (math.floor(a) * 2654435761 + (b or 0) * 40503 + 12345) % M
	if h <= 0 then
		h += M - 1
	end
	return h
end

return Rng
