--!strict
--[[ Breaks: the bus itself breaks, mostly because of how it is driven (docs/wear.md, part 4). It never stops by itself, it limps:
the driver holds the pedal down for a moment and it stands at the roadside. Flat tire from trip 2, boiling engine from 7, headlamps
from 9, and the door jams from trip 8 when too many kids were pulled in at full speed. Lou repairs whatever is left. A piece of Sim/Trip (switch "tyre"): H is what Trip lends it. ]]

return function(H: any): any
	local Breaks = {}
	local WORDS = { tyre = "brk_tyr", boil = "brk_bol", lamps = "brk_lmp", door = "brk_dor" }

	function Breaks.new(self: any)
		self.shaken, self.heat, self.broken, self.nail, self.pulled = 0, 0, nil, nil, 0
		local trip = self.plan.trip
		local legs = {}
		for i, l in self.plan.legs do
			if
				i > 1
				and i < #self.plan.legs
				and not l.wave
				and not l.change
				and not l.trouble
				and l.seconds >= self.tune.SHORT
			then
				table.insert(legs, i)
			end
		end
		if #legs == 0 then
			return
		end
		-- on trip 2 always a nail, so that everybody learns it. Later a branch takes the headlamps now and then
		if trip == 2 then
			self.nail = { leg = legs[math.min(2, #legs)], at = 0.12, id = "tyre" }
		elseif trip >= self.tune.LAMPS_FROM and self.rng:chance(self.tune.LAMPS_BREAK) then
			self.nail = { leg = self.rng:pick(legs), at = 0.12, id = "lamps" }
		end
	end
	local function breaks(self: any, id: string)
		self.broken = id
		self.shaken = 0
		self.stats.broken += 1
		H.tell(self, "broken", { id = id, on = true })
		H.say(self, (WORDS :: any)[id] .. "_r1", "radio")
		self.brokeAt = self.t
	end
	function Breaks.bump(self: any)
		if not self.driver then
			return -- nobody at the wheel: that is the road, not bad driving
		end
		self.shaken += 1
		if not self.broken and self.plan.trip >= 2 and self.shaken >= self.tune.TYRE_BUMPS and not self.danger then
			breaks(self, "tyre")
		end
	end
	-- a kid from the curb is in, and the door has taken a knock
	function Breaks.landed(self: any)
		if self.plan.trip < self.tune.JAM_FROM or self.speed < self.bus.DRIVE * 0.75 then
			return
		end
		self.knocks = (self.knocks or 0) + 1
		if self.knocks >= self.tune.JAM_KNOCKS and not self.broken then
			self.knocks = 0
			breaks(self, "door")
		end
	end
	function Breaks.top(self: any): number?
		return if self.broken == "tyre" or self.broken == "boil" then self.bus.DRIVE * self.tune.LIMP else nil
	end
	function Breaks.step(self: any, dt: number)
		local tune = self.tune
		if self.phase ~= "road" then
			self.pulled = 0
			if self.phase == "workshop" and self.broken then
				H.tell(self, "broken", { id = self.broken, on = false })
				self.broken = nil
			end
			self.heat = math.max(0, self.heat - dt / 20)
			local job = self.work
			if self.phase == "trouble" and job and job.id == self.broken and job.done >= 1 then
				H.tell(self, "broken", { id = self.broken, on = false })
				self.broken, self.heat = nil, 0
			end
			return
		end
		if self.hushed then
			return
		end
		local l = self.plan.legs[self.leg]
		local n = self.nail
		if n and n.leg == self.leg and not self.broken and self.dist > n.at * H.length(self) then
			self.nail = nil
			breaks(self, n.id)
		end
		-- the kettle on the dashboard sings before it boils
		if self.plan.trip >= tune.BOIL_FROM and not self.broken then
			local was = self.heat
			self.heat =
				math.clamp(self.heat + (if self.speed > self.bus.DRIVE - 2 then dt / tune.BOIL else -dt / 8), 0, 1)
			if (was < 0.75) ~= (self.heat < 0.75) then
				H.tell(self, "kettle", { on = self.heat >= 0.75 })
			end
			if self.heat >= 1 then
				H.tell(self, "kettle", { on = false })
				breaks(self, "boil")
			end
		end
		if not self.broken then
			return
		end
		if self.brokeAt and self.t > self.brokeAt + 4 then
			self.brokeAt = nil
			local kids = H.list(self, function(r: any)
				return not r.alien and r.want ~= "asleep"
			end)
			if #kids > 0 then
				H.say(self, (WORDS :: any)[self.broken] .. "_k" .. self.rng:int(1, 2), self.rng:pick(kids).rider.id)
			end
		end
		-- the wind comes in through half a door
		if self.broken == "door" and self.t > (self.windAt or 0) then
			self.windAt = self.t + self.tune.JAM_WIND
			local cold = H.list(self, function(r: any)
				return not r.alien and not r.want and not r.up and not r.arms and not r.blanket and not r.water
			end)
			if #cold > 0 then
				H.want(self, self.rng:pick(cold), "cold")
			end
		end
		-- the pedal all the way down: it stands at the roadside. Not in the wave and not in the middle of something else
		local m = self.driver and self.members[self.driver]
		local calm = not self.danger and not l.wave and not (self.station and self.station.step == "sign")
		if m and m.slow and calm and H.length(self) - self.dist > 120 then
			self.pulled += dt
			if self.pulled > tune.PULL_OVER then
				self.pulled = 0
				H.stand(self, self.broken)
			end
		else
			self.pulled = 0
		end
	end
	function Breaks.hold(self: any, _: any, kind: string, n: number?): { any }?
		local job = self.work
		if kind == "work" and self.phase == "trouble" and job and job.done < 1 and self.bus.FIX[job.id] then
			local at = self.bus.FIX[job.id][n or 0]
			if at then
				local spare = job.id == "tyre" and (self.small.wheel or 0) > 0
				return { self.tune.FIX_TIME / (if spare then 2 else 1), at, 6 }
			end
		end
		return nil
	end
	function Breaks.state(self: any, state: any)
		state.broken = self.broken
	end
	function Breaks.test(self: any, what: string, value: any): boolean?
		if what == "break" and self.phase == "road" and not self.broken then
			breaks(self, value)
			return true
		end
		return nil
	end
	return Breaks
end
