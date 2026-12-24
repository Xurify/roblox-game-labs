--!strict
--[[ Kind: every danger has a second, kinder answer nobody tells you (docs/what-connects.md, number 3). A blanket out of the window
for the Tapper, a cocoa thrown to the Hitchhiker, a mug held under the burning machine. The first two remember it until the run ends.
A piece of Sim/Trip: H is what Trip lends it. ]]
type V = Vector3

return function(H: any): any
	local Kind = {}
	-- what the Hitchhiker's sign warns of: dng_hit_kind_<n>
	local WARN = { hole = 1, bridge = 1, mud = 2, river = 2, tree = 3, ice = 4, alien = 5, wave = 6 }

	function Kind.new(self: any, _: any, env: any)
		self.friends = {}
		for id in env.friends or {} do
			self.friends[id] = true
		end
	end
	local function kidSays(self: any, id: string)
		local kids = H.list(self, function(r: any)
			return not r.alien and r.want ~= "asleep"
		end)
		if #kids > 0 then
			H.say(self, id, self.rng:pick(kids).rider.id)
		end
	end
	local function made(self: any, id: string, by: number)
		self.friends[id] = true
		self.stats.kind += 1
		H.credit(self, by, "friend", 1, "kind")
		H.tell(
			self,
			"kind",
			{ id = id, by = by, n = self.danger and self.danger.n, at = self.danger and self.danger.at }
		)
	end
	local function ahead(self: any): string
		local l = self.plan.legs[self.leg]
		if l.trouble and not self.troubleDone then
			return l.trouble.id
		end
		for _, w in l.stop.waiting or {} do
			if w.alien then
				return "alien"
			end
		end
		local next = self.plan.legs[self.leg + 1]
		return if next and next.trouble then next.trouble.id else "wave"
	end

	-- a danger that has become a friend: it comes, does nothing bad and goes
	function Kind.friend(self: any, d: any): boolean?
		if not self.friends[d.id] then
			return nil
		end
		d.kind = true
		if d.id == "hitchhiker" then
			local what = ahead(self)
			d.warn = "dng_hit_kind_" .. ((WARN :: any)[what] or 6)
		end
		return true
	end
	function Kind.danger(self: any, d: any): boolean?
		if not d.kind or d.step ~= "here" then
			return nil
		end
		if d.id == "tapper" then
			if not d.sung and self.t - d.since > 2.5 then
				d.sung = true
				kidSays(self, "dng_tap_kindk_" .. self.rng:int(1, 3))
				for _, u in self.order do
					local m = self.members[u]
					if m.inside then
						H.braver(self, m, self.tune.SONG, "song")
					end
				end
				for _, r in self.riders do
					r.mood = math.min(1, r.mood + 0.05)
				end
			elseif self.t - d.since > self.tune.TAP_SONG then
				H.dangerEnd(self, d, true, nil)
			end
			return true
		elseif d.id == "hitchhiker" then
			if not d.sung then
				d.sung = true
				H.say(self, d.warn, "sign")
			end
			if self.dist > d.dist + 12 then
				kidSays(self, "dng_hit_kindk_" .. self.rng:int(1, 3))
				H.dangerEnd(self, d, true, nil)
			end
			return true
		end
		return nil
	end

	function Kind.use(self: any, m: any, kind: string, _: number?, rest: string?): boolean?
		if kind ~= "kind" then
			return nil
		end
		local d = self.danger
		local bus = self.bus
		local now = d and not d.kind and d.step == "here" and d.id == rest
		if now and d.id == "tapper" and m.item == "blanket" and H.near(self, m, bus.WINDOWS[d.n].at.Position, 5) then
			-- it is gone for this trip: that is what it costs
			H.carry(self, m, nil)
			if self.rack then
				self.rack.most -= 1
				H.rackTold(self)
			end
			made(self, "tapper", m.user)
			H.say(self, "dng_tap_kind_" .. self.rng:int(1, 4), "sign")
			H.dangerEnd(self, d, true, m.user)
		elseif
			now
			and d.id == "hitchhiker"
			and m.item == "cocoa"
			and (H.near(self, m, bus.FRONT_DOOR.Position, 8) or self.driver == m.user)
		then
			H.carry(self, m, nil)
			made(self, "hitchhiker", m.user)
			H.dangerEnd(self, d, true, m.user)
		elseif now and d.id == "fire" and not m.item and not d.burnt and H.near(self, m, bus.TEA.Position, 6) then
			d.burnt = true
			H.carry(self, m, "cocoa")
			m.burnt = true
			self.stats.kind += 1
			H.tell(self, "kind", { id = "fire", by = m.user, at = d.at })
		else
			H.tell(self, "no", { job = "kind" }, m.user)
		end
		return true
	end
	-- a kid gets something: is it the burnt cocoa?
	function Kind.gave(self: any, m: any, r: any)
		local burnt = m.burnt
		m.burnt = nil
		if burnt and not r.alien then
			r.mood = math.min(1, r.mood + 0.35)
			H.credit(self, m.user, "friend", 1, "kind")
			H.say(self, "dng_fir_kind_" .. self.rng:int(1, 3), r.rider.id)
			H.tell(self, "kind", { id = "burnt", by = m.user, kid = r.rider.id })
		end
	end
	function Kind.state(self: any, state: any)
		state.friends = table.clone(self.friends)
	end
	function Kind.test(self: any, what: string, value: any): boolean?
		if what == "befriend" then
			self.friends[value] = true
			return true
		end
		return nil
	end
	return Kind
end
