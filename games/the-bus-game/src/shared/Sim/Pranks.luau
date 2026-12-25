--!strict
--[[ Pranks: harmless accidents between friends (docs/what-connects.md, number 4). Foam makes a friend white, the Lost and Found box
gives a friend a hat, and a hard brake sits everybody in the aisle down. Never costs courage, never twice for the same one within
PRANK_GAP seconds. A piece of Sim/Trip: H is what Trip lends it. ]]

return function(H: any): any
	local Pranks = {}

	function Pranks.new(self: any)
		self.pranked = {} -- user -> not again before
		self.boxAt = {} -- user -> it comes out of the box then
		self.braked = false
	end
	local function may(self: any, o: any): boolean
		return not o.curled and not o.late and self.t > (self.pranked[o.user] or -99) and H.counts(self)
	end
	local function laugh(self: any, line: string)
		self.stats.pranks += 1
		for _, r in self.riders do
			r.mood = math.min(1, r.mood + 0.03)
		end
		-- somebody who sits there has something to say about it
		local kids = H.list(self, function(r: any)
			return not r.alien and not r.up and r.want ~= "asleep"
		end)
		if #kids > 0 and self.t > self.speech - 4 then
			self.speech = self.t + 5
			H.say(self, line, self.rng:pick(kids).rider.id)
		end
	end
	local function foam(self: any, o: any, by: number)
		self.pranked[o.user] = self.t + self.tune.PRANK_GAP
		H.tell(self, "foam", { user = o.user, by = by, seconds = self.tune.FOAM })
		laugh(self, "acc_foam_" .. self.rng:int(1, 5))
		self.did_foam = true
	end

	function Pranks.use(self: any, m: any, kind: string, n: number?): boolean?
		local o = n and self.members[n]
		if kind == "foam" and o then
			if o ~= m and m.item == "extinguisher" and o.at and H.near(self, m, o.at, 7) and may(self, o) then
				foam(self, o, m.user)
			else
				H.tell(self, "no", { job = "foam" }, m.user)
			end
			return true
		elseif kind == "put" and o then
			local box = self.bus.LOST_BOX.Position
			if
				o == m
				or m.item
				or not o.at
				or not o.inside
				or self.driver == o.user
				or self.driver == m.user
				or not H.near(self, m, o.at, 5)
				or not H.near(self, m, box, 7)
				or not may(self, o)
				or o.item == "kid"
				or o.item == "alien"
			then
				H.tell(self, "no", { job = "put" }, m.user)
				return true
			end
			H.drop(self, o)
			H.release(self, o.user)
			self.pranked[o.user] = self.t + self.tune.PRANK_GAP + self.tune.IN_BOX
			self.boxAt[o.user] = self.t + self.tune.IN_BOX
			o.at = box
			H.tell(self, "inbox", { user = o.user, by = m.user, seconds = self.tune.IN_BOX })
			laugh(self, "acc_box_" .. self.rng:pick({ 1, 3, 5 }))
			return true
		end
		return nil
	end
	-- the foam does not only hit the fire
	function Pranks.sprayed(self: any, by: number)
		for _, u in self.order do
			local o = self.members[u]
			local helps = self.t - (o.hoseAt or -9) < 0.5 -- whoever holds the hose stands behind it
			if u ~= by and o.at and not helps and may(self, o) and H.flat(o.at, self.bus.TEA.Position) < 5 then
				foam(self, o, by)
			end
		end
	end
	-- from full speed to the pedal at once. Who stands in the door for the kids at the curb holds on tight
	function Pranks.brake(self: any)
		if self.waving then
			return
		end
		local list = {}
		for _, u in self.order do
			local m = self.members[u]
			if
				m.inside
				and u ~= self.driver
				and not m.arms
				and m.item ~= "kid"
				and not self.boxAt[u]
				and self.t > m.last - 1
				and may(self, m)
			then
				self.pranked[u] = self.t + self.tune.PRANK_GAP
				m.satTill = self.t + self.tune.SAT
				table.insert(list, u)
			end
		end
		if #list > 0 then
			H.tell(self, "sat", { users = list, seconds = self.tune.SAT })
			laugh(self, "acc_brake_" .. self.rng:int(1, 5))
			self.did_brake = true
		end
	end
	function Pranks.step(self: any)
		for u, till in self.boxAt do
			local o = self.members[u]
			if not o then
				self.boxAt[u] = nil
			elseif self.t > till then
				self.boxAt[u] = nil
				o.hat = true
				H.tell(self, "outbox", { user = u })
				self.did_box = true
				if self.t > self.speech - 5 then
					self.speech = self.t + 5
					local kids = H.list(self, function(r: any)
						return not r.alien and r.want ~= "asleep"
					end)
					if #kids > 0 then
						H.say(self, "acc_box_" .. self.rng:pick({ 2, 4 }), self.rng:pick(kids).rider.id)
					end
				end
			end
		end
	end
	function Pranks.test(self: any, what: string, value: any): boolean?
		if what == "foam" and self.members[value] then
			foam(self, self.members[value], value)
			return true
		elseif what == "brake" then
			self.pranked = {}
			Pranks.brake(self)
			return true
		elseif what == "inbox" and self.members[value] then
			self.boxAt[value] = self.t + self.tune.IN_BOX
			H.tell(self, "inbox", { user = value, by = value, seconds = self.tune.IN_BOX })
			return true
		end
		return nil
	end
	return Pranks
end
