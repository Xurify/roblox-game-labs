--!strict
--[[ Check: a look at the card of a kid that sits in the bus. "Check card" makes it turn round and hold the card up, then it is
"Grab" or "Leave". Whoever sits there is grabbed only by somebody who looks at its card; a fake that is up, hops or hides as a
thing is grabbed as it is (Trip). Where mischief has just happened everybody can be grabbed at once for a moment, honest or
not: so nothing says who it was.
A piece of Sim/Trip: H is what Trip lends it.

  jobs: use "check:<rider>", use "leave:<rider>", and the "grab:<rider>" of Trip after it
  tell "check" { id, by, on, card? }     everybody near sees the card, so everybody hears it ]]
local Papers = require("./Papers")

return function(H: any): any
	local Check = {}

	local function stop(self: any, user: number)
		local c = self.checks[user]
		if c then
			self.checks[user] = nil
			H.tell(self, "check", { id = c.id, by = user, on = false })
		end
	end
	-- where it is: in its seat, on its way to the red button (Rover), or at the door with its bag packed (Leaver)
	local function at(self: any, r: any): any
		local x = self.rover
		if x and x.r == r and x.at then
			return x.at
		elseif self.packer == r.rider.id then
			return self.bus.IN
		end
		return H.seatAt(self, r.seat)
	end
	-- Every kid inside can be asked, also one that is stiff with cold, in a costume or on its way to the front. Who sleeps or
	-- floats is woken or pulled down first. Not while somebody has it by the paw, and not at its door: there it is grabbed as it is
	local function can(self: any, r: any): boolean
		local roves = self.rover ~= nil and self.rover.r == r
		return (roves or self.t > r.busy)
			and not r.up
			and (not r.arms or self.packer == r.rider.id)
			and not r.helps
			and not r.leaves
			and r.want ~= "asleep"
			and r.want ~= "aloft"
	end
	-- it stands at its door or walks about as only a fake does (Bold, Panel), or something has just happened right here
	local function direct(self: any, r: any): boolean
		local p, id = self.prankAt, r.rider.id
		return r.up == true
			or self.plot ~= nil and self.plot.step == "front" and self.plot.id == id
			or self.fiddler ~= nil and self.fiddler.id == id
			or p ~= nil and self.t < p.till and H.flat(H.seatAt(self, r.seat), p.at) < self.tune.PRANK_NEAR
	end
	H.whereIs = at

	function Check.new(self: any, _: any, _: any)
		self.checks = {} :: { [number]: any }
		self.checkedAt = {} :: { [number]: number }
		self.prankAt = nil
	end
	function Check.prank(self: any, spot: any)
		self.prankAt = { at = spot, till = self.t + self.tune.PRANK_OPEN }
	end
	function Check.use(self: any, m: any, kind: string, n: number?): boolean?
		if kind == "leave" then
			local c = self.checks[m.user]
			if c and c.id == n then
				stop(self, m.user)
			end
			return true
		elseif kind == "check" then
			local r = if n then self.riders[n] else nil
			local tune = self.tune
			if
				not r
				or m.item
				or not m.inside
				or not can(self, r)
				or self.t - (self.checkedAt[m.user] or -99) < tune.CHECK_EVERY
				or not H.near(self, m, at(self, r), tune.CHECK_REACH)
			then
				H.tell(self, "no", { job = "check:" .. tostring(n) }, m.user)
				return true
			end
			stop(self, m.user)
			r.card = r.card or Papers.honest(r.rider)
			self.checkedAt[m.user] = self.t
			self.checks[m.user] = { id = n, r = r, since = self.t }
			H.tell(self, "check", { id = n, by = m.user, on = true, card = r.card })
			return true
		elseif kind == "grab" and n and self.riders[n] and not direct(self, self.riders[n]) then
			local c = self.checks[m.user]
			-- the same key begins to look and grabs: a finger that presses twice must not hurt anybody
			if not c or c.id ~= n or self.t - c.since < self.tune.CHECK_LOOK then
				H.tell(self, "no", { job = "grab:" .. n }, m.user)
				return true
			end
			stop(self, m.user)
		end
		return nil
	end
	function Check.step(self: any)
		for user, c in self.checks do
			local m, r = self.members[user], self.riders[c.id]
			local reach = self.tune.CHECK_REACH + 2
			if not m or r ~= c.r or m.item or m.curled or not m.inside or self.driver == user or not can(self, r) then
				stop(self, user)
			elseif H.near(self, m, at(self, r), reach) then
				c.away = nil
			else
				c.away = c.away or self.t
				if self.t - c.away > self.tune.CHECK_AWAY then
					stop(self, user)
				end
			end
		end
	end
	function Check.state(self: any, state: any)
		local list = {}
		for user, c in self.checks do
			table.insert(list, { id = c.id, by = user, card = c.r.card })
		end
		state.checks = list
	end
	-- the tester panel: a fake with this mistake on its card sits in the bus
	function Check.test(self: any, what: string, fault: any): boolean?
		if what ~= "fault" or fault ~= Papers.NONE and not table.find(Papers.FAULTS, fault) then
			return nil
		end
		for _, a in self.aliens do
			local r = self.riders[a.id]
			if r and r.alien == a and not r.up then
				r.card, a.fault = Papers.forge(self.plan, self.rng, r.rider, fault)
				return true
			end
		end
		for _, a in self.aliens do
			if a.mode == "away" or a.mode == "boxed" or a.mode == "gone" then
				a.mode, a.at = "own", self.bus.THINGS[5]
				a.turns, a.turn, a.next, a.ask = { "copy", "thing" }, 0, self.t, fault
				return true
			end
		end
		return true
	end
	return Check
end
