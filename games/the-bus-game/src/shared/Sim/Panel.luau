--!strict
--[[ Panel: the control panel beside the wheel. Seat heating for each row, a motor that shuts all windows, and power for three
things at once: the fourth blows the fuse, and somebody has to run to the fuse box at the back. Fakes play with it, too.
A piece of Sim/Trip: H is what Trip lends it. Numbers: Tune, "the control panel". Words and messages: docs/contract.md.

  jobs: use "row:<n>", use "shut", hold "fuse", use "lean:1" and "lean:0"
  tell "panel" the whole board, "care" { item = "heat" } a kid got warm in its row, "fuse" { out, by },
       "fiddle" { id, step = "go" "press" "back", row?, on? } a fake at the switches ]]

return function(H: any): any
	local Panel = {}

	function Panel.has(self: any, what: string): boolean
		return self.plan.trip >= self.tune[string.upper(what) .. "_FROM"]
	end
	function Panel.power(self: any): number
		return if self.parts.fuse4 then self.tune.POWER_MORE else self.tune.POWER
	end
	function Panel.used(self: any): number
		local n = if self.motor then 1 else 0
		for _, h in self.seatHeat do
			n += if h.on then 1 else 0
		end
		return n + (H.pieces(self, "draws") or 0)
	end
	function Panel.warm(self: any, row: number): boolean
		local h = self.seatHeat[row]
		return h ~= nil and h.on and h.k >= 0.5
	end
	-- the seats upstairs have rows of their own, without heating
	local function sits(self: any, r: any): number?
		local s = self.bus.SEATS[r.seat]
		return if s.upper then nil else s.row
	end
	function Panel.under(self: any, r: any): any
		local row = sits(self, r)
		return row and self.seatHeat[row]
	end
	local function show(self: any): any
		local more = H.pieces(self, "switches") -- the last four switches (Cockpit)
		local rows = {}
		for i, h in self.seatHeat do
			rows[i] = h.on
		end
		return {
			rows = rows,
			motor = self.motor ~= nil,
			rest = self.t < self.motorAt,
			out = self.fuse ~= nil,
			power = Panel.power(self),
			used = Panel.used(self),
			heat = Panel.has(self, "heat"),
			windows = Panel.has(self, "motor"),
			red = self.on.silly == true and Panel.has(self, "red"),
			lock = self.on.lock == true and Panel.has(self, "lock"),
			more = more,
		}
	end
	Panel.show = show
	local function told(self: any)
		H.tell(self, "panel", show(self))
	end
	Panel.told = told

	function Panel.new(self: any)
		self.seatHeat = {}
		for row = 1, self.bus.ROWS do
			self.seatHeat[row] = { on = false, k = 0, idle = 0, sweatAt = 0, by = nil }
		end
		self.motor, self.motorAt, self.fuse = nil, 0, nil
		self.pressed = {} :: { [number]: number }
		self.leans = {} :: { [number]: boolean }
		self.fiddler = nil
	end

	local function blow(self: any, by: number?)
		local rows = {}
		for row, h in self.seatHeat do
			if h.on then
				table.insert(rows, row)
			end
			h.on = false
		end
		if self.motor then
			self.motor, self.motorAt = nil, self.t + self.tune.MOTOR_REST
		end
		self.fuse = { rows = rows, head = H.pieces(self, "blown") }
		self.stats.fuses = (self.stats.fuses or 0) + 1
		H.tell(self, "fuse", { out = true, by = by })
		told(self)
	end
	-- is there power for one more? If not, it is dark now, or on the first trips the switch only clicks
	local function takes(self: any, by: number?): boolean
		if Panel.used(self) < Panel.power(self) then
			return true
		end
		if Panel.has(self, "fuse") then
			blow(self, by)
		end
		return false
	end
	Panel.takes = takes
	local function turn(self: any, row: number, by: number?)
		local h = self.seatHeat[row]
		if h.on then
			h.on = false
		elseif takes(self, by) then
			h.on, h.idle, h.by = true, 0, by
			h.sweatAt = 0
		else
			if by and not self.fuse then
				H.tell(self, "no", { job = "row:" .. row }, by)
			end
			return
		end
		told(self)
	end

	-- a player at the switches: near enough, not faster than a paw, and only while there is power
	function Panel.reach(self: any, m: any): boolean
		self.pressed = self.pressed or {} -- the other pieces ask here also when this one is switched off
		if
			not H.counts(self)
			or not m.inside
			or self.t - (self.pressed[m.user] or -99) < self.tune.PRESS_GAP
			or not H.near(self, m, self.bus.PANEL.Position, 4)
		then
			return false
		end
		self.pressed[m.user] = self.t
		return true
	end
	-- somebody bends over the switches: only for the eyes of the others, every press is checked by itself
	local function lean(self: any, m: any, on: boolean)
		if (self.leans[m.user] == true) ~= on then
			self.leans[m.user] = on or nil
			H.tell(self, "lean", { user = m.user, on = on })
		end
	end
	local function close(self: any, m: any): boolean
		return m.inside and not m.curled and H.near(self, m, self.bus.PANEL.Position, 4)
	end
	function Panel.use(self: any, m: any, kind: string, n: number?): boolean?
		if kind == "lean" then
			lean(self, m, n == 1 and Panel.has(self, "heat") and H.counts(self) and close(self, m))
			return true
		elseif kind ~= "row" and kind ~= "shut" then
			return nil
		end
		local open = 0
		for _, w in self.windows do
			open += if w.open then 1 else 0
		end
		local may = if kind == "row"
			then n ~= nil and self.seatHeat[n] ~= nil and Panel.has(self, "heat")
			else Panel.has(self, "motor") and not self.motor and self.t >= self.motorAt and open > 0
		if not may or self.fuse or not Panel.reach(self, m) then
			H.tell(self, "no", { job = if kind == "row" then "row:" .. tostring(n) else "shut" }, m.user)
			return true
		end
		m.did = self.t
		if kind == "row" then
			turn(self, n :: number, m.user)
		elseif takes(self, m.user) then
			self.motor = { till = self.t + self.tune.MOTOR, next = self.t + 0.4, by = m.user, shut = 0 }
			told(self)
		elseif not self.fuse then
			H.tell(self, "no", { job = "shut" }, m.user)
		end
		return true
	end
	function Panel.hold(self: any, _: any, kind: string): { any }?
		if kind == "fuse" and self.fuse then
			return { self.tune.FUSE_FIX, self.bus.FUSE.Position, 5 }
		end
		return nil
	end
	function Panel.done(self: any, kind: string, _: number?, by: number): boolean?
		if kind ~= "fuse" then
			return nil
		end
		-- what was on comes back on. The one that was too much stays off
		if self.fuse then
			for _, row in self.fuse.rows do
				self.seatHeat[row].on, self.seatHeat[row].idle = true, 0
			end
			if self.fuse.head then
				self.cockpit.head = true
			end
		end
		self.fuse = nil
		H.credit(self, by, "fixer", 1, "fuse")
		H.tell(self, "fuse", { out = false, by = by })
		told(self)
		return true
	end
	function Panel.jobs(self: any): number?
		return if self.fuse then 1 else nil
	end
	-- nobody in a warm row asks for a blanket
	function Panel.wish(self: any, r: any, what: string): string?
		local h = Panel.under(self, r)
		return if what == "cold" and h and h.k >= 0.5 then "thirsty" else nil
	end

	local function heating(self: any, dt: number)
		local tune = self.tune
		local rows: { { any } } = {}
		for row in self.seatHeat do
			rows[row] = {}
		end
		for _, r in H.list(self) do
			local row = sits(self, r)
			if row and not r.up and not r.arms and not r.rove then
				table.insert(rows[row], r)
			end
		end
		local calm = (self.phase == "road" or self.phase == "stop")
			and not self.waving
			and not (self.hushed or self.settles)
		for row, h in self.seatHeat do
			h.k = math.clamp(h.k + (if h.on then dt / tune.HEAT_UP else -dt / tune.HEAT_DOWN), 0, 1)
			local needed = false
			for _, r in rows[row] do
				if r.want == "cold" then
					needed = needed or h.on
					r.heated = if h.k >= 0.5 then (r.heated or 0) + dt else 0
					-- after the wrong thing it shakes its head at everything for a while (Ail)
					if r.heated >= tune.HEAT_CARE and self.t >= (r.worse or 0) then
						r.heated = nil
						r.mood = math.min(1, r.mood + tune.CARE)
						self.stats.heated = (self.stats.heated or 0) + 1
						H.credit(self, h.by, "blankets", 0.5, "heat")
						H.tell(self, "care", { id = r.rider.id, item = "heat", by = h.by })
						H.want(self, r, nil)
						H.cared(self, r)
					end
				elseif r.frozen then
					needed = needed or h.on
				elseif r.want == "hot" and r.sweats then
					r.cools = if h.on then 0 else (r.cools or 0) + dt
					if r.cools >= tune.HEAT_COOL then
						r.sweats, r.cools = nil, nil
						H.want(self, r, nil)
					end
				else
					r.heated, r.sweats, r.cools = nil, nil, nil
				end
			end
			h.idle = if needed or not h.on then 0 else h.idle + dt
			-- trip 2 is only there to learn the switch
			if calm and h.idle > tune.HEAT_NEED and self.t > h.sweatAt and self.plan.trip > tune.HEAT_FROM then
				for _, r in rows[row] do
					local free = not r.want and not r.helps and not r.rider.costume and not r.water
					if free and self.t > r.busy + 1 then
						h.sweatAt = self.t + tune.HEAT_SWEAT
						r.sweats = true
						self.stats.sweats = (self.stats.sweats or 0) + 1
						H.want(self, r, "hot")
						break
					end
				end
			end
		end
	end
	local function motor(self: any)
		local x = self.motor
		if not x then
			return
		end
		if self.t >= x.next then
			x.next = self.t + self.tune.MOTOR / 11
			for n, w in self.windows do
				if w.open then
					H.window(self, n, false, nil, nil)
					x.shut += 1
					H.stormJob(self) -- it counts in the storm like one shut by hand
					break
				end
			end
		end
		if self.t >= x.till then
			self.motor, self.motorAt, self.motorTold = nil, self.t + self.tune.MOTOR_REST, false
			if x.shut > 0 then
				H.credit(self, x.by, "fixer", 0.5, "shut")
			end
			told(self)
		end
	end

	-- ---------------------------------------------------------------- a fake at the switches
	local function meddle(self: any, id: number)
		local on, off = {}, {}
		for row, h in self.seatHeat do
			table.insert(if h.on then on else off, row)
		end
		-- it never blows the fuse: that would be nobody's clue
		local free = Panel.used(self) < Panel.power(self)
		if self.fuse or not free and #on == 0 then
			return
		end
		local from = if #on > 0 and (not free or #off == 0 or self.rng:chance(0.5)) then on else off
		local row = self.rng:pick(from)
		turn(self, row, nil)
		H.tell(self, "fiddle", { id = id, step = "press", row = row, on = self.seatHeat[row].on })
	end
	-- a bold one (Bold) is at the wheel or at the door, both an arm's length from the switches
	function Panel.front(self: any, id: number)
		if Panel.has(self, "fiddle") then
			meddle(self, id)
		end
	end
	-- it gets up, sneaks to the front, turns something on or off and sneaks back. Whoever sees that knows enough
	function Panel.fiddle(self: any, a: any): boolean?
		local r = self.riders[a.id]
		if
			not Panel.has(self, "fiddle")
			or self.fiddler
			or self.plot -- another one is up to something (Bold)
			or self.fuse
			or not r
			or a.mode ~= "kid"
			or r.want
			or sits(self, r) == nil
			or not self.rng:chance(self.tune.FIDDLE)
		then
			return nil
		end
		local way = self.bus.way(r.seat)
		local far = 0
		for i = 3, #way - 1 do
			far += H.flat(way[i], way[i + 1])
		end
		far += H.flat(way[3], self.bus.PANEL_STAND)
		local seconds = far / self.bus.KID_RUN
		self.fiddler =
			{ a = a, r = r, id = a.id, step = "go", since = self.t, till = self.t + seconds, walk = seconds, way = way }
		r.busy = self.t + seconds * 2 + 1
		H.tell(self, "fiddle", { id = a.id, step = "go", seconds = seconds })
		return true
	end
	local function fiddling(self: any)
		local f = self.fiddler
		if not f then
			return
		end
		local a, r = f.a, f.r
		if self.riders[f.id] ~= r or a.mode ~= "kid" then
			self.fiddler = nil -- caught, or it is something else by now
			return
		end
		local k = math.clamp((self.t - f.since) / f.walk, 0, 1)
		local n = #f.way
		if f.step == "go" then
			a.at = if k < 1 then H.along(f.way, n, 3, k) else self.bus.PANEL_STAND
			if self.phase ~= "road" or r.up then
				f.step, f.since, f.till = "back", self.t, self.t + f.walk * k
				H.tell(self, "fiddle", { id = f.id, step = "back" })
			elseif self.t >= f.till then
				meddle(self, f.id)
				f.step, f.since, f.till = "back", self.t, self.t + f.walk
				H.tell(self, "fiddle", { id = f.id, step = "back" })
			end
		else
			a.at = H.along(f.way, 3, n, k)
			if self.t >= f.till then
				a.at = H.seatAt(self, r.seat)
				self.fiddler = nil
			end
		end
	end

	function Panel.step(self: any, dt: number)
		heating(self, dt)
		motor(self)
		if self.motorTold == false and self.t >= self.motorAt then
			self.motorTold = true
			told(self)
		end
		fiddling(self)
		for user in self.leans do
			local m = self.members[user]
			if not m then
				self.leans[user] = nil
			elseif not close(self, m) then
				lean(self, m, false)
			end
		end
	end
	function Panel.state(self: any, state: any)
		state.panel = show(self)
		state.leans = {}
		for user in self.leans do
			table.insert(state.leans, user)
		end
		if self.fiddler and self.fiddler.step == "go" then
			state.fiddler = self.fiddler.id
		end
	end
	function Panel.test(self: any, what: string, value: any): boolean?
		if what == "row" and self.seatHeat[value] then
			if not self.fuse then
				turn(self, value, nil)
			end
		elseif what == "blow" then
			if not self.fuse then
				blow(self, nil)
			end
		elseif what == "mend" then
			if self.fuse then
				Panel.done(self, "fuse", nil, self.order[1])
			end
		elseif what == "motor" then
			for n = 1, 10, 3 do
				H.window(self, n, true)
			end
			self.motorAt = 0
			told(self)
		elseif what == "fiddle" then
			local p = self.tune
			self.tune = setmetatable({ FIDDLE = 1, FIDDLE_FROM = 0 }, { __index = p })
			for _, a in self.aliens do
				if Panel.fiddle(self, a) then
					break
				end
			end
			self.tune = p
		else
			return nil
		end
		return true
	end
	return Panel
end
