--!strict
--[[ Petrol: the needle and the gas stations (docs/wear.md, part 2). From trip 4 every trip passes two. Steer right and the bus turns
in, stay left and you pass. The nozzle fills by itself; who forgets it stands in a puddle. A kid may need the little house.
The bus stands in the phase "trouble" with the work "petrol", so everything that is true there is true here.
A piece of Sim/Trip: H is what Trip lends it. ]]

return function(H: any): any
	local Petrol = {}

	function Petrol.new(self: any, _: any, env: any)
		local tune = self.tune
		local trip = self.plan.trip
		self.fuel = if trip < tune.FUEL_FROM
			then 100
			else (env.fuel or (if trip == tune.FUEL_FROM then tune.FUEL_FIRST else tune.FUEL_LATER))
		self.fuelTold = math.floor(self.fuel)
		self.stations = {}
		local all = 0
		for i, l in self.plan.legs do
			all += H.length(self, i)
			local _ = l
		end
		self.thirst = if trip < tune.FUEL_FROM then 0 else tune.FUEL_TRIP / math.max(all, 1)
		if trip >= tune.FUEL_FROM and not self.plan.sunny then
			local fit, home = {}, 1
			for i, l in self.plan.legs do
				if l.stop.kind == "home" and home == 1 then
					home = i
				end
				if i > 1 and i < #self.plan.legs and not l.wave and not l.change and l.seconds >= tune.SHORT then
					table.insert(fit, i)
				end
			end
			-- one after the first home, one on the last stretch
			for _, i in fit do
				if i > home then
					self.stations[i] = tune.STATION_AT
					break
				end
			end
			if #fit > 0 then
				self.stations[fit[#fit]] = tune.STATION_AT
			end
		end
	end
	function Petrol.leg(self: any)
		self.station, self.steered = nil, 0
	end
	local function toilet(self: any): any
		for _, r in self.riders do
			if r.want == "toilet" then
				return r
			end
		end
		return nil
	end
	local function told(self: any, on: boolean?)
		if self.hushed and on == nil then
			return -- the red lamp and the word about it come afterwards
		end
		local k = math.floor(self.fuel + 0.5)
		if k ~= self.fuelTold or on ~= nil then
			if k < self.tune.FUEL_LOW and self.fuelTold >= self.tune.FUEL_LOW then
				H.say(self, "rad_fuel_low", "radio")
			end
			self.fuelTold = k
			H.tell(self, "fuel", { k = k, on = self.work ~= nil and self.work.flow == true })
		end
	end
	local function goesBack(self: any, id: any, r: any)
		r.loo = nil
		r.busy = self.t + 3
		H.tell(self, "loo", { id = id, back = true })
	end
	-- turned in: the bus stands beside the pump
	local function stand(self: any)
		self.station.step = "in"
		H.tell(self, "station", { step = "in", leg = self.leg, at = self.station.at })
		if self.danger then
			-- like at a stop: it does not come along
			H.tell(self, "danger", { id = self.danger.id, step = "gone" })
			self.danger, self.dangerDone = nil, true
		end
		H.stand(self, "petrol")
		local r = toilet(self)
		if r and not r.arms then
			H.want(self, r, nil)
			r.loo = self.t + self.tune.LOO
			H.tell(self, "loo", { id = r.rider.id, seconds = self.tune.LOO })
		end
	end
	local function road(self: any, dt: number)
		self.fuel = math.max(0, self.fuel - self.thirst * self.speed * dt)
		told(self)
		local k = self.stations[self.leg]
		if not k then
			return
		end
		local at = k * H.length(self)
		local ahead = at - self.dist
		if not self.station then
			local trouble = self.plan.legs[self.leg].trouble and not self.troubleDone
			-- a danger hides the sign, but not from a crew that would run dry on the next trip
			local free = not self.danger or self.fuel < self.tune.FUEL_TRIP
			if ahead < self.tune.STATION_SIGN * self.bus.DRIVE and ahead > 90 and free and not trouble then
				self.station = { step = "sign", at = at }
				H.tell(self, "station", { step = "sign", leg = self.leg, at = at })
				H.say(self, "rad_fuel_ahead", "radio")
				if self.rng:chance(self.tune.TOILET) then
					local kids = H.list(self, function(r: any)
						return not r.alien and not r.want and not r.up and not r.arms and not r.rider.costume
					end)
					if #kids > 0 then
						H.want(self, self.rng:pick(kids), "toilet")
					end
				end
			end
			return
		end
		if self.station.step ~= "sign" then
			return
		end
		if ahead < 4 * self.bus.DRIVE and self.x > 0.5 then
			self.steered += dt
		end
		if ahead <= 0 then
			local alone = not self.driver and self.fuel < self.tune.FUEL_LOW
			if self.steered >= 1 or alone or self.fuel <= 0 then
				stand(self)
			else
				self.station.step = "passed"
				H.tell(self, "station", { step = "passed", leg = self.leg, at = at })
				local r = toilet(self)
				if r then
					H.want(self, r, nil, nil, true)
					r.mood = math.max(0, r.mood + self.tune.GIVE_UP)
				end
			end
		end
	end
	local function filling(self: any, dt: number)
		local job = self.work
		-- the only bright, dry place on the road
		for _, m in self.members do
			if not m.curled then
				m.courage = math.min(m.top, m.courage + self.tune.ROOF_COURAGE * dt)
			end
		end
		if job.flow then
			job.k = math.min(1, job.k + dt / self.tune.FILL)
			self.fuel = job.from + (100 - job.from) * job.k
			told(self)
			if job.k >= 1 then
				job.over = (job.over or 0) + dt
				if job.over > self.tune.SPILL_AFTER then
					-- forgotten: a puddle of all colours, and the hose falls out by itself
					self.stats.spilled += 1
					H.setLead(self, -3, "spill")
					H.tell(self, "station", { step = "spill", leg = self.leg, at = self.station.at })
					job.flow, job.done = false, 1
					told(self, false)
				end
			end
		end
		for id, r in self.riders do
			if r.loo and self.t > r.loo then
				goesBack(self, id, r)
			end
		end
	end
	function Petrol.step(self: any, dt: number)
		if self.phase == "road" and self.plan.trip >= self.tune.FUEL_FROM then
			road(self, dt)
		elseif self.phase == "trouble" and self.work and self.work.id == "petrol" then
			filling(self, dt)
		else
			for id, r in self.riders do
				if r.loo then
					goesBack(self, id, r) -- the horn: it runs
				end
			end
		end
	end
	-- the bus does not leave without the kid from the little house
	function Petrol.waits(self: any): boolean?
		if self.work and self.work.id == "petrol" and not self.hornAt then
			for _, r in self.riders do
				if r.loo then
					return true
				end
			end
		end
		return nil
	end
	function Petrol.top(self: any): number?
		return if self.fuel <= 0 then self.bus.SLOW else nil
	end
	function Petrol.use(self: any, m: any, kind: string, n: number?): boolean?
		if kind ~= "nozzle" and kind ~= "knock" then
			return nil
		end
		local job = self.phase == "trouble" and self.work
		local ok = false
		if job and job.id == "petrol" and kind == "nozzle" and H.near(self, m, self.bus.PETROL, 9) then
			if job.flow then
				job.flow, job.done = false, 1
				H.credit(self, m.user, "fixer", 1, "petrol")
				ok = true
			elseif job.done < 1 then
				job.flow, job.k, job.from = true, 0, self.fuel
				H.credit(self, m.user, "fixer", 1, "petrol")
				ok = true
			end
			if ok then
				m.did = self.t
				told(self, true)
			end
		elseif job and job.id == "petrol" and kind == "knock" and n and H.near(self, m, self.bus.LOO, 9) then
			local r = self.riders[n]
			if r and r.loo and not r.knocked then
				r.knocked, ok = true, true
				r.loo = math.max(self.t + 1, r.loo - 4)
				H.tell(self, "loo", { id = n, knock = true, by = m.user })
			end
		end
		if not ok then
			H.tell(self, "no", { job = kind }, m.user)
		end
		return true
	end
	function Petrol.state(self: any, state: any)
		state.fuel = self.fuel
		state.station = self.station and { step = self.station.step, at = self.station.at }
	end
	function Petrol.test(self: any, what: string, value: any): boolean?
		if what == "fuel" then
			self.fuel = value
			self.thirst = self.tune.FUEL_TRIP / 6000
			told(self, false)
			return true
		elseif what == "station" and self.phase == "road" then
			self.plan.trip = math.max(self.plan.trip, self.tune.FUEL_FROM)
			local k = (self.dist + 300) / H.length(self)
			if k < 0.95 then
				self.stations[self.leg], self.station = k, nil
			end
			return true
		end
		return nil
	end
	return Petrol
end
