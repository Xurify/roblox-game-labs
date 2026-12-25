--!strict
--[[ Tells: what gives a fake away while it sits there as a kid (the owner, 2026-12-25). On the first five trips one plain sign, a feeler
that comes up out of its cap; on the next five two small ones in turn, a flap of paper that hangs from its cheek, and a tail; from trip 11 on nothing
but how it behaves. A kid never shows any of them. Everybody inside can see every sign, so it goes to everybody.
A piece of Sim/Trip: H is what Trip lends it. ]]
local Rng = require("./Rng")
local Town = require("../Town")
local Tune = require("./Tune")

-- which signs a trip has
local function of(trip: number): { any }
	for _, stage in Tune.TELLS do
		if trip <= stage.till then
			return stage.signs
		end
	end
	return {}
end
-- Some kinds are honest on their first trips, so that everybody can learn what is normal for them: the fish, whose bowl sinks
-- (and whoever lives with them: Lana, a hare with a bowl)
local function mayBeFake(kind: string, trip: number, home: string?): boolean
	local h = home and Town.HOMES[home]
	return trip >= math.max(Tune.FAKES_FROM[kind] or 1, if h and h.wet then Tune.FAKES_FROM[h.kind] or 1 else 1)
end

local function piece(H: any): any
	local Tells = {}

	function Tells.new(self: any)
		self.tellRng = Rng.new(self.plan.seed * 7 + self.plan.trip * 401) -- of its own: everything else stays as it was
	end
	local function slip(self: any, a: any, signs: { any })
		a.slips = (a.slips or 0) + 1
		local sign = signs[(a.slips - 1) % #signs + 1]
		a.slipAt = self.t + sign.every * (0.8 + self.tellRng:next() * 0.4)
		H.tell(self, "slip", { id = a.id, sign = sign.id, seconds = sign.seconds })
	end
	function Tells.step(self: any)
		local signs = of(self.plan.trip)
		if #signs == 0 or self.phase ~= "road" then
			return
		end
		for _, a in self.aliens do
			local r = self.riders[a.id]
			if a.mode ~= "kid" or not r or self.t < r.busy or r.up then
				a.slipAt = nil
			elseif not a.slipAt then
				a.slipAt = self.t + self.tune.TELL_FIRST
			elseif self.t > a.slipAt then
				slip(self, a, signs)
			end
		end
	end
	function Tells.test(self: any, what: string, value: any): boolean?
		if what ~= "slip" then
			return nil
		end
		for _, a in self.aliens do
			if a.mode == "kid" and self.riders[a.id] then
				slip(self, a, { { id = value, every = 20, seconds = 4 } })
				return true
			end
		end
		return false
	end
	return Tells
end

return { of = of, mayBeFake = mayBeFake, piece = piece }
