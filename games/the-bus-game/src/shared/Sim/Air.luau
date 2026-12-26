--!strict
--[[ Air: what the kids do in the air (trips 16 to 20, and some from 21 on; the balloon itself is Sim/Blimp). A piece of Sim/Trip: H is what Trip lends it.
Kids float up. Whoever sits quietly rises out of the seat and hangs under the ceiling until somebody pulls it down by its foot, one
short hold. Nobody comes: after a while it bumps its head and drops into its seat, frightened. A fake never floats.
Trip 20: the second bus, a year in the rain. Three things to fix, one hold each. The fakes work on it too, slowly, so it is always
finished. Then the crew decides with a lever (Sim/Fakes): everybody from the Lost and Found box gets a real card and rides home with us,
or goes with the ship. ]]
local Fakes = require("./Fakes") :: any
local Stories = require("./Stories") :: any

return function(H: any): any
	local Air: any = {}
	Air.MENDS = 3

	local function flies(self: any): boolean
		return self.mode == "air"
	end
	local function wreckHere(self: any): boolean
		local l = self.plan.legs[self.leg]
		return self.phase == "stop" and l ~= nil and l.stop.kind == "wreck"
	end
	local function chooses(self: any): boolean
		local w: any = self.wreck
		return wreckHere(self) and w ~= nil and w.step == "choose"
	end
	local function up(self: any): { any }
		return H.list(self, function(r: any)
			return r.want == "aloft"
		end)
	end
	local function lands(self: any, r: any)
		H.want(self, r, nil)
	end

	function Air.new(self: any)
		self.aloftAt = nil
		self.wreck = nil
		self.stats.aloft, self.stats.pulled, self.stats.bumped = 0, 0, 0
	end
	function Air.leg(self: any, l: any)
		self.aloftAt = nil
		if l.stop.kind == "wreck" then
			H.say(self, "t20_rad_01", "radio")
		end
	end

	local function rise(self: any): boolean
		local kids = H.list(self, function(r: any)
			return not r.alien
				and not r.want
				and not r.up
				and not r.arms
				and not r.helps
				and not r.bag
				and not r.water -- a full bowl is heavy
				and self.t > r.busy
		end)
		if #kids == 0 then
			return false
		end
		local r = self.rng:pick(kids)
		self.stats.aloft += 1
		H.want(self, r, "aloft")
		return true
	end

	local function mended(self: any, n: number, by: number?)
		local w = self.wreck
		if w.done[n] >= 1 then
			return
		end
		w.done[n] = 1
		H.tell(self, "wreck", { step = "mended", n = n, by = by })
		if by then
			H.credit(self, by, "fixer", 2, "mend")
			self.coins += self.tune.PAY.mend
		end
	end
	-- both ends pay the same
	local function decided(self: any)
		H.photo(self, "wreck")
		self.coins += self.tune.PAY.wreck
		H.setLead(self, self.tune.RESCUE, "rescue")
		for _, m in self.members do
			H.braver(self, m, self.tune.SONG, "calm")
		end
	end
	local function wreckStep(self: any, dt: number)
		local w = self.wreck
		if not w then
			w = { done = {}, step = "broken", since = self.t }
			for n = 1, Air.MENDS do
				w.done[n] = 0
			end
			self.wreck = w
			-- the lid opens from the inside
			w.box = 0
			for _, a in self.aliens do
				if a.mode == "boxed" then
					a.mode = "gone"
					w.box += 1
				end
			end
			H.tell(self, "wreck", { step = "broken", box = w.box })
			H.say(self, "t20_aln_0" .. self.rng:int(1, 2), "wreck")
			H.say(self, "t20_rad_02", "radio")
			return
		end
		if w.step == "broken" then
			local left = 0
			for n = 1, Air.MENDS do
				if w.done[n] < 1 then
					left += 1
				end
			end
			if left == 0 then
				w.step, w.since = "choose", self.t
				Fakes.begin(w)
				w.force = if self.on.stories then nil else Stories.SHIP -- switched off: as it always was
				H.tell(self, "wreck", { step = "choose" })
				H.say(self, "t20_aln_03", "wreck")
			elseif self.t - w.since > self.tune.MEND_SELF * (Air.MENDS - left + 1) then
				for n = 1, Air.MENDS do
					if w.done[n] < 1 then
						mended(self, n, nil)
						break
					end
				end
			end
		elseif w.step == "choose" then
			local how = Fakes.step(self, H, w, dt)
			if how then
				local ship = how == Stories.SHIP or how == "home"
				w.step, w.since, w.how = if ship then "boards" else "stays", self.t, how
				self.holds["fakes:1"], self.holds["fakes:2"] = nil, nil
				self.fakes = how
				H.tell(self, "wreck", { step = "chosen", how = how })
				H.tell(self, "wreck", { step = w.step })
				-- the first of them is Benno: somebody has just called him, so he comes with us in any case
				self.guests, self.benno = if ship then 1 else 2, true
				H.tell(self, "story", { step = "guests", id = "fakes", n = self.guests, benno = true })
				w.calls = Stories.calls(self)
				if not ship then
					H.say(self, "t20_end_b1", "wreck")
					decided(self)
				end
			end
		end
		local call = w.calls and w.calls[1]
		if call and self.t - w.since > call[1] then
			table.remove(w.calls, 1)
			H.say(self, call[2], call[3])
		end
		if w.step == "boards" and self.t - w.since > self.tune.WRECK_BOARDS then
			w.step, w.since = "flies", self.t
			H.tell(self, "wreck", { step = "flies" })
			H.say(self, "t20_end_a" .. self.rng:int(1, 2), "wreck")
			decided(self)
		elseif (w.step == "flies" or w.step == "stays") and self.t - w.since > self.tune.WRECK_FLIES then
			w.step = "gone"
			H.tell(self, "wreck", { step = "gone" })
			H.say(self, "t20_rad_next", "radio")
		end
	end
	-- nobody drives off before the little bus is up
	function Air.stays(self: any): boolean?
		if wreckHere(self) and (not self.wreck or self.wreck.step ~= "gone") then
			return true
		end
		return nil
	end

	function Air.step(self: any, dt: number)
		if wreckHere(self) then
			-- the still eye of the storm: it does not come any closer here
			wreckStep(self, dt)
			local w = self.wreck
			w.lead = math.max(self.lead, w.lead or self.lead)
			self.lead = w.lead
		end
		local list = up(self)
		local flying: boolean = flies(self) and self.phase == "road"
		if not flying then
			for _, r in list do
				lands(self, r)
			end
			self.aloftAt = nil
			return
		end
		local tune = self.tune
		for _, r in list do
			r.mood = math.max(0, r.mood - tune.ALOFT_MOOD * dt)
			if self.t - r.since > tune.ALOFT_LONG then
				self.stats.bumped += 1
				H.want(self, r, "scared")
			end
		end
		if self.danger or self.waving or self.pullTo or self.hushed or not self.driver then
			return
		end
		if not self.aloftAt then
			self.aloftAt = self.t + tune.ALOFT_FIRST
		end
		local people = H.active(self)
		local most = if people >= 3 then 2 else 1
		if self.t > self.aloftAt and #list < most and H.openJobs(self) <= people then
			if rise(self) then
				self.aloftAt = self.t + tune.ALOFT_EVERY[math.clamp(people, 1, 4)] * (0.8 + self.rng:next() * 0.4)
			else
				self.aloftAt = self.t + 2
			end
		end
	end

	function Air.jobs(self: any): number?
		if wreckHere(self) and self.wreck and self.wreck.step == "broken" then
			local n = 0
			for _, k in self.wreck.done do
				n += if k < 1 then 1 else 0
			end
			return n
		elseif chooses(self) then
			return 1
		end
		return nil
	end
	function Air.hold(self: any, _: any, kind: string, n: number?): { any }?
		if kind == "tug" and n then
			local r = self.riders[n]
			if r and r.want == "aloft" then
				return { self.tune.TUG, H.seatAt(self, r.seat), 6 }
			end
		elseif kind == "mend" and n then
			local w, at = self.wreck, self.bus.MEND[n]
			if wreckHere(self) and w and w.step == "broken" and at and w.done[n] < 1 then
				return { self.tune.MEND, at, 6 }
			end
		elseif kind == "fakes" and n and chooses(self) then
			return Fakes.hold(self, n)
		end
		return nil
	end
	function Air.done(self: any, kind: string, n: number, by: number): boolean?
		if kind == "tug" then
			local r = self.riders[n]
			if r and r.want == "aloft" then
				self.stats.pulled += 1
				lands(self, r)
				r.mood = math.min(1, r.mood + self.tune.CARE)
				H.tell(self, "care", { id = n, item = "aloft", by = by })
				H.credit(self, by, "comfort", 1, "aloft")
			end
			return true
		elseif kind == "mend" then
			if self.wreck then
				mended(self, n, by)
			end
			return true
		end
		return nil
	end
	function Air.state(self: any, state: any)
		local w = self.wreck
		if w then
			state.wreck = { step = w.step, done = table.clone(w.done), box = w.box, how = w.how }
		end
	end
	function Air.test(self: any, what: string, value: any): boolean?
		if what == "aloft" and flies(self) and self.phase == "road" then
			rise(self)
			return true
		elseif what == "fakes" then
			-- straight to the little bus, everything mended, and it ends like this
			for i, l in self.plan.legs do
				if l.stop.kind == "wreck" and self.phase ~= "over" then
					if self.leg ~= i or self.phase ~= "stop" then
						H.legStart(self, i)
						self.dist = H.length(self)
					end
					local w = { done = { 1, 1, 1 }, step = "choose", since = self.t, box = self.boxed, force = value }
					self.wreck = w
					Fakes.begin(w)
					H.tell(self, "wreck", { step = "broken", box = w.box })
					for n = 1, Air.MENDS do
						H.tell(self, "wreck", { step = "mended", n = n })
					end
					H.tell(self, "wreck", { step = "choose" })
					return true
				end
			end
		elseif what == "wreck" then
			for i, l in self.plan.legs do
				if l.stop.kind == "wreck" and self.leg < i and self.phase == "road" then
					H.legStart(self, i)
					self.dist = math.max(0, H.length(self) - (tonumber(value) or 420))
					return true
				end
			end
		end
		return nil
	end
	return Air
end
