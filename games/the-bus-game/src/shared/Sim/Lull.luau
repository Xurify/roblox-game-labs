--!strict
--[[ Lull: the quiet stretch. Once in a trip, for about 20 seconds on a road where nothing is planned, nothing new begins: no
wish, trouble, danger or call. A trip never gets longer by it: a tree further down the road moves back, bumps move to another road.
From the stop before it nobody wishes for anything new, so that what is open can be finished; while something is open it waits,
and when it can not begin at all, the next road that fits is asked. Two or three windows are foggy, whoever likes wipes them.
A piece of Sim/Trip: H is what Trip lends it. Everything that begins something by itself looks at `self.hushed`. ]]
local Mess = require("./Mess")
local Rng = require("./Rng")

return function(H: any): any
	local Lull = {}

	-- studs on this road between which nothing is planned, and where its tree lies then
	local function room(self: any, i: number): (number, number, number?)
		local tune, l = self.tune, self.plan.legs[i]
		local drive, long = self.bus.DRIVE, H.length(self, i)
		if i == self.bossLeg or l.wave or l.stop.kind == "wreck" then
			return 0, 0, nil
		end
		local cuts: { { number } } = {}
		local station = self.stations and self.stations[i]
		local shift: number? = nil
		if station then
			table.insert(cuts, { station * long - (tune.STATION_SIGN + 1) * drive, long })
		end
		local t = l.trouble
		if t then
			local at = t.at
			if not station and not l.danger and not l.change and at < tune.LULL_TROUBLE then
				at = tune.LULL_TROUBLE
				shift = at
			end
			table.insert(cuts, { at * long - drive * 0.7, long })
		end
		if l.danger then
			table.insert(cuts, { l.danger.at * long - drive * 0.5, long })
		end
		if self.nail and self.nail.leg == i then
			table.insert(cuts, { 0, long })
		end
		for _, c in { l.change or false, l.turn or false } :: { any } do
			if c then
				table.insert(cuts, { c.at * long - drive, c.at * long + (tune.DIVE_LEVER + 1) * drive })
			end
		end
		if l.change and not l.turn and l.stop.level ~= l.change.to then
			table.insert(cuts, { 0.88 * long - drive, long }) -- the lever goes back by itself
		end
		table.insert(cuts, { long - drive * 1.2, long })
		table.sort(cuts, function(a: { number }, b: { number }): boolean
			return a[1] < b[1]
		end)
		local from, best0, best1 = 0, 0, 0
		for _, c in cuts do
			if c[1] - from > best1 - best0 then
				best0, best1 = from, c[1]
			end
			from = math.max(from, c[2])
		end
		return best0, best1, shift
	end
	Lull.room = room

	function Lull.new(self: any)
		self.hushed, self.settles, self.lull, self.lullDone = false, false, nil, false
		self.lullLeg, self.lullBumps = nil :: number?, {} :: { any }
		self.stats.lulls, self.stats.lullTime = 0, 0
		self.lullRng = Rng.new(self.plan.seed * 41 + self.plan.trip * 6007)
		self.lullFits = {} :: { number }
		local tune, legs = self.tune, self.plan.legs
		local weights, all = {}, 0
		for i = 2, #legs - 1 do
			local a, b = room(self, i)
			if (b - a) / self.bus.DRIVE >= tune.LULL_LEAST then
				-- best before something bigger, and where it does not have to be cut short
				local next_ = legs[i + 1]
				local big = legs[i].trouble or next_.wave or next_.trouble or next_.danger
				local w = (if big then 3 else 1) * (if (b - a) / self.bus.DRIVE >= tune.LULL - 4 then 2 else 1)
				table.insert(self.lullFits, i)
				table.insert(weights, w)
				all += w
			end
		end
		local k = self.lullRng:next() * all
		for n, i in self.lullFits do
			k -= weights[n]
			if k <= 0 then
				self.lullLeg = i
				break
			end
		end
		-- A road that is a little too short borrows some seconds from the longest one: the trip stays as long as it was
		for _, i in self.lullFits do
			local a, b = room(self, i)
			local less = tune.LULL + 0.5 - (b - a) / self.bus.DRIVE
			local from, most = nil :: number?, tune.LULL_LENDS
			for n, l in legs do
				if l.seconds > most and not table.find(self.lullFits, n) and n ~= self.bossLeg then
					from, most = n, l.seconds
				end
			end
			if from and less > 0 and not legs[i].trouble and not (self.stations and self.stations[i]) then
				less = math.min(less, tune.LULL_BORROWS)
				legs[i].seconds += less
				legs[from].seconds -= less
			end
		end
	end

	-- the road is told before it is driven, for the pictures of whoever is on board
	local function told(self: any, l: any)
		H.tell(self, "lull", {
			step = "road",
			leg = self.leg,
			bumps = table.clone(l.bumps),
			trouble = l.trouble and l.trouble.at,
		})
	end
	local function nextFit(self: any)
		local after = nil
		for _, i in self.lullFits do
			if i > self.leg and not after then
				after = i
			end
		end
		self.lullLeg = after
	end
	function Lull.leg(self: any, l: any)
		if self.lull then
			Lull.over(self)
		end
		if not self.lullDone and self.leg == self.lullLeg then
			local a, b, shift = room(self, self.leg)
			-- the last road that fits: a shorter one is better than none
			local least = if self.leg == self.lullFits[#self.lullFits]
				then self.tune.LULL_SHORT
				else self.tune.LULL_LEAST
			local first, last = a, b - least * self.bus.DRIVE
			local spare = math.max(0, (b - a) - self.tune.LULL * self.bus.DRIVE)
			first += spare * self.lullRng:next()
			self.lullAt = { from = first, last = last, to = b }
			if shift then
				l.trouble.at = shift
			end
			local kept = {}
			for _, x in l.bumps do
				local at = x.at * H.length(self)
				table.insert(if at > a - 20 and at < b + 20 then self.lullBumps else kept, x)
			end
			l.bumps = kept
			told(self, l)
		elseif #self.lullBumps > 0 and not l.wave and self.leg > 1 and self.leg < #self.plan.legs then
			-- the stones that did not lie there lie here
			if #l.bumps < 5 and l.seconds >= self.tune.SHORT then
				local x = table.remove(self.lullBumps) :: any
				l.bumps = table.clone(l.bumps)
				table.insert(l.bumps, { at = 0.18 + 0.64 * self.lullRng:next(), x = x.x })
				table.sort(l.bumps, function(p: any, q: any)
					return p.at < q.at
				end)
				told(self, l)
			end
		end
	end

	-- Something that waits for a paw. Not what can wait until later: a damp blanket, a kid that will tell something at home
	local function open(self: any): boolean
		for _, r in self.riders do
			if r.want and r.want ~= "asleep" or r.frozen then
				return true
			end
		end
		for _, w in self.windows do
			if w.open and (not w.air or self.t - w.air > self.tune.AIR * 0.8) then
				return true
			end
		end
		for n, on in self.lamps do
			if not on and not self.gone["lamp" .. n] and self.t > self.relit + self.tune.RELIGHT then
				return true
			end
		end
		for _, a in self.aliens do
			if a.mode == "own" and a.known then
				return true
			end
		end
		for _, m in self.members do
			if m.curled then
				return true
			end
		end
		-- on the last road that fits a puddle can wait: every trip has its quiet stretch
		local last = self.lullFits[#self.lullFits]
		local wet = Mess.puddles(self.mess) > 0 and not (last and self.leg >= last)
		return wet or #self.leaks > 0 or (H.pieces(self, "jobs") or 0) > 0
	end
	local function calm(self: any): boolean
		return self.phase == "road"
			and not self.danger
			and not self.waving
			and not self.pullTo
			and not self.boss
			and not self.walker
			and not self.packer
			and not self.plot -- a fake is up to something (Bold), or sneaks to the switches (Panel)
			and not self.fiddler
			and not self.rover
			and not self.story
			-- a quiet trip has so little on its roads that the quiet stretch would begin before the story on them
			and not (self.plan.quiet and self.tale and self.tale.leg == self.leg)
			and not self.broken
			and not (self.station and self.station.step == "sign")
			and not H.chase(self)
			and self.driver ~= nil
			and self.lead > self.tune.LULL_LEAD
			and not open(self)
	end
	Lull.calm = calm

	local function begin(self: any, seconds: number)
		self.hushed, self.settles, self.lullDone = true, false, true
		self.stats.lulls += 1
		local panes: { number } = {}
		local shut = {}
		for n, w in self.windows do
			if not w.open and not w.curtain then
				table.insert(shut, n)
			end
		end
		self.lullRng:shuffle(shut)
		for i = 1, math.min(#shut, self.tune.LULL_PANES) do
			table.insert(panes, shut[i])
		end
		self.lull = { till = self.t + seconds, since = self.t, panes = panes }
		H.tell(self, "lull", { step = "on", seconds = seconds, panes = table.clone(panes) })
	end
	function Lull.over(self: any)
		local q = self.lull
		if q then
			self.stats.lullTime += self.t - q.since
			self.lull, self.hushed = nil, false
			H.tell(self, "lull", { step = "off" })
		end
	end

	function Lull.step(self: any, _: number)
		if self.lull then
			if self.t > self.lull.till or self.phase ~= "road" or not self.lull.forced and not calm(self) then
				Lull.over(self)
			end
			return
		end
		local leg = self.lullLeg
		if self.lullDone or not leg then
			self.settles = false
			return
		end
		-- from the stop before it on nothing new is wished for
		self.settles = leg == self.leg
			or leg == self.leg + 1
				and (
					self.phase == "stop"
					-- the last chance: a little earlier, so that it does not fail because of one late wish
					or leg == self.lullFits[#self.lullFits] and self.dist > H.length(self) * 0.6
				)
		if leg < self.leg then
			nextFit(self)
		elseif leg == self.leg and self.phase == "road" and self.lullAt then
			local at = self.lullAt
			if self.dist > at.last or self.dist > at.to then
				self.settles = false
				nextFit(self)
			elseif self.dist >= at.from and calm(self) then
				local drive = self.bus.DRIVE
				-- the bus still has to get up to its speed
				local slow = math.max(0, drive - self.speed) ^ 2 / (2 * self.tune.SPEED_UP * drive)
				begin(self, math.min(self.tune.LULL, (at.to - self.dist) / drive + slow))
			end
		end
	end

	-- a foggy window: nice to do, nobody is paid for it and nothing happens to whoever leaves it
	function Lull.hold(self: any, _: any, kind: string, n: number?): { any }?
		if kind == "pane" and n and self.lull and table.find(self.lull.panes, n) then
			return { self.tune.LULL_WIPE, self.bus.WINDOWS[n].at.Position, 6 }
		end
		return nil
	end
	function Lull.done(self: any, kind: string, n: number?, by: number): boolean?
		if kind ~= "pane" then
			return nil
		end
		local at = self.lull and n and table.find(self.lull.panes, n)
		if at then
			table.remove(self.lull.panes, at)
			H.tell(self, "pane", { n = n, by = by })
		end
		return true
	end
	function Lull.state(self: any, state: any)
		state.lull = self.lull and { left = self.lull.till - self.t, panes = table.clone(self.lull.panes) }
	end
	function Lull.test(self: any, what: string): boolean?
		if what ~= "lull" then
			return nil
		end
		if self.phase == "road" and not self.lull then
			begin(self, self.tune.LULL)
			-- also when something is open: the tester wants to see it
			self.lull.forced = true
		end
		return true
	end
	return Lull
end
