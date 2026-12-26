--!strict
--[[ Strange: the dangers after the first four (docs/briefs/dangers-two.md). Each asks for something the crew can already do.
  substitute    a tall teacher walks through the bus: whoever is in the aisle stands still, and nobody honks
  otherbus      a dark bus drives beside us: honk twice
  boots         wet prints come up the aisle: wipe them before they reach a seat
  falsestation  a petrol station that is none: drive past it on the left
  eye           something large looks in: draw the curtains on its side
  light         two lights in the fog: steer to the one that blinks
A piece of Sim/Trip: H is what Trip lends it. Trip counts the sign and calls the end; here is only what happens in between. ]]
type V = Vector3

return function(H: any): any
	local Strange = {}
	-- where she gets on, where the prints come in, and how the lines of each are called
	local LINES: { [string]: string } =
		{ substitute = "sub", otherbus = "oth", boots = "ftp", falsestation = "stn", eye = "eye", light = "lgt" }

	local function kidSays(self: any, id: string)
		local kids = H.list(self, function(r: any)
			return not r.alien and r.want ~= "asleep"
		end)
		if #kids > 0 then
			H.say(self, id, self.rng:pick(kids).rider.id)
		end
	end
	local function over(self: any, d: any, right: boolean, by: number?)
		if right then
			kidSays(self, "dng_" .. LINES[d.id] .. "_e" .. self.rng:int(1, 2))
		end
		if d.id == "boots" then
			-- and all the others dry up
			for i = #self.mess, 1, -1 do
				local x = self.mess[i]
				if x.what == "boots" then
					table.remove(self.mess, i)
					H.tell(self, "clean", { id = x.id, at = x.at })
				end
			end
		end
		H.dangerEnd(self, d, right, by)
	end

	-- its sign begins
	function Strange.strange(self: any, d: any)
		local line = LINES[d.id]
		if not line then
			return
		end
		local bus = self.bus
		H.say(self, "dng_" .. line .. "_r1", "radio")
		if d.id == "falsestation" or d.id == "light" then
			d.dist = self.dist + self.tune.STRANGE_FAR
			-- the station is always at the kerb, on the right. The light that blinks is on one side or the other
			d.side = if d.id == "light" and self.rng:chance(0.5) then -1 else 1
		elseif d.id == "eye" then
			d.side = if self.rng:chance(0.5) then -1 else 1
			d.at = bus.WINDOWS[if d.side < 0 then 3 else 8].at.Position
			for n, w in self.windows do
				-- one that is drawn already would be no work
				if w.curtain and Strange.onSide(self, n, d.side) then
					w.curtain = false
					H.tell(self, "window", { n = n, open = w.open, curtain = false })
				end
			end
		elseif d.id == "substitute" then
			d.at = H.vec(self, 0, self.tune.SUB_START)
			d.stood = {}
		elseif d.id == "boots" then
			d.at = H.vec(self, 0, self.tune.SUB_START)
			d.steps, d.nextStep = 0, 0
		elseif d.id == "otherbus" then
			d.honks = 0
		end
	end
	function Strange.onSide(self: any, n: number, side: number): boolean
		return (self.bus.WINDOWS[n].side == "L") == (side < 0) and self.bus.WINDOWS[n].row <= 3
	end

	-- the horn. Twice sends the other bus away; to the teacher it is the end of the lesson
	function Strange.honked(self: any, m: any)
		local d = self.danger
		if not d or d.kind then
			return
		end
		if d.id == "otherbus" then
			d.honks += 1
			d.by = m.user
			if d.honks >= 2 and d.step == "here" then
				over(self, d, true, m.user)
			end
		elseif d.id == "substitute" and d.step == "here" then
			H.say(self, "dng_sub_t2", "sign")
			over(self, d, false, m.user)
		end
	end
	function Strange.scrubbed(self: any, m: any, by: number)
		local d = self.danger
		if d and d.id == "boots" and d.step == "here" and m.id == d.last then
			-- the newest print is gone: whoever makes them has nothing left to stand on
			over(self, d, true, by)
		end
	end

	-- how far she has come, 0 at the front to 1 at the back
	function Strange.walked(self: any, d: any): number
		return math.clamp((self.t - d.since) / self.tune.SUB_WALK, 0, 1)
	end

	function Strange.danger(self: any, d: any, dt: number): boolean?
		if not LINES[d.id] or d.step ~= "here" then
			return nil
		end
		local tune = self.tune
		local since = self.t - d.since
		if not d.spoke then
			d.spoke = true
			kidSays(self, "dng_" .. LINES[d.id] .. "_k" .. self.rng:int(1, 3))
		end
		if d.id == "substitute" then
			local k = Strange.walked(self, d)
			d.at = H.vec(self, 0, tune.SUB_START + (tune.SUB_END - tune.SUB_START) * k)
			for _, u in self.order do
				local m = self.members[u]
				-- whoever drives has to move, and so do bots who are on their way to something burning
				if not m.at or not m.inside or self.driver == u then
					d.stood[u] = nil
					continue
				end
				local close = H.flat(m.at, d.at) < tune.SUB_NEAR
				local from = d.stood[u]
				if not close or not from then
					-- from here on it counts, with a second to come to a stop
					d.stood[u] = if close then { at = m.at, till = self.t + 1 } else nil
				elseif self.t < from.till then
					from.at = m.at
				elseif H.flat(m.at, from.at) > tune.SUB_STILL then
					H.say(self, "dng_sub_t5", "sign")
					over(self, d, false, u)
					return true
				end
			end
			if not d.half and k > 0.4 then
				d.half = true
				H.say(self, "dng_sub_t" .. self.rng:pick({ 1, 3, 4 }), "sign")
			end
			if k >= 1 then
				H.say(self, "dng_sub_t6", "sign")
				over(self, d, true, nil)
			end
		elseif d.id == "otherbus" then
			if d.honks >= 2 then
				over(self, d, true, d.by)
			elseif since > tune.OTHER then
				over(self, d, false)
			end
		elseif d.id == "boots" then
			-- while somebody wipes the newest one, whoever makes them stands still
			local busy = d.last and self.holds["mess:" .. d.last]
			if busy then
				d.nextStep = math.max(d.nextStep, self.t + 0.6)
			elseif self.t >= d.nextStep then
				d.nextStep = self.t + tune.BOOTS_EVERY
				d.steps += 1
				if d.steps > tune.BOOTS then
					over(self, d, false)
					return true
				end
				local z = tune.SUB_START + d.steps * tune.BOOTS_STEP
				local spot = H.pieces(self, "lay", "boots", H.vec(self, if d.steps % 2 == 0 then 0.8 else -0.8, z))
				if spot then
					d.last, d.at = spot.id, spot.at
				end
			end
		elseif d.id == "eye" then
			local shut = true
			for n, w in self.windows do
				shut = shut and (w.curtain or not Strange.onSide(self, n, d.side))
			end
			if shut then
				over(self, d, true, d.by)
			elseif since > tune.EYE_LOOK then
				over(self, d, false)
			end
		elseif self.dist < d.dist then
			if d.id == "falsestation" and self.driver then
				self.x = math.clamp(self.x + tune.STRANGE_PULL * dt, -1, 1)
			end
		else
			-- the station: not where it wants us to. The lights: on the side of the one that blinks
			local right = if d.id == "falsestation" then self.x < 0.12 else self.x * d.side > -0.05
			over(self, d, right, self.driver)
		end
		return true
	end
	-- the curtains are drawn by a rule of their own: who was it?
	function Strange.curtained(self: any, m: any)
		local d = self.danger
		if d and d.id == "eye" then
			d.by = m.user
		end
	end
	return Strange
end
