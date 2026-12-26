--!strict
--[[ Turns: what belongs only to a big trip after trip 20 (which one: Course.big). "ways" and "boss" are done by Plan and Boss.
"nine": bus nine has broken down and its kids come over to us; that is a stop of the plan, here only what it pays.
"marge": Marge Novak rides along. The radio is quiet, she says it herself. She counts the kids whenever the bus leaves a stop, and when
her number is not ours, somebody is on board who does not belong. She likes a cocoa, once, and that warms everybody.
A piece of Sim/Trip: H is what Trip lends it.
  jobs: use "marge" with a cocoa      tell "marge" { step = "on" "count" "cocoa" "off", n?, odd?, by? } ]]
return function(H: any): any
	local Turns = {}

	function Turns.new(self: any)
		self.marge = nil
		local big = self.plan.big
		if big == "nine" then
			-- one rescue is worth what it always was, not five times as much
			local tune = self.tune
			self.tune = setmetatable({
				RESCUE = tune.NINE_LEAD,
				PAY = setmetatable({ rescue = tune.NINE_PAY }, { __index = tune.PAY }),
			}, { __index = tune })
		elseif big == "marge" then
			self.marge = { counted = 0, cocoa = false }
		end
	end
	function Turns.at(self: any): any
		-- in front, on the side of the door, clear of the lever and of the way in
		return self.right * 4.2 + self.behind * -19.6
	end
	function Turns.leg(self: any)
		local marge = self.marge
		if not marge or self.leg < 2 then
			return
		end
		local kids, odd = 0, false
		for _, r in H.list(self) do
			if r.alien then
				odd = odd or not r.alien.known
			else
				kids += 1
			end
		end
		if kids == 0 then
			return
		end
		-- she is right, always. But she does not know who it is
		marge.counted += 1
		H.tell(self, "marge", { step = "count", n = kids + (if odd then 1 else 0), odd = odd })
		if odd or marge.counted == 1 then
			H.say(self, if odd then "mrg_odd_" .. (marge.counted % 3 + 1) else "mrg_even_1", "marge")
		end
	end
	function Turns.use(self: any, m: any, kind: string): boolean?
		if kind ~= "marge" then
			return nil
		end
		local marge = self.marge
		if not marge or marge.cocoa or m.item ~= "cocoa" or not H.near(self, m, Turns.at(self), 7) then
			H.tell(self, "no", { job = kind }, m.user)
			return true
		end
		H.carry(self, m, nil)
		marge.cocoa, m.did = true, self.t
		H.tell(self, "marge", { step = "cocoa", by = m.user })
		H.say(self, "mrg_cocoa_1", "marge")
		H.credit(self, m.user, "cocoa", 1, "boss")
		for _, o in self.members do
			H.braver(self, o, self.tune.SONG, "calm")
		end
		return true
	end
	function Turns.ends(self: any)
		if self.marge then
			H.tell(self, "marge", { step = "off" })
		end
	end
	function Turns.state(self: any, state: any)
		state.marge = self.marge and { cocoa = self.marge.cocoa }
	end
	function Turns.test(self: any, what: string): boolean?
		if what == "count" and self.marge and self.phase == "road" then
			Turns.leg(self)
			return true
		end
		return nil
	end
	return Turns
end
