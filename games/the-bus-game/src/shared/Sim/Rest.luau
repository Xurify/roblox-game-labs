--!strict
--[[ Rest: the break at Lou's after a trip. The shift report praises, and within three seconds something moves: the radio crackles,
somebody knocks at the gate, the Lost and Found box giggles (docs/what-connects.md, number 6). Never dangerous, only curious.
A piece of Sim/Trip: H is what Trip lends it. ]]

return function(H: any): any
	local Rest = {}
	local WHAT = { "radio", "gate", "box" }

	function Rest.new(self: any, _: any, env: any)
		self.after = env.after -- the trip that has just ended, nil at the start of a run
		self.homes = env.homes or 0
		self.gifted = env.gift ~= nil
		self.rest = 0 -- how far the break has come
	end
	function Rest.rest(self: any)
		if not self.after then
			return
		end
		local tune, since = self.tune, self.t - self.since
		if self.rest == 0 and since > 1.5 then
			self.rest = 1
			-- on the days Lou bolts something on for nothing he talks, not Marge
			if not self.gifted then
				H.say(self, "mrg_hi_" .. ({ 1, 3, 5, 6 })[self.rng:int(1, 4)], "radio")
			end
		elseif self.rest == 1 and since > tune.PRAISE + self.homes * 0.7 then
			self.rest = 2
			-- another one every time
			local what = WHAT[self.after % 3 + 1]
			H.tell(self, "moves", { what = what })
			if what == "radio" then
				H.say(self, "aft_radio_" .. self.rng:int(1, 4), "radio")
			else
				H.say(self, "aft_" .. what .. "_" .. self.rng:int(1, 3), "lou")
			end
		elseif self.rest == 2 and since > tune.READY then
			self.rest = 3
			H.tell(self, "ready", {})
		elseif self.rest == 3 and since > tune.READY + 9 and not self.driver then
			self.rest = 4
			H.say(self, "mch_break_" .. self.rng:int(1, 4), "lou")
		end
	end
	function Rest.test(self: any, what: string, value: any): boolean?
		if what == "moves" and self.phase == "workshop" then
			H.tell(self, "moves", { what = value })
			return true
		end
		return nil
	end
	return Rest
end
