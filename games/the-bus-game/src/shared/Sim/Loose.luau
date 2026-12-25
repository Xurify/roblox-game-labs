--!strict
--[[ Loose: driving makes work. Whoever steers hard or stands on the brake with kids on board sends a lunch box, a bag or a mug into
the aisle. Who steps on it stumbles, anybody can pick it up and give it back. At most three at once, never in the middle of the way.
What falls from a shelf (Sim/Shelf) lies on the same floor by the same rules: x.thing is the thing of the shelf then, and Shelf tells
where it is and gives it back. Wild driving does one thing at a time: what is on a shelf comes down first, else something rolls.
A piece of Sim/Trip: H is what Trip lends it.

  jobs: use "pick:<id>", use "own:<rider>" with it in the paws
  tell "roll" { id, what, owner, at, from? }   it lies there now (again after somebody kicked it)
       "rolled" { id }                         it is gone: in somebody's paws, or its owner took it along ]]
local KINDS = { "lunchbox", "satchel", "mug" }

return function(H: any): any
	local Loose = { KINDS = KINDS }

	function Loose.new(self: any)
		self.loose, self.looseId, self.looseAt = {}, 0, self.t + 5
		self.lane, self.swerved = 0, 0
		self.brakeAt = nil :: number?
		self.safe = {} :: { [number]: number }
		self.owns = {} :: { [number]: any } -- user -> the thing in their paws
	end
	local function find(self: any, id: number?): (any, number?)
		for i, x in self.loose do
			if x.id == id and not x.thing then
				return x, i
			end
		end
		return nil, nil
	end
	-- one hard brake or one swerve, one thing
	local function jolt(self: any)
		if not (self.on.shelf and H.shelf.jolt(self)) then
			Loose.roll(self)
		end
	end
	-- beside the middle of the aisle and away from the others: one can always walk past
	local function room(self: any, x: any, z: number): any
		local rng = x.thing and x.thing.rng or self.rng
		local out = if x.small then 2.6 + rng:next() * 0.8 else 1.5 + rng:next() * 0.5
		for try = 0, 7 do
			local side = if (try + x.id) % 2 == 0 then 1 else -1
			local at = H.vec(self, side * out, math.clamp(z + (try // 2) * 2.6 * side, -10, 18))
			local free = true
			for _, o in self.loose do
				free = free and (o == x or H.flat(o.at, at) >= 3)
			end
			if free then
				return at
			end
		end
		return nil
	end
	local function lay(self: any, x: any, from: any): boolean
		local at = room(self, x, x.at.Z)
		if not at then
			return false
		end
		x.at = at
		if x.thing then
			H.shelf.moved(self, x.thing, at)
			return true
		end
		H.tell(self, "roll", { id = x.id, what = x.what, owner = x.owner, at = at, from = from })
		return true
	end
	-- A thing of somebody else lies in the aisle now: from a shelf, or the lost pencil (Sim/Drawing). Where, and that it does not any
	-- more. th.small: at the edge under the benches, where nobody steps on it
	function Loose.lies(self: any, th: any, z: number): any
		self.loose = self.loose or {}
		Loose.gone(self, th)
		local x = { id = th.id, owner = th.owner, thing = th, small = th.small }
		local at = room(self, x, z) or H.vec(self, if th.id % 2 == 0 then 1.7 else -1.7, math.clamp(z, -10, 18));
		(x :: any).at = at
		table.insert(self.loose, x)
		return at
	end
	function Loose.gone(self: any, th: any)
		for i, x in self.loose or {} do
			if x.thing == th then
				table.remove(self.loose, i)
				return
			end
		end
	end
	function Loose.roll(self: any, sure: boolean?): boolean
		local tune = self.tune
		local out = 0
		for _, x in self.loose do
			out += if x.small then 0 else 1
		end
		for _ in self.owns do
			out += 1
		end
		local calm = self.plan.trip < tune.LOOSE_FROM or self.t < self.looseAt or self.hushed
		if not sure and calm or out >= tune.LOOSE_MOST then
			return false
		end
		local taken: { [number]: boolean } = {}
		for _, x in self.loose do
			taken[x.owner or 0] = true
		end
		for _, x in self.owns do
			taken[x.owner] = true
		end
		local kids = H.list(self, function(r: any)
			return not r.alien
				and not r.up
				and not r.arms
				and not r.rider.costume
				and not taken[r.rider.id]
				and not self.bus.SEATS[r.seat].upper
				and self.t > r.busy
		end)
		if #kids == 0 then
			return false
		end
		local r = self.rng:pick(kids)
		self.looseId += 1
		local from = H.seatAt(self, r.seat)
		-- everything slides ahead when the bus brakes
		local x = { id = self.looseId, what = self.rng:pick(KINDS), owner = r.rider.id, at = from - self.behind * 2 }
		if not lay(self, x, from) then
			return false
		end
		table.insert(self.loose, x)
		self.looseAt = self.t + tune.LOOSE_GAP
		self.stats.rolled = (self.stats.rolled or 0) + 1
		return true
	end
	-- the pedal at full speed. What lies on a shelf comes down only when it stays down: a short go shakes nothing there
	function Loose.brake(self: any)
		if self.on.shelf and H.shelf.ready(self) then
			self.brakeAt = self.t
		else
			Loose.roll(self)
		end
	end
	local function braking(self: any)
		if not self.brakeAt then
			return
		end
		local S = self.tune.SHELF
		local m = self.driver and self.members[self.driver]
		if not m or not m.slow or self.t - self.brakeAt > S.BRAKE then
			self.brakeAt = nil
		elseif self.speed <= S.SLOW then
			self.brakeAt = nil
			jolt(self)
		end
	end
	function Loose.step(self: any, dt: number)
		braking(self)
		if self.driver and self.phase == "road" and self.speed > 35 then
			self.swerved = math.max(0, self.swerved - dt * 0.6) + math.abs(self.x - self.lane)
			if self.swerved > self.tune.SWERVE then
				self.swerved = 0
				jolt(self)
			end
		else
			self.swerved = 0
		end
		self.lane = self.x
		-- its owner has got off
		for i = #self.loose, 1, -1 do
			local x = self.loose[i]
			if not x.thing and not self.riders[x.owner] then
				table.remove(self.loose, i)
				H.tell(self, "rolled", { id = x.id })
			end
		end
		for user, x in self.owns do
			local m = self.members[user]
			if not m then
				self.owns[user] = nil
			elseif not self.riders[x.owner] then
				self.owns[user] = nil
				H.carry(self, m, nil)
			end
		end
		for _, u in self.order do
			local m = self.members[u]
			if
				not m.at
				or not m.inside
				or m.late
				or m.curled
				or m.seat
				or self.driver == u
				or self.t < (self.safe[u] or 0)
				or m.item == "kid"
				or m.item == "alien"
			then
				continue
			end
			for _, x in self.loose do
				if not x.small and H.flat(m.at, x.at) < self.tune.LOOSE_NEAR then
					self.safe[u] = self.t + 4
					m.satTill = self.t + self.tune.LOOSE_TRIP
					self.stats.stumbled = (self.stats.stumbled or 0) + 1
					H.tell(self, "sat", { users = { u }, seconds = self.tune.LOOSE_TRIP, on = x.id })
					lay(self, x, x.at) -- the foot sends it on
					break
				end
			end
		end
	end
	function Loose.use(self: any, m: any, kind: string, n: number?): boolean?
		if kind == "pick" then
			local x, i = find(self, n)
			if not x or not m.inside or m.item == "alien" or not H.near(self, m, x.at, 4) then
				H.tell(self, "no", { job = "pick:" .. tostring(n) }, m.user)
				return true
			end
			table.remove(self.loose, i)
			H.drop(self, m)
			m.did = self.t
			self.owns[m.user] = x
			H.tell(self, "rolled", { id = x.id })
			H.carry(self, m, "own_" .. x.what, x.owner)
			return true
		elseif kind == "own" then
			local x = self.owns[m.user]
			local r = x and self.riders[x.owner]
			if not r or x.owner ~= n or not H.near(self, m, H.seatAt(self, r.seat), 5) then
				H.tell(self, "no", { job = "own:" .. tostring(n) }, m.user)
				return true
			end
			self.owns[m.user] = nil
			m.did = self.t
			H.carry(self, m, nil)
			r.mood = math.min(1, r.mood + self.tune.LOOSE_MOOD)
			self.stats.returned = (self.stats.returned or 0) + 1
			H.credit(self, m.user, "fixer", 0.5, "own")
			H.setLead(self, self.tune.CLEAN, "clean")
			H.tell(self, "care", { id = n, item = "own", by = m.user })
			return true
		end
		return nil
	end
	-- something else is more important: back on the floor with it
	function Loose.dropped(self: any, m: any, item: string)
		local x = self.owns[m.user]
		if not x or string.sub(item, 1, 4) ~= "own_" then
			return
		end
		self.owns[m.user] = nil
		if self.riders[x.owner] then
			x.at = self.bus.stand(m.at or x.at)
			if lay(self, x, x.at) then
				table.insert(self.loose, x)
				self.safe[m.user] = self.t + 2
			end
		end
	end
	function Loose.state(self: any, state: any)
		state.loose = {}
		for _, x in self.loose do
			if not x.thing then
				table.insert(state.loose, { id = x.id, what = x.what, owner = x.owner, at = x.at })
			end
		end
	end
	function Loose.test(self: any, what: string): boolean?
		if what ~= "roll" then
			return nil
		end
		Loose.roll(self, true)
		return true
	end
	return Loose
end
