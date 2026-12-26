--!strict
--[[ Bold: a fake that nobody finds gets bolder with every mischief (the owner, 2026-12-25): a lamp near it goes out, then it scares
the kid beside it, then it walks to the front and sits down at the wheel, or holds the door shut, until somebody grabs it. The old
pranks come in between. Every step has its sign at least 4 s before, and every sign says who it is to whoever looks.
A piece of Sim/Trip: H is what Trip lends it. All of it is one message, tell("bold", ...), see docs/contract.md. ]]

return function(H: any): any
	local Bold = {}
	local AWAY = -1 -- by nobody's paw and not on its seat, like the kid with the packed bag (Leaver)
	local STEPS = { "lamp", "scare", "front" }

	function Bold.new(self: any)
		self.plot = nil -- what one of them is up to. Never two at a time
		self.doorDue = false -- the door wants to open, but one of them holds it
	end
	local function start(self: any, a: any, act: any)
		act.id, act.since = a.id, self.t
		self.plot = act
	end
	local function flickers(self: any, a: any, seconds: number): boolean
		local best, far = nil, self.tune.BOLD_NEAR
		for n, at in self.bus.LAMPS do
			local d = H.flat(at, a.at)
			if self.lamps[n] and d < far then
				best, far = n, d
			end
		end
		if best then
			start(self, a, { step = "lamp", n = best, till = self.t + seconds })
			H.tell(self, "bold", { step = "lamp", n = best, seconds = seconds })
		end
		return best ~= nil
	end
	local function whispers(self: any, a: any, seconds: number): boolean
		local kids = H.list(self, function(r: any)
			return not r.alien
				and not r.want
				and not r.up
				and not r.arms
				and not r.helps
				and not r.page -- while it draws nothing frightens it
				and not H.actor(self, r)
				and self.t > r.busy
				and H.flat(H.seatAt(self, r.seat), a.at) < self.tune.BOLD_NEAR
		end)
		table.sort(kids, function(x: any, y: any)
			return H.flat(H.seatAt(self, x.seat), a.at) < H.flat(H.seatAt(self, y.seat), a.at)
		end)
		local kid = kids[1]
		if kid then
			start(self, a, { step = "scare", to = kid.rider.id, till = self.t + seconds })
			H.tell(self, "bold", {
				step = "scare",
				id = if self.riders[a.id] then a.id else nil, -- a thing only rattles
				at = a.at,
				to = kid.rider.id,
				seconds = seconds,
			})
			H.say(self, if self.riders[a.id] then "a_bus_08" else "a_bus_09", if self.riders[a.id] then a.id else a.at)
		end
		return kid ~= nil
	end
	local function walks(self: any, a: any, what: string)
		local r = self.riders[a.id]
		if r.want then
			H.want(self, r, nil)
		end
		local bus = self.bus
		local way = bus.way(r.seat)
		if what == "wheel" then
			way[2] = H.vec(self, bus.DRIVER.Position.X + 2.6, bus.DRIVER.Position.Z)
		end
		table.remove(way, 1)
		local far = 0
		for i = 2, #way do
			far += H.flat(way[i - 1], way[i])
		end
		local seconds = math.max(self.tune.BOLD_WALK, far / bus.KID_WALK)
		r.arms, r.busy = AWAY, math.huge
		start(self, a, { step = "front", what = what, way = way, till = self.t + seconds })
		H.tell(self, "bold", { step = "front", id = a.id, what = what, way = way, seconds = seconds })
	end
	-- the dark lamp and the scared kid are its own work: they must not keep it from going on
	function Bold.eager(self: any): number?
		return if self.plan.trip >= self.tune.BOLD_FROM then 3 else nil
	end
	-- its next mischief. true: it is up to something of ours, or waits for a better moment
	function Bold.bolder(self: any, a: any): boolean?
		local tune = self.tune
		if self.plan.trip < tune.BOLD_FROM then
			return nil
		end
		if self.rng:chance(tune.BOLD_PRANK) then
			a.mischief = self.t + tune.BOLD_EVERY / 2
			return nil -- one of the old pranks in between
		end
		local step = STEPS[(a.bold or 0) + 1]
		local left = (H.length(self) - self.dist) / math.max(self.speed, 25)
		if self.plot or self.fiddler or self.danger or self.waving or left < tune.BOLD_LEFT or H.clocksFull(self) then
			a.mischief = self.t + 4
			return true
		end
		a.bold = math.min((a.bold or 0) + 1, #STEPS - 1)
		a.mischief = self.t + tune.BOLD_EVERY
		if step == "lamp" then
			return if flickers(self, a, tune.BOLD_SIGN) then true else nil
		elseif step == "scare" then
			return if whispers(self, a, tune.BOLD_SIGN) then true else nil
		elseif step == "front" then
			if a.mode == "thing" then
				-- an extinguisher has no feet: first it is a kid again
				local bold = a.bold
				H.copyNow(self, a)
				a.bold = bold
			else
				walks(self, a, if self.driver or self.lock then "door" else "wheel")
			end
			return true
		end
		return nil
	end
	local function over(self: any, seat: number?)
		local act = self.plot
		self.plot = nil
		if act.step == "front" or act.till > self.t then
			H.tell(self, "bold", {
				step = act.step,
				id = if act.step == "front" then act.id else nil,
				n = act.n,
				off = true,
				seat = seat,
			})
		end
		if self.doorDue then
			self.doorDue = false
			H.setDoor(self, true)
		end
	end
	function Bold.step(self: any, dt: number)
		local act = self.plot
		if not act then
			return
		end
		local a = H.byId(self, act.id)
		local r = self.riders[act.id]
		if not a or a.mode ~= (if r then "kid" else "thing") or act.step == "front" and not r then
			over(self) -- somebody has got it
			return
		end
		local late = self.t > act.till
		if act.step == "front" then
			local road = self.phase == "road"
			if not (act.on or road) or self.phase == "caught" then
				-- it does not walk about at a stop, and in the storm it is afraid itself
				r.arms, r.busy, a.at = nil, self.t + 3, H.seatAt(self, r.seat)
				a.mischief = self.t + self.tune.MISCHIEF
				over(self, r.seat)
				return
			end
			if act.on then
				if act.what == "door" and self.phase == "stop" then
					-- the stop begins when the door is open
					self.extra += dt
					self.offAt += dt
				end
				return
			end
			a.at = H.along(act.way, #act.way, 1, 1 - (act.till - self.t) / (act.till - act.since))
			if late then
				if act.what == "wheel" and (self.driver or self.lock) then
					act.what, a.at = "door", self.bus.IN -- somebody was quicker
				end
				act.on = true
				self.stats.bold = (self.stats.bold or 0) + 1
				H.tell(self, "bold", { step = "front", id = a.id, what = act.what, at = a.at, on = true })
				if self.on.panel then
					H.panel.front(self, a.id)
				end
				H.say(self, "a_door_" .. (if act.what == "wheel" then "07" else "13"), a.id)
			end
		elseif late then
			if act.step == "lamp" then
				self:loseLamp("fake", self.bus.LAMPS[act.n])
				H.sly(self, a, "lamp")
			else
				local kid = self.riders[act.to]
				if kid and not kid.want and not kid.up and not kid.arms then
					H.want(self, kid, "scared")
				end
				H.sly(self, a, "scare")
			end
			over(self)
		end
	end
	local function holds(self: any, what: string): boolean?
		local act = self.plot
		return if act and act.on and act.what == what and self.riders[act.id] then true else nil
	end
	-- it holds the door: nobody gets on or off
	function Bold.locked(self: any): boolean?
		return holds(self, "door")
	end
	-- it sits at the wheel: nobody drives
	function Bold.wheeled(self: any): boolean?
		return holds(self, "wheel")
	end
	function Bold.jobs(self: any): number?
		return if self.plot and self.plot.on then 1 else nil
	end
	function Bold.state(self: any, state: any)
		local act = self.plot
		if act and act.step == "front" then
			local a = H.byId(self, act.id)
			state.bold = { step = "front", id = act.id, what = act.what, at = a and a.at, on = act.on }
		end
	end
	function Bold.test(self: any, what: string, value: any): boolean?
		if what ~= "bold" then
			return nil
		end
		if self.phase ~= "road" or self.plot then
			return false
		end
		for _, a in self.aliens do
			local r = self.riders[a.id]
			if a.mode == "kid" and r and self.t > r.busy then
				if value == "lamp" then
					return flickers(self, a, self.tune.BOLD_SIGN)
				elseif value == "scare" then
					return whispers(self, a, self.tune.BOLD_SIGN)
				end
				walks(self, a, value)
				return true
			end
		end
		return false
	end
	return Bold
end
