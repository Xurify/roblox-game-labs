--!strict
--[[ Twist: what a twist does while you drive (which ones there are: Twists). Each one is a rule that changes what is clever to do,
and each one can be handled by one alone: nothing here ever ends a trip, it only costs mood, courage or the bonus.
A piece of Sim/Trip: H is what Trip lends it. Everything that is to be seen goes out as one message: tell("twist", snapshot).

  jobs: hold "cake" (put it straight), hold "wipe" (the mirror), use "lap:<rider>" (take or swap a bag) ]]
local Twist = {}

-- numbers of this trip only: they lie over Tune
local OVER: { [string]: { [string]: any } } = {
	dark = { DARK = 0.9, RELIGHT = 0, DARK_BOTHERS = false }, -- a dark row is normal today, nobody calls the school for it
	asleep = { ASLEEP = 0, ASLEEP_LAST = 0 }, -- who sleeps is decided here
	fakes = { MISCHIEF = 45 }, -- there are more of them
}
Twist.TUNE = {
	JOLT_EVERY = 6, -- seconds between two jolts that count for the kids
	LAYERS = 3,
	LAYER_PAY = 10, -- coins for each layer that arrives
	LEAN = 0.045, -- of the cake, a second with the wheel turned all the way
	CREEP = 0.007, -- ... and by itself
	LEAN_BUMP = 0.3,
	LEAN_BRAKE = 0.2,
	STRAIGHTEN = 1.6, -- seconds
	BURNS = { 120, 90, 75, 60 }, -- seconds a lamp lasts once it is lit, for 1 to 4 players: alone the bus stands still while you light it
	AFRAID = 20, -- so often a kid in a dark row gets scared
	NODS = 5, -- seconds in its seat, then it sleeps
	AWAKE = 25, -- so long a kid stays awake after a bump
	CARRIED = 2, -- so many are still asleep at a house, one more at Lantern House
	WIPE = 1.2,
	CLEAR = 30, -- then the mirror is misty again
	GUST_EVERY = 15,
	GUST = 3, -- seconds
	PUSH = 0.5, -- lanes a second. The wheel does 1.3
	FLIES = 7, -- an open window in the wind takes the blankets of its row after so long
	OWN_BAG = 0.25, -- mood
	WRONG_BAG = 0.5, -- happier than this nobody gets with another one's bag
	RESCUE = 12, -- coins for each of three, instead of 25 for the only one
}
local T = Twist.TUNE

function Twist.piece(H: any): any
	local Piece = {}

	local function has(self: any, id: string): boolean
		return self.twists ~= nil and self.twists[id] == true
	end
	local function snapshot(self: any): any
		if not self.twists then
			return nil
		end
		local laps: { [string]: number }? = nil
		if self.laps then
			local l = {}
			for id, owner in self.laps do
				l[tostring(id)] = owner
			end
			laps = l
		end
		local hands = {}
		for user, owner in self.bagIn or {} do
			hands[tostring(user)] = owner
		end
		return {
			ids = self.plan.twists,
			cake = self.cake
				and { left = self.cake.left, tilt = self.cake.tilt, side = self.cake.side, done = self.cake.done },
			laps = laps,
			hands = hands,
			mist = self.misty == true,
			gust = self.gust and { side = self.gust.side, till = self.gust.till },
		}
	end
	local function told(self: any)
		H.tell(self, "twist", snapshot(self))
	end

	function Piece.new(self: any, _: any, _: any)
		self.twists = nil
		if not self.plan.twists or #self.plan.twists == 0 then
			return
		end
		local over: { [string]: any } = {}
		self.twists = {}
		for _, id in self.plan.twists do
			self.twists[id] = true
			for k, v in OVER[id] or {} do
				over[k] = v
			end
		end
		if self.twists.fakes then
			over.PAY = setmetatable({ rescue = T.RESCUE }, { __index = self.tune.PAY })
		end
		self.tune = setmetatable(over, { __index = self.tune })
		self.joltAt = -99
		self.bagIn = {}
		if self.twists.cake then
			self.cake = { left = T.LAYERS, tilt = 0, side = 1, told = 0 }
		end
	end

	-- ------------------------------------------------------------ a jolt: bump, hard brake
	-- real kids in their seats, nobody leads them, they do not get off just now
	local function calm(self: any, ok: (any) -> boolean): { any }
		return H.list(self, function(r: any)
			return not r.alien
				and not r.up
				and not r.arms
				and not r.helps
				and not r.frozen
				and not r.iced
				and not r.leaves
				and not r.rider.costume
				and self.t > r.busy + 1
				and ok(r)
		end)
	end
	local function wakes(self: any, r: any, seconds: number)
		r.awake = self.t + seconds
		if r.want == "asleep" then
			H.want(self, r, nil)
		end
	end
	local function jolt(self: any)
		if self.waving or self.t - self.joltAt < T.JOLT_EVERY then
			return
		end
		self.joltAt = self.t
		if has(self, "asleep") then
			local kids = self.rng:shuffle(calm(self, function(r)
				return r.want == "asleep"
			end))
			for i = 1, math.min(2, #kids) do
				wakes(self, kids[i], T.AWAKE)
				local what = self.rng:pick({ "scared", "thirsty" })
				H.want(self, kids[i], if kids[i].water then "scared" else what)
			end
		end
		if has(self, "hedgehogs") then
			local kids = self.rng:shuffle(calm(self, function(r)
				return r.want == nil
			end))
			for i = 1, math.min(2, #kids) do
				H.want(self, kids[i], "scared")
			end
		end
	end
	local function lean(self: any, by: number)
		local c = self.cake
		if not c or c.done or c.left < 1 or self.holds.cake then
			return
		end
		c.tilt += by
		if c.tilt >= 1 then
			c.left -= 1
			c.tilt = 0
			c.side = -c.side
			H.spill(self, self.bus.CAKE + H.vec(self, -2.4, 0), if self.on.mess then "crumbs" else nil)
			c.told = self.t
			told(self)
		end
	end
	function Piece.bump(self: any)
		if self.twists then
			jolt(self)
			lean(self, T.LEAN_BUMP)
		end
	end
	function Piece.brake(self: any)
		if self.twists then
			jolt(self)
			lean(self, T.LEAN_BRAKE)
		end
	end

	-- ------------------------------------------------------------ bags
	-- a bag wears the number of a house, so brothers and sisters may have each other's: nobody could tell them apart
	local function fits(self: any, id: number, owner: number?): boolean
		return owner ~= nil and (owner == id or self.bagHome[owner] == self.bagHome[id])
	end
	Piece.fits = fits
	local function empty(self: any): any
		return H.list(self, function(r: any)
			return not r.alien and not r.rider.costume and self.laps[r.rider.id] == nil
		end)[1]
	end
	local function swap(self: any)
		local kids = H.list(self, function(r: any)
			return not r.alien and not r.rider.costume
		end)
		self.laps, self.bagHome = {}, {}
		-- one house after the other, then everybody gets the bag from as many places on as the largest family has kids
		self.rng:shuffle(kids)
		local homes: { [string]: { any } } = {}
		local order: { { any } } = {}
		local most = 0
		for _, r in kids do
			local h = homes[r.rider.home]
			if not h then
				h = {}
				homes[r.rider.home] = h
				table.insert(order, h)
			end
			table.insert(h, r)
			most = math.max(most, #h)
			self.bagHome[r.rider.id] = r.rider.home
		end
		local line: { any } = {}
		for _, h in order do
			table.move(h, 1, #h, #line + 1, line)
		end
		for i, r in line do
			self.laps[r.rider.id] = line[(i + most - 1) % #line + 1].rider.id
		end
		-- a fake brought its own: a lap without a bag would give it away at once
		for _, r in H.list(self) do
			if r.alien then
				self.laps[r.rider.id], self.bagHome[r.rider.id] = r.rider.id, r.rider.home
			end
		end
		told(self)
	end
	-- somebody on board who should have this bag and does not
	local function needed(self: any, owner: number): boolean
		for id, r in self.riders do
			if not r.alien and not r.rider.costume and fits(self, id, owner) and not fits(self, id, self.laps[id]) then
				return true
			end
		end
		return false
	end
	local function bags(self: any)
		if not self.laps then
			return
		end
		local changed = false
		for id, owner in table.clone(self.laps) do
			local r = self.riders[id]
			if not r then
				-- off the bus. At the door it takes its own bag from whoever has it, and leaves that one the wrong one
				self.laps[id] = nil
				changed = true
				if not fits(self, id, owner) and self.riders[owner] then
					local who: number? = nil
					for other, has_ in self.laps do
						who = if fits(self, id, has_) and not fits(self, other, has_) then other else who
					end
					local free = empty(self)
					who = who or (if free then free.rider.id else nil)
					if who then
						self.laps[who] = owner
					end
				end
			elseif not fits(self, id, owner) and self.riders[owner] then
				r.mood = math.min(r.mood, T.WRONG_BAG)
			end
		end
		-- whoever got on later has its own bag, real or fake
		for id, r in self.riders do
			if not self.bagHome[id] and not r.rider.costume then
				self.laps[id], self.bagHome[id] = id, r.rider.home
				changed = true
			end
		end
		for user, owner in table.clone(self.bagIn) do
			local m = self.members[user]
			if not m or m.item ~= "bag" then
				self.bagIn[user] = nil
				changed = true
			elseif not self.riders[owner] or not needed(self, owner) then
				-- its kid is home already: out of the window with it, into its arms
				self.bagIn[user] = nil
				H.carry(self, m, nil)
				changed = true
			end
		end
		if changed then
			told(self)
		end
	end
	function Piece.dropped(self: any, m: any, item: string)
		local owner = item == "bag" and self.bagIn and self.bagIn[m.user]
		if not owner then
			return
		end
		self.bagIn[m.user] = nil
		-- it lies on the first lap without one
		local r = empty(self)
		if r then
			self.laps[r.rider.id] = owner
		end
		told(self)
	end
	local function lap(self: any, m: any, id: number)
		local r = self.riders[id]
		local mine = if m.item == "bag" then self.bagIn[m.user] else nil
		local there = self.laps and self.laps[id]
		if
			not r
			or not self.laps
			or r.arms
			or r.rider.costume
			or r.alien
			or m.item and not mine
			or fits(self, id, there)
			or not mine and not there
			or mine and there and self.bagHome[mine] == self.bagHome[there] -- nothing would change
			or not H.near(self, m, H.seatAt(self, r.seat), 5)
		then
			H.tell(self, "no", { job = "lap:" .. id }, m.user)
			return
		end
		m.did = self.t
		self.laps[id], self.bagIn[m.user] = mine, there
		-- first whose bag it is, then that it is in the paw
		told(self)
		if there ~= mine then
			H.carry(self, m, if there then "bag" else nil)
		end
		if fits(self, id, mine) then
			r.mood = math.min(1, r.mood + T.OWN_BAG)
			self.stats.bags = (self.stats.bags or 0) + 1
			H.credit(self, m.user, "comfort", 1, "bag")
			H.tell(self, "care", { id = id, item = "bag", by = m.user })
		end
	end

	-- ------------------------------------------------------------ every step
	local STEP: { [string]: (any, number) -> () } = {}
	function STEP.cake(self: any, dt: number)
		local c = self.cake
		if c.done then
			return
		end
		local stop = self.plan.legs[self.leg] and self.plan.legs[self.leg].stop
		if self.phase == "stop" and stop.kind == "lantern" then
			c.done = true
			self.coins += c.left * T.LAYER_PAY
			self.stats.layers = c.left
			told(self)
			return
		end
		if self.phase ~= "road" then
			return
		end
		local m = self.driver and self.members[self.driver]
		local steer = if m then math.abs(m.steer) * math.clamp(self.speed / 46, 0, 1) else 0
		if m and steer > 0.1 and c.tilt < 0.15 then
			c.side = if m.steer > 0 then -1 else 1 -- away from the bend
		end
		lean(self, (steer * T.LEAN + T.CREEP) * dt)
		if self.t > c.told + 0.5 then
			c.told = self.t
			told(self)
		end
	end
	function STEP.dark(self: any)
		self.burns = self.burns or {}
		for n = 1, 10 do
			if not self.lamps[n] then
				self.burns[n] = nil
			elseif not self.burns[n] then
				self.burns[n] = self.t + T.BURNS[math.clamp(self:active(), 1, 4)]
			elseif self.t > self.burns[n] and self.phase ~= "caught" then
				self.lamps[n], self.burns[n] = false, nil
				H.tell(self, "lamp", { n = n, on = false, why = "twist" })
			end
		end
		self.afraidAt = self.afraidAt or self.t + T.AFRAID
		if self.phase == "road" and not self.waving and self.t > self.afraidAt then
			self.afraidAt = self.t + T.AFRAID
			local kids = calm(self, function(r)
				return r.want == nil and self:dark(H.seatAt(self, r.seat))
			end)
			if #kids > 0 then
				H.want(self, self.rng:pick(kids), "scared")
			end
		end
	end
	function STEP.asleep(self: any)
		local stop = self.plan.legs[self.leg] and self.plan.legs[self.leg].stop
		if self.waving or self.phase == "caught" or not stop then
			return
		end
		local soon = self.phase == "road" and self.soonDone
		if soon and self.woken ~= self.leg then
			-- a big armful is enough: the others wake up by themselves when they smell home
			self.woken = self.leg
			local n = 0
			for _, r in
				calm(self, function(o)
					return o.want == "asleep" and H.getsOff(o, stop)
				end)
			do
				n += 1
				if n > T.CARRIED + (if stop.kind == "lantern" then 1 else 0) then
					wakes(self, r, math.huge)
				end
			end
		end
		for _, r in
			calm(self, function(o)
				return o.want == nil and self.t > o.busy + T.NODS and self.t > (o.awake or 0)
			end)
		do
			if not (soon and H.getsOff(r, stop)) and self.phase == "road" then
				H.want(self, r, "asleep")
			end
		end
	end
	function STEP.class(self: any)
		for _, r in
			calm(self, function(k)
				return (k.want == "cold" or k.want == "thirsty" or k.want == "scared") and k.twinAt ~= k.since
			end)
		do
			r.twinAt = r.since
			for _, o in
				calm(self, function(k)
					return k ~= r and k.want == nil and k.rider.kid == r.rider.kid
				end)
			do
				H.want(self, o, r.want)
				o.twinAt = o.since
			end
		end
	end
	function STEP.bags(self: any)
		bags(self)
	end
	function STEP.fog(self: any)
		local air = false
		for _, w in self.windows do
			air = air or w.open
		end
		if air or not self.mistAt then
			self.mistAt = math.max(self.mistAt or 0, self.t + (if air then 8 else 4))
		end
		local misty = self.t > self.mistAt
		if misty ~= (self.misty == true) then
			self.misty = misty
			told(self)
		end
	end
	function STEP.wind(self: any, dt: number)
		self.gustAt = self.gustAt or self.t + 10
		local g = self.gust
		if g then
			if self.phase == "road" then
				self.x = math.clamp(self.x + g.side * T.PUSH * dt, -1, 1)
			end
			if self.t > g.till then
				self.gust = nil
				told(self)
			end
		elseif self.t > self.gustAt and self.phase == "road" and not self.waving then
			self.gustAt = self.t + T.GUST_EVERY * (0.8 + self.rng:next() * 0.4)
			local side = if self.rng:chance(0.5) then 1 else -1
			self.gust = { side = side, till = self.t + T.GUST }
			told(self)
			local open = 0
			for _, w in self.windows do
				open += if w.open then 1 else 0
			end
			-- under water it is a current: it pushes, but it opens nothing
			if open < 2 and not self:under() then
				-- it comes in where it blows from: the left windows are 1 to 5
				H.window(self, self.rng:int(1, 5) + (if side > 0 then 0 else 5), true)
			end
		end
		self.blows = self.blows or {}
		for n, w in self.windows do
			self.blows[n] = if w.open then (self.blows[n] or 0) + dt else nil
			if (self.blows[n] or 0) > T.FLIES then
				self.blows[n] = 0
				for _, r in self.riders do
					if r.dampAt and self.bus.SEATS[r.seat].row == self.bus.WINDOWS[n].row then
						r.dampAt = self.t -- off it goes
					end
				end
			end
		end
	end
	-- in the quiet stretch what counts down stands still
	local function waits(self: any, dt: number)
		for n, at in self.burns or {} do
			self.burns[n] = at + dt
		end
		for _, key in { "afraidAt", "gustAt", "mistAt" } do
			self[key] = self[key] and self[key] + dt
		end
	end
	function Piece.step(self: any, dt: number)
		if self.hushed and self.twists then
			waits(self, dt)
			return
		end
		for _, id in if self.twists then self.plan.twists else {} do
			local f = STEP[id]
			if f then
				f(self, dt)
			end
		end
	end
	function Piece.leg(self: any, _: any)
		if has(self, "dark") and self.leg == 1 then
			for n = 1, 10 do
				self.lamps[n] = false
				H.tell(self, "lamp", { n = n, on = false, why = "twist" })
			end
		end
		local before = self.plan.legs[self.leg - 1]
		if has(self, "bags") and before and before.stop.kind == "school" then
			swap(self)
		end
	end
	-- the honk wakes everybody. At the door they walk by themselves then, but nobody likes to be woken like that
	function Piece.use(self: any, m: any, kind: string, n: number?): boolean?
		if kind == "horn" and has(self, "asleep") and self.driver == m.user then
			for _, r in
				H.list(self, function(o: any)
					return o.want == "asleep" and not o.arms and not o.frozen
				end)
			do
				r.mood = math.max(0, r.mood - 0.2)
				wakes(self, r, T.AWAKE)
			end
			return nil
		end
		if kind == "lap" and n and self.twists then
			lap(self, m, n)
			return true
		end
		return nil
	end
	function Piece.hold(self: any, _: any, kind: string): { any }?
		if kind == "cake" and self.cake and not self.cake.done and self.cake.left > 0 and self.cake.tilt > 0.05 then
			return { T.STRAIGHTEN, self.bus.CAKE, 6 }
		elseif kind == "wipe" and self.misty then
			return { T.WIPE, self.bus.MIRROR.Position, 6 }
		end
		return nil
	end
	function Piece.done(self: any, kind: string, _: number?, by: number): boolean?
		if kind == "cake" and self.cake then
			self.cake.tilt = 0
			H.credit(self, by, "fixer", 1, "cake")
			told(self)
			return true
		elseif kind == "wipe" and self.twists then
			self.misty, self.mistAt = false, self.t + T.CLEAR
			H.credit(self, by, "fixer", 1, "wipe")
			told(self)
			return true
		end
		return nil
	end
	-- the driver cannot see the green eye in a misty mirror
	function Piece.blind(self: any): boolean?
		return if self.misty then true else nil
	end
	-- open jobs of its own, for whoever counts whether everybody has something to do
	function Piece.jobs(self: any): number?
		if not self.twists then
			return nil
		end
		local n = 0
		n += if self.cake and not self.cake.done and self.cake.left > 0 and self.cake.tilt > 0.5 then 1 else 0
		n += if self.misty then 1 else 0
		for id, owner in self.laps or {} do
			if not fits(self, id, owner) and self.riders[owner] then
				n += 1
				break
			end
		end
		return n
	end
	function Piece.state(self: any, state: any)
		state.twist = snapshot(self)
	end
	return Piece
end

return Twist
