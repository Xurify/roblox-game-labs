--!strict
--[[ Thief: the kid in the costume (docs/wear.md, part 3). It has an honest card, takes one thing on the road, and walks off with
it slowly at its own stop. Hold out a paw before that and it gives it back. A piece of Sim/Trip: H is what Trip lends it.
Messages and functions: docs/contract.md, "Part B, as built". ]]

return function(H: any): any
	local Thief = {}

	-- what may be taken now, and which one of it. Never the last thing a rule needs, never more than three at the same time
	local LOOT = {
		lamp = function(self: any): (number?, any)
			local on = {}
			for n, lit in self.lamps do
				if lit then
					table.insert(on, n)
				end
			end
			if #on < 4 then
				return nil
			end
			local n = self.rng:pick(on)
			return n, self.bus.LAMPS[n]
		end,
		extinguisher = function(self: any): (number?, any)
			for i, th in self.things do
				if th.id <= 102 and #self.things > 1 then
					for _, m in self.members do
						if m.itemId == th.id and m.item == "extinguisher" then
							return nil
						end
					end
					local other = self.things[if i == 1 then 2 else 1]
					if other and other.id <= 102 then
						return th.id - 100, self.bus.THINGS[th.spot]
					end
				end
			end
			return nil
		end,
		mug = function(self: any): (number?, any)
			for n = 1, 2 do
				if self.gone["mug1"] or self.gone["mug2"] then
					return nil
				end
				if self.mugs[n] == 0 and not self.filling[n] then
					return n, self.bus.MUGS[n]
				end
			end
			return nil
		end,
		blankets = function(self: any): (number?, any)
			local k = self.rack
			if not k or k.dry < 2 or k.most < 3 then
				return nil
			end
			return k.dry // 2, self.bus.BLANKETS.Position
		end,
	} :: { [string]: (any) -> (number?, any) }
	local SMALL = { "can", "thermos", "bread", "bell", "spare" }

	local function pick(self: any, first: string?): (string?, number?, any)
		if #self.missing >= 3 then
			return nil
		end
		local order = { "lamp", "extinguisher", "mug", "blankets" }
		self.rng:shuffle(order)
		if first then
			table.insert(order, 1, first)
		end
		for _, what in order do
			local f = LOOT[what]
			if f then
				local n, at = f(self)
				if n then
					return what, n, at
				end
			end
		end
		for _, what in SMALL do
			if (self.small[what] or 0) > 0 then
				return what, nil, self.bus.BLANKETS.Position
			end
		end
		return nil
	end

	-- it is not in its place any more, or it is back
	local function put(self: any, what: string, n: number?, away: boolean)
		if what == "lamp" and n then
			self.gone["lamp" .. n] = away or nil
			self.lamps[n] = not away
			H.tell(self, "lamp", { n = n, on = not away, why = "taken" })
		elseif what == "extinguisher" and n then
			if away then
				for i, th in self.things do
					if th.id == 100 + n then
						table.remove(self.things, i)
						break
					end
				end
			else
				table.insert(self.things, n, { id = 100 + n, kind = "extinguisher", spot = n })
			end
		elseif what == "mug" and n then
			self.gone["mug" .. n] = away or nil
			self.mugs[n], self.filling[n] = 0, false
			H.tell(self, "mug", { n = n, full = 0 })
		elseif what == "blankets" and n and self.rack then
			self.rack.dry = math.max(0, self.rack.dry + (if away then -n else n))
			self.rack.most += if away then -n else n
			H.rackTold(self)
		elseif self.small[what] or not away then
			self.small[what] = math.max(0, (self.small[what] or 0) + (if away then -1 else 1))
		end
		if away then
			return
		end
		for i, x in self.missing do
			if x.what == what and x.n == n then
				table.remove(self.missing, i)
				break
			end
		end
	end

	-- the run remembers what is missing: a new trip begins without it
	function Thief.new(self: any, secret: any, env: any)
		self.thief = secret.thief
		self.missing = {}
		for _, x in env.missing or {} do
			put(self, x.what, x.n, true)
			table.insert(self.missing, { what = x.what, n = x.n })
		end
		self.out = {}
	end

	local function where(self: any, r: any): any
		if r.leaves then
			local way = self.bus.way(r.seat)
			return H.along(way, #way, 1, 1 - math.clamp((r.leaves - self.t) / self.tune.SNEAK, 0, 1))
		end
		return self.bus.SEATS[r.seat].at.Position
	end

	local function takes(self: any, r: any, first: string?): boolean
		local what, n, at = pick(self, first)
		if not what then
			return false
		end
		r.bag, r.bagN, r.busy = what, n, self.t + 5
		put(self, what, n, true)
		table.insert(self.missing, { what = what, n = n, id = r.rider.id })
		self.stats.taken += 1
		H.tell(self, "take", { id = r.rider.id, what = what, n = n, at = at })
		return true
	end

	function Thief.step(self: any)
		-- Marge has seen the costume before you do: the first one is a bed sheet
		if self.soonDone and not self.costumeSaid then
			for _, w in self.plan.legs[self.leg].stop.waiting or {} do
				if w.rider.costume then
					self.costumeSaid = true
					H.say(
						self,
						if self.plan.trip == self.tune.THIEF_FROM then "rad_costume_seen" else "rad_costume_late",
						"radio"
					)
				end
			end
		end
		local th = self.thief
		if not th or self.phase ~= "road" then
			return
		end
		local r = self.riders[th.rider]
		if not r or r.bag or r.up or th.done or not th.what then
			return
		end
		local left = (H.length(self) - self.dist) / math.max(self.speed, 25)
		local stop = self.plan.legs[self.leg].stop
		local last = H.getsOff(r, stop)
		if
			self.t > r.busy + 1
			and self.t > self.since + (if last then 5 else 7)
			and left > 10
			and not self.danger
			and not self.waving
			and not H.chase(self)
			and self.troubleDone
			and (last or self.leg >= th.leg)
		then
			th.done = takes(self, r, th.what)
		end
	end

	-- at its stop it walks to the door slowly, and the bag bumps against every bench
	function Thief.letOff(self: any, r: any): boolean?
		if not r.rider.costume or not r.bag then
			return nil
		end
		if not r.leaves then
			r.leaves = self.t + self.tune.SNEAK
			H.tell(self, "sneak", { id = r.rider.id, seconds = self.tune.SNEAK })
			return true
		end
		if self.t < r.leaves and not self.hornAt then
			return true
		end
		-- out of the door: gone until the run ends
		for _, x in self.missing do
			if x.id == r.rider.id then
				x.id = nil
			end
		end
		H.say(self, "k_cos_0" .. self.rng:int(5, 6), r.rider.id)
		H.tell(self, "lost", { what = r.bag, n = r.bagN })
		self.stats.lost += 1
		self.missAt = self.t + 5
		return nil
	end

	function Thief.use(self: any, m: any, kind: string, n: number?): boolean?
		if kind ~= "bag" or not n then
			return nil
		end
		local r = self.riders[n]
		if not r or not r.rider.costume or not H.near(self, m, where(self, r), 6) then
			H.tell(self, "no", { job = "bag" }, m.user)
			return true
		end
		if self.t < (r.asked or 0) then
			return true
		end
		r.asked = self.t + 4
		m.did = self.t
		if r.bag then
			local what, k = r.bag, r.bagN
			r.bag, r.bagN = nil, nil
			put(self, what, k, false)
			r.leaves = nil
			self.stats.gaveBack += 1
			H.credit(self, m.user, "catcher", 1, "bag")
			H.braver(self, m, self.tune.BOX_COURAGE, "box")
			H.tell(self, "back", { id = n, what = what, n = k, by = m.user })
			H.say(self, "k_cos_0" .. self.rng:int(3, 4), n)
		else
			-- only sweets. It is hurt, like a kid that somebody grabbed by mistake
			r.mood = math.max(0, r.mood - 0.3)
			H.tell(self, "empty", { id = n, by = m.user })
			H.say(self, "k_cos_0" .. self.rng:int(7, 8), n)
		end
		return true
	end

	function Thief.late(self: any)
		if self.missAt and self.t > self.missAt then
			self.missAt = nil
			H.say(self, "rad_item_miss", "radio")
		end
	end

	function Thief.test(self: any, what: string, value: any): boolean?
		if what ~= "steal" then
			return nil
		end
		-- whoever wears a costume takes something now; nobody does: somebody puts one on
		local best
		for _, r in H.list(self) do
			if not r.alien and not r.up and not r.bag and (r.rider.costume or not best) then
				best = r
			end
		end
		if best then
			best.rider.costume = best.rider.costume or "ghost"
			self.thief = { rider = best.rider.id, leg = self.leg, what = value or "lamp", done = true }
			best.want = nil
			takes(self, best, value)
		end
		return true
	end

	return Thief
end
