--!strict
--[[ Rover: a bored kid gets up, walks to the front and wants to press the red button. Take it by the paw and it walks back to its
seat with you. If nobody comes it presses and goes back by itself. It costs nothing either way. Whoever wants to see its card makes it stand still.
It walks upright, slowly and in the middle of the aisle, with a paw out for the button. A fake (Panel, "fiddle") runs bent over.
A piece of Sim/Trip: H is what Trip lends it.

  job: use "paw:<rider>"
  tell "rover" { id, step = "go" "reach" "wait" "press" "back" "led" "home", seconds?, at? } ]]

return function(H: any): any
	local Rover = {}

	function Rover.new(self: any)
		self.rover, self.roverAt = nil, nil
	end
	function Rover.leg(self: any, l: any)
		self.roverAt = nil
		if
			self.plan.trip >= self.tune.ROVER_FROM
			and not l.wave
			and l.seconds >= 20
			and self.rng:chance(self.tune.ROVER)
		then
			self.roverAt = self.t + 4 + self.rng:next() * 6
		end
	end
	local function begin(self: any): boolean
		local kids = H.list(self, function(r: any)
			return not r.alien
				and not r.want
				and not r.up
				and not r.arms
				and not r.helps
				and not r.page -- it draws
				and not H.actor(self, r)
				and not r.rider.costume
				and not self.bus.SEATS[r.seat].upper
				and self.t > r.busy + 1
				and not (self.plot and self.plot.to == r.rider.id) -- a fake whispers to it (Bold)
		end)
		if #kids == 0 or self.rover then
			return false
		end
		-- the one that nobody brought the drawing case, then the one with the longest face
		table.sort(kids, function(a: any, b: any)
			if (a.bored == true) ~= (b.bored == true) then
				return a.bored == true
			end
			return if a.mood == b.mood then a.rider.id < b.rider.id else a.mood < b.mood
		end)
		local r = kids[1]
		local way = self.bus.way(r.seat)
		local far = H.flat(way[3], self.bus.PANEL_STAND)
		for i = 3, #way - 1 do
			far += H.flat(way[i], way[i + 1])
		end
		local walk = far / self.bus.KID_WALK
		self.rover = {
			r = r,
			id = r.rider.id,
			step = "go",
			since = self.t,
			till = self.t + walk,
			walk = walk,
			way = way,
			k = 0, -- how far to the front, 0 to 1
			at = way[#way],
		}
		r.rove, r.busy = true, self.t + 999
		self.stats.rovers = (self.stats.rovers or 0) + 1
		H.tell(self, "rover", { id = r.rider.id, step = "go", seconds = walk })
		return true
	end
	local function back(self: any, x: any)
		x.step, x.since, x.from = "back", self.t, x.k
		x.till = self.t + x.walk * x.k
		H.tell(self, "rover", { id = x.id, step = "back", seconds = x.walk * x.k })
	end
	local function home(self: any, x: any)
		x.r.rove, x.r.busy = nil, self.t + 2
		self.rover = nil
		H.tell(self, "rover", { id = x.id, step = "home" })
	end
	-- something bigger is going on: it sits down
	local function alarm(self: any): boolean
		return self.phase ~= "road" or self.danger ~= nil or self.waving or self.soonDone or self.pullTo ~= nil
	end
	local function asked(self: any, x: any): boolean
		for _, c in self.checks or {} do
			if c.id == x.id then
				return true
			end
		end
		return false
	end
	function Rover.step(self: any, dt: number)
		if self.roverAt and self.t > self.roverAt and not (self.hushed or self.settles) then
			self.roverAt = nil
			if not alarm(self) and H.length(self) - self.dist > 600 then
				begin(self)
			end
		end
		local x = self.rover
		if not x then
			return
		end
		local r = x.r
		if self.riders[x.id] ~= r then
			self.rover = nil
			return
		elseif x.step == "led" then
			local m = r.arms and self.members[r.arms]
			if not m then
				home(self, x) -- let go of on the way: it finds its seat alone
			elseif m.at and H.flat(m.at, H.seatAt(self, r.seat)) < 5 then
				H.paws.letGo(self, r)
				m.did = self.t
				r.mood = math.min(1, r.mood + self.tune.ROVER_MOOD)
				self.stats.led = (self.stats.led or 0) + 1
				H.credit(self, m.user, "comfort", 1, "paw")
				H.tell(self, "lay", { id = x.id, by = m.user, how = "seat", seat = r.seat })
				home(self, x)
			end
			return
		elseif r.up then
			home(self, x)
			return
		end
		local n = #x.way
		if (x.step == "go" or x.step == "reach") and not alarm(self) then
			if asked(self, x) then
				x.since += dt
				x.till += dt
				if not x.waits then
					x.waits = true
					H.tell(self, "rover", { id = x.id, step = "wait", at = x.at })
				end
				return
			elseif x.waits then
				x.waits = nil
				H.tell(self, "rover", { id = x.id, step = x.step, at = x.at, seconds = x.till - self.t })
			end
		end
		if x.step == "go" then
			x.k = math.clamp((self.t - x.since) / x.walk, 0, 1)
			x.at = if x.k < 1 then H.along(x.way, n, 3, x.k) else self.bus.PANEL_STAND
			if alarm(self) then
				back(self, x)
			elseif self.t >= x.till then
				x.step, x.since, x.till = "reach", self.t, self.t + self.tune.ROVER_WAIT
				H.tell(self, "rover", { id = x.id, step = "reach", seconds = self.tune.ROVER_WAIT })
			end
		elseif x.step == "reach" then
			if alarm(self) then
				back(self, x)
			elseif self.t >= x.till then
				if self.on.silly and H.silly.press(self, nil, x.id) then
					H.tell(self, "rover", { id = x.id, step = "press" })
				end
				back(self, x)
			end
		else
			x.k = x.from * (1 - math.clamp((self.t - x.since) / math.max(x.walk * x.from, 0.1), 0, 1))
			x.at = H.along(x.way, n, 3, x.k)
			if self.t >= x.till then
				home(self, x)
			end
		end
	end
	function Rover.use(self: any, m: any, kind: string, n: number?): boolean?
		if kind ~= "paw" then
			return nil
		end
		local x = self.rover
		if not x or x.id ~= n or x.step == "led" or m.item == "alien" or not H.near(self, m, x.at, 4) then
			H.tell(self, "no", { job = "paw:" .. tostring(n) }, m.user)
			return true
		end
		H.drop(self, m)
		m.did = self.t
		x.step, x.r.arms = "led", m.user
		H.carry(self, m, "kid", x.id)
		H.tell(self, "rover", { id = x.id, step = "led" })
		H.tell(self, "lift", { id = x.id, by = m.user })
		return true
	end
	function Rover.jobs(self: any): number?
		return if self.rover and self.rover.step ~= "led" and self.rover.step ~= "back" then 1 else nil
	end
	function Rover.state(self: any, state: any)
		local x = self.rover
		state.rover = x and { id = x.id, step = x.step, at = x.at }
	end
	function Rover.test(self: any, what: string): boolean?
		if what ~= "rover" then
			return nil
		end
		if self.phase == "road" then
			begin(self)
		end
		return true
	end
	return Rover
end
