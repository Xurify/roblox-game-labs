--!strict
--[[ Calls: these are private school kids, and a ride has to be near perfect (the owner, 24 December). What bothers a kid and is not
made up for, it tells at its front door. The parents call the school, and some seconds later Marge passes it on: one call for each
stop, however many kids complained there. The calls stay on the crew's record from trip to trip (Run). At WARN the boss takes a
fine, at FIRED it is over. A trip without a call takes one off again.
A candy from the jar makes a kid forget one thing at once; cocoa, blanket and comfort do it, too. A piece of Sim/Trip. ]]
local Mess = require("./Mess")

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

	local function maybeCall(fn: any, ...: any): any
		if type(fn) == "function" then
			return (fn :: any)(...)
		end
		return nil
	end
	local function candyMost(self: any): number
		return if self.parts.candy then self.tune.CANDY_BIG else self.tune.CANDY
	end
	local function heldCandies(self: any): number
		local held = 0
		for _, member in self.members or {} do
			if member.item == "candy" then
				held += 1
			end
		end
		return held
	end

	function Calls.new(self: any, _: any, env: any)
		self.calls = env.calls or 0
		self.called = 0 -- on this trip
		self.candy = candyMost(self)
		self.candyNext = nil
		self.upset, self.upsetAt = {}, nil
		self.botherAt = 0
	end
	function Calls.dropped(self: any, _: any, item: string)
		if item ~= "candy" then
			return
		end
		local cap = candyMost(self)
		if self.candy < cap then
			self.candy += 1
			if self.candy + heldCandies(self) >= cap then
				self.candyNext = nil
			end
			H.tell(self, "candy", { left = self.candy })
		end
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
		local dark = self:dark(at)
		if dark and self.tune.DARK_BOTHERS then
			return "dark"
		end
		for _, m in self.mess do
			if Mess.puddle(m) and H.flat(m.at, at) < 4 then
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
		local first = list[1]
		-- wet boots alone never cost the job: they are not the last call
		local wet = true
		for _, u in list do
			wet = wet and u.what == "mess"
		end
		if wet and self.calls >= self.tune.CALLS_FIRED - 1 then
			H.say(self, "rad_call_mess_" .. self.rng:int(1, 2), "radio")
			return
		end
		self.calls += 1
		self.called += 1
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
		-- slow jar refill during a trip while below cap (counting candies in paws so total stays bounded)
		local cap = candyMost(self)
		if self.candy + heldCandies(self) < cap then
			if not self.candyNext then
				self.candyNext = self.t + self.tune.CANDY_BACK
			elseif self.t >= self.candyNext then
				self.candy += 1
				self.candyNext = if self.candy + heldCandies(self) < cap then self.t + self.tune.CANDY_BACK else nil
				H.tell(self, "candy", { left = self.candy })
			end
		else
			self.candyNext = nil
		end
		if self.hushed then
			return -- the phone rings afterwards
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

	local function findWaiting(self: any, id: number): (any?, any?)
		if self.phase ~= "stop" or not self.plan or not self.plan.legs then
			return nil, nil
		end
		local leg = self.plan.legs[self.leg]
		if not leg then
			return nil, nil
		end
		for spot = 1, 3 do
			local entry = self.spots and self.spots[spot]
			if entry and entry.w and entry.w.rider and entry.w.rider.id == id then
				return entry.w, self.bus.cardSpot(leg.stop, spot)
			end
		end
		for index, waiting in self.queue or {} do
			if waiting.rider and waiting.rider.id == id then
				local step = if self.right
					then self.right * ((index - 1) * self.bus.LINE_GAP)
					else vector.create((index - 1) * self.bus.LINE_GAP, 0, 0)
				return waiting, self.bus.LINE_FROM + step
			end
		end
		return nil, nil
	end

	function Calls.use(self: any, m: any, kind: string, n: number?): boolean?
		if kind == "jar" then
			if self.phase == "over" or not H.near(self, m, self.bus.CANDY_JAR.Position, 5) then
				H.tell(self, "no", { job = "jar" }, m.user)
				return true
			end
			local cap = candyMost(self)
			if m.item == "candy" then
				self.candy = math.min(cap, self.candy + 1)
				H.carry(self, m, nil)
				if self.candy + heldCandies(self) >= cap then
					self.candyNext = nil
				end
				H.tell(self, "candy", { left = self.candy })
				return true
			end
			if m.item == "alien" or self.candy < 1 then
				H.tell(self, "no", { job = "jar" }, m.user)
				return true
			end
			if m.item then
				maybeCall(H.drop, self, m)
			end
			self.candy -= 1
			m.did = self.t
			H.carry(self, m, "candy")
			H.tell(self, "candy", { left = self.candy })
			return true
		end
		if kind ~= "candy" then
			return nil
		end
		if self.phase == "over" or m.item ~= "candy" or not n then
			H.tell(self, "no", { job = "candy:" .. tostring(n) }, m.user)
			return true
		end
		local r = self.riders[n]
		if r then
			local targetAt = if r.arms == -1 then self.bus.IN else H.seatAt(self, r.seat)
			local inReach = H.near(self, m, targetAt, 5) or (r.up and H.near(self, m, self.bus.IN, 6))
			if r.frozen or (r.arms and r.arms ~= -1) or not inReach then
				H.tell(self, "no", { job = "candy:" .. tostring(n) }, m.user)
				return true
			end
			H.carry(self, m, nil)
			m.did = self.t
			maybeCall(H.pieces, self, "sweets", r)
			local fake = r.alien ~= nil
			if r.alien then
				r.alien.known = true
			end
			local hadGripe = r.gripes and #r.gripes > 0 and not r.sweet
			if hadGripe then
				r.sweet = true
				forgive(self, r)
				if self.driver and self.driver ~= m.user and self.phase == "road" and self.speed > 20 then
					maybeCall(H.duo, self, "candy_calm")
				end
			end
			local matched = false
			if r.want == "scared" then
				matched = true
				r.mood = math.min(1, r.mood + self.tune.CARE)
				if type(H.want) == "function" then
					maybeCall(H.want, self, r, nil)
				else
					r.want = nil
				end
				if not hadGripe and not r.sweet then
					forgive(self, r)
				end
			elseif r.want == "fight" then
				matched = true
				local other = r.with and self.riders[r.with]
				r.mood = math.min(1, r.mood + self.tune.CARE)
				if type(H.want) == "function" then
					maybeCall(H.want, self, r, nil)
				else
					r.want, r.with = nil, nil
				end
				if other and other.want == "fight" then
					other.mood = math.min(1, other.mood + self.tune.CANDY_MOOD)
					if type(H.want) == "function" then
						maybeCall(H.want, self, other, nil)
					else
						other.want, other.with = nil, nil
					end
				end
				if not hadGripe and not r.sweet then
					forgive(self, r)
				end
			elseif hadGripe then
				r.mood = math.min(1, r.mood + self.tune.CANDY_CALM_MOOD)
			else
				local lift = if r.hadCandy then self.tune.CANDY_REPEAT_MOOD else self.tune.CANDY_MOOD
				r.mood = math.min(1, r.mood + lift)
			end
			r.hadCandy = true
			H.credit(self, m.user, "comfort", if matched or hadGripe then 1 else 0.5, "candy")
			H.tell(self, "candy", {
				id = n,
				by = m.user,
				left = self.candy,
				fake = fake,
				sweet = if hadGripe then true else nil,
				matched = if matched or hadGripe then true else nil,
			})
			H.tell(self, "moods", { [tostring(n)] = r.mood })
			return true
		end
		local waiting, waitAt = findWaiting(self, n)
		if waiting and waitAt and H.near(self, m, waitAt, 6) then
			H.carry(self, m, nil)
			m.did = self.t
			local fake = maybeCall(H.byId, self, n) ~= nil
			local lift = if waiting.hadCandy then self.tune.CANDY_REPEAT_MOOD else self.tune.CANDY_MOOD
			waiting.candyMood = math.min(1, (waiting.candyMood or 0.7) + lift)
			waiting.hadCandy = true
			H.credit(self, m.user, "comfort", 0.5, "candy")
			H.tell(self, "candy", { id = n, by = m.user, left = self.candy, fake = fake })
			return true
		end
		H.tell(self, "no", { job = "candy:" .. tostring(n) }, m.user)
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
	-- a real kid refused at the bus door: one fair parent complaint (never ends the trip on its own)
	function Calls.refused(self: any, rider: any)
		if self.calls >= self.tune.CALLS_FIRED - 1 then
			return
		end
		table.insert(self.upset, { what = "ignored", home = rider.home or "lantern" })
		self.upsetAt = self.t + self.tune.CALLS_AFTER
		self.stats.complaints = (self.stats.complaints or 0) + 1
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
		local cap = candyMost(self)
		if self.candy ~= cap then
			self.candy = cap
			self.candyNext = nil
			H.tell(self, "candy", { left = self.candy })
		end
		return nil
	end
	function Calls.state(self: any, state: any)
		state.calls, state.candy = self.calls, self.candy
		state.candyMost = candyMost(self)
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
