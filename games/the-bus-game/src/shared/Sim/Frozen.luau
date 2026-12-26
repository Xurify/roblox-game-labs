--!strict
--[[ Frozen: in some storm waves one kid gets stiff with cold (docs/what-connects.md, number 2). It stays in its seat with a clock
over its head. The heating of its row thaws it slowly, a blanket or a cocoa thaws it slowly, both together twice as fast. Too
late: it is one block of ice, chills everybody beside it, does not get off anywhere, and if the boss sees it that costs coins.
The same warm things still help then, they only take longer.
A piece of Sim/Trip: H is what Trip lends it.
  tell "frozen" { id, seconds }, "thawing" { id, k, n } k = 0 to 1, n = how many warm things, "thaw" { id, by } or { id, late } ]]

return function(H: any): any
	local Frozen = {}

	function Frozen.new(self: any)
		self.freezeAt = nil -- studs on this leg
	end
	function Frozen.leg(self: any, l: any)
		self.freezeAt = nil
		local tune = self.tune
		if not l.wave or self.plan.trip < tune.FROZEN_FROM or not self.rng:chance(tune.FROZEN) then
			return
		end
		-- one steers and one stands in the door: with one or two it comes when the last kid at the kerb is in
		local w = l.wave
		local alone = #self.order <= 2
		local k = if alone then w.kids[#w.kids].at + 0.03 else w.from + (w.to - w.from) * (0.15 + self.rng:next() * 0.2)
		self.freezeAt = k * H.length(self)
	end
	local function freeze(self: any): boolean
		-- the quietest one. Whoever sits warm already does not freeze, as long as there is somebody else
		local function quiet(r: any): boolean
			return not r.alien
				and not r.want
				and not r.up
				and not r.arms
				and not r.helps
				and not r.rider.costume
				and not r.rove
				and not H.actor(self, r)
		end
		local kids = H.list(self, function(r: any)
			return quiet(r) and not r.blanket and not (self.on.panel and H.panel.warm(self, self.bus.SEATS[r.seat].row))
		end)
		if #kids == 0 then
			kids = H.list(self, quiet)
		end
		if #kids == 0 then
			return false
		end
		local r = self.rng:pick(kids)
		r.frozen, r.froze = self.tune.FROZEN_TIME, self.t
		r.thaw, r.wrapped, r.thawTold = 0, r.blanket == true, 0
		self.stats.frozen += 1
		H.want(self, r, "frozen")
		H.tell(self, "frozen", { id = r.rider.id, seconds = r.frozen })
		H.say(self, "frz_radio_" .. self.rng:int(1, 2), "radio")
		return true
	end
	local function beside(self: any, r: any): { any }
		local at = H.seatAt(self, r.seat)
		return H.list(self, function(o: any)
			return o ~= r and not o.alien and not o.up and H.flat(H.seatAt(self, o.seat), at) < 6.5
		end)
	end
	local function late(self: any, r: any)
		r.frozen, r.iced, r.mood = 0, true, 0
		self.stats.iced = (self.stats.iced or 0) + 1
		local caught = {}
		for _, o in beside(self, r) do
			if #caught < 2 and not o.iced then
				o.sneezes, o.sneezeAt = true, self.t + 6 + self.rng:next() * 6
				o.mood = math.max(0, o.mood - 0.1)
				table.insert(caught, o.rider.id)
			end
		end
		H.tell(self, "thaw", { id = r.rider.id, late = true, caught = caught })
		if #caught > 0 then
			H.say(self, "frz_late_" .. self.rng:int(1, 4), caught[1])
		end
	end
	-- it can move again
	local function free(self: any, r: any)
		local id, by = r.rider.id, r.thawBy
		r.frozen, r.iced, r.wrapped, r.thaw, r.thawBy = nil, nil, nil, nil, nil
		H.want(self, r, nil)
		r.mood = math.min(1, r.mood + 0.3)
		self.stats.warmed += 1
		self.coins += self.tune.PAY.carried
		H.credit(self, by, "blankets", 1, "thaw")
		H.tell(self, "thaw", { id = id, by = by })
		local m = by and self.members[by]
		if m then
			H.braver(self, m, self.tune.CARRY_COURAGE, "kid")
		end
		H.say(self, "frz_warm_" .. self.rng:int(1, 5), id)
	end
	-- how many warm things it has: the heating of its row, and what somebody gave it
	local function warmth(self: any, r: any): number
		local h = self.on.panel and H.panel.under(self, r)
		local row = h and h.on and h.k >= 0.5
		if row and not r.thawBy then
			r.thawBy = h.by
		end
		return (if row then 1 else 0) + (if r.wrapped then 1 else 0)
	end
	local function thawing(self: any, r: any, dt: number): boolean
		local n = warmth(self, r)
		r.thaw = (r.thaw or 0) + n * dt / self.tune.THAW / (if r.iced then self.tune.THAW_ICE else 1)
		if n > 0 and self.t > (r.thawTold or 0) then
			r.thawTold = self.t + 0.5
			H.tell(self, "thawing", { id = r.rider.id, k = math.min(1, r.thaw), n = n })
		end
		if r.thaw >= 1 then
			free(self, r)
			return true
		end
		return false
	end
	function Frozen.step(self: any, dt: number)
		if self.phase == "road" and self.freezeAt and self.dist > self.freezeAt then
			self.freezeAt = nil
			freeze(self)
		end
		for id, r in self.riders do
			if r.iced then
				r.up = nil
				for _, o in beside(self, r) do
					o.mood = math.max(0, o.mood - self.tune.ICE_CHILL * dt)
				end
				thawing(self, r, dt)
			elseif r.frozen then
				if r.up then
					-- its stop is here: its mother has a blanket
					r.frozen = nil
				elseif not thawing(self, r, dt) and self.phase ~= "caught" then
					local before = self.t - r.froze
					r.frozen -= dt
					if before < 3 and before + dt >= 3 then
						H.say(self, "frz_self_" .. self.rng:int(1, 3), id)
					elseif before < 8 and before + dt >= 8 then
						local o = beside(self, r)
						if #o > 0 then
							H.say(self, "frz_kid_" .. self.rng:int(1, 5), self.rng:pick(o).rider.id)
						end
					end
					if r.frozen <= 0 then
						late(self, r)
					end
				end
			elseif r.sneezes and not r.up and self.t > r.sneezeAt then
				r.sneezeAt = self.t + 9 + self.rng:next() * 7
				H.tell(self, "sneeze", { id = id })
				H.pieces(self, "sneezed", r)
			end
		end
	end
	-- a blanket or a cocoa for it
	function Frozen.gave(_: any, m: any, r: any)
		if r.frozen and not r.wrapped then
			r.wrapped, r.thawBy = true, m.user
		end
	end
	function Frozen.state(self: any, state: any)
		for _, s in state.riders do
			local r = self.riders[s.rider.id]
			if r then
				s.frozen, s.sneezes, s.iced, s.thaw = r.frozen, r.sneezes, r.iced, r.thaw
			end
		end
	end
	function Frozen.test(self: any, what: string): boolean?
		if what == "frozen" and self.phase == "road" then
			freeze(self)
			return true
		end
		return nil
	end
	return Frozen
end
