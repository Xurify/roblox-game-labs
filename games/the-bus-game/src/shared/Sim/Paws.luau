--!strict
--[[ Paws: what holding a kid's paw can do besides Trip's own "taking a kid by the hand" (the owner, 2026-12-25: "holding a paw is
better", and "each help works alone, both together are fast").
  Two kids get off at the same stop: one player leads both, one on each side.
  A friend takes the kid's other paw: it walks almost as fast as the players, now and then it swings between them, and both are a
    little braver. Whoever led it lets go: the friend leads on. A fake has no other paw to give.
  The kid with the packed bag: once it is talked round it walks back to its seat on your paw. Let go, and it goes alone as before.
A piece of Sim/Trip: H is what Trip lends it. Every kid somebody holds has r.arms = who leads it, r.friend = who has the other paw,
r.side = "left" for the second kid of the same leader (m.itemId is the first one, m.second the other).

  jobs: use "take:<rider>" on a kid that a friend leads, or on a second one
  tell "lift" { id, by, side?, over? }  over = the friend leads on    tell "paw" { id, by? }  the other paw is held, nil = free again
       "swing" { id, seconds } ]]

return function(H: any): any
	local Paws = {}

	local function holds(m: any, id: number): boolean
		return m ~= nil and m.item == "kid" and (m.itemId == id or m.second == id)
	end
	function Paws.leader(self: any, r: any): any
		local m = r.arms and self.members[r.arms]
		return if holds(m, r.rider.id) then m else nil
	end
	function Paws.other(self: any, r: any): any
		local m = r.friend and self.members[r.friend]
		return if holds(m, r.rider.id) then m else nil
	end
	local function loosen(self: any, m: any, id: number)
		if m.second == id then
			m.second = nil
		elseif m.itemId == id and m.second then
			m.itemId, m.second = m.second, nil
		elseif m.itemId == id then
			H.carry(self, m, nil)
		end
	end
	-- everybody who holds a paw of it lets go. Gives back who that was
	function Paws.letGo(self: any, r: any): { any }
		local who = {}
		for _, m in { Paws.leader(self, r) or false, Paws.other(self, r) or false } :: { any } do
			if m then
				table.insert(who, m)
			end
		end
		r.arms, r.friend, r.side, r.homeward = nil, nil, nil, nil
		for _, m in who do
			loosen(self, m, r.rider.id)
		end
		return who
	end
	local function leadsOn(self: any, r: any, friend: any)
		r.arms, r.friend, r.side = friend.user, nil, nil
		H.tell(self, "lift", { id = r.rider.id, by = friend.user, over = true })
	end
	-- m lets go of this one. true: somebody still has its other paw, so nobody puts it down
	function Paws.pass(self: any, m: any, id: number): boolean
		local r = self.riders[id]
		if not r then
			return false
		elseif r.friend == m.user then
			r.friend = nil
			H.tell(self, "paw", { id = id })
			return true
		end
		local friend = Paws.other(self, r)
		if r.arms == m.user and friend then
			leadsOn(self, r, friend)
			return true
		end
		return false
	end
	-- the storm takes the bus, or the trip is over: nobody holds anybody any more
	function Paws.allGo(self: any)
		for _, r in self.riders do
			local m = Paws.leader(self, r) or Paws.other(self, r)
			if m then
				Paws.letGo(self, r)
				H.tell(self, "lay", { id = r.rider.id, by = m.user, how = "seat", seat = r.seat })
			end
		end
	end

	-- one paw leads a kid that gets off here, the other one is free for the next
	local function oneFree(self: any, m: any): any
		local first = m.item == "kid" and not m.second and self.riders[m.itemId]
		return if first and first.arms == m.user and first.up and self.phase == "stop" then first else nil
	end
	-- true: this was for us. nil: Trip takes it by the hand as always, or refuses
	function Paws.take(self: any, m: any, id: number): boolean?
		local r = self.riders[id]
		local lead = r and Paws.leader(self, r)
		if not r or r.alien or not lead and m.item ~= "kid" then
			return nil
		end
		local P = self.tune.PAWS
		local soon = self.t < (m.pawAt or 0)
		if lead then
			if
				soon
				or lead == m
				or m.item == "kid"
				or m.item == "alien"
				or Paws.other(self, r)
				or not lead.at
				or not H.near(self, m, lead.at, P.REACH)
			then
				return nil
			end
			H.drop(self, m)
			r.friend, r.swingIn, r.pairAt = m.user, P.SWING_FIRST, nil
			H.carry(self, m, "kid", id)
			H.tell(self, "paw", { id = id, by = m.user })
		else
			local first = oneFree(self, m)
			local ready = r.up and not r.arms and not r.want and not r.helps and self.t > r.busy
			if soon or not first or not ready or not H.near(self, m, H.seatAt(self, r.seat), 5) then
				return nil
			end
			r.arms, r.side = m.user, if first.side == "left" then nil else "left"
			m.second = id
			H.tell(self, "lift", { id = id, by = m.user, side = r.side })
		end
		m.did, m.pawAt = self.t, self.t + P.GAP
		return true
	end
	-- one paw is enough to nudge the second sleeper
	function Paws.nudges(self: any, m: any, job: string): boolean?
		local r = self.riders[tonumber(string.match(job, "^kid:(%d+)$")) or -1]
		return if r and r.up and r.want == "asleep" and oneFree(self, m) then true else nil
	end
	-- studs a second, with the kids m has by the paw
	function Paws.pace(self: any, m: any): number
		for _, id in { m.itemId, m.second } :: { number } do
			local r = self.riders[id]
			if not r or not Paws.leader(self, r) or not Paws.other(self, r) then
				return self.tune.CARRY_WALK
			end
		end
		return self.tune.PAWS.WALK
	end

	-- the kid with the packed bag is talked round (Leaver) and wants to be walked back
	function Paws.walkBack(self: any, r: any, user: number)
		local m = self.members[user]
		if m and self.on.paws and not m.item and m.inside and not m.curled and self.driver ~= user then
			r.arms, r.homeward = user, true
			H.carry(self, m, "kid", r.rider.id)
			H.tell(self, "lift", { id = r.rider.id, by = user })
		end
	end
	local function walksBack(self: any, r: any, lead: any)
		if not lead or r.up then
			r.homeward = nil
		elseif lead.at and H.flat(lead.at, H.seatAt(self, r.seat)) < 5 then
			lead.did = self.t
			r.mood = math.min(1, r.mood + self.tune.PAWS.HOME_MOOD)
			self.stats.led = (self.stats.led or 0) + 1
			Paws.letGo(self, r)
			H.tell(self, "lay", { id = r.rider.id, by = lead.user, how = "seat", seat = r.seat })
		end
	end
	local function together(self: any, r: any, lead: any, friend: any, dt: number)
		local P = self.tune.PAWS
		if not lead.at or not friend.at or H.flat(lead.at, friend.at) > P.FAR then
			r.friend = nil
			loosen(self, friend, r.rider.id)
			H.tell(self, "paw", { id = r.rider.id })
			return
		end
		local was = r.pairAt
		r.pairAt = { lead.at, friend.at }
		if not was then
			return
		end
		-- both have to walk, and nobody walks faster than a player: what is more was a jump to another place
		local far = math.min(H.flat(was[1], lead.at), H.flat(was[2], friend.at), self.bus.WALK * dt * 1.5)
		r.hand = (r.hand or 0) + far
		if r.hand > P.BRAVE_AFTER and not r.braved then
			r.braved = true
			H.braver(self, lead, P.BRAVE, "kid")
			H.braver(self, friend, P.BRAVE, "kid")
		end
		-- the aisle is too narrow for it, and so is the door
		local step = self.bus.STEP_OUT.Position.X - 1
		if not lead.inside and not friend.inside and lead.at.X > step and friend.at.X > step then
			r.swingIn -= far
			if r.swingIn < 0 then
				r.swingIn = P.SWING
				self.stats.swings = (self.stats.swings or 0) + 1
				H.tell(self, "swing", { id = r.rider.id, seconds = P.SWING_LONG })
			end
		end
	end
	function Paws.step(self: any, dt: number)
		-- whatever became of the kid: nobody keeps a paw that is not there
		for _, u in self.order do
			local m = self.members[u]
			if m.item ~= "kid" then
				m.second = nil
				continue
			end
			for _, id in { m.second or false, m.itemId or false } :: { any } do
				local r = id and self.riders[id]
				if id and (not r or r.arms ~= u and r.friend ~= u) then
					loosen(self, m, id)
				end
			end
		end
		for _, r in self.riders do
			local lead, friend = Paws.leader(self, r), Paws.other(self, r)
			if r.friend and not friend then
				r.friend = nil
				H.tell(self, "paw", { id = r.rider.id })
			elseif lead and friend then
				together(self, r, lead, friend, dt)
			elseif friend then
				leadsOn(self, r, friend)
			end
			if r.homeward then
				walksBack(self, r, Paws.leader(self, r))
			end
		end
	end
	function Paws.state(self: any, state: any)
		for _, s in state.riders do
			local r = self.riders[s.rider.id]
			if r then
				s.friend, s.side = r.friend, r.side
			end
		end
	end
	function Paws.test(self: any, what: string): boolean?
		if what == "friendpaw" then
			-- the bots leave everything else and come for the other paw
			self.pawCall = self.t + 20
			return true
		elseif what == "swing" then
			for id, r in self.riders do
				if Paws.leader(self, r) and Paws.other(self, r) then
					H.tell(self, "swing", { id = id, seconds = self.tune.PAWS.SWING_LONG })
				end
			end
			return true
		elseif what == "sleepers" and self.phase == "road" then
			-- on to the next stop where two get off, both asleep
			for i = math.max(self.leg, 1), #self.plan.legs - 1 do
				local stop = self.plan.legs[i].stop
				local kids = H.list(self, function(r: any)
					return not r.alien and not r.rider.costume and H.getsOff(r, stop)
				end)
				if #kids >= 2 and (stop.kind == "home" or stop.kind == "lantern") then
					if i ~= self.leg then
						H.legStart(self, i)
					end
					for k = 1, 2 do
						H.want(self, kids[k], "asleep")
					end
					self.troubleDone, self.dangerDone, self.waveNext = true, true, 99
					self.dist = H.length(self) - 330
					return true
				end
			end
			return true
		end
		return nil
	end
	return Paws
end
