--!strict
-- Deterministic xorshift32 PRNG. Pure: works in Lune and in Roblox.

local Rng = {}
Rng.__index = Rng

export type Rng = typeof(setmetatable({} :: { s: number }, Rng))

function Rng.new(seed: number): Rng
	local s = math.floor(math.abs(seed)) % 4294967296
	if s == 0 then
		s = 0x9E3779B9
	end
	local self = setmetatable({ s = s }, Rng)
	-- warm up so close seeds diverge
	for _ = 1, 4 do
		self:u32()
	end
	return self
end

function Rng.u32(self: Rng): number
	local x = self.s
	x = bit32.bxor(x, bit32.lshift(x, 13))
	x = bit32.bxor(x, bit32.rshift(x, 17))
	x = bit32.bxor(x, bit32.lshift(x, 5))
	self.s = x
	return x
end

-- [0, 1)
function Rng.float(self: Rng): number
	return self:u32() / 4294967296
end

function Rng.range(self: Rng, a: number, b: number): number
	return a + (b - a) * self:float()
end

-- inclusive integer range
function Rng.int(self: Rng, a: number, b: number): number
	if b <= a then
		return a
	end
	return a + (self:u32() % (b - a + 1))
end

function Rng.chance(self: Rng, p: number): boolean
	return self:float() < p
end

-- standard normal via Box-Muller
function Rng.normal(self: Rng, mean: number, sd: number): number
	local u1 = math.max(self:float(), 1e-9)
	local u2 = self:float()
	return mean + sd * math.sqrt(-2 * math.log(u1)) * math.cos(2 * math.pi * u2)
end

function Rng.pick<T>(self: Rng, list: { T }): T
	return list[self:int(1, #list)]
end

-- weights: array of numbers; returns index
function Rng.weighted(self: Rng, weights: { number }): number
	local total = 0
	for _, w in weights do
		total += w
	end
	local r = self:float() * total
	for i, w in weights do
		r -= w
		if r < 0 then
			return i
		end
	end
	return #weights
end

-- Hash helper for seeding from strings/ints (polynomial, exact in doubles).
function Rng.hash(...: any): number
	local h = 5381
	for _, v in { ... } do
		local s = tostring(v)
		for i = 1, #s do
			h = (h * 33 + string.byte(s, i)) % 4294967291
		end
		h = (h * 33 + 7) % 4294967291
	end
	return h
end

return Rng
