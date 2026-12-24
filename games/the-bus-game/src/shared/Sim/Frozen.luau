--!strict
--[[ Frozen: in some storm waves one kid gets stiff with cold (docs/what-connects.md, number 2). Carry it to the heater under the
drying rack within 25 seconds. Too late: it sneezes until it gets off, and the two next to it catch it. Nobody is hurt.
A piece of Sim/Trip: H is what Trip lends it. ]]

return function(H: any): any
	local Frozen = {}

	function Frozen.new(self: any)
		self.freezeAt = nil -- studs on this leg
	end
	function Frozen.leg(self: any, l: any)
		self.freezeAt = nil
		local tune = self.tune
		if not l.wave or self.plan.trip < tune.FROZEN_FROM or not self.rng:chance(tune.FROZEN) then
			return
		end
		-- alone you cannot steer to the kids at the kerb and carry one: then it comes when the last one is in
		local w = l.wave
		local alone = H.active(self) <= 1
		local k = if alone then w.kids[#w.kids].at + 0.03 else w.from + (w.to - w.from) * (0.15 + self.rng:next() * 0.2)
		self.freezeAt = k * H.length(self)
	end
	local function freeze(self: any): boolean
		-- the quietest one, not beside the heater
		local kids = H.list(self, function(r: any)
			return not r.alien
				and not r.want
				and not r.up
				and not r.arms
				and not r.helps
				and not r.rider.costume
				and H.flat(H.seatAt(self, r.seat), self.rackAt) > 6
		end)
		if #kids == 0 then
			return false
		end
		local r = self.rng:pick(kids)
		r.frozen, r.froze = self.tune.FROZEN_TIME, self.t
		self.stats.frozen += 1
		H.want(self, r, "frozen")
		H.tell(self, "frozen", { id = r.rider.id, seconds = r.frozen })
		H.say(self, "frz_radio_" .. self.rng:int(1, 2), "radio")
		return true
	end
	local function beside(self: any, r: any): { any }
		local at = H.seatAt(self, r.seat)
		return H.list(self, function(o: any)
			return o ~= r and not o.alien and not o.up and H.flat(H.seatAt(self, o.seat), at) < 6.5
		end)
	end
	local function late(self: any, r: any)
		r.frozen = nil
		r.sneezes, r.sneezeAt = true, self.t + 6
		r.mood = math.max(0, r.mood - 0.2)
		if r.want == "frozen" then
			H.want(self, r, nil)
		end
		local caught = {}
		for _, o in beside(self, r) do
			if #caught < 2 then
				o.sneezes, o.sneezeAt = true, self.t + 6 + self.rng:next() * 6
				o.mood = math.max(0, o.mood - 0.1)
				table.insert(caught, o.rider.id)
			end
		end
		H.tell(self, "thaw", { id = r.rider.id, late = true, caught = caught })
		H.say(self, "frz_late_" .. self.rng:int(1, 4), r.rider.id)
	end
	function Frozen.step(self: any, dt: number)
		if self.phase == "road" and self.freezeAt and self.dist > self.freezeAt then
			self.freezeAt = nil
			freeze(self)
		end
		for id, r in self.riders do
			if r.frozen then
				if r.up and not r.arms then
					-- its stop is here: its mother has a blanket
					r.frozen = nil
				elseif self.phase ~= "caught" then
					local before = self.t - r.froze
					r.frozen -= dt
					if before < 3 and before + dt >= 3 then
						H.say(self, "frz_self_" .. self.rng:int(1, 3), id)
					elseif before < 8 and before + dt >= 8 and not r.arms then
						local o = beside(self, r)
						if #o > 0 then
							H.say(self, "frz_kid_" .. self.rng:int(1, 5), self.rng:pick(o).rider.id)
						end
					end
					if r.frozen <= 0 then
						late(self, r)
					end
				end
			elseif r.sneezes and not r.up and self.t > r.sneezeAt then
				r.sneezeAt = self.t + 9 + self.rng:next() * 7
				H.tell(self, "sneeze", { id = id })
			end
		end
	end
	function Frozen.use(self: any, m: any, kind: string): boolean?
		if kind ~= "heat" then
			return nil
		end
		local r = m.item == "kid" and self.riders[m.itemId]
		if not r or not r.frozen or not H.near(self, m, self.rackAt, 7) then
			H.tell(self, "no", { job = "heat" }, m.user)
			return true
		end
		m.did = self.t
		H.carry(self, m, nil)
		r.arms, r.frozen = nil, nil
		H.want(self, r, nil)
		r.mood = math.min(1, r.mood + 0.3)
		r.busy = self.t + 6
		self.stats.warmed += 1
		self.coins += self.tune.PAY.carried
		H.credit(self, m.user, "sleep", 1, "heat")
		H.tell(self, "lay", { id = r.rider.id, by = m.user, how = "heater", seat = r.seat, at = self.rackAt })
		H.tell(self, "thaw", { id = r.rider.id, by = m.user })
		H.braver(self, m, self.tune.CARRY_COURAGE, "kid")
		H.say(self, "frz_warm_" .. self.rng:int(1, 5), r.rider.id)
		return true
	end
	function Frozen.state(self: any, state: any)
		for _, s in state.riders do
			local r = self.riders[s.rider.id]
			if r then
				s.frozen, s.sneezes = r.frozen, r.sneezes
			end
		end
	end
	function Frozen.test(self: any, what: string): boolean?
		if what == "frozen" and self.phase == "road" then
			freeze(self)
			return true
		end
		return nil
	end
	return Frozen
end
