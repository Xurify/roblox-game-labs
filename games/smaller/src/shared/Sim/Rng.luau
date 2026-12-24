--!strict
-- Small seeded random numbers: the same seed gives the same evening on the server, in the tests and in the simulation.
local Rng = {}
Rng.__index = Rng
export type Rng = typeof(setmetatable({} :: { s: number }, Rng))

function Rng.new(seed: number): Rng
	return setmetatable({ s = (seed * 48271 + 11) % 2147483647 }, Rng)
end
function Rng.next(self: Rng): number
	self.s = (self.s * 48271 + 11) % 2147483647
	return self.s / 2147483647
end
function Rng.range(self: Rng, a: number, b: number): number
	return a + (b - a) * self:next()
end
function Rng.int(self: Rng, a: number, b: number): number
	return math.min(b, a + math.floor((b - a + 1) * self:next()))
end
return Rng
