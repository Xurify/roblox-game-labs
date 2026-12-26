--!strict
--[[ Ail: a kid that shivers does not always tell you why (the owner, 2026-12-25). It is cold: a blue nose, and you see its breath. Or it
is sick: two red cheeks, no breath, a paw on its belly, a cough. Over both hangs the same sign. The blanket helps the first, a spoon
from the medicine box the second. The wrong one makes it worse for a few seconds, and after that the right one still helps.
A piece of Sim/Trip: H is what Trip lends it. ]]

return function(H: any): any
	local Ail = {}
	local HELPS = { cold = "blanket", sick = "medicine" }
	-- half of them say what it is, the other half only that they shiver, which is true for both
	local SAYS = { cold = { "k_cold_02", "k_cold_05", "k_cold_06" }, sick = { "k_sick_04", "k_sick_05" } }

	local function on(self: any): boolean
		return self.plan.trip >= self.tune.AIL_FROM
	end
	-- a kid is about to be cold: or is it sick? open = there is a draught in its row, then it is cold for sure
	function Ail.ails(self: any, what: string, open: boolean): string?
		return if on(self) and what == "cold" and not open and self.rng:chance(self.tune.SICK) then "sick" else nil
	end
	function Ail.words(self: any, what: string): string?
		if not on(self) or not SAYS[what] then
			return nil
		end
		return if self.rng:chance(0.5) then "k_cold_08" else self.rng:pick(SAYS[what])
	end
	local function worse(self: any, r: any, item: string, by: number)
		local tune = self.tune
		r.worse = self.t + tune.WORSE
		r.mood = math.max(0, r.mood - tune.WORSE_MOOD)
		-- nobody loses a kid over one wrong guess: there is always time for the right one
		r.since = math.max(r.since, r.worse + tune.WORSE_LEFT - tune.WAIT)
		self.stats.worse = (self.stats.worse or 0) + 1
		H.tell(self, "ail", { id = r.rider.id, item = item, by = by, seconds = tune.WORSE })
	end
	function Ail.use(self: any, m: any, kind: string, n: number?): boolean?
		local function no()
			H.tell(self, "no", { job = if n then kind .. ":" .. n else kind }, m.user)
			return true
		end
		if kind == "medicine" then
			if not on(self) or m.item == "alien" or not H.near(self, m, self.bus.MEDICINE.Position, 5) then
				return no()
			end
			local had = m.item
			H.drop(self, m)
			if had ~= "medicine" then
				H.carry(self, m, "medicine")
			end
			return true
		end
		local r = kind == "kid" and n and self.riders[n]
		local item = m.item
		if not r then
			return nil
		end
		local waits = self.t < (r.worse or 0) and HELPS[r.want] ~= nil
		if not (item == "medicine" or item == "blanket" and not r.alien and (r.want == "sick" or waits)) then
			return nil
		end
		if not HELPS[r.want] or not H.near(self, m, H.seatAt(self, r.seat), 5) or waits then
			return no() -- it needs nothing, or it still shakes its head
		end
		m.did = self.t
		if r.alien then
			r.alien.known = true
			H.carry(self, m, nil)
			H.tell(self, "odd", { id = n, item = item, by = m.user })
			H.want(self, r, nil)
		elseif HELPS[r.want] == item then
			H.carry(self, m, nil)
			H.tell(self, "care", { id = n, item = item, by = m.user })
			H.credit(self, m.user, "comfort", 1, "medicine")
			r.mood = math.min(1, r.mood + self.tune.CARE)
			H.want(self, r, nil)
			H.cared(self, r)
		else
			-- the blanket stays in your paws, the spoon is licked
			if item == "medicine" then
				H.carry(self, m, nil)
			end
			worse(self, r, item, m.user)
		end
		return true
	end
	function Ail.step(self: any, dt: number)
		for _, r in self.riders do
			if r.worse and self.t < r.worse then
				r.since += dt
			end
		end
	end
	function Ail.test(self: any, what: string, value: any): boolean?
		if what ~= "ail" then
			return nil
		end
		self.plan.trip = math.max(self.plan.trip, self.tune.AIL_FROM)
		for _, r in H.list(self) do
			if not r.want and not r.alien and not r.up and not r.arms then
				H.want(self, r, value)
				H.say(self, "k_cold_08", r.rider.id)
				return true
			end
		end
		return false
	end
	return Ail
end
