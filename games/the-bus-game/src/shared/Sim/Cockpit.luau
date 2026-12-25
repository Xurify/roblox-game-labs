--!strict
--[[ Cockpit: the last four switches of the control panel (Sim/Dash). None of them does a job that somebody in the bus has to do.
  head     headlights. Needed on a dark, foggy stretch: without them the bus goes slower and one kid gets scared. One of the lamps
           on the panel, like a heated row
  wipers   rain and splashes dirty the windscreen, and the driver sees less, never nothing. One press, six seconds, then they stop
           by themselves. They take power as long as they run
  bolt     locks the door. A fake that comes running after the bus stays out. But nobody gets off or on, either: at a stop somebody
           unlocks it, or it springs open by itself after a moment, so that no bus is ever stuck
  radio    first the weather: what comes on the road, a hint. Then music that kids like, for a while. Then it has to rest
Each has a trip of its own on which nothing else is new (tests/news.spec). Which road is dark, where it splashes and who comes
running is planned from the seed of the trip with a generator of its own.
A piece of Sim/Trip: H is what Trip lends it.

  jobs: use "head" "wipers" "bolt" "radio" at the panel
  tell "panel"   the whole board, as for every switch: head, wipers, bolt, radio, has
       "dim" { on, k? }         the dark stretch begins, ends
       "screen" { k, splash? }  how dirty the windscreen is, 0 to 1
       "runner" { step = "runs" "in" "out", seconds? }      a fake after the bus ]]
local Rng = require("./Rng")

return function(H: any): any
	local Cockpit = {}
	local JOBS: { [string]: string } = { head = "HEAD", wipers = "WIPERS", bolt = "BOLT", radio = "RADIO" }

	function Cockpit.has(self: any, id: string): boolean
		return self.plan.trip >= self.tune[JOBS[id] .. "_FROM"]
	end
	-- roads on which it may get dark: nothing strange, no storm and no lever on them
	local function calm(l: any): boolean
		return not l.danger and not l.wave and not l.change and not l.turn and l.stop.kind ~= "workshop"
	end
	function Cockpit.new(self: any)
		local tune = self.tune.COCKPIT
		local dice: any = Rng.new(self.plan.seed * 71 + self.plan.trip * 2203)
		local c = {
			dice = dice,
			head = false,
			wipers = nil :: number?, -- until then they run
			bolt = false,
			radio = nil :: number?,
			radioAt = 0,
			dirt = 0,
			told = 0,
			dims = {} :: { [number]: { from: number, to: number } },
			splashes = {} :: { [number]: { number } },
			dim = false,
			runs = nil :: any,
			runLeg = nil :: number?,
			boltAt = nil :: number?,
			weatherLeg = 0,
		}
		self.cockpit = c
		-- (dice first, then the trip: so the same road is dark whatever else changes)
		local fits, runs = {}, {}
		for i, l in self.plan.legs do
			local a, b = dice:next(), dice:next()
			if i > 1 and calm(l) and l.seconds >= tune.DIM_ROAD and i ~= self.bossLeg then
				table.insert(fits, i)
			end
			if i > 2 and calm(l) and l.water ~= "dive" and l.water ~= "air" then
				table.insert(runs, i)
			end
			if Cockpit.has(self, "wipers") and i > 1 and l.water ~= "dive" and l.water ~= "air" then
				c.splashes[i] = { 0.2 + a * 0.2, 0.55 + b * 0.25 }
			end
		end
		dice:shuffle(fits)
		if Cockpit.has(self, "head") then
			for n = 1, math.min(tune.DIMS, #fits) do
				c.dims[fits[n]] = { from = 0.3, to = 0.3 + tune.DIM / self.plan.legs[fits[n]].seconds }
			end
		end
		local chance = dice:next()
		if Cockpit.has(self, "bolt") and #runs > 0 then
			if self.plan.trip == self.tune.BOLT_FROM or chance < tune.RUNNER then
				c.runLeg = dice:pick(runs)
			end
		end
	end

	-- what the panel shows of them (Panel.show)
	function Cockpit.switches(self: any): any
		local c = self.cockpit
		return {
			head = c.head,
			wipers = c.wipers ~= nil,
			bolt = c.bolt,
			radio = c.radio ~= nil,
			tired = self.t < c.radioAt,
			has = {
				head = Cockpit.has(self, "head"),
				wipers = Cockpit.has(self, "wipers"),
				bolt = Cockpit.has(self, "bolt"),
				radio = Cockpit.has(self, "radio"),
			},
		}
	end
	function Cockpit.draws(self: any): number
		local c = self.cockpit
		return (if c.head then 1 else 0) + (if c.wipers then 1 else 0)
	end
	-- the fuse is out: they stand still. The headlights come back with it, like the heated rows
	function Cockpit.blown(self: any): boolean
		local c = self.cockpit
		local was = c.head
		c.head, c.wipers = false, nil
		return was
	end
	function Cockpit.lit(self: any): boolean
		return self.cockpit.head and self.broken ~= "lamps"
	end

	-- the next thing that is worth a word, on this road or the next one
	local function weather(self: any): string
		local c = self.cockpit
		for i = self.leg, math.min(self.leg + 1, #self.plan.legs) do
			local l = self.plan.legs[i]
			local at = if i == self.leg then self.dist / H.length(self) else 0
			if l.wave and at < l.wave.from then
				return "wth_storm"
			elseif l.danger and at < l.danger.at then
				return "wth_odd"
			elseif c.dims[i] and at < c.dims[i].from then
				return "wth_dark"
			elseif l.trouble and at < l.trouble.at then
				return "wth_block"
			end
		end
		return "wth_clear"
	end
	function Cockpit.use(self: any, m: any, kind: string): boolean?
		if not JOBS[kind] then
			return nil
		end
		local c, tune = self.cockpit, self.tune.COCKPIT
		local power = kind == "head" or kind == "wipers"
		local may = Cockpit.has(self, kind)
			and not (power and self.fuse)
			and not (kind == "wipers" and c.wipers)
			and not (kind == "radio" and not c.radio and self.t < c.radioAt)
			and not (kind == "bolt" and not c.bolt and self.phase ~= "road") -- not in front of kids who are getting off
		if not may or not H.panel.reach(self, m) then
			H.tell(self, "no", { job = kind }, m.user)
			return true
		end
		m.did = self.t
		local on = not (kind == "head" and c.head)
		if power and on and not H.panel.takes(self, m.user) then
			if not self.fuse then
				H.tell(self, "no", { job = kind }, m.user)
			end
			return true
		end
		if kind == "head" then
			c.head = not c.head
		elseif kind == "wipers" then
			c.wipers = self.t + tune.WIPE
		elseif kind == "bolt" then
			Cockpit.lockDoor(self, not c.bolt)
		elseif c.radio then
			c.radio, c.radioAt = nil, self.t + tune.RADIO_REST
		else
			c.radio = self.t + tune.RADIO
			H.say(self, weather(self), "radio")
		end
		H.panel.told(self)
		return true
	end
	function Cockpit.lockDoor(self: any, on: boolean)
		local c = self.cockpit
		c.bolt, c.boltAt = on, nil
		if not on and self.doorDue then
			self.doorDue = false
			H.setDoor(self, true)
		end
	end
	-- nobody gets on or off. In the garage and where the bus has broken down it is open anyway
	function Cockpit.locked(self: any): boolean?
		local l = self.plan.legs[self.leg]
		return if self.cockpit.bolt and l and l.stop.kind ~= "workshop" and not self.work then true else nil
	end

	-- it hops in, and whoever is quick has it. Else it hides as a thing, like the one that jumps on in the storm
	local function comesIn(self: any)
		local a = {
			id = Cockpit.ID,
			rider = nil,
			real = nil,
			turns = { "thing", "copy" },
			turn = 0,
			mode = "hop",
			at = self.bus.IN,
			mischief = 0,
			eye = 0,
			next = self.t + self.tune.HOP,
			hops = 0,
			known = true,
		}
		table.insert(self.aliens, a)
		H.tell(self, "runner", { step = "in", id = a.id, at = a.at })
		H.tell(self, "hop", { id = a.id, from = self.bus.STEP_OUT.Position, to = a.at, pant = self.tune.PANT })
	end
	Cockpit.ID = 901
	function Cockpit.leg(self: any, l: any)
		local c = self.cockpit
		if c.dim then
			c.dim = false
			H.tell(self, "dim", { on = false })
		end
		c.scared = false
		if c.runLeg == self.leg and not l.wave then
			c.runLeg = nil
			Cockpit.runner(self)
		end
	end
	function Cockpit.runner(self: any)
		local tune = self.tune.COCKPIT
		self.cockpit.runs = self.t + tune.RUNS
		H.tell(self, "runner", { step = "runs", id = Cockpit.ID, seconds = tune.RUNS })
		H.say(self, "bolt_run_1", "radio")
	end

	function Cockpit.step(self: any, dt: number)
		local c, tune = self.cockpit, self.tune.COCKPIT
		local road = self.phase == "road"
		local l = self.plan.legs[self.leg]
		-- the dark stretch
		local d = c.dims[self.leg]
		local k = if road and l then self.dist / H.length(self) else 0
		local dim = c.dimTest ~= nil and self.t < c.dimTest or road and d ~= nil and k > d.from and k < d.to
		if dim ~= c.dim then
			c.dim, c.dimAt = dim, self.t
			H.tell(self, "dim", { on = dim })
		end
		if dim and not Cockpit.lit(self) then
			c.blind = (c.blind or 0) + dt
			if c.blind > tune.SCARED and not c.scared and not self.hushed then
				c.scared = true
				local kids = H.list(self, function(r: any)
					return not r.want and not r.page and not r.up and not r.helps and not r.alien and self.t > r.busy
				end)
				if #kids > 0 and not H.clocksFull(self) then
					H.want(self, c.dice:pick(kids), "scared")
				end
			end
		else
			c.blind = 0
		end
		-- the windscreen
		local rains = road and (l.water == "dry" or l.water == "boat") and self.lead < tune.RAIN_LEAD
		if Cockpit.has(self, "wipers") and self.water ~= "dive" and self.water ~= "air" then
			if rains then
				c.dirt = math.min(tune.DIRT_RAIN, math.max(c.dirt, c.dirt + dt / tune.RAIN))
			end
			local list = c.splashes[self.leg]
			if road and list and list[1] and k > list[1] then
				table.remove(list, 1)
				c.dirt = math.min(tune.DIRT, c.dirt + tune.SPLASH)
				c.told = c.dirt
				H.tell(self, "screen", { k = c.dirt, splash = true })
			end
		else
			c.dirt = math.max(0, c.dirt - dt / 2) -- the water has washed it
		end
		if c.wipers then
			c.dirt = math.max(0, c.dirt - dt / tune.CLEARS)
			if self.t > c.wipers then
				c.wipers = nil
				H.panel.told(self)
			end
		end
		if math.abs(c.dirt - c.told) > 0.08 or c.dirt == 0 and c.told ~= 0 then
			c.told = c.dirt
			H.tell(self, "screen", { k = c.dirt })
		end
		-- the radio: a little happier, up to a point, and only who is awake
		if c.radio then
			for _, r in H.list(self) do
				if not r.alien and r.want ~= "asleep" and r.mood < tune.RADIO_MOOD then
					r.mood = math.min(tune.RADIO_MOOD, r.mood + tune.RADIO_CHEER * dt)
				end
			end
			if self.t > c.radio then
				c.radio, c.radioAt = nil, self.t + tune.RADIO_REST
				H.panel.told(self)
			end
		elseif c.radioAt > 0 and self.t > c.radioAt then
			c.radioAt = 0
			H.panel.told(self)
		end
		-- somebody comes running
		if c.runs then
			if not road then
				c.runs = nil
				H.tell(self, "runner", { step = "out", id = Cockpit.ID })
			elseif self.t > c.runs then
				c.runs = nil
				if c.bolt then
					self.stats.keptOut = (self.stats.keptOut or 0) + 1
					H.tell(self, "runner", { step = "out", id = Cockpit.ID, shut = true })
				else
					comesIn(self)
				end
			end
		end
		if c.bolt and self.phase == "trouble" then
			Cockpit.lockDoor(self, false)
			H.panel.told(self)
		end
		-- at a stop a locked door waits for a paw, but not for ever
		if c.bolt and self.phase == "stop" then
			-- the stop begins when the door is open
			self.extra += dt
			self.offAt += dt
			c.boltAt = c.boltAt or self.t + tune.BOLT_WAIT
			if self.t > c.boltAt then
				Cockpit.lockDoor(self, false)
				H.panel.told(self)
			end
		end
	end
	-- into the dark one drives slower, whoever drives
	function Cockpit.top(self: any): number?
		local c = self.cockpit
		if not c.dim or Cockpit.lit(self) then
			return nil
		end
		local m = self.driver and self.members[self.driver]
		return if not m or m.slow then nil else self.bus.DRIVE * self.tune.COCKPIT.BLIND
	end
	function Cockpit.jobs(self: any): number?
		local c = self.cockpit
		return if c.bolt and self.phase == "stop" then 1 else nil
	end
	function Cockpit.ends(self: any)
		local c = self.cockpit
		c.bolt, c.runs, c.radio, c.wipers = false, nil, nil, nil
	end
	function Cockpit.state(self: any, state: any)
		local c = self.cockpit
		state.dim = c.dim or nil
		state.screen = c.dirt
		state.runner = c.runs ~= nil or nil
	end
	function Cockpit.test(self: any, what: string): boolean?
		local c = self.cockpit
		if what == "dim" then
			c.dimTest = self.t + self.tune.COCKPIT.DIM
		elseif what == "splash" then
			c.dirt = math.min(self.tune.COCKPIT.DIRT, c.dirt + self.tune.COCKPIT.SPLASH)
			c.told = c.dirt
			H.tell(self, "screen", { k = c.dirt, splash = true })
		elseif what == "runner" then
			if self.phase ~= "road" or c.runs then
				return false
			end
			for _, a in self.aliens do
				if a.id == Cockpit.ID and a.mode ~= "boxed" then
					return false
				end
			end
			Cockpit.runner(self)
		elseif what == "switches" then
			-- all four on this trip, whatever its number is
			self.tune = setmetatable(
				{ HEAD_FROM = 0, WIPERS_FROM = 0, BOLT_FROM = 0, RADIO_FROM = 0, HEAT_FROM = 0, MOTOR_FROM = 0 },
				{ __index = self.tune }
			)
			H.panel.told(self)
		else
			return nil
		end
		return true
	end
	return Cockpit
end
