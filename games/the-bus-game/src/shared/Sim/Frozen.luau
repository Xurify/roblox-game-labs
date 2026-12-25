--!strict
--[[ Frozen: in some storm waves one kid gets stiff with cold (docs/what-connects.md, number 2). Carry it to the heater under the
drying rack within 25 seconds. Too late: it is one block of ice, chills everybody beside it, does not get off anywhere, and if the
boss sees it that costs coins. Throw it out of the door: it slides away, thaws and walks home by itself. Nobody is paid for it.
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
		-- one steers and one stands in the door: with one or two it comes when the last kid at the kerb is in
		local w = l.wave
		local alone = #self.order <= 2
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
		r.frozen, r.iced, r.mood = 0, true, 0
		self.stats.iced = (self.stats.iced or 0) + 1
		local caught = {}
		for _, o in beside(self, r) do
			if #caught < 2 and not o.iced then
				o.sneezes, o.sneezeAt = true, self.t + 6 + self.rng:next() * 6
				o.mood = math.max(0, o.mood - 0.1)
				table.insert(caught, o.rider.id)
			end
		end
		H.tell(self, "thaw", { id = r.rider.id, late = true, caught = caught })
		if #caught > 0 then
			H.say(self, "frz_late_" .. self.rng:int(1, 4), caught[1])
		end
	end
	function Frozen.step(self: any, dt: number)
		if self.phase == "road" and self.freezeAt and self.dist > self.freezeAt then
			self.freezeAt = nil
			freeze(self)
		end
		for id, r in self.riders do
			if r.iced then
				r.up = nil
				for _, o in beside(self, r) do
					o.mood = math.max(0, o.mood - self.tune.ICE_CHILL * dt)
				end
			elseif r.frozen then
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
				H.pieces(self, "sneezed", r)
			end
		end
	end
	-- out of the door with it
	function Frozen.toss(self: any, m: any, r: any)
		m.did = self.t
		H.carry(self, m, nil)
		r.arms = nil
		H.out(self, r)
		table.insert(self.missed, r.rider.kid)
		H.tell(self, "toss", { id = r.rider.id, by = m.user, at = m.at, inside = m.inside })
	end
	function Frozen.use(self: any, m: any, kind: string): boolean?
		if kind ~= "heat" and kind ~= "toss" then
			return nil
		end
		local r = m.item == "kid" and self.riders[m.itemId]
		if kind == "toss" then
			if not r or not r.iced or m.inside and not H.near(self, m, self.bus.IN, 5) then
				H.tell(self, "no", { job = "toss" }, m.user)
				return true
			end
			Frozen.toss(self, m, r)
			return true
		end
		if not r or r.iced or not r.frozen or not H.near(self, m, self.rackAt, 7) then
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
				s.frozen, s.sneezes, s.iced = r.frozen, r.sneezes, r.iced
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
