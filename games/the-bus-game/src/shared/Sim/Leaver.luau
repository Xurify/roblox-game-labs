--!strict
--[[ Leaver: a kid who has been forgotten twice packs its bag and stands at the door (docs/wear.md, part 5). Hold its paw for two
seconds and walk it back to its seat (Sim/Paws), or give it a cocoa, and it sits down again. Nobody does: at the next stop it gets off and trudges along the curb. Steer to
the curb and go slowly, and it hops in; drive past, and it stands offended at the next stop. Nobody is ever lost.
A piece of Sim/Trip: H is what Trip lends it. ]]

return function(H: any): any
	local Leaver = {}
	local AWAY = -1 -- by nobody's paw, but not on its seat either: everything else leaves it alone

	function Leaver.new(self: any)
		self.packer = nil :: number?
		self.walker = nil :: any
	end
	-- a wish waited too long
	function Leaver.gaveUp(self: any, r: any)
		r.forgot = (r.forgot or 0) + 1
		if
			r.forgot < 2
			or self.packer
			or self.walker
			or self.plan.trip < self.tune.LEAVER_FROM
			or r.alien
			or r.rider.costume
			or r.copied
			or H.actor(self, r)
			or r.up
		then
			return
		end
		self.packer = r.rider.id
		r.arms, r.packed = AWAY, true
		self.stats.packed += 1
		H.tell(self, "packs", { id = r.rider.id, on = true })
		H.say(self, "k_wlk_d" .. self.rng:int(1, 6), r.rider.id)
	end
	local function back(self: any, r: any, how: string, by: number?)
		self.packer, self.walker = nil, nil
		r.arms, r.packed, r.forgot = nil, nil, 0
		r.busy = self.t + 6
		H.tell(self, "packs", { id = r.rider.id, on = false, how = how, by = by })
	end
	function Leaver.hold(self: any, m: any, kind: string, n: number?): { any }?
		if kind == "stay" and n and n == self.packer and self.phase ~= "caught" then
			local _ = m
			return { self.tune.STAY, self.bus.IN, 6 }
		end
		return nil
	end
	local function calmed(self: any, by: number)
		local r = self.riders[self.packer]
		r.mood = math.max(r.mood, 0.55)
		H.credit(self, by, "comfort", 1, "stay")
		back(self, r, "seat", by)
	end
	function Leaver.done(self: any, kind: string, _: number?, by: number): boolean?
		if kind == "stay" and self.packer then
			local r = self.riders[self.packer]
			calmed(self, by)
			H.paws.walkBack(self, r, by)
			return true
		end
		return nil
	end
	function Leaver.use(self: any, m: any, kind: string, n: number?): boolean?
		if kind ~= "stay" then
			return nil
		end
		if n == self.packer and n and (m.item == "cocoa" or m.item == "candy") and H.near(self, m, self.bus.IN, 6) then
			local usedCandy = m.item == "candy"
			H.carry(self, m, nil)
			calmed(self, m.user)
			if usedCandy then
				local r = self.riders[n]
				if r then
					r.hadCandy = true
				end
				H.tell(self, "candy", { id = n, by = m.user, left = self.candy, fake = false, matched = true })
			end
		else
			H.tell(self, "no", { job = "stay" }, m.user)
		end
		return true
	end
	-- the bus leaves a stop
	function Leaver.leg(self: any, l: any)
		-- the bus drove past the stop as well: then it runs after it
		if self.walker and self.riders[self.walker.id] then
			H.tell(self, "walker", { id = self.walker.id, step = "waits" })
			back(self, self.riders[self.walker.id], "door", nil)
		end
		local id = self.packer
		local r = id and self.riders[id]
		self.packer = if r then id else nil
		if not r then
			return
		end
		-- not in the wave, not on the last stretch, and only where it can be seen
		if l.wave or l.change or self.leg >= #self.plan.legs or self.leg < 2 or r.left then
			return
		end
		r.left = true
		self.packer = nil
		self.walker = { id = id, at = self.tune.WALKER_AT * H.length(self) }
		self.stats.walked += 1
		H.tell(self, "walker", { id = id, step = "off", at = self.walker.at })
		H.say(self, "k_wlk_r" .. self.rng:int(1, 3), id)
	end
	function Leaver.step(self: any)
		local w = self.walker
		if w then
			local r = self.riders[w.id]
			if not r then
				self.walker = nil
			elseif self.phase == "road" and not w.missed then
				local ahead = w.at - self.dist
				if math.abs(ahead) < 14 and self.x > 0.45 and self.speed < 26 then
					r.mood = math.max(0.35, r.mood)
					H.tell(self, "walker", { id = w.id, step = "in" })
					H.say(self, "k_wlk_b" .. self.rng:int(1, 3), w.id)
					back(self, r, "road", nil)
				elseif ahead < -14 then
					w.missed = true
					r.mood = 0
					H.tell(self, "walker", { id = w.id, step = "missed" })
				end
			elseif self.phase == "stop" or self.phase == "caught" then
				-- it was quicker than the bus, and it does not say a word
				H.tell(self, "walker", { id = w.id, step = "waits" })
				back(self, r, "door", nil)
			end
		elseif self.packer then
			local r = self.riders[self.packer]
			if not r then
				self.packer = nil
			elseif
				self.phase == "stop" and self.plan.legs[self.leg].stop.home == r.rider.home
				or self.phase == "caught"
			then
				back(self, r, "home", nil) -- it is home anyway
			end
		end
	end
	function Leaver.state(self: any, state: any)
		state.walker = self.walker and { id = self.walker.id, at = self.walker.at, missed = self.walker.missed }
		state.packer = self.packer
	end
	function Leaver.test(self: any, what: string): boolean?
		if what == "leaves" and self.packer then
			self.riders[self.packer].left = nil
			local wave = self.plan.legs[self.leg].wave
			self.plan.legs[self.leg].wave = nil
			Leaver.leg(self, self.plan.legs[self.leg])
			self.plan.legs[self.leg].wave = wave
			return true
		elseif what == "packs" then
			for _, r in H.list(self) do
				if not r.alien and not r.up and not r.arms and not r.rider.costume then
					self.plan.trip = math.max(self.plan.trip, self.tune.LEAVER_FROM)
					r.forgot, r.left = 1, nil
					Leaver.gaveUp(self, r)
					return true
				end
			end
			return true
		end
		return nil
	end
	return Leaver
end
