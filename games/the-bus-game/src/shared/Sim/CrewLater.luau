--!strict
--[[ CrewLater: what simulated players do about the things that came last: the copycat (Sim/Copycat), the last four switches
(Sim/Cockpit), loose things on the roof (Sim/Roof). As in Crews they only use what a real one can see and hear, take time to notice, and miss things.
  CrewLater.hear(crew, topic, data, now)
  CrewLater.switch(bot, trip) -> job?         which of the last four switches it would press now
  CrewLater.hits(bot, trip) -> number         how much worse it steers behind a dirty windscreen: 1 = as always
  CrewLater.steers(bot, trip, to) -> to       into the puddles of the quiet trip
  CrewLater.tasks(bot, trip, add, moves)      moves = go, act, hold, sleep, me, empty of Crews ]]
local CrewLater = {}

function CrewLater.hear(crew: any, topic: string, d: any, now: number)
	if topic == "copycat" then
		if d.step == "on" then
			crew.copy = { since = now, known = false }
		elseif d.step == "off" then
			crew.copy = nil
		end
	elseif topic == "runner" then
		crew.runner = if d.step == "runs" then { since = now } else nil
	elseif topic == "roof" then
		crew.roof = if d.step == "loose" then { since = now } else nil
	elseif topic == "state" and d.state.phase == "workshop" then
		crew.copy, crew.runner, crew.roof = nil, nil, nil
	end
end

function CrewLater.hits(_: any, trip: any): number
	local c = trip.cockpit
	return if c and c.dirt > 0.3 then 1 - 0.35 * c.dirt else 1
end
function CrewLater.steers(_: any, trip: any, to: number): number
	local s, l = trip.sun, trip.plan.legs[trip.leg]
	local p = s and l.puddles and l.puddles[s.next]
	return if p and p.at * trip:length() - trip.dist < 90 then p.x else to
end
function CrewLater.switch(self: any, trip: any): string?
	local c = trip.cockpit
	if not c or not trip.on.cockpit or trip.phase == "workshop" then
		return nil
	end
	local rules, style = trip.PIECES.cockpit, self.style
	-- somebody forgets which switch it was, for a while
	local function knows(id: string): boolean
		local key = "switch_" .. id
		if self[key] == nil or trip.t > self[key].till then
			self[key] = { yes = self.rng:chance(style.know), till = trip.t + 12 }
		end
		return self[key].yes
	end
	local power = trip.PIECES.panel
	local free = power.used(trip) < power.power(trip)
	if c.bolt and trip.phase == "stop" then
		return "bolt"
	elseif rules.has(trip, "head") and not trip.fuse then
		if c.dim and not c.head and trip.broken ~= "lamps" and free and knows("head") then
			return "head"
		elseif c.head and not c.dim and knows("head") then
			return "head"
		end
	end
	if trip.phase ~= "road" then
		return nil
	end
	if rules.has(trip, "bolt") then
		local runs = self.crew.runner
		if runs and not c.bolt and knows("bolt") then
			return "bolt"
		elseif c.bolt and not runs and knows("bolt") then
			return "bolt"
		end
	end
	if rules.has(trip, "wipers") and c.dirt > 0.4 and not c.wipers and free and not trip.fuse and knows("wipers") then
		return "wipers"
	end
	if
		rules.has(trip, "radio")
		and not c.radio
		and trip.t > c.radioAt
		and not trip.danger
		and self.rng:chance(0.02)
	then
		return "radio"
	end
	return nil
end

local function copycat(self: any, trip: any, add: any, moves: any)
	local seen, c = self.crew.copy, trip.copycat
	if not seen or not c or c.step ~= "on" or self.name == "idle" or self.name == "spoiler" then
		return
	end
	-- two of the same coat are plain to see for whoever looks up from the work
	if not seen.known and trip.t - seen.since > 6 then
		seen.known = self.rng:chance(if self.name == "random" then 0.02 else self.style.watch * 0.05)
	end
	if not seen.known or trip.danger or trip.waving or trip.phase == "caught" then
		return
	end
	add("copycat", c.at, 4.6, function()
		if not moves.empty(self) then
			return
		end
		for _ = 1, 4 do
			if trip.copycat ~= c or c.step ~= "on" then
				return
			end
			moves.go(self, c.at, 4)
			moves.sleep(self, 0.25)
			moves.act(self, "use", "check:900")
			if c.looks[self.user] then
				moves.sleep(self, trip.tune.CHECK_LOOK + self.style.see * 0.35)
				moves.act(self, "use", "grab:900")
				moves.sleep(self, 0.3)
				return
			end
		end
	end)
end

local function roof(self: any, trip: any, add: any, moves: any)
	local knock, x = self.crew.roof, trip.strap
	if not knock or not x or x.step ~= "loose" or self.name == "idle" or self.name == "spoiler" then
		return
	end
	-- a knock is easy to miss. Whoever has heard it once does not forget it
	if self.heard ~= knock then
		local since = trip.t - knock.since
		if since < 1.5 or not self.rng:chance(if self.name == "random" then 0.05 else self.style.watch * 0.12) then
			return
		end
		self.heard = knock
	end
	-- nothing gets lost: what a kid needs badly goes first
	add("strap", trip.bus.HATCH, 8.5, function()
		moves.go(self, trip.bus.HATCH)
		moves.hold(self, "strap", trip.tune.ROOF.TIE + 1, function()
			return trip.strap == x and x.step == "loose"
		end)
	end)
end

function CrewLater.tasks(self: any, trip: any, add: any, moves: any)
	copycat(self, trip, add, moves)
	roof(self, trip, add, moves)
end

return CrewLater
