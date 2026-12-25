--!strict
--[[ Blimp: what a crew does while the bus hangs under its balloon (docs/vehicles.md). A piece of Sim/Trip: H is what Trip lends it.
  burner      the fire under the balloon burns down. Hold to feed it. Low: the bus sinks a little and is slower, and that costs
              some of the lead. It never falls
  sew         a seam opens and the fire burns down much faster. A patch through the roof hatch, two are twice as fast
  sack        a gust pushes the bus down: a sack of sand off the roof rack, one or more
Only one of the last two at a time, and never while something else is going on: this is the calm vehicle. ]]
local Rng = require("./Rng")

return function(H: any): any
	local Blimp: any = {}

	local function aloft(self: any): boolean
		return self.mode == "air"
	end
	local function tell(self: any, what: string?, by: number?, n: number?)
		local b = self.blimp
		self.blimpTold = b and b.heat
		H.tell(self, "blimp", {
			on = b ~= nil,
			heat = if b then math.floor(b.heat * 100 + 0.5) / 100 else 0,
			hole = b ~= nil and b.hole,
			heavy = if b then b.heavy else 0,
			sacks = self.sacks,
			what = what,
			by = by,
			n = n,
		})
	end
	local function people(self: any): number
		return math.clamp(H.active(self), 1, 4)
	end
	local function later(self: any)
		self.blimpAt = self.t + self.tune.BLIMP.EVERY[people(self)] * (0.8 + self.blimpRng:next() * 0.4)
	end

	function Blimp.new(self: any)
		self.blimp, self.blimpAt, self.blimpTold = nil, 0, nil
		self.sacks = self.tune.BLIMP.SACKS
		-- its own generator: trips on the ground stay as they are
		self.blimpRng = Rng.new(self.plan.seed * 37 + self.plan.trip * 4001)
		self.blimpNext = if self.blimpRng:chance(0.5) then "hole" else "heavy"
		self.stats.fed, self.stats.holes, self.stats.sewn, self.stats.gusts, self.stats.thrown = 0, 0, 0, 0, 0
		self.stats.lowFire = 0
	end

	local function opens(self: any)
		self.blimp.hole = true
		self.stats.holes += 1
		tell(self, "hole")
	end
	local function presses(self: any): boolean
		local need = math.min(self.tune.BLIMP.HEAVY[people(self)], self.sacks)
		if need < 1 then
			return false
		end
		self.blimp.heavy, self.blimp.since = need, self.t
		self.stats.gusts += 1
		tell(self, "heavy")
		return true
	end

	local function mayBegin(self: any): boolean
		local tune = self.tune.BLIMP
		local b = self.blimp
		if b.hole or b.heavy > 0 or b.heat < tune.LOW or self.t < self.blimpAt then
			return false
		end
		if
			self.danger
			or self.waving
			or self.pullTo
			or self.hushed
			or self.settles
			or self.broken
			or not self.driver
		then
			return false
		end
		local l = self.plan.legs[self.leg]
		local left = (H.length(self) - self.dist) / self.bus.DRIVE
		if left < tune.ROAD_LEFT or l.wave and self.dist < l.wave.to * H.length(self) then
			return false
		end
		-- as with the leaks of the boat: nobody gets more than there are paws for
		return H.openJobs(self) <= H.active(self)
	end

	function Blimp.step(self: any, dt: number)
		local tune = self.tune.BLIMP
		if not aloft(self) then
			if self.blimp then
				self.blimp = nil
				tell(self, "off")
			end
			return
		end
		local b = self.blimp
		if not b then
			b = { heat = 1, hole = false, heavy = 0, since = 0 }
			self.blimp = b
			self.blimpAt = self.t + tune.FIRST
			tell(self, "on")
		end
		if self.phase ~= "road" then
			if b.heavy > 0 then
				b.heavy = 0 -- it stands on a street
				tell(self, "light")
			end
			return
		end
		if not self.hushed then
			b.heat = math.max(0, b.heat - dt / tune.BURN[people(self)] * (if b.hole then tune.HOLE_BURN else 1))
		end
		if b.heat < tune.LOW then
			self.stats.lowFire += dt
			self.lead += tune.LOW_LEAD * dt
		end
		if b.heavy > 0 and self.t - b.since > tune.GUST then
			b.heavy = 0 -- the wind lets go by itself
			tell(self, "light")
			later(self)
		end
		if math.abs(b.heat - (self.blimpTold or 1)) >= 0.05 then
			tell(self)
		end
		if mayBegin(self) then
			local trip = self.plan.trip
			local what = if trip < tune.HOLES then nil elseif trip < tune.SAND then "hole" else self.blimpNext
			if what == "hole" then
				opens(self)
			elseif what == "heavy" and not presses(self) then
				opens(self)
			end
			self.blimpNext = if what == "hole" then "heavy" else "hole"
			later(self)
		end
	end

	-- a boiling engine or a flat tyre is slower than this and is asked first
	function Blimp.top(self: any): number?
		local b = self.blimp
		if b and aloft(self) and self.driver and (b.heat < self.tune.BLIMP.LOW or b.heavy > 0) then
			local m = self.members[self.driver]
			return if m and m.slow then nil else self.bus.DRIVE * self.tune.BLIMP.SLOW
		end
		return nil
	end

	function Blimp.jobs(self: any): number?
		local b = self.blimp
		if not b then
			return nil
		end
		local n = (if b.heat < self.tune.BLIMP.LOW then 1 else 0)
			+ (if b.hole then 1 else 0)
			+ (if b.heavy > 0 then 1 else 0)
		return if n > 0 then n else nil
	end

	function Blimp.hold(self: any, m: any, kind: string, _: number?): { any }?
		local b, tune = self.blimp, self.tune.BLIMP
		if not b or m and (m.item == "kid" or m.item == "alien") then
			return nil
		end
		if kind == "burner" and b.heat < tune.FEED_BELOW then
			return { tune.FEED, self.bus.BURNER, 6 }
		elseif kind == "sew" and b.hole then
			return { tune.SEW, self.bus.HATCH, 6 }
		elseif kind == "sack" and b.heavy > 0 then
			return { tune.THROW, self.bus.HATCH, 6 }
		end
		return nil
	end
	function Blimp.done(self: any, kind: string, _: number?, by: number): boolean?
		if kind ~= "burner" and kind ~= "sew" and kind ~= "sack" then
			return nil
		end
		local b, gain = self.blimp, self.tune.BLIMP.GAIN[people(self)]
		if not b then
			return true
		end
		if kind == "burner" then
			b.heat = 1
			self.stats.fed += 1
			H.setLead(self, gain, "clean")
			tell(self, "fed", by)
		elseif kind == "sew" and b.hole then
			b.hole = false
			self.stats.sewn += 1
			H.setLead(self, 2 * gain, "clean")
			tell(self, "sewn", by)
			later(self)
		elseif kind == "sack" and b.heavy > 0 then
			b.heavy -= 1
			self.sacks -= 1
			self.stats.thrown += 1
			H.setLead(self, gain, "clean")
			tell(self, if b.heavy > 0 then "sack" else "light", by, self.sacks + 1)
			later(self)
		end
		H.credit(self, by, "fixer", 1, kind)
		H.stormJob(self)
		return true
	end

	function Blimp.state(self: any, state: any)
		local b = self.blimp
		state.sacks = self.sacks
		state.blimp = b and { heat = b.heat, hole = b.hole, heavy = b.heavy }
	end
	function Blimp.test(self: any, what: string, value: any): boolean?
		if what ~= "blimp" then
			return nil
		end
		local b = self.blimp
		if not b then
			return true
		end
		if value == "low" then
			b.heat = self.tune.BLIMP.LOW * 0.8
			tell(self)
		elseif value == "full" then
			b.heat, b.hole, b.heavy = 1, false, 0
			tell(self, "sewn")
		elseif value == "hole" and not b.hole then
			opens(self)
		elseif value == "heavy" and b.heavy == 0 then
			self.sacks = math.max(self.sacks, 2)
			presses(self)
		end
		return true
	end
	return Blimp
end
