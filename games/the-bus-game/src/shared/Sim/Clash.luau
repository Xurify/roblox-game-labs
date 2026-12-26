--!strict
--[[ Clash: two problems at once that want opposite things (docs/dangers.md, "They get in each other's way"; the owner, 2026-12-25).
  The Tapper and a hot kid: he goes when the curtain is shut, but behind a shut curtain comes no air. The window across the aisle
    cools the kid just as well.
  Fire and a thirsty kid: foam puts the fire out, and after that nobody gets cocoa from the machine for a while. A mug taken out in
    time helps: a full one before it burns, or a burnt one out of the flames (Sim/Kind).
One alone can do both: at least 6 s lie between the two deadlines. A piece of Sim/Trip: H is what Trip lends it. ]]

return function(H: any): any
	local Clash = {}

	local function on(self: any): boolean
		return self.plan.trip >= self.tune.CLASH_FROM
	end
	-- somebody who wants nothing yet, the nearest first
	local function calm(self: any, at: any, ok: (any) -> boolean): any
		local kids = H.list(self, function(r: any)
			return not r.alien
				and not r.want
				and not r.up
				and not r.arms
				and not r.helps
				and not r.rider.costume
				and self.t > r.busy
				and ok(r)
		end)
		table.sort(kids, function(a: any, b: any)
			return H.flat(H.seatAt(self, a.seat), at) < H.flat(H.seatAt(self, b.seat), at)
		end)
		return kids[1]
	end
	-- a danger shows its sign: who gets in its way?
	function Clash.clash(self: any, d: any)
		if d.kind or not self.clashNow and not (on(self) and self.rng:chance(self.tune.CLASH)) then
			return
		end
		self.clashNow = nil
		local kid, want, line = nil, "hot", "k_hot"
		if d.id == "tapper" then
			local w = self.bus.WINDOWS[d.n]
			kid = calm(self, d.at, function(r: any)
				local seat = self.bus.SEATS[r.seat]
				return seat.row == w.row and seat.side == w.side
			end)
		elseif d.id == "fire" then
			want, line = "thirsty", "k_thirst"
			kid = calm(self, d.at, function()
				return true
			end)
		end
		if kid then
			d.clash = kid.rider.id
			self.pair = { kid = kid.rider.id, want = want, danger = d, wrong = self.stats.dangersWrong }
			-- instead of the next wish, not on top of it: it should be tangled, not more
			local people = math.min(H.active(self), 4)
			self.wantAt = math.max(self.wantAt, self.t) + self.tune.WANT[people]
			self.stats.clash = (self.stats.clash or 0) + 1
			H.want(self, kid, want)
			H.say(self, H.line(self, line, 8), kid.rider.id)
		end
	end
	-- both of them, and nobody forgotten: that was clever
	local function solved(self: any)
		local p = self.pair
		if not p then
			return
		end
		local r = self.riders[p.kid]
		if not r or self.stats.dangersWrong > p.wrong then
			self.pair = nil
		elseif self.danger ~= p.danger and r.want ~= p.want then
			self.pair = nil
			self.stats.untangled = (self.stats.untangled or 0) + 1
			H.setLead(self, self.tune.CLASH_LEAD, "clean")
		end
	end
	function Clash.gaveUp(self: any, r: any)
		if self.pair and self.pair.kid == r.rider.id then
			self.pair = nil
		end
	end
	-- foam in the cocoa
	function Clash.sprayed(self: any)
		if on(self) then
			self.noCocoa = math.max(self.noCocoa or 0, self.t + self.tune.CLASH_FOAM)
		end
	end
	function Clash.use(self: any, m: any, kind: string, n: number?): boolean?
		local d = self.danger
		if kind == "mug" and n and on(self) and d and d.id == "fire" and d.step == "here" then
			H.tell(self, "no", { job = "mug:" .. n }, m.user)
			return true -- it burns: only the mug that is held into the flames gets something
		end
		return nil
	end
	function Clash.step(self: any)
		solved(self)
		-- a window that is open already does it, too, as soon as nothing hangs before it
		for _, r in self.riders do
			if r.want == "hot" then
				local row = self.bus.SEATS[r.seat].row
				for _, w in { self.windows[row], self.windows[row + 5] } do
					if w.open and not w.curtain then
						H.cooled(self, r)
						break
					end
				end
			end
		end
	end
	function Clash.test(self: any, what: string, value: any): boolean?
		if what ~= "clash" then
			return nil
		end
		self.plan.trip = math.max(self.plan.trip, self.tune.CLASH_FROM)
		self.clashNow = true
		return self:test("danger", value)
	end
	return Clash
end
