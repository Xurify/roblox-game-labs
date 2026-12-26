--!strict
--[[ Lock: on a straight stretch the driver locks the wheel for about ten seconds and may leave the seat. The bus rolls on in its
lane, 3 s before the end there is a sign, and whoever is not back lets it roll out as always when nobody drives.
A piece of Sim/Trip: H is what Trip lends it.

  job: use "lock", only at the wheel
  tell "lock" { seconds, by }  it holds.  { left = 3 }  soon over.  { seconds = 0 }  over ]]
local Stations = require("./Stations")

return function(H: any): any
	local Lock = {}

	function Lock.new(self: any)
		self.lock, self.lockAt = nil, 0
	end
	function Lock.leg(self: any)
		self.lock = nil
	end
	-- seconds until something ahead needs hands at the wheel
	function Lock.clear(self: any): number
		local l = self.plan.legs[self.leg]
		if self.phase ~= "road" or not l then
			return 0
		end
		local tune, long = self.tune, H.length(self)
		local first = long - self.bus.DRIVE * 2 -- the stop itself: somebody should be there for the door and the kids
		local function at(studs: number)
			if studs > self.dist - 10 then
				first = math.min(first, studs)
			end
		end
		for i = self.bumpNext, #l.bumps do
			if math.abs(self.x - l.bumps[i].x) < tune.BUMP_WIDE + 0.08 then
				at(l.bumps[i].at * long)
			end
		end
		if l.danger and not self.dangerDone then
			at(l.danger.at * long)
		end
		if l.trouble and not self.troubleDone then
			at(l.trouble.at * long)
		end
		if l.wave and self.dist < l.wave.to * long then
			at(math.max(self.dist, l.wave.from * long - self.bus.DRIVE * 2))
		end
		-- the lever: a change on the way, one before the stop
		if l.change and self.changeStep < 1 then
			at(l.change.at * long)
		end
		if l.turn and self.changeStep < 3 then
			at(l.turn.at * long)
		elseif l.stop.level ~= (if l.change and self.changeStep < 2 then l.change.to else self.water) then
			at(long * 0.88)
		end
		local station = Stations.of(self.plan, tune)[self.leg]
		if station then
			at(station * long - tune.STATION_SIGN * self.bus.DRIVE)
		end
		return (first - self.dist) / self.bus.DRIVE
	end
	function Lock.may(self: any): boolean
		return self.plan.trip >= self.tune.LOCK_FROM
			and self.phase == "road"
			and not self.lock
			and self.t >= self.lockAt
			and self.speed > 30
			and not self.waving
			and not self.danger
			and not self.pullTo
			and not self.broken
			and not self.walker
			and not self.station
			and not self.fuse
			and Lock.clear(self) >= self.tune.LOCK_LEAST
	end
	local function over(self: any)
		self.lock, self.lockAt = nil, self.t + self.tune.LOCK_AGAIN
		H.tell(self, "lock", { seconds = 0 })
	end
	function Lock.use(self: any, m: any, kind: string): boolean?
		if kind ~= "lock" then
			return nil
		end
		if self.lock and self.driver == m.user then
			over(self)
			return true
		end
		if self.driver ~= m.user or not Lock.may(self) or not H.panel.reach(self, m) then
			H.tell(self, "no", { job = "lock" }, m.user)
			return true
		end
		local seconds = math.min(self.tune.LOCK, Lock.clear(self))
		self.lock = { till = self.t + seconds, by = m.user, warned = false }
		self.stats.locks = (self.stats.locks or 0) + 1
		H.tell(self, "lock", { seconds = seconds, by = m.user })
		return true
	end
	function Lock.step(self: any)
		local x = self.lock
		if not x then
			return
		end
		local m = self.driver and self.members[self.driver]
		if self.phase ~= "road" or m and (math.abs(m.steer) > 0.3 or m.slow) then
			over(self) -- somebody drives
			return
		end
		-- something came that nobody could know of
		if self.danger or self.waving or self.pullTo or self.broken then
			x.till = math.min(x.till, self.t + self.tune.LOCK_WARN)
		end
		if not x.warned and self.t >= x.till - self.tune.LOCK_WARN then
			x.warned = true
			H.tell(self, "lock", { left = self.tune.LOCK_WARN })
		end
		if self.t >= x.till then
			over(self)
		end
	end
	function Lock.top(self: any): number?
		return if self.lock and not self.driver then self.bus.DRIVE else nil
	end
	function Lock.state(self: any, state: any)
		local x = self.lock
		state.lock = x and { seconds = x.till - self.t, by = x.by }
	end
	function Lock.test(self: any, what: string): boolean?
		if what ~= "lock" then
			return nil
		end
		self.lock = { till = self.t + self.tune.LOCK, by = self.driver or self.order[1], warned = false }
		H.tell(self, "lock", { seconds = self.tune.LOCK, by = self.lock.by })
		return true
	end
	return Lock
end
