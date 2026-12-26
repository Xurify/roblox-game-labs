--!strict
--[[ Copycat: a fake that wants to be one of the crew. It gets on last, in the coat, the cap and the stripe of somebody who is on this
bus, and does what that one did ten seconds ago: the same ways, the same waves, wiping where nothing is. It wants to be useful.
It does nothing bad and nothing at all happens because of it: it takes no seat, holds no door, touches no switch. When somebody
stands where it wants to go it waits, so it is never in anybody's way. Told apart by watching (it is late, and it makes the same
mistakes) and for certain by "Check card": it has one, the crew has none. Then Grab or Leave, and from there on it is a fake like
the others. Which trip: Course.copycat.
Only places and gestures of the last seconds are kept, on the server, Tune.COPY.MOST of them.
A piece of Sim/Trip: H is what Trip lends it.

  jobs: use "check:900", then "grab:900" or "leave:900"; "check:m<user>" asks somebody of the crew, who has no card
  tell "copycat" { step, ... }    "on" { id, who, animal, stripe, at }   "at" { at, job?, item?, seat?, sorry?, wave? }
                                  "check" { by, on, card }   "none" { user, by }   "off" { found? } ]]
local Course = require("./Course") :: any
local Papers = require("./Papers")

return function(H: any): any
	local Copycat = {}
	local ID = 900 -- riders of a plan are far below, those of the tester panel at 700 and 800
	Copycat.ID = ID
	local EMPTY: { [string]: boolean } = { kid = true, alien = true } -- what it cannot have twice

	-- The road on which it comes in. Nothing strange and no storm on it, and at least one more stop before the last one
	local function road(self: any): number?
		local legs, school = self.plan.legs, 0
		for i, l in legs do
			school = if l.stop.kind == "school" then i else school
		end
		local fits: { number }, others: { number } = {}, {}
		for i = school + 1, #legs - 2 do
			if school > 0 and not legs[i].wave then
				table.insert(if legs[i].danger then others else fits, i)
			end
		end
		return fits[1] or others[1]
	end
	function Copycat.new(self: any)
		self.copycat = nil
		if Course.copycat(self.plan.trip) then
			local leg = road(self)
			if leg then
				self.copycat = { step = "waits", leg = leg, trail = {}, looks = {}, lag = 0 }
			end
		end
	end
	local function here(self: any): any
		local c = self.copycat
		return if c and c.step == "on" then c else nil
	end
	Copycat.here = here

	-- somebody who is really here. Whoever drives sits still, so another one is more fun
	local function pick(self: any): any
		local best, most = nil, -1
		for _, u in self.order do
			local m = self.members[u]
			if m.at and m.inside and not m.late and not m.curled then
				local k = (if self.driver == u then 0 else 2) + self.rng:next()
				if k > most then
					best, most = m, k
				end
			end
		end
		return best
	end
	local function getsOn(self: any): boolean
		local c = self.copycat
		local m = pick(self)
		if not m then
			return false
		end
		c.step, c.since, c.at = "on", self.t, self.bus.IN
		c.who, c.animal, c.stripe = m.user, m.animal, m.stripe
		-- the card of somebody who rides here today: anybody can see that this is no kid
		local kids = H.list(self, function(r: any)
			return not r.alien
		end)
		local rider = if #kids > 0 then self.rng:pick(kids).rider else { id = ID, kid = "kid_03", home = "lantern" }
		c.card = Papers.honest(rider)
		c.said, c.sayAt = 0, self.t + self.tune.COPY.FIRST
		self.stats.copycat = 1
		H.tell(self, "copycat", {
			step = "on",
			id = ID,
			who = c.who,
			animal = c.animal,
			stripe = c.stripe,
			at = c.at,
		})
		return true
	end
	local function getsOff(self: any, found: boolean?)
		local c = self.copycat
		c.step, c.looks, c.trail = "gone", {}, {}
		H.tell(self, "copycat", { step = "off", id = ID, found = found })
	end
	-- the door shuts behind the last one, and there it is
	function Copycat.leg(self: any)
		local c = self.copycat
		if c and c.step == "waits" and self.leg >= c.leg then
			if not getsOn(self) then
				c.leg += 1
			end
		end
	end

	-- ------------------------------------------------------------ what somebody does, five times a second
	local function note(self: any, c: any)
		if self.t < (c.noted or 0) then
			return
		end
		c.noted = self.t + self.tune.COPY.EVERY
		-- before it has come in it looks at everybody through the door: whom it takes is not decided yet
		for _, u in if c.who then { c.who } else self.order do
			local m = self.members[u]
			local list = c.trail[u] or {}
			c.trail[u] = list
			if not m or not m.at then
				continue
			end
			local job = if self.driver == u then "wheel" else nil
			for key, h in self.holds do
				if type(key) == "string" and h.by[u] then
					job = key
				end
			end
			local did = c.did
			if did and did.user == u then
				job, c.did = job or did.job, nil
			end
			table.insert(list, {
				t = self.t,
				at = m.at,
				inside = m.inside and not m.curled,
				job = job,
				item = if EMPTY[m.item or ""] then nil else m.item,
				seat = m.seat,
				sorry = self.t < m.sticky or nil,
				wave = (self.pointed[u] or -99) > self.t - self.tune.COPY.EVERY or nil,
			})
			while #list > self.tune.COPY.MOST do
				table.remove(list, 1)
			end
		end
	end
	-- what that one was doing then, and where between two notes
	local function then_(list: { any }, t: number): (any, any)
		for i = #list, 1, -1 do
			local x = list[i]
			if x.t <= t then
				local y = list[i + 1]
				if not y or not x.inside or not y.inside then
					return x, x.at
				end
				return x, x.at + (y.at - x.at) * math.clamp((t - x.t) / math.max(y.t - x.t, 1e-3), 0, 1)
			end
		end
		return nil, nil
	end
	local function blocked(self: any, c: any, at: any): boolean
		for _, m in self.members do
			if m.at and m.inside and H.flat(m.at, at) < self.tune.COPY.ROOM then
				-- away from somebody it may always go
				if H.flat(m.at, at) <= H.flat(m.at, c.at) then
					return true
				end
			end
		end
		return false
	end
	local function follow(self: any, c: any, dt: number)
		local tune = self.tune.COPY
		local x, at = then_(c.trail[c.who] or {}, self.t - tune.LATE - c.lag)
		local job, item, seat, sorry, wave = nil, nil, nil, nil, nil
		if x then
			item = x.item
			if x.inside then
				local far = H.flat(at, c.at)
				local next_ = c.at + (at - c.at) * math.min(1, tune.WALK * dt / math.max(far, 1e-3))
				local close = far < tune.ROOM + 2.5 -- beside somebody who still stands there is near enough
				local stays = far > 0.01 and blocked(self, c, next_)
				if not stays then
					c.at = next_
				end
				c.lag = if stays and not close
					then math.min(tune.PATIENCE, c.lag + dt)
					else math.max(0, c.lag - dt * 0.3)
				if close then
					job, seat, sorry, wave = x.job, x.seat, x.sorry, x.wave
				end
			end
		end
		if seat then
			-- only where nobody sits and nothing lies: it takes no place from anybody
			for _, r in self.riders do
				seat = if r.seat == seat then nil else seat
			end
			for _, m in self.members do
				seat = if m.seat == seat then nil else seat
			end
		end
		if job == "wheel" then
			c.at = Copycat.beside(self)
		end
		local now = `{job}{item}{seat}{sorry}{wave}`
		local moved = c.told == nil or H.flat(c.told, c.at) > 0.1
		if self.t >= (c.tellAt or 0) and (moved or now ~= c.now) then
			c.told, c.now, c.tellAt = c.at, now, self.t + tune.EVERY
			c.job, c.item, c.seat = job, item, seat
			H.tell(self, "copycat", {
				step = "at",
				at = c.at,
				job = job,
				item = item,
				seat = seat,
				sorry = sorry,
				wave = wave,
			})
		end
	end
	-- it never sits down at the wheel. It stands beside it and turns one that is not there
	function Copycat.beside(self: any): any
		return self.right * -1.6 + self.behind * (self.bus.DRIVER.Position.Z + 1.2)
	end

	local function talk(self: any, c: any)
		if self.t < c.sayAt or self.hushed or self.danger or self.t - (self.saidAt or -99) < 2.5 then
			return
		end
		c.said += 1
		c.sayAt = self.t + self.tune.COPY.TALK
		if c.said == 1 then
			local kids = H.list(self, function(r: any)
				return not r.alien and r.want ~= "asleep"
			end)
			local line = if c.job == "wheel"
				then "cpy_kid_4"
				elseif c.item == "mop" or c.item == "broom" then "cpy_kid_3"
				else self.rng:pick({ "cpy_kid_1", "cpy_kid_2", "cpy_kid_5" })
			if #kids > 0 then
				H.say(self, line, self.rng:pick(kids).rider.id)
			end
		elseif c.said == 2 then
			H.say(self, "cpy_radio_1", "radio")
		elseif c.said <= 4 then
			H.say(
				self,
				if c.item == "cocoa" then "cpy_alien_5" elseif c.said == 3 then "cpy_alien_3" else "cpy_alien_4",
				"copycat"
			)
		end
	end
	local function stopLooking(self: any, user: number)
		local c = self.copycat
		if c.looks[user] then
			c.looks[user] = nil
			H.tell(self, "copycat", { step = "check", id = ID, by = user, on = false })
		end
	end

	function Copycat.step(self: any, dt: number)
		local c = self.copycat
		if not c or c.step == "gone" then
			return
		end
		if c.step == "on" or self.leg == c.leg - 1 and self.phase == "stop" then
			note(self, c)
		end
		if c.step ~= "on" then
			return
		end
		if next(c.looks) then
			for user, since in table.clone(c.looks) do
				local m = self.members[user]
				local far = not m or m.item or m.curled or not m.inside or self.driver == user
				if
					far
					or not H.near(self, m, c.at, self.tune.CHECK_REACH + 2)
					or self.t - since > self.tune.COPY.LOOK
				then
					stopLooking(self, user)
				end
			end
		end
		if next(c.looks) == nil then
			follow(self, c, dt) -- while it holds up its card it stands still, like everybody
			talk(self, c)
		end
		local stop = self.plan.legs[self.leg].stop
		if self.phase == "stop" and (stop.kind == "lantern" or stop.kind == "workshop") and self.t - self.since > 3 then
			getsOff(self) -- nobody has asked it. It waves and thinks that it was a good day
		end
	end

	function Copycat.use(self: any, m: any, kind: string, n: number?, rest: string): boolean?
		local c = here(self)
		if not c then
			return nil -- found: from there on Check and Trip know it as a fake
		end
		if kind == "check" and string.sub(rest, 1, 1) == "m" then
			local o = self.members[tonumber(string.sub(rest, 2)) or 0]
			local fits = o and o ~= m and o.at and o.inside and not m.item and m.inside
			if not fits or self.t < (c.askAt or 0) or not H.near(self, m, o.at, self.tune.CHECK_REACH) then
				H.tell(self, "no", { job = "check:" .. rest }, m.user)
				return true
			end
			c.askAt = self.t + self.tune.CHECK_EVERY
			H.tell(self, "copycat", { step = "none", user = o.user, by = m.user })
			return true
		end
		if n ~= ID then
			-- one press is a gesture, too
			c.did = { user = m.user, job = kind .. (if rest ~= "" then ":" .. rest else "") }
			return nil
		end
		if kind == "leave" then
			stopLooking(self, m.user)
			return true
		elseif kind == "check" then
			if m.item or not m.inside or c.looks[m.user] or not H.near(self, m, c.at, self.tune.CHECK_REACH) then
				H.tell(self, "no", { job = "check:" .. ID }, m.user)
				return true
			end
			c.looks[m.user] = self.t
			H.tell(self, "copycat", { step = "check", id = ID, by = m.user, on = true, card = c.card })
			H.say(self, "cpy_alien_2", "copycat")
			return true
		elseif kind == "grab" then
			local since = c.looks[m.user]
			if not since or self.t - since < self.tune.CHECK_LOOK then
				H.tell(self, "no", { job = "grab:" .. ID }, m.user)
				return true
			end
			-- now it is a fake like the others: it hops off, and somebody puts it into the box
			local at = c.at
			getsOff(self, true)
			local a = {
				id = ID,
				rider = nil,
				real = nil,
				turns = { "thing", "copy" },
				turn = 0,
				mode = "pant",
				at = at,
				mischief = 0,
				eye = 0,
				next = 0,
				hops = 0,
				known = true,
			}
			table.insert(self.aliens, a)
			self.stats.grabs += 1
			m.did = self.t
			H.credit(self, m.user, "catcher", 1, "grab")
			H.plop(self, a, m.user)
			return true
		end
		return nil
	end
	-- whom it copies has left: it goes on standing there, and somebody new is not copied in the middle of it
	function Copycat.left(self: any, user: number)
		local c = here(self)
		if c then
			c.looks[user] = nil
		end
	end
	function Copycat.ends(self: any)
		if here(self) then
			getsOff(self)
		end
	end
	function Copycat.state(self: any, state: any)
		local c = here(self)
		if c then
			local looks = {}
			for user in c.looks do
				table.insert(looks, user)
			end
			table.sort(looks)
			state.copycat = {
				id = ID,
				who = c.who,
				animal = c.animal,
				stripe = c.stripe,
				at = c.at,
				job = c.job,
				item = c.item,
				seat = c.seat,
				looks = looks,
				card = if #looks > 0 then c.card else nil,
			}
		end
	end
	function Copycat.test(self: any, what: string): boolean?
		if what ~= "copycat" then
			return nil
		end
		if self.phase ~= "road" or here(self) then
			return false
		end
		for i = #self.aliens, 1, -1 do
			if self.aliens[i].id == ID then
				return false -- it has been found already and is somebody else by now
			end
		end
		self.copycat = { step = "waits", leg = self.leg, trail = {}, looks = {}, lag = 0 }
		return getsOn(self)
	end
	return Copycat
end
