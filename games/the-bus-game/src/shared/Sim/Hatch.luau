--!strict
--[[ Hatch: the round door at the back. A kid has missed the bus at the school and comes after it, on foot or, where the streets are
flooded, in a wash tub. Turn the wheel (hold), it opens; throw the rope; pull. One alone pulls slowly, two pull fast (Sim/Both). Too
slow, and the kid waits at the next stop, a bit sad. That costs nothing else, ever.
Which trip: seldom, from trip HATCH.FROM on, on a road on which nothing else is planned, never where the bus is under water or in the
air. The kid is one of those the plan has anyway, so a trip has no more kids and no more pay than without it: until it is on board it
stands in the list of the stop where it waits if nobody pulls it in.
Left open: the last row gets cold and it rains in. Nobody shuts it but the crew (or the water, before a dive). A fake may open it.
Under water it is a lock: who lives behind a door of fish leaves through it, see Hatch.lock.
A piece of Sim/Trip: H is what Trip lends it.

  jobs: hold "hatch" (open or shut), use "rope", hold "pull"
  tell "hatch" { open, by?, id? }                 id = a fake did it
       "late" { step, id, rider?, by?, left? }    "runs" "rope" "in" "left" ]]
local Rng = require("./Rng")
local Town = require("../Town")

return function(H: any): any
	local Hatch = {}

	-- another road for the quiet stretch, when it was to be on this one (Sim/Lull)
	local function quiet(self: any, i: number): number?
		for _, n in self.lullFits or {} do
			if n > i then
				return n
			end
		end
		return nil
	end
	-- a road on which somebody can come after the bus, who, and the stop where it waits if that fails. Or nil. A tree or a petrol
	-- station on that road is fine: the bus stands, and the kid gets its breath back
	local function plan(self: any): (number?, any, number?)
		local tune, legs, trip = self.tune.HATCH, self.plan.legs, self.plan.trip
		if trip < tune.FROM or trip >= tune.DEEP then
			return nil, nil, nil
		end
		local dice: any = self.hatchRng
		if not self.lateSure and not dice:chance(tune.CHANCE) then
			return nil, nil, nil
		end
		local school = 0
		for i, l in legs do
			if l.stop.kind == "school" then
				school = i
			end
		end
		if school == 0 or #legs[school].stop.waiting < tune.LINE then
			return nil, nil, nil
		end
		-- whoever comes twice today (somebody copies it), belongs to a story, sits beside a sister or has a plan of its own is on time
		local seen: { [string]: number }, odd = {}, {} :: { [number]: boolean }
		for _, l in legs do
			for _, w in l.stop.waiting do
				seen[w.rider.kid] = (seen[w.rider.kid] or 0) + 1
			end
			for _, k in if l.wave then l.wave.kids else {} do
				seen[k.wait.rider.kid] = (seen[k.wait.rider.kid] or 0) + 1
			end
		end
		for _, a in self.aliens do
			odd[a.id] = true
		end
		for i = school + 1, math.min(school + 2, #legs - 1) do
			local l = legs[i]
			local busy = l.danger
				or l.wave
				or l.change
				or l.turn
				or l.stop.kind ~= "home" and l.stop.kind ~= "rescue"
				or l.seconds < tune.ROAD
				or i == self.bossLeg
				or i == self.lullLeg and not quiet(self, i)
				or self.tale and self.tale.leg == i
				or self.nail and self.nail.leg == i
			if busy then
				continue
			end
			-- the bus may drive past the tree of a rescue: a house is certain
			local waits = i
			while waits < #legs and legs[waits].stop.kind ~= "home" do
				waits += 1
			end
			if waits >= #legs or legs[waits].stop.level == "dive" then
				continue
			end
			local fits = {}
			for n, w in legs[school].stop.waiting do
				local at = 0
				for j, o in legs do
					if o.stop.home == w.rider.home or o.stop.kind == "lantern" and at == 0 then
						at = j
					end
				end
				if
					at > waits
					and seen[w.rider.kid] == 1
					and not odd[w.rider.id]
					and w.card.kid == w.rider.kid
					and not w.rider.costume
					and not H.sister(self, w.rider.kid)
					and not (self.actors and self.actors[w.rider.kid])
				then
					table.insert(fits, n)
				end
			end
			if #fits > 0 then
				if i == self.lullLeg then
					self.lullLeg = quiet(self, i)
				end
				return i, table.remove(legs[school].stop.waiting, dice:pick(fits)), waits
			end
		end
		return nil, nil, nil
	end

	function Hatch.new(self: any, _: any, env: any)
		self.hatch = false
		self.late = nil :: any
		self.hatchCold, self.hatchWet, self.opened = 0, 0, 0
		self.hatchRng = Rng.new(self.plan.seed * 53 + self.plan.trip * 4099)
		self.lateSure = env.late == true
		local leg, w, stop = plan(self)
		if leg and stop then
			self.late = { w = w, leg = leg, stop = stop, step = "waits", left = self.tune.HATCH.TIME }
			-- not in time for the rope: here it waits. So whoever counts the kids of a trip counts it too
			table.insert(self.plan.legs[stop].stop.waiting, w)
			self.stats.latePlanned = 1
		end
	end

	-- may somebody turn the wheel now?
	function Hatch.may(self: any): boolean
		return self.plan.trip >= self.tune.HATCH.FROM
			and self.water ~= "dive"
			and self.water ~= "air"
			and self.pullTo ~= "dive"
			and self.pullTo ~= "air"
			and (self.phase == "road" or self.phase == "caught" or self.phase == "stop" or self.phase == "trouble")
	end
	local function comes(self: any): any
		local x = self.late
		return if x and (x.step == "runs" or x.step == "rope") then x else nil
	end
	Hatch.comes = comes
	local function set(self: any, open: boolean, by: number?, id: number?)
		if self.hatch == open then
			return
		end
		self.hatch, self.opened = open, self.t
		self.hatchCold, self.hatchWet = self.t + self.tune.HATCH.AIR, self.t + self.tune.HATCH.WET
		H.tell(self, "hatch", { open = open, by = by, id = id })
	end
	Hatch.set = set

	-- it does not make it. Nobody is told off and nothing is lost: it is there at the next stop
	local function left(self: any)
		local x = self.late
		x.step, x.w.candyMood = "left", self.tune.HATCH.SAD
		self.stats.lateLeft = (self.stats.lateLeft or 0) + 1
		H.tell(self, "late", { step = "left", id = x.w.rider.id })
		if self.phase == "road" then
			H.say(self, "k_late_0" .. self.hatchRng:int(5, 6), x.w.rider.id)
		end
	end
	local function calm(self: any): boolean
		return self.phase == "road"
			and not self.danger
			and not self.waving
			and not self.pullTo
			and not self.hushed
			and not self.story
			and not self.broken
			and not self.boss
			and not self.walker
			and not H.chase(self)
	end
	local function start(self: any)
		local x = self.late
		x.step, x.left = "runs", self.tune.HATCH.TIME
		H.tell(self, "late", { step = "runs", id = x.w.rider.id, rider = x.w.rider, left = x.left })
		H.say(self, "k_late_0" .. self.hatchRng:int(1, 4), x.w.rider.id)
	end

	-- the last row downstairs that has seats: the two at the back are folded up until somebody has bought them
	local function lastRow(self: any): number
		local row = 1
		for _, n in self.bus.open(self.parts) do
			local s = self.bus.SEATS[n]
			if not s.upper then
				row = math.max(row, s.row)
			end
		end
		return row
	end
	-- wind and rain. Only the last row feels it, and only while the bus drives
	local function weather(self: any)
		local tune = self.tune.HATCH
		if self.phase ~= "road" and self.phase ~= "caught" then
			self.hatchCold, self.hatchWet = self.t + tune.AIR, math.max(self.hatchWet, self.t + 1)
			return
		end
		if self.hushed or comes(self) then
			return
		end
		if self.t > self.hatchCold then
			self.hatchCold = self.t + tune.COLD
			local last = lastRow(self)
			local kids = H.list(self, function(r: any)
				return self.bus.SEATS[r.seat].row == last
					and not self.bus.SEATS[r.seat].upper
					and not r.alien
					and self.t > r.busy
			end)
			for _, r in kids do
				r.mood = math.max(0, r.mood - tune.MOOD)
			end
			for _, r in kids do
				if not r.want and not r.up and not r.page and not r.blanket then
					H.want(self, r, "cold")
					break
				end
			end
		end
		if self.t > self.hatchWet then
			self.hatchWet = self.t + tune.RAIN
			H.spill(self, H.vec(self, self.hatchRng:next() * 3 - 1.5, 21.2))
		end
	end

	function Hatch.step(self: any, dt: number)
		local x = self.late
		if x and x.step == "waits" and self.leg == x.leg and self.phase == "road" then
			local seconds = (H.length(self) - self.dist) / self.bus.DRIVE
			if self.t - self.since > self.tune.HATCH.AFTER and calm(self) then
				if seconds > self.tune.HATCH.LEAST then
					start(self)
				else
					x.step = "missed" -- nobody has seen it: it simply stands at the next stop
				end
			end
		elseif x and x.step == "waits" and self.leg == x.leg and self.phase ~= "road" then
			x.step = "missed"
		elseif comes(self) then
			if self.phase ~= "road" and self.phase ~= "trouble" or self.leg ~= x.leg then
				left(self)
			elseif self.phase == "road" and (x.step == "runs" or not self.holds.pull) then
				-- the slower the bus, the longer its legs last. At the rope it is towed
				x.left -= dt * (if self.speed > self.tune.HATCH.EASY then 1 else self.tune.HATCH.SLOW)
				if x.left <= 0 then
					left(self)
				end
			end
		end
		if self.hatch then
			if self.water == "dive" or self.water == "air" or self.pullTo == "dive" or self.pullTo == "air" then
				set(self, false) -- the water leans on it, or the wind of the climb
			else
				weather(self)
			end
		end
	end

	function Hatch.hold(self: any, m: any, kind: string, _: number?): { any }?
		local at = self.bus.BACK_LOCK.Position
		if kind == "hatch" then
			local shuts = self.hatch and comes(self) ~= nil
			local paws = not m or m.item ~= "alien" and m.item ~= "kid"
			return if Hatch.may(self) and not shuts and paws then { self.tune.HATCH.TURN, at, 5 } else { 0, nil, 0 }
		elseif kind == "pull" then
			local x = comes(self)
			return if x and x.step == "rope" then { self.tune.HATCH.PULL, at, 5 } else { 0, nil, 0 }
		end
		return nil
	end
	function Hatch.done(self: any, kind: string, _: number?, by: number): boolean?
		if kind == "hatch" then
			if self.hatch then
				H.credit(self, by, "fixer", 0.5, "hatch")
			end
			set(self, not self.hatch, by)
			return true
		elseif kind == "pull" then
			local x = comes(self)
			if not x or x.step ~= "rope" then
				return true
			end
			-- on board it is no longer in the list of the next stop
			local waiting = self.plan.legs[x.stop].stop.waiting
			local i = table.find(waiting, x.w)
			x.w.candyMood = self.tune.HATCH.GLAD
			local r = H.board(self, x.w, "hatch")
			if not r then
				left(self) -- every seat is taken
				return true
			end
			if i then
				table.remove(waiting, i)
			end
			x.step = "in"
			self.stats.lateIn = (self.stats.lateIn or 0) + 1
			H.credit(self, by, "rescuer", 1, "pull")
			H.tell(self, "late", { step = "in", id = x.w.rider.id, by = by })
			H.say(self, "k_late_0" .. self.hatchRng:int(7, 8), x.w.rider.id)
			return true
		end
		return nil
	end
	function Hatch.use(self: any, m: any, kind: string): boolean?
		if kind ~= "rope" then
			return nil
		end
		local x = comes(self)
		if
			not x
			or x.step ~= "runs"
			or not self.hatch
			or m.item == "alien"
			or m.item == "kid"
			or not H.near(self, m, self.bus.BACK_LOCK.Position, 5)
		then
			H.tell(self, "no", { job = "rope" }, m.user)
			return true
		end
		H.drop(self, m)
		m.did = self.t
		x.step = "rope"
		H.tell(self, "late", { step = "rope", id = x.w.rider.id, by = m.user, left = x.left })
		return true
	end
	-- something waits for a paw: the quiet stretch does not begin meanwhile
	function Hatch.jobs(self: any): number?
		return if comes(self) then 1 else nil
	end
	-- a fake in the last row or behind it, instead of its window
	function Hatch.fiddle(self: any, a: any): boolean?
		local tune = self.tune.HATCH
		if
			self.plan.trip < tune.FAKE_FROM
			or self.hatch
			or a.at.Z < self.bus.ROW_Z[lastRow(self)] - 1
			or not Hatch.may(self)
			or self.late and self.late.leg == self.leg
			or not self.hatchRng:chance(tune.FAKE)
		then
			return nil
		end
		set(self, true, nil, a.id)
		H.sly(self, a, "hatch")
		return true
	end
	-- Under water everybody who lives behind a door of fish swims out at the back. Who sleeps or is led by the paw goes through the
	-- front door as everywhere: somebody of the crew walks beside it there
	function Hatch.lock(self: any, rider: any, home: string): boolean
		local info = Town.HOMES[home]
		return self.water == "dive"
			and info ~= nil
			and info.wet == true
			and (Town.FISH[rider.kind] ~= nil or Town.airy(rider))
	end
	function Hatch.ends(self: any)
		if self.hatch then
			set(self, false)
		end
	end
	function Hatch.state(self: any, state: any)
		state.hatch = self.hatch
		local x = comes(self)
		state.late = x and { step = x.step, id = x.w.rider.id, rider = x.w.rider, left = x.left }
	end
	function Hatch.test(self: any, what: string): boolean?
		if what == "hatch" then
			if Hatch.may(self) then
				set(self, not self.hatch)
			end
			return true
		elseif what == "slyhatch" then
			-- whichever fake is on board, else nobody in particular
			if Hatch.may(self) and not self.hatch then
				set(self, true, nil, self.aliens[1] and self.aliens[1].id or 0)
			end
			return true
		elseif what == "missed" then
			if self.phase ~= "road" or not Hatch.may(self) or comes(self) then
				return true
			end
			-- somebody from a later stop is late today. With nobody left, somebody who is not on the list
			local w = nil
			for i = self.leg + 1, #self.plan.legs do
				for n, o in self.plan.legs[i].stop.waiting do
					if not w and not self.riders[o.rider.id] and o.card.kid == o.rider.kid then
						w = table.remove(self.plan.legs[i].stop.waiting, n)
						break
					end
				end
			end
			if not w then
				local kid = "kid_01"
				for k, info in Town.KIDS do
					local here = info.home ~= "lantern" or Town.HOMES[info.home].wet
					for _, r in self.riders do
						here = here or r.rider.kid == k
					end
					kid = if here then kid else k
				end
				local n = tonumber(string.sub(kid, 5)) :: number
				local rider =
					{ id = 700 + n, kid = kid, kind = Town.KIDS[kid].kind, look = n * 7 + 3, home = "lantern" }
				w = { rider = rider, card = { id = rider.id, kid = kid } }
			end
			self.late = { w = w, leg = self.leg, stop = self.leg, step = "waits", left = self.tune.HATCH.TIME }
			table.insert(self.plan.legs[self.leg].stop.waiting, w)
			start(self)
			return true
		end
		return nil
	end
	return Hatch
end
