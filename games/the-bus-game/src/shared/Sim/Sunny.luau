--!strict
--[[ Sunny: the quiet trip, once in a run: the eye of the storm. The streets are dry, the sun is out, windows are open, and there are
puddles to drive through. No fake, no danger, nothing breaks, no storm behind. About two thirds of an ordinary trip. Course.quiet are
the calmer trips between two big ones; this one of them is a present.
Which trip: Sunny.trip(stage), the first one from 6 on that has nothing new and asks for nothing new (docs/decisions-later.md).
  Sunny.trip(stage) -> number               stage = the trip on which this run has begun
  Sunny.plan(o) -> plan, secret             like Plan.make
  Sunny.over(tune) -> tune, Sunny.on(on)    the numbers and the pieces of this trip
  Sunny.piece(H)                            a piece of Sim/Trip: H is what Trip lends it
  tell "splash" { n, k, by }                the bus went through puddle n, k = 0 to 1 how well it was hit
       "clouds" { on = true }               the last road: the storm comes back ]]
local Rng = require("./Rng")
local Town = require("../Town")

local Sunny = {}

Sunny.FIRST, Sunny.LATER = 13, 23
function Sunny.trip(stage: number): number
	return if stage <= Sunny.FIRST then Sunny.FIRST else Sunny.LATER
end

local SCHOOL = { 5, 6, 8, 9 } -- kids for 1 to 4 players, as on every trip
-- seconds at full speed
local ROADS = { school = 11, home = 40, near = 28, lantern = 40, workshop = 18 }
local SHAPES = {
	{ "school", "home", "near", "home", "home", "lantern" },
	{ "school", "home", "home", "near", "home", "lantern" },
}
local HOUSES = 4
local MOST = 3 -- kids at one door
local LANTERN = 2 -- live where the bus stops last. Ira and Tessa have a story to tell (Sim/Stories)

function Sunny.plan(o: any): (any, any)
	local rng: any = Rng.new(o.seed * 37 + o.trip * 6007)
	local players = math.clamp(o.players, 1, 4)
	local seats = if o.parts.seats then 18 else 12
	local kinds: { [string]: boolean } = {}
	for _, kind in Town.ROUND[1] do
		kinds[kind] = true
	end
	local names = {}
	for kid in Town.KIDS do
		table.insert(names, kid)
	end
	table.sort(names)
	local free: { [string]: { string } } = {}
	for _, kid in names do
		local k = Town.KIDS[kid]
		if kinds[k.kind] and Town.rides(kid, o.trip) and not Town.HOMES[k.home].wet then
			free[k.home] = free[k.home] or {}
			table.insert(free[k.home], kid)
		end
	end
	local id = 0
	local function honest(kid: string): any
		id += 1
		local k = Town.KIDS[kid]
		local rider = {
			id = id,
			kid = kid,
			kind = k.kind,
			look = tonumber(string.sub(kid, 5)) :: number * 7 + 3,
			home = k.home,
		}
		return { rider = rider, card = { id = id, kid = kid } }
	end
	-- houses of different animals
	local streets, order = Town.houses(kinds), {} :: { string }
	for kind in streets do
		table.insert(order, kind)
	end
	table.sort(order)
	rng:shuffle(order)
	local today: { string } = {}
	for _, kind in order do
		local fits = {}
		for _, home in streets[kind] do
			if #(free[home] or {}) >= 2 then
				table.insert(fits, home)
			end
		end
		if #fits > 0 and #today < HOUSES then
			local home: string = rng:pick(fits)
			table.insert(today, home)
		end
	end
	local school = {}
	local count = math.min(SCHOOL[players] + (o.trip - 1) // 5, seats - 3)
	for round = 1, MOST do
		for _, home in today do
			local list = free[home]
			if #school < count - LANTERN and #list > 0 then
				if round == 1 then
					rng:shuffle(list)
				end
				table.insert(school, honest(table.remove(list) :: string))
			end
		end
	end
	local beds = rng:shuffle(free.lantern or {})
	while #school < count and #beds > 0 do
		table.insert(school, honest(table.remove(beds) :: string))
	end
	rng:shuffle(school)

	local legs, h = {}, 0
	local shape = table.clone(SHAPES[rng:int(1, #SHAPES)])
	table.insert(shape, "workshop")
	for i, what in shape do
		local stop: any = {
			kind = if what == "near" then "home" else what,
			place = "plc_01",
			seed = rng:int(1, 9999),
			level = "dry",
			seconds = 16,
			waiting = {},
		}
		if what == "school" then
			stop.seconds, stop.waiting = 34, school
		elseif what == "lantern" then
			stop.place, stop.seconds = "plc_03", 22
		elseif what == "workshop" then
			stop.place, stop.seconds = "plc_04", 60
		else
			h += 1
			stop.home = today[h]
			stop.place = Town.HOMES[today[h]].place
		end
		local seconds = (ROADS :: any)[what]
		-- a large puddle every few seconds, now left, now right, so that there is something to steer to
		local puddles = {}
		local n = if i == 1 or what == "workshop" then 1 else seconds // 6
		local side = if rng:chance(0.5) then 1 else -1
		for p = 1, n do
			side = -side
			table.insert(puddles, {
				at = 0.2 + (p - 0.5) / n * 0.62,
				x = side * (0.3 + math.floor(rng:next() * 4 + 0.5) / 10),
			})
		end
		legs[i] = {
			land = "HILL",
			seed = rng:int(1, 9999),
			seconds = seconds,
			water = "dry",
			bumps = {},
			puddles = puddles,
			stop = stop,
		}
	end
	return {
		seed = o.seed,
		trip = o.trip,
		players = players,
		flood = 0,
		quiet = true,
		sunny = true,
		road = "easy",
		legs = legs,
	}, { aliens = {} }
end

function Sunny.over(tune: any): any
	local S = tune.SUNNY
	return setmetatable({
		WANT = S.WANT,
		CHORES = { -2, -2, -2, -2 }, -- Lantern House adds two
		AIR = math.huge, -- nobody gets cold at an open window today
		ASLEEP = 0,
		ASLEEP_LAST = 0,
		HUM_FIRST = S.HUM_FIRST,
		HUM_PAUSE = S.HUM_PAUSE,
		HUM_MOST = S.HUM_MOST,
		HUM_LEAD = 0,
		LOOSE_FROM = math.huge,
		FUEL_TRIP = 0,
		GAIN = 0,
		SLOW = 0,
		PARKED = 0,
		STAND = { 0, 0, 0, 0 },
		BUMP = 0,
		pace = function()
			return 0
		end,
	}, { __index = tune })
end
local OFF = { "thief", "tyre", "boss", "leaver", "hatch", "blimp", "air", "strange", "frozen", "rover", "copycat" }
function Sunny.on(on: { [string]: boolean }): { [string]: boolean }
	local out = table.clone(on)
	for _, id in OFF do
		out[id] = false
	end
	return out
end

function Sunny.piece(H: any): any
	local Piece = {}
	function Piece.new(self: any)
		self.sun = nil
		if not self.plan.sunny then
			return
		end
		self.sun = { next = 1, hits = 0, sayAt = 0, said = 0 }
		-- the storm is as far away as it can be, and waits. It comes back when the bus is home
		self.sun.lead = self.lead
		self.lead = self.tune.LEAD_MOST
		self.emptyChoreAt = math.huge
	end
	function Piece.leg(self: any, l: any)
		local s = self.sun
		if not s then
			return
		end
		s.next = 1
		if self.leg == 1 then
			-- everything wide open
			for n in self.windows do
				self.windows[n].air = self.t
				H.window(self, n, true)
				self.windows[n].air = self.t
			end
		elseif self.leg == 2 then
			s.sayAt = self.t + 4
		elseif l.stop.kind == "workshop" then
			s.clouds = true
			H.tell(self, "clouds", { on = true })
			H.say(self, "qui_end_" .. self.rng:int(1, 2), "radio")
		end
	end
	local function kidSays(self: any, line: string)
		local kids = H.list(self, function(r: any)
			return r.want ~= "asleep"
		end)
		if #kids > 0 then
			H.say(self, line, self.rng:pick(kids).rider.id)
		end
	end
	function Piece.step(self: any)
		local s = self.sun
		if not s then
			return
		end
		if self.phase ~= "road" then
			return
		end
		local tune = self.tune.SUNNY
		local l = self.plan.legs[self.leg]
		local p = l.puddles and l.puddles[s.next]
		if p and self.dist > p.at * H.length(self) then
			s.next += 1
			local far = math.abs(self.x - p.x)
			if far < tune.WIDE and self.speed > tune.FAST then
				s.hits += 1
				local k = 1 - far / tune.WIDE * 0.6
				H.tell(self, "splash", { n = s.next - 1, k = k, x = p.x, by = self.driver })
				for _, r in H.list(self) do
					r.mood = math.min(1, r.mood + tune.CHEER)
				end
				if self.t > s.sayAt then
					s.sayAt = self.t + tune.TALK
					s.said += 1
					kidSays(self, "qui_kid_" .. ({ 1, 3, 2, 5, 8, 4 })[(s.said - 1) % 6 + 1])
				end
			end
		elseif self.leg >= 2 and self.t > s.sayAt then
			s.sayAt = self.t + tune.TALK
			s.sus = (s.sus or 0) + 1
			-- first nobody believes it
			kidSays(self, if s.sus <= 2 then "qui_susp_" .. self.rng:int(1, 4) else "qui_kid_" .. self.rng:int(6, 7))
		end
	end
	-- nobody is cold, frightened or cross today. Somebody who has hummed for long is thirsty
	function Piece.wish(self: any): string?
		return if self.sun then "thirsty" else nil
	end
	-- what the family says at the door
	function Piece.greets(self: any): string?
		return if self.sun then "qui_fam_" .. self.rng:int(1, 4) else nil
	end
	function Piece.state(self: any, state: any)
		state.sunny = if self.plan.sunny and not (self.sun and self.sun.clouds) then true else nil
	end
	function Piece.ends(self: any)
		local s = self.sun
		if s then
			self.lead = s.lead
			self.sun = nil
		end
	end
	function Piece.test(self: any, what: string): boolean?
		if what ~= "splash_now" then
			return nil
		end
		H.tell(self, "splash", { n = 0, k = 1, x = 0 })
		return true
	end
	return Piece
end

return Sunny
