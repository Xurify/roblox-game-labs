--!strict
-- Small seeded random generator (mulberry32). The same seed gives the same house on server, client and in tests.
local Rng = {}
Rng.__index = Rng

export type Rng = typeof(setmetatable({} :: { s: number }, Rng))

function Rng.new(seed: number): Rng
	return setmetatable({ s = bit32.band(seed, 0xFFFFFFFF) }, Rng)
end

local function mul(a: number, b: number): number
	local ah, al = bit32.rshift(a, 16), bit32.band(a, 0xFFFF)
	return bit32.band(bit32.lshift(bit32.band(ah * b, 0xFFFF), 16) + al * b, 0xFFFFFFFF)
end

-- 0 <= x < 1
function Rng.next(self: Rng): number
	self.s = bit32.band(self.s + 0x6D2B79F5, 0xFFFFFFFF)
	local t = self.s
	t = mul(bit32.bxor(t, bit32.rshift(t, 15)), bit32.bor(t, 1))
	t = bit32.bxor(t, bit32.band(t + mul(bit32.bxor(t, bit32.rshift(t, 7)), bit32.bor(t, 61)), 0xFFFFFFFF))
	return bit32.bxor(t, bit32.rshift(t, 14)) / 4294967296
end

-- whole number, both ends included
function Rng.int(self: Rng, a: number, b: number): number
	return a + math.floor(self:next() * (b - a + 1))
end

function Rng.chance(self: Rng, p: number): boolean
	return self:next() < p
end

function Rng.pick<T>(self: Rng, list: { T }): T
	return list[self:int(1, #list)]
end

function Rng.shuffle<T>(self: Rng, list: { T }): { T }
	for i = #list, 2, -1 do
		local j = self:int(1, i)
		list[i], list[j] = list[j], list[i]
	end
	return list
end

return Rng
