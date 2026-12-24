--!strict
--[[ Calls: these are private school kids, and a ride has to be near perfect (the owner, 24 December). What bothers a kid and is not
made up for, it tells at its front door. The parents call the school, and some seconds later Marge passes it on: one call for each
stop, however many kids complained there. The calls stay on the crew's record from trip to trip (Run). At WARN the boss takes a
fine, at FIRED it is over. A trip without a call takes one off again.
A candy from the jar makes a kid forget one thing at once; cocoa, blanket and comfort do it, too. A piece of Sim/Trip. ]]
return function(H: any): any
	local Calls = {}
	-- a wish that nobody answered: what the kid says at home
	local WISH = { cold = "cold", hot = "hot", scared = "scared", fight = "fight" }

	local function show(self: any, r: any)
		H.tell(self, "gripe", { id = r.rider.id, list = table.clone(r.gripes or {}) })
	end
	local function gripe(self: any, r: any, what: string)
		if r.alien or r.up or r.rider.costume then
			return
		end
		r.gripes = r.gripes or {}
		if #r.gripes >= self.tune.GRIPES_MOST or table.find(r.gripes, what) then
			return
		end
		table.insert(r.gripes, what)
		show(self, r)
	end
	local function forgive(self: any, r: any): boolean
		if not r.gripes or #r.gripes == 0 then
			return false
		end
		table.remove(r.gripes, 1)
		r.bothered = nil
		show(self, r)
		return true
	end

	function Calls.new(self: any, _: any, env: any)
		self.calls = env.calls or 0
		self.called = 0 -- on this trip
		self.candy = if self.parts.candy then self.tune.CANDY_BIG else self.tune.CANDY
		self.upset, self.upsetAt = {}, nil
		self.botherAt = 0
	end
	function Calls.gaveUp(self: any, r: any, what: string?)
		gripe(self, r, (WISH :: any)[what or ""] or "ignored")
	end
	function Calls.cared(self: any, r: any)
		forgive(self, r)
	end

	-- what a kid has to sit through: longer than BOTHERS seconds, and it remembers it
	local function around(self: any, r: any): string?
		local at = H.seatAt(self, r.seat)
		if self:dark(at) then
			return "dark"
		end
		for _, m in self.mess do
			if H.flat(m.at, at) < 4 then
				return "mess"
			end
		end
		local row = self.bus.SEATS[r.seat].row
		for n, w in self.windows do
			if
				w.open
				and r.want ~= "hot"
				and self.bus.WINDOWS[n].row == row
				and not (w.air and self.t - w.air < self.tune.AIR)
			then
				return "cold"
			end
		end
		return nil
	end

	local function call(self: any)
		local list = self.upset
		self.upset, self.upsetAt = {}, nil
		self.calls += 1
		self.called += 1
		local first = list[1]
		H.tell(self, "call", { n = self.calls, what = first.what, home = first.home })
		H.say(self, "rad_call_" .. first.what .. "_" .. self.rng:int(1, 2), "radio")
		local more = if self.calls == self.tune.CALLS_WARN
			then "warn"
			elseif self.calls == self.tune.CALLS_FIRED - 1 then "last"
			elseif self.calls >= self.tune.CALLS_FIRED then "fired"
			else nil
		if more then
			self.verdict, self.verdictAt = more, self.t + 5
		end
	end
	function Calls.step(self: any, _: number)
		if self.over then
			return
		end
		if self.verdictAt and self.t > self.verdictAt then
			local what = self.verdict
			self.verdict, self.verdictAt = nil, nil
			H.say(self, "rad_call_" .. what, "radio")
			if what == "warn" then
				local fine = math.min(self.coins, self.tune.CALLS_FINE)
				self.coins -= fine
				H.tell(self, "fine", { coins = fine })
			elseif what == "fired" then
				self:finish("fired")
				return
			end
		end
		-- the phone rings when the bus is on its way again, and never into a danger
		if
			self.upsetAt
			and self.t > self.upsetAt
			and self.phase == "road"
			and not self.danger
			and not self.waving
			and not H.chase(self)
		then
			call(self)
		end
		if self.t < self.botherAt then
			return
		end
		self.botherAt = self.t + 1
		if self.phase ~= "road" or self.waving then
			return
		end
		for _, r in self.riders do
			if r.alien or r.arms or r.frozen or self.t < r.busy then
				continue
			end
			local what = around(self, r)
			if what then
				r.bothered = (r.bothered or 0) + 1
				if r.bothered > self.tune.BOTHERS then
					r.bothered = 0
					gripe(self, r, what)
				end
			else
				r.bothered = nil
			end
		end
	end

	function Calls.use(self: any, m: any, kind: string, n: number?): boolean?
		if kind ~= "candy" then
			return nil
		end
		local r = n and self.riders[n]
		if
			not r
			or self.candy < 1
			or r.sweet
			or not r.gripes
			or #r.gripes == 0
			or not (r.up or H.near(self, m, H.seatAt(self, r.seat), 5))
		then
			H.tell(self, "no", { job = "candy:" .. tostring(n) }, m.user)
			return true
		end
		self.candy -= 1
		r.sweet = true
		m.did = self.t
		r.mood = math.min(1, r.mood + 0.15)
		forgive(self, r)
		if self.driver and self.driver ~= m.user and self.phase == "road" and self.speed > 20 then
			H.duo(self, "candy_calm")
		end
		H.credit(self, m.user, "comfort", 1, "candy")
		H.tell(self, "candy", { id = n, by = m.user, left = self.candy })
		return true
	end

	-- at its own front door
	function Calls.homeward(self: any, r: any, home: string)
		local what = r.gripes and r.gripes[1]
		if not what then
			return
		end
		table.insert(self.upset, { what = what, home = home })
		self.upsetAt = self.t + self.tune.CALLS_AFTER
		self.stats.complaints = (self.stats.complaints or 0) + 1
		H.tell(self, "complain", { id = r.rider.id, home = home, what = what })
	end
	-- true: the trip does not end in the workshop
	function Calls.arrive(self: any): boolean?
		if #self.upset > 0 then
			call(self)
		end
		if self.verdict == "fired" then
			H.say(self, "rad_call_fired", "radio")
			self:finish("fired")
			return true
		elseif self.verdict == "warn" then
			local fine = math.min(self.coins, self.tune.CALLS_FINE)
			self.coins -= fine
			H.tell(self, "fine", { coins = fine })
			H.say(self, "rad_call_warn", "radio")
		end
		if self.called == 0 and self.calls > 0 then
			self.calls -= 1
			H.tell(self, "call", { n = self.calls, less = true })
			H.say(self, "rad_call_none", "radio")
		end
		return nil
	end
	function Calls.state(self: any, state: any)
		state.calls, state.candy = self.calls, self.candy
		state.candyMost = if self.parts.candy then self.tune.CANDY_BIG else self.tune.CANDY
		for _, q in state.riders do
			local r = self.riders[q.rider.id]
			if r then
				q.gripes, q.sweet = table.clone(r.gripes or {}), r.sweet
			end
		end
	end
	function Calls.test(self: any, what: string, value: any): boolean?
		if what ~= "gripe" then
			return nil
		end
		for _, r in self.riders do
			if not r.alien and not (r.gripes and #r.gripes > 0) then
				gripe(self, r, if type(value) == "string" then value else "ignored")
				return true
			end
		end
		return false
	end
	return Calls
end
