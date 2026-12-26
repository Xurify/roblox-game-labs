--!strict
--[[ Roof: something on the roof works loose: a suitcase, a parcel, the ladder. One hears it knock, and through the hatch in the ceiling
and past a window one sees it. Up through the hatch and tie it down (hold): one alone needs twice as long as two (Sim/Both). If
nobody comes it falls off, and at the next stop somebody hands it back, wet and a little offended. Its owner is sad until then.
Nothing is ever lost.
Which trip: from trip ROOF.FROM on, on a road that nobody else wants, above water, and never on a trip on which the balloon lies on
the roof (Sim/SkyWay): there is no room beside it.
A piece of Sim/Trip: H is what Trip lends it.

  jobs: hold "strap" at BusPlan.HATCH
  tell "roof" { step, what, side?, left?, owner?, by? }
        "loose"  it knocks. what = "case" "parcel" "ladder", side = -1 or 1, left = seconds until it falls
        "tied" "fell" "back" ]]
local Rng = require("./Rng")
local SkyWay = require("./SkyWay")

return function(H: any): any
	local Roof = {}
	Roof.WHAT = { "case", "parcel", "ladder" }

	-- a tree or a gas station on that road is fine: the bus stands, and nothing slides
	local function plan(self: any, dice: any): number?
		local tune, legs, trip = self.tune.ROOF, self.plan.legs, self.plan.trip
		local lucky = dice:chance(tune.CHANCE)
		if trip < tune.FROM or self.plan.sunny or SkyWay.visits(trip) or not lucky then
			return nil
		end
		local c = self.cockpit
		local fits = {}
		for i = 2, #legs - 1 do
			local l = legs[i]
			local busy = l.danger
				or l.wave
				or l.change
				or l.turn
				or l.stop.level == "dive"
				or l.stop.kind == "wreck"
				or l.seconds < tune.ROAD
				or i == self.bossLeg
				or i == self.lullLeg
				or self.late and (self.late.leg == i or self.late.stop == i)
				or self.tale and (self.tale.leg == i or self.tale.leg == i + 1) -- it may still knock on the next road
				or self.nail and self.nail.leg == i
				or c and (c.runLeg == i or c.dims[i])
			if not busy then
				table.insert(fits, i)
			end
		end
		return if #fits > 0 then dice:pick(fits) else nil
	end

	function Roof.new(self: any)
		-- its own generator: everything else on the trip stays as it was
		local dice: any = Rng.new(self.plan.seed * 59 + self.plan.trip * 3301)
		self.roofRng = dice
		self.strap = nil :: any -- (self.roof is the kid that sits up there)
		self.roofLeg = plan(self, dice)
	end

	local function tell(self: any, step: string, by: number?)
		local x = self.strap
		H.tell(self, "roof", {
			step = step,
			what = x.what,
			side = x.side,
			left = if step == "loose" then x.left else nil,
			owner = x.owner,
			by = by,
		})
	end
	-- the kid whose thing it is, if it is still on board
	local function mood(self: any, by: number)
		local r = self.riders[self.strap.owner or 0]
		if r then
			r.mood = math.clamp(r.mood + by, 0, 1)
		end
	end
	local function starts(self: any, what: string?)
		local dice, kids =
			self.roofRng, H.list(self, function(r: any)
				return not r.alien and r.want ~= "asleep"
			end)
		what = what or dice:pick(Roof.WHAT)
		self.strap = {
			what = what,
			side = if dice:chance(0.5) then 1 else -1,
			left = self.tune.ROOF.TIME,
			step = "loose",
			owner = if what ~= "ladder" and #kids > 0 then dice:pick(kids).rider.id else nil,
		}
		self.stats.roof = (self.stats.roof or 0) + 1
		tell(self, "loose")
		if #kids > 0 then
			local own = self.strap.owner ~= nil and dice:chance(0.5)
			H.say(
				self,
				if own then "roof_kid_3" else "roof_kid_" .. dice:int(1, 2),
				self.strap.owner or kids[1].rider.id
			)
		end
	end
	local function falls(self: any)
		local x = self.strap
		x.step, x.since = "fell", self.t
		self.stats.roofFell = (self.stats.roofFell or 0) + 1
		mood(self, -self.tune.ROOF.SAD)
		tell(self, "fell")
		local kids = H.list(self, function(r: any)
			return r.want ~= "asleep"
		end)
		if #kids > 0 then
			H.say(self, "roof_fell_1", self.roofRng:pick(kids).rider.id)
		end
	end
	local function back(self: any, by: any)
		mood(self, self.tune.ROOF.SAD)
		tell(self, "back")
		if by then
			H.say(self, if by == "family" then "roof_back_" .. self.roofRng:int(1, 2) else "roof_back_3", by)
		end
		self.strap = nil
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
			and H.openJobs(self) <= H.active(self) -- never one thing more than there are paws
	end

	function Roof.step(self: any, dt: number)
		local tune, x = self.tune.ROOF, self.strap
		if not x then
			if self.leg == self.roofLeg and self.t - self.since > tune.AFTER and calm(self) then
				self.roofLeg = nil
				if (H.length(self) - self.dist) / self.bus.DRIVE > tune.LEAST then
					starts(self)
				end
			end
			return
		end
		if x.step == "loose" then
			-- it only slides while the bus drives, and not under somebody's paws
			if self.phase == "road" and not self.holds.strap then
				x.left -= dt
			end
			local wet = self.water == "dive" or self.water == "air" or self.pullTo == "dive" or self.pullTo == "air"
			if x.left <= 0 or wet then
				falls(self)
			end
		elseif self.phase == "stop" and self.door and self.t - self.since > tune.BACK then
			-- who finds it lives where the bus stops
			local l = self.plan.legs[self.leg]
			back(self, if l.stop.kind == "home" then "family" else "radio")
		end
	end

	function Roof.hold(self: any, m: any, kind: string, _: number?): { any }?
		if kind ~= "strap" then
			return nil
		end
		local x = self.strap
		local paws = not m or m.item ~= "alien" and m.item ~= "kid"
		return if x and x.step == "loose" and paws then { self.tune.ROOF.TIE, self.bus.HATCH, 6 } else { 0, nil, 0 }
	end
	function Roof.done(self: any, kind: string, _: number?, by: number): boolean?
		if kind ~= "strap" then
			return nil
		end
		local x = self.strap
		if x and x.step == "loose" then
			self.stats.roofTied = (self.stats.roofTied or 0) + 1
			H.credit(self, by, "fixer", 1, "strap")
			H.setLead(self, self.tune.ROOF.GAIN[math.clamp(H.active(self), 1, 4)], "clean")
			tell(self, "tied", by)
			local r = self.riders[x.owner or 0]
			if r and r.want ~= "asleep" then
				H.say(self, "roof_ok_1", x.owner)
			end
			self.strap = nil
		end
		return true
	end
	-- no Roof.jobs: it is not urgent. Counted as open work it held up everything else, and crews lost more often (measured)
	function Roof.ends(self: any)
		if self.strap and self.strap.step == "fell" then
			-- the garage has everything that was found on the road
			back(self, nil)
		elseif self.strap then
			tell(self, "tied") -- somebody in the garage does it
			self.strap = nil
		end
	end
	function Roof.state(self: any, state: any)
		local x = self.strap
		state.roof = x and { step = x.step, what = x.what, side = x.side, left = x.left, owner = x.owner }
	end
	function Roof.test(self: any, what: string, value: any): boolean?
		if what ~= "roof" then
			return nil
		end
		local x = self.strap
		if value == "falls" then
			if not x then
				starts(self, "case")
				x = self.strap
			end
			if x.step == "loose" then
				falls(self)
			end
		elseif not x and self.phase == "road" and self.water ~= "dive" and self.water ~= "air" then
			starts(self, value)
		end
		return true
	end
	return Roof
end
