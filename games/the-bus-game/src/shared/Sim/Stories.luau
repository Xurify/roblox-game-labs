--!strict
--[[ Stories: four small stories, told in steps, at most one step a trip (docs/story.md, "Small stories"). A step takes less than 15 s
and never stops the bus. What is asked is something you do; whoever does nothing gets the same step again on a later trip.
A piece of Sim/Trip: H is what Trip lends it. The people of a story are no passengers: they take no seat, have no card and are never
fakes. Nothing here uses the dice of the trip, so a trip with a step runs exactly like one without.

  Stories.piece(H)            jobs: use "story:ride" "story:grab" "story:battery" "story:buttons"
  Stories.crew(list)          what a crew remembers together: { steps, nikita, fakes }, the most of everybody on board
  Stories.keep(list, event, changed)   writes what has just happened into the profiles of everybody on board
  Stories.things(steps, nikita)        what is kept in the bus
  Stories.photos(steps, nikita, fakes) which photographs hang at Lou's
  Stories.spots(bus)          where the people of the stories stand ]]
local Rng = require("./Rng")
local Town = require("../Town")

local Stories = {}

type Line = { any } -- seconds, line, who
export type Step = {
	at: string, -- "school" "lantern" "shelter": while the bus stands there. "road" "boat": on a short road
	says: { Line },
	keep: number, -- from this second on it has been told
	long: number, -- and then it is over
	ask: { any }?, -- from, till, what
	needs: boolean?, -- without an answer it was not told
	after: { [string]: Line }?, -- how it was answered -> what is said then, counted from the answer
}
export type Kept = { steps: { [string]: number }, nikita: string?, fakes: string? }

Stories.TAIL = 4.4 -- so long a step still goes on after the answer
Stories.VISITS = 3 -- so often Nikita comes before the boss may ask about him
Stories.STAY = "stay"
Stories.LAST = 20 -- the trip on which the boss asks, whatever came before
local function visit(hello: string, ride: string, grab: string): Step
	return {
		at = "school",
		says = { { 1, hello, "nikita" } },
		ask = { 0.6, 10, "visit" },
		needs = true,
		after = { ride = { 1.6, ride, "nikita" }, grab = { 0.2, grab, "nikita" } },
		keep = 0,
		long = 10,
	}
end
-- the decision with the boss is told by Sim/Boss, so Nikita has three steps here. Rory comes with the fish kids: his place is
-- kept, and as long as he has no steps nobody meets him
Stories.LIST = {
	nikita = {
		visit("st1_01", "st1_02", "st1_03"),
		visit("st1_04", "st1_05", "st1_06"),
		visit("st1_07", "st1_08", "st1_09"),
	},
	ira = {
		{
			at = "shelter",
			says = { { 0.4, "st2_01", "ira" }, { 3, "st2_02", "tessa" }, { 5.8, "st2_03", "ira" } },
			keep = 6.6,
			long = 9,
		},
		{
			at = "road",
			says = { { 0.4, "st2_04", "ira" }, { 3.2, "st2_05", "tessa" } },
			ask = { 1.5, 9, "battery" },
			needs = true,
			after = { battery = { 0.5, "st2_06", "ira" } },
			keep = 0,
			long = 9,
		},
		{
			at = "boat",
			says = { { 0.3, "st2_07", "ira" }, { 2.9, "st2_08", "tessa" }, { 5.4, "st2_09", "tessa" } },
			ask = { 5.4, 10, "left" },
			needs = true,
			keep = 0,
			long = 10,
		},
		{
			at = "lantern",
			says = { { 0.6, "st2_10", "albert" }, { 3.4, "st2_11", "ira" }, { 6, "st2_12", "tessa" } },
			keep = 6,
			long = 9,
		},
		{ at = "road", says = {}, keep = 5, long = 8 },
	},
	park = {
		{ at = "school", says = { { 1.6, "st3_01", "park" } }, keep = 3.5, long = 6 },
		{
			at = "school",
			says = { { 1.6, "st3_02", "park" } },
			ask = { 3.4, 9.5, "buttons" },
			after = { buttons = { 0.3, "st3_03", "park" } },
			keep = 3.4,
			long = 9.5,
		},
		{ at = "school", says = { { 1.6, "st3_04", "park" } }, keep = 3.5, long = 6 },
		{
			at = "school",
			says = { { 1.6, "st3_05", "park" }, { 4.4, "st3_06", "park" }, { 7.4, "st3_07", "line" } },
			keep = 4.4,
			long = 10,
		},
		{ at = "school", says = { { 1.8, "st3_08", "park" } }, keep = 3, long = 6 },
	},
	rory = {},
} :: { [string]: { Step } }
Stories.ORDER = { "nikita", "ira", "park", "rory" }
-- what stands for an answer: the last part of the job
local ANSWERS: { [string]: { [string]: boolean } } = {
	visit = { ride = true, grab = true },
	battery = { battery = true },
	buttons = { buttons = true },
	left = {}, -- the wheel says it
}

-- ---------------------------------------------------------------- where they stand, everything from BusPlan
function Stories.spots(bus: any): { [string]: any }
	local right = (bus.HANDLES[2] - bus.HANDLES[1]) / 12
	local behind = (bus.CREW_OUT[1] - bus.CREW_OUT[2]) / 12
	local jar, route = bus.CANDY_JAR.Position, bus.ROUTE.Position
	local function floor(p: any): any
		return right * p.X + behind * p.Z
	end
	return {
		door = bus.CARD_SPOTS[3] + right * -1.5 + behind * 4.5, -- beside the line of the kids, on the side away from the wheel
		aboard = floor(bus.IN) + right * -3 + behind * 17, -- where Nikita stands in the bus
		ira = floor(jar) + right * 1.2 + behind * 3,
		tessa = floor(route) + right * -1.2 + behind * 2.4,
		tray = jar + right * 2.5 + behind * 0.1,
		-- a quarter lower than the strip over the windscreen, so that a paw reaches them
		levers = {
			route + (floor(route) - route) * 0.25 + right * -2.4 + behind * 1.4,
			route + (floor(route) - route) * 0.25 + right * 2.4 + behind * 1.4,
		},
	}
end

-- ---------------------------------------------------------------- what a crew remembers
function Stories.crew(list: { any }): Kept
	local kept: Kept = { steps = {}, nikita = nil, fakes = nil }
	for _, o in list do
		for id, n in o.data.stories or {} do
			kept.steps[id] = math.max(kept.steps[id] or 0, n)
		end
		kept.nikita = kept.nikita or o.data.nikita
		kept.fakes = kept.fakes or o.data.fakes
	end
	return kept
end
function Stories.keep(list: { any }, e: any, changed: (number, any) -> ())
	local topic, d = e[1], e[2]
	for _, o in list do
		local data, new = o.data, false
		if topic == "story" and d.step == "done" then
			new = (data.stories[d.id] or 0) < d.n
			data.stories[d.id] = math.max(data.stories[d.id] or 0, d.n)
		elseif topic == "nikita" and (d.step == "driver" or d.step == "boss") then
			-- whoever has decided with another crew keeps that
			new = data.nikita == nil
			data.nikita = data.nikita or d.step
		elseif topic == "wreck" and d.step == "chosen" then
			new = data.fakes ~= d.how
			data.fakes = d.how
		end
		if new then
			changed(o.user, data)
		end
	end
end
function Stories.things(steps: { [string]: number }, nikita: string?): { string }
	local list = {}
	local park = steps.park or 0
	if park >= 4 then
		table.insert(list, "scarf")
		table.insert(list, "umbrella")
	else
		for i, name in { "tape", "buttons", "knitting" } do
			if park >= i then
				table.insert(list, name)
			end
		end
	end
	if (steps.ira or 0) >= 4 then
		table.insert(list, "lantern")
	end
	if nikita then
		table.insert(list, if nikita == "driver" then "cap" else "pencil")
	end
	return list
end
function Stories.photos(steps: { [string]: number }, nikita: string?, fakes: string?): { string }
	local list = {}
	if nikita then
		table.insert(list, "cap_run_07")
	end
	if (steps.ira or 0) >= 5 then
		table.insert(list, "cap_run_08")
	end
	if (steps.park or 0) >= 5 then
		table.insert(list, "cap_run_09")
	end
	if fakes then
		table.insert(list, if fakes == "home" then "cap_run_11" else "cap_run_12")
	end
	return list
end

-- ---------------------------------------------------------------- which step comes on this trip
local IRA, TESSA = "kid_01", "kid_02"
-- nothing else happens there. soft: a danger, a repair or a petrol station on the road to a stop is over when the bus stands
local function free(self: any, i: number, soft: boolean?): boolean
	local l = self.plan.legs[i]
	if not l or l.wave or self.bossLeg == i then
		return false
	end
	local station, nail = self.stations and self.stations[i], self.nail and self.nail.leg == i
	return soft == true or not (l.danger or l.trouble or station or nail)
end
local function met(stop: any): boolean
	local ira, tessa = false, false
	for _, w in stop.waiting do
		ira = ira or w.rider.kid == IRA
		tessa = tessa or w.rider.kid == TESSA
	end
	return ira and tessa
end
local function place(self: any, at: string, forced: boolean?): number?
	local legs = self.plan.legs
	if at == "shelter" then
		-- the first trip of somebody new. Whoever has played before the stories were there meets the two on a road
		if self.plan.trip == 1 and legs[1].stop.kind == "shelter" and met(legs[1].stop) then
			return 1
		end
		at = "road"
	end
	local best: number? = nil
	for i, l in legs do
		if at == "road" or at == "boat" then
			local fits = i > 1 and i < #legs and l.seconds >= 10 and not l.change and not l.turn
			if fits and (forced or at == "road" or l.water == "boat") and free(self, i) then
				-- the longest quiet road, so that nobody is hurried
				if not best or l.seconds > legs[best].seconds then
					best = i
				end
			end
		elseif l.stop.kind == at and (forced or free(self, i, at == "lantern")) then
			return i
		end
	end
	return best
end
Stories.free, Stories.place = free, place

-- Ira and Tessa ride along as themselves. A passenger who is one of them today is another kid of the same kind on this trip:
-- nobody shall see two of them and think that one is a fake. False when there is no other kid left
local function rename(self: any): boolean
	local used: { [string]: boolean } = {}
	local waiting = {}
	for _, l in self.plan.legs do
		for _, w in l.stop.waiting do
			table.insert(waiting, w)
		end
		for _, k in if l.wave then l.wave.kids else {} do
			table.insert(waiting, k.wait)
		end
	end
	for _, w in waiting do
		used[w.rider.kid], used[w.card.kid] = true, true
	end
	local to: { [string]: string } = {}
	for _, old in { IRA, TESSA } do
		if used[old] then
			local list = {}
			for kid, k in Town.KIDS do
				-- (Lana is a hare too, but she is nobody's stand-in)
				local anybody = not Town.HOMES[k.home].wet and Town.rides(kid, self.plan.trip)
				if k.kind == Town.KIDS[old].kind and anybody and not used[kid] and kid ~= IRA and kid ~= TESSA then
					table.insert(list, kid)
				end
			end
			if #list == 0 then
				return false
			end
			table.sort(list)
			to[old] = list[self.plan.seed % #list + 1]
		end
	end
	for _, w in waiting do
		local r, card = w.rider, w.card
		if to[r.kid] then
			r.kid = to[r.kid]
			r.look = tonumber(string.sub(r.kid, 5)) :: number * 7 + 3 -- as Plan does it
		end
		if to[card.kid] then
			card.home = card.home or Town.KIDS[card.kid].home
			card.kid = to[card.kid]
		end
	end
	for _, l in self.plan.legs do
		l.stop.card = if l.stop.card then to[l.stop.card] or l.stop.card else nil
		if l.danger and l.danger.kid then
			l.danger.kid = to[l.danger.kid] or l.danger.kid
		end
	end
	for _, a in self.aliens do
		a.real = if a.real then to[a.real] or a.real else nil
	end
	return true
end

-- will the boss ask about Nikita on this trip? Sim/Boss asks here too
function Stories.asks(self: any): boolean
	local trip = self.plan.trip
	local ready = not self.stories or (self.stories.nikita or 0) >= Stories.VISITS or trip >= Stories.LAST
	return self.nikita == nil and trip >= self.tune.NIKITA_FROM and ready
end
local function pick(self: any): any
	local plan: any, boss: any, nikita: any = self.plan, self.bossLeg, self.nikita
	local trip: number, kept: any = plan.trip, self.stories
	if trip == Stories.LAST or boss and Stories.asks(self) then
		return nil -- these trips have their own decision
	end
	if trip > 1 and (trip + plan.seed) % 5 == 0 then
		return nil -- now and then nobody has anything to tell
	end
	local dice = Rng.new(plan.seed * 193 + trip * 71)
	local best, most = nil :: any, 0
	for _, id in Stories.ORDER do
		local n = (kept[id] or 0) + 1
		local step = Stories.LIST[id][n]
		local luck = dice:next()
		if not step or trip == 1 and id ~= "ira" then
			continue
		elseif id == "nikita" and (nikita or boss) or id == "ira" and plan.all then
			continue
		end
		-- the fog needs the boat, and the decision about Nikita needs his visits
		local soon = if id == "ira" and n <= 3 and trip <= 10 then 1.2 elseif id == "nikita" then 0.8 else 0.4
		local leg = place(self, step.at)
		if leg and luck + soon > most then
			best, most = { id = id, n = n, leg = leg }, luck + soon
		end
	end
	if best and best.id == "ira" and plan.legs[best.leg].stop.kind ~= "shelter" and not rename(self) then
		return nil
	end
	return best
end

-- ---------------------------------------------------------------- the piece
function Stories.piece(H: any): any
	local Piece = {}

	local function told(self: any, step: string, more: any?)
		local d = more or {}
		d.step, d.id, d.n = step, d.id or self.story.id, d.n or self.story.n
		H.tell(self, "story", d)
	end
	function Piece.new(self: any, _: any, env: any)
		self.stories = table.clone(env.stories or {})
		self.fakes = env.fakes
		self.story, self.aboard, self.guests = nil, nil, 0
		self.tale = pick(self)
		-- those who stayed ride along on every second trip. With a cake or stairs there is no room for them
		local cake = self.plan.twists and table.find(self.plan.twists, "cake")
		self.friendly = if self.fakes ~= "stay"
				or cake
				or self.parts.stairs
				or (self.plan.trip + self.plan.seed) % 2 == 1
			then 0
			else 1 + self.plan.seed % 2
	end

	local function done(self: any)
		local s = self.story
		if not s.done then
			s.done = true
			self.stories[s.id] = math.max(self.stories[s.id] or 0, s.n)
			told(self, "done")
		end
	end
	local function over(self: any)
		local s = self.story
		-- the bus left while the last words were spoken
		if not s.done and not s.def.needs and s.line > #s.def.says then
			done(self)
		end
		told(self, "off", { done = s.done == true })
		self.story = nil
	end
	local function answered(self: any, how: string, by: number?)
		local s = self.story
		s.how, s.answered, s.ask = how, self.t, nil
		s.long = self.t - s.since + Stories.TAIL
		if s.id == "nikita" and how == "ride" then
			self.aboard = s.n
		end
		told(self, "did", { how = how, by = by })
		done(self)
	end
	local function begin(self: any)
		local tale = self.tale
		local def = Stories.LIST[tale.id][tale.n]
		self.story = {
			id = tale.id,
			n = tale.n,
			def = def,
			since = self.t,
			phase = self.phase,
			leg = self.leg,
			line = 1,
			long = def.long,
			left = 0,
		}
		self.tale = nil
		told(self, "on")
	end
	local function busy(self: any): boolean
		return self.danger ~= nil or self.waving == true or self.boss ~= nil
	end
	local function run(self: any, dt: number)
		local s = self.story
		local def: Step, t = s.def, self.t - s.since
		if self.phase ~= s.phase or self.leg ~= s.leg or busy(self) or t > s.long then
			over(self)
			return
		end
		local line = def.says[s.line]
		if line and t >= line[1] and not s.how then
			s.line += 1
			H.say(self, line[2], line[3])
		end
		local ask = def.ask
		if ask and not s.how then
			local open = t >= ask[1] and t < ask[2]
			if open ~= (s.ask ~= nil) then
				s.ask = if open then ask[3] else nil
				told(self, "ask", { what = s.ask })
			end
			if s.ask == "left" then
				local m = self.driver and self.members[self.driver]
				s.left = if m and m.steer < -0.3 then s.left + dt else 0
				if s.left > 0.35 then
					answered(self, "left", self.driver)
				end
			end
		end
		local reply = if s.how and def.after then def.after[s.how] else nil
		if reply and not s.replied and self.t - s.answered >= reply[1] then
			s.replied = true
			H.say(self, reply[2], reply[3])
		end
		if not def.needs and t >= def.keep then
			done(self)
		end
	end
	function Piece.step(self: any, dt: number)
		local kind = self.leg > 0 and self.plan.legs[self.leg].stop.kind
		if self.story then
			run(self, dt)
		elseif self.tale and self.tale.leg == self.leg and not busy(self) and self.t - self.since > 1 then
			local at = Stories.LIST[self.tale.id][self.tale.n].at
			local road = at == "road" or at == "boat" or at == "shelter" and kind ~= "shelter"
			if self.phase == (if road then "road" else "stop") then
				begin(self)
			end
		end
		if self.phase ~= "stop" then
			return
		end
		local since = self.t - self.since
		if self.aboard and not self.story and kind ~= "school" and since > 1 then
			self.aboard = nil
			told(self, "leaves", { id = "nikita", n = 0 })
		end
		local n = if kind == "school" and since > 2.5
			then self.friendly
			elseif kind == "lantern" and since > 1.5 then 0
			else self.guests
		if n ~= self.guests then
			self.guests = n
			told(self, "guests", { id = "fakes", n = n })
			if n > 0 and not self.story and not self.tale then
				H.say(self, "t20_end_b2", "guest")
			end
		end
	end
	function Piece.use(self: any, m: any, kind: string, _: number?, rest: string): boolean?
		if kind ~= "story" then
			return nil
		end
		local s = self.story
		local spots = Stories.spots(self.bus)
		local what = s and s.ask
		local at = if what == "visit" then spots.door elseif what == "battery" then spots.ira else spots.tray
		if what and ANSWERS[what][rest] and H.near(self, m, at, 8) then
			m.did = self.t
			answered(self, rest, m.user)
		else
			H.tell(self, "no", { job = "story:" .. rest }, m.user)
		end
		return true
	end
	function Piece.state(self: any, state: any)
		local s = self.story
		state.stories, state.fakes = table.clone(self.stories), self.fakes
		state.story = s and { id = s.id, n = s.n, ask = s.ask, how = s.how } or nil
		state.aboard, state.guests = self.aboard, self.guests
		state.tale = self.tale and { id = self.tale.id, n = self.tale.n } or nil -- so that it can be carved beforehand
	end
	-- the tester panel: the next step of this story, now
	function Piece.test(self: any, what: string, value: any): boolean?
		local list = what == "story" and Stories.LIST[value]
		if not list then
			return nil
		end
		local n = math.min((self.stories[value] or 0) + 1, #list)
		local def = list[n]
		local leg = def and place(self, def.at, true)
		if not def or not leg or self.phase == "over" then
			return true
		end
		if self.story then
			over(self)
		end
		local l = self.plan.legs[leg]
		H.legStart(self, leg)
		self.tale = { id = value, n = n, leg = leg }
		if def.at == "school" or def.at == "lantern" or l.stop.kind == "shelter" then
			self.troubleDone, self.dangerDone = true, true
			self.dist = H.length(self)
		end
		return true
	end
	return Piece
end

return Stories
