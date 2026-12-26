--!strict
--[[ Buttons: what the tester panel (F2) does to a trip. Nothing here happens in a real game. The pieces of a trip have buttons of
their own (test) and are asked first. Trip = the class, H = what Trip lends its pieces.
  Buttons(Trip, H) -> test(self, what, value) -> did something ]]
local Town = require("../Town")

local NIKA, LANA, ELFI, JOSIE = "kid_53", "kid_56", "kid_57", "kid_59"

return function(Trip: any, H: any): any
	local function testBuckleys(self: any, what: string): boolean
		-- Elfi and Josie get on and sit down side by side. "walkie": Elfi takes hers, and every time she holds it another way
		if self.phase ~= "road" and self.phase ~= "stop" then
			return false
		end
		local elfi: any = nil
		for _, kid in { ELFI, JOSIE } do
			local there: any = nil
			for _, r in self.riders :: { [number]: any } do
				if r.rider.kid == kid then
					there = r
				end
			end
			if not there and (what == "buckleys" or kid == ELFI) then
				local seat = nil
				for _, n in H.openSeats(self) do
					local o: any = H.seatOf(self, H.neighbour(n))
					if o and o.rider.kid == H.SISTER[kid] then
						seat = n
						break
					end
					seat = seat or (if not o then n else nil)
				end
				local n = tonumber(string.sub(kid, 5)) :: number
				local rider = { id = 800 + n, kid = kid, kind = "cow", look = n * 7 + 3, home = Town.KIDS[kid].home } -- look: as in Sim/Plan
				there = H.board(self, { rider = rider, card = { id = rider.id, kid = kid } }, "sit", seat)
			end
			elfi = elfi or there
		end
		if what == "walkie" and elfi then
			local after: { [string]: string } = { none = "carry", carry = "hands", hands = "ear" }
			elfi.walkie = after[elfi.walkie or "none"]
			H.tell(self, "walkie", {
				id = elfi.rider.id,
				how = elfi.walkie,
				play = if elfi.walkie == "ear" then "song" elseif elfi.walkie then "crackle" else nil,
			})
		end
		return elfi ~= nil
	end
	local function test(self: any, what: string, value: any): boolean
		if H.pieces(self, "test", what, value) then
			return true
		end
		if what == "alien" then
			for _, a in self.aliens do
				if a.mode == "away" or a.mode == "boxed" or a.mode == "gone" then
					a.mode, a.at = "own", self.bus.THINGS[5]
					a.turns, a.turn = { value or "copy", "thing" }, 0
					a.next = self.t
					return true
				end
			end
		elseif what == "mischief" then
			for _, a in self.aliens do
				a.mischief = 0
			end
			self.quiet = 0
		elseif what == "danger" and self.phase == "road" and not self.danger then
			H.dangerStart(self, { id = value, kid = "kid_03" })
		elseif what == "nika" or what == "sisters" then
			-- They sit down beside somebody. They live nowhere on this trip, so they get off at Lantern House, like everybody
			if self.phase ~= "road" and self.phase ~= "stop" then
				return false
			end
			local came = false
			for _, kid in if what == "nika" then { NIKA } else { NIKA, LANA } do
				local info, there = Town.KIDS[kid], false
				for _, r in self.riders do
					there = there or r.rider.kid == kid
				end
				if there then
					continue
				end
				local seat = nil
				for _, n in H.openSeats(self) do
					local o = H.seatOf(self, H.neighbour(n))
					local fits = if what == "nika" then o ~= nil and not o.up else o == nil and #H.openSeats(self) > 1
					if kid == LANA then
						fits = o ~= nil and o.rider.kid == NIKA
					end
					seat = seat or (fits and n) or nil
				end
				local n = tonumber(string.sub(kid, 5)) :: number
				local rider =
					{ id = n * 100 + self.leg, kid = kid, kind = info.kind, look = n * 7 + 3, home = info.home } -- look: as in Plan
				if H.board(self, { rider = rider, card = { id = rider.id, kid = kid } }, "sit", seat) then
					came = true
				end
			end
			if came then
				self.plan.guest, self.jug = true, true
			end
			return came
		elseif what == "airbowl" then
			-- whoever has a bowl of air puts it on, or takes it off
			local any = false
			for _, r in H.list(self) do
				if Town.airy(r.rider) then
					any = true
					r.bowl = if r.bowl then nil else true
					local o = if r.bowl then H.together(self, r) else nil
					H.tell(self, "bowl", { id = r.rider.id, on = r.bowl == true, by = if o then o.rider.id else nil })
				end
			end
			return any
		elseif what == "bowl" then
			-- every honest bowl goes down by one, at once
			for _, r in H.list(self) do
				r.sinks = if r.sinks then self.t else nil
			end
		elseif what == "want" then
			for _, r in H.list(self) do
				if not r.want and (value ~= "dry" or r.water and not r.alien) then
					if value == "dry" then
						r.water, r.sinks = 1, self.t + self.tune.BOWL_AGAIN
						H.tell(self, "water", { id = r.rider.id, level = 1 })
					end
					H.want(self, r, value)
					break
				end
			end
		elseif what == "class" then
			-- every kid of one kind gets on, as many as there are seats, dressed as in Sim/Plan
			local here: { [string]: boolean } = {}
			for _, r in H.list(self) do
				here[r.rider.kid] = true
			end
			local ids = {}
			for kid, k in Town.KIDS do
				if k.kind == value and not here[kid] then
					table.insert(ids, kid)
				end
			end
			table.sort(ids)
			for _, kid in ids do
				local n = tonumber(string.sub(kid, 5)) :: number
				local rider = { id = 800 + n, kid = kid, kind = value, look = n * 7 + 3, home = Town.KIDS[kid].home }
				H.board(self, { rider = rider, card = { id = rider.id, kid = kid } }, "walk")
			end
		elseif what == "buckleys" or what == "walkie" then
			return testBuckleys(self, what)
		elseif what == "sleeper" and self.phase == "road" then
			-- the next stop is a home, and somebody who lives there is asleep
			for i = math.max(self.leg, 1), #self.plan.legs - 1 do
				local stop = self.plan.legs[i].stop
				for _, r in H.list(self) do
					if (stop.kind == "home" or stop.kind == "lantern") and H.getsOff(r, stop) and not r.alien then
						if i ~= self.leg then
							H.legStart(self, i)
						end
						H.want(self, r, "asleep")
						self.troubleDone, self.dangerDone, self.waveNext = true, true, 99
						self.dist = Trip.length(self) - 330
						return true
					end
				end
			end
		elseif what == "lamp" then
			self.lost = {}
			Trip.loseLamp(self, "danger")
		elseif what == "courage" then
			-- the one who asks: value = { user, how much }
			local m = type(value) == "table" and self.members[value[1]]
			if m then
				H.scare(self, m, value[2], "danger")
			end
		elseif what == "lead" then
			self.lead = value
		elseif what == "dry" or what == "damp" then
			-- on trips 1 and 2 the rack begins with it
			local k = self.rack or { dry = 4, hang = {}, damp = {}, asideTill = 0, told = 0, most = 4 }
			self.rack = k
			if what == "dry" then
				k.dry, k.hang, k.damp = value, {}, {}
			else
				for n = 1, math.min(k.dry, 5) do
					k.dry -= 1
					table.insert(k.damp, n * 2)
				end
			end
			H.rackTold(self)
		elseif what == "clock" then
			self.leaveAt = self.t + value
		elseif what == "trouble" and self.phase == "road" then
			-- it lies in front of the bus now
			local l = self.plan.legs[self.leg]
			l.trouble = { id = value, at = math.min(0.95, (self.dist + 220) / Trip.length(self)), seed = 7 }
			self.troubleDone = false
		elseif what == "wave" and (self.phase == "road" or self.phase == "stop") then
			-- to the road with the storm wave, just before it begins
			for i, l in self.plan.legs do
				if l.wave then
					H.legStart(self, i)
					self.troubleDone, self.dangerDone, self.speed = true, true, self.bus.DRIVE
					self.dist = math.max(0, l.wave.from * Trip.length(self) - 80)
					break
				end
			end
		elseif what == "skip" and self.phase == "road" then
			self.dist = math.max(self.dist, H.hardStop(self) - 200)
		else
			return false
		end
		return true
	end
	return test
end
