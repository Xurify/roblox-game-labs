--!strict
--[[ Silly: the red button without a label. Each press does one of a few harmless things. It never costs anything, never helps,
waits until the last one is over, and gives way at once when a danger or the lever comes.
A piece of Sim/Trip: H is what Trip lends it.

  job: use "red"
  tell "silly" { what?, seconds?, by?, id? }     what = "bounce" "tune" "colours" "sneeze", nil = over now. id = a kid pressed it ]]
local Silly = {}
Silly.WHAT = { "bounce", "tune", "colours", "sneeze" }

return function(H: any): any
	local Red = { WHAT = Silly.WHAT }

	function Red.new(self: any)
		self.silly, self.sillyLast, self.leverSeen = nil, nil, -99
	end
	local function stop(self: any)
		self.silly = nil
		H.tell(self, "silly", {})
	end
	-- something important is going on: a sign of a danger, the lever, the storm itself
	local function quiet(self: any): boolean
		return self.danger ~= nil
			or self.pullTo ~= nil
			or self.t - self.leverSeen < self.tune.SILLY_AFTER_LEVER
			or self.phase == "caught"
	end
	function Red.may(self: any): boolean
		return self.plan.trip >= self.tune.RED_FROM and not self.silly and not self.fuse and not quiet(self)
	end
	function Red.press(self: any, by: number?, id: number?, what: string?): boolean
		if not Red.may(self) then
			return false
		end
		local list = {}
		for _, name in Silly.WHAT do
			if name ~= self.sillyLast then
				table.insert(list, name)
			end
		end
		local now: string = what or self.rng:pick(list)
		local seconds = self.tune.SILLY[now]
		self.silly, self.sillyLast = { what = now, till = self.t + seconds }, now
		self.stats.silly = (self.stats.silly or 0) + 1
		H.tell(self, "silly", { what = now, seconds = seconds, by = by, id = id })
		return true
	end
	function Red.use(self: any, m: any, kind: string): boolean?
		if kind ~= "red" then
			return nil
		end
		if not Red.may(self) or not H.panel.reach(self, m) or not Red.press(self, m.user) then
			H.tell(self, "no", { job = "red" }, m.user)
		end
		return true
	end
	function Red.step(self: any)
		if self.pullTo then
			self.leverSeen = self.t
		end
		if self.silly and (self.t >= self.silly.till or quiet(self)) then
			stop(self)
		end
	end
	function Red.state(self: any, state: any)
		state.silly = self.silly and { what = self.silly.what, seconds = self.silly.till - self.t }
	end
	function Red.test(self: any, what: string, value: any): boolean?
		if what ~= "silly" then
			return nil
		end
		self.silly, self.plan.trip = nil, math.max(self.plan.trip, self.tune.RED_FROM)
		Red.press(self, nil, nil, value)
		return true
	end
	return Red
end
