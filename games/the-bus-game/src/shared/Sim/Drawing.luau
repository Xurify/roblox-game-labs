--!strict
--[[ Drawing: kids want to draw. In a calm moment one of them draws on its foggy window with a finger and looks at you. Bring it
the case with the pad and the twelve pencils, and it draws this trip, step by step. While it does, nothing frightens it. A bump
stays in the picture for good. In the end somebody hangs the picture up in the bus, or the kid gives it to its family.
Nobody has to: whoever is ignored costs nothing, there is no clock and nothing can go wrong.
A piece of Sim/Trip: H is what Trip lends it. What is on a picture: Sim/Picture. Its dice are its own, so a trip in which nobody
touches the case is, throw for throw, the trip it was before.

  jobs: use "case"          take it from its place or from a bench, put it back
        use "draw:<rider>"  give the case, the lost pencil or a sheet; take the finished picture, or give it back
        use "pencil"        pick up the one that rolled away
        use "reading:<rider>"   the small lamp beside its seat
        hold "sharpen:<rider>"
        use "hang:<place>"  a place of BusPlan.KEEPS
        use "letgo"         empty paws, wherever you are: everything finds its way back
  tell "draw" { step, id?, place?, kid?, look?, art?, by?, all }   all = everything as it stands now, also state.draw
       step: "asks" "waits" "bored" "case" "starts" "line" "jerk" "need" "solved" "goes" "pencil" "shows" "taken" "back"
             "hung" "gone" ]]
local Picture = require("./Picture")
local Keepsakes = require("./Keepsakes")
local Rng = require("./Rng")

-- what may still happen to a kid while it draws. Everything else passes it by
local STRONGER: { [string]: boolean } = { aloft = true, frozen = true, toilet = true, sick = true, dry = true }

type Page = {
	id: number,
	rider: any,
	step: string, -- "asks" "draws" "shows" "taken"
	hush: boolean, -- just now is no time for it
	left: number, -- so long it still asks
	n: number, -- lines on the paper, in steps
	of: number,
	next: number, -- when the next step comes
	look: number,
	art: Picture.Art,
	need: string?, -- "color" "sharp" "light" "pose"
	needLeft: number,
	had: boolean, -- one small wish for each picture
	join: boolean?, -- the one beside it wants to draw as well
	shook: number,
	by: number?, -- who has the finished picture
	fake: boolean?,
}

local function piece(H: any): any
	local Drawing = {}

	function Drawing.new(self: any, _: any, _: any)
		local rng = Rng.new(self.plan.seed * 53 + self.plan.trip * 3407)
		self.sketch = {
			rng = rng,
			pages = {} :: { Page },
			asked = 0,
			most = if rng:chance(self.tune.DRAW_SECOND) then self.tune.DRAW_MOST else 1,
			calm = 0,
			rest = 0,
			case = { at = "home" } :: any,
			gap = nil :: number?, -- the pencil that is not in the case
			pencil = nil :: any, -- { at } where it lies
			lights = {} :: { [number]: boolean },
			lane = 0,
			swerved = 0,
			shy = {} :: { [number]: boolean }, -- who has asked already
			storm = false,
			tree = nil :: { string }?,
			began = nil :: number?,
			caught = false,
			still = {} :: { [number]: any },
		}
		self.stats.sketches = 0
	end

	-- ------------------------------------------------------------ what everybody sees
	local function all(self: any): any
		local s = self.sketch
		local pages = {}
		for _, p in s.pages do
			local r = self.riders[p.id]
			table.insert(pages, {
				id = p.id,
				kid = p.rider.kid,
				seat = r and r.seat,
				step = p.step,
				hush = p.hush or nil,
				n = p.n,
				of = p.of,
				look = p.look,
				art = Picture.pack(p.art),
				need = p.need,
				join = p.join,
				by = p.by,
			})
		end
		local lights = {}
		for seat in s.lights do
			table.insert(lights, seat)
		end
		table.sort(lights)
		return {
			case = table.clone(s.case),
			gap = s.gap,
			pencil = s.pencil and { at = s.pencil.at },
			pages = pages,
			lights = lights,
		}
	end
	local function news(self: any, step: string, id: number?, more: any?)
		local data = more or {}
		data.step, data.id, data.all = step, id, all(self)
		H.tell(self, "draw", data)
	end
	local function says(self: any, line: string, id: number)
		H.say(self, line, id)
	end
	function Drawing.state(self: any, state: any)
		state.draw = all(self)
	end

	local function pageOf(self: any, id: number?): Page?
		for _, p in self.sketch.pages do
			if p.id == id then
				return p
			end
		end
		return nil
	end
	local function forget(self: any, p: Page)
		local i = table.find(self.sketch.pages, p)
		if i then
			table.remove(self.sketch.pages, i)
		end
		local r = self.riders[p.id]
		if r then
			r.page = nil
			self.sketch.lights[r.seat] = nil
		end
		self.sketch.rest = self.t + self.tune.DRAW_GAP
	end

	-- ------------------------------------------------------------ when
	local function loud(self: any): boolean
		return self.danger ~= nil and not self.danger.kind
			or self.waving
			or self.phase == "caught"
			or self.pullTo ~= nil
			or H.chase(self)
	end
	local function calm(self: any): boolean
		local s, tune = self.sketch, self.tune
		if
			self.hushed -- in the quiet stretch nobody asks for anything. Whoever draws already goes on
			or self.settles
			or self.phase ~= "road"
			or not self.driver
			or not s.began
			or self.t - s.began < tune.DRAW_AFTER
			or self.lead < tune.DRAW_LEAD
			or loud(self)
			or self.boss
			or self.walker
			or self.packer
			or self.broken
			or self.station and self.station.step == "sign"
		then
			return false
		end
		local l = self.plan.legs[self.leg]
		local long, drive = H.length(self), self.bus.DRIVE
		local function soon(at: number?, seconds: number): boolean
			local far = at and at * long - self.dist
			return far ~= nil and far > 0 and far < seconds * drive
		end
		return not (
			not self.troubleDone and soon(l.trouble and l.trouble.at, 7)
			or not self.dangerDone and soon(l.danger and l.danger.at, 12)
			or soon(l.wave and l.wave.from, 12)
			or soon(1, 6)
		)
	end
	-- it still rides along after the next stop
	local function rides(self: any, r: any): boolean
		local l = self.plan.legs[self.leg]
		return l ~= nil and not H.getsOff(r, l.stop)
	end
	local function free(self: any, r: any): boolean
		return not r.want
			and not r.up
			and not r.arms
			and not r.helps
			and not r.frozen
			and not r.bag
			and not r.leaves
			and not r.loo
			and not r.rider.costume
			and not r.page
			and not r.picture
			and not H.actor(self, r)
			and self.t > r.busy + 4
			and not self.bus.SEATS[r.seat].upper
			and (not r.alien or r.alien.mode == "kid" and self.plan.trip >= self.tune.DRAW_FAKES)
	end
	-- beside a pane one can breathe on
	local function pane(self: any, r: any): boolean
		local seat = self.bus.SEATS[r.seat]
		local w = self.windows[seat.row + (if seat.side == "L" then 0 else 5)]
		return r.seat % 2 == 1 and w ~= nil and not w.open and not w.curtain
	end
	local function asks(self: any, r: any, join: boolean?): Page
		local s = self.sketch
		local look = s.rng:int(1, Keepsakes.LOOKS)
		local p: Page = {
			id = r.rider.id,
			rider = r.rider,
			step = "asks",
			hush = false,
			left = self.tune.DRAW_WAITS,
			n = 0,
			of = Picture.steps(look),
			next = 0,
			look = look,
			art = { topic = "bus", animals = {}, jerks = {} },
			needLeft = 0,
			had = false,
			join = join,
			shook = -99,
			fake = r.alien ~= nil or nil,
		}
		s.asked += 1
		s.calm = 0
		s.shy[p.id] = true
		table.insert(s.pages, p)
		news(self, "asks", p.id)
		says(self, if join then "k_draw_join" else "k_draw_ask_" .. s.rng:int(1, 3), p.id)
		return p
	end

	-- ------------------------------------------------------------ what: only what there really was on this trip
	local function sky(self: any): string
		if self.mode == "dive" or self.mode == "air" or self.mode == "boat" then
			return self.mode
		end
		return if self.lead < 45 or self.leg * 2 > #self.plan.legs then "rain" else "dry"
	end
	local function driver(self: any): string?
		local m = self.members[self.driver or self.sketch.drove or 0] or self.members[self.order[1]]
		return m and m.animal
	end
	local function choose(self: any, p: Page, r: any)
		local s = self.sketch
		if r.alien then
			p.art = Picture.wrong(r.rider.home, s.rng)
			return
		end
		local can: { { any } } = { { "bus", 2 }, { "you", 2 }, { "house", 1 } }
		local other = nil
		for _, o in H.list(self) do
			if o ~= r and self.bus.SEATS[o.seat].bench == self.bus.SEATS[r.seat].bench then
				other = o
				table.insert(can, { "friend", 2 })
			end
		end
		if s.storm then
			table.insert(can, { "storm", 3 })
		end
		if s.tree then
			table.insert(can, { "tree", 4 })
		end
		if self.stats.boxed > 0 then
			table.insert(can, { "believed", 4 })
		end
		if self.mode == "boat" or self.mode == "dive" then
			table.insert(can, { "whale", 2 })
		end
		local sum = 0
		for _, q in can do
			-- never the same thing twice on one trip
			for _, o in s.pages do
				if o ~= p and o.art.topic == q[1] and o.step ~= "asks" or s.last == q[1] then
					q[2] = 0
				end
			end
			sum += q[2]
		end
		local at, topic = s.rng:next() * sum, "bus"
		for _, q in can do
			at -= q[2]
			if at <= 0 and q[2] > 0 then
				topic = q[1]
				break
			end
		end
		s.last = topic
		local animal = driver(self)
		p.art = if topic == "house"
			then Picture.house(r.rider.home)
			else {
				topic = topic,
				weather = if topic == "bus" then sky(self) else nil,
				animals = if topic == "tree" then s.tree or {} else { animal } :: any,
				kind = if other then other.rider.kind else nil,
				jerks = {},
			}
	end
	Drawing.choose = choose

	-- ------------------------------------------------------------ drawing
	local function starts(self: any, p: Page, r: any, by: number?)
		p.step, p.n, p.join, p.hush = "draws", 0, nil, false
		p.next = self.t + self.tune.DRAW_STEP * 0.6
		r.page = true
		r.mood = math.min(1, r.mood + self.tune.CARE)
		choose(self, p, r)
		self.stats.sketches += 1
		news(self, "starts", p.id, { by = by })
	end
	local function shows(self: any, p: Page, r: any)
		p.step, p.n, p.need = "shows", p.of, nil
		r.page = nil
		r.picture = { look = p.look, art = Picture.pack(p.art) }
		r.mood = math.min(1, r.mood + self.tune.CARE)
		self.sketch.lights[r.seat] = nil
		self.sketch.rest = self.t + self.tune.DRAW_GAP
		news(self, "shows", p.id)
		says(self, "k_draw_done_" .. self.sketch.rng:int(1, 3), p.id)
	end
	-- under the bench in front, or a bit further. Beside the middle of the aisle, so one sees it and never walks into it
	local function rolls(self: any, from: any?)
		local s = self.sketch
		local z = if from then from.Z else s.pencil.at.Z
		local x = s.pencil or { small = true, rng = s.rng }
		x.id = s.rng:int(0, 1) -- even and odd: the two sides
		x.at = H.loose.lies(self, x, z + s.rng:next() * 5 - 3)
		s.pencil = x
		news(self, "pencil", nil, { from = from })
	end
	local function needs(self: any, p: Page, what: string)
		local r = self.riders[p.id]
		p.need, p.had, p.needLeft = what, true, self.tune.DRAW_NEED
		if what == "color" then
			self.sketch.gap = 1 + self.sketch.rng:int(0, 11)
			rolls(self, H.seatAt(self, r.seat))
		end
		self.sketch.still = {}
		news(self, "need", p.id)
		says(self, "k_draw_" .. what, p.id)
	end
	local function solved(self: any, p: Page, by: number?)
		p.need = nil
		p.next = self.t + self.tune.DRAW_STEP * 0.5
		if by then
			local m = self.members[by]
			if m then
				m.did = self.t
			end
			H.credit(self, by, "comfort", 0.5, "draw")
		end
		news(self, "solved", p.id, { by = by })
	end
	-- a bump, a skid, or the storm that has the bus
	local function shake(self: any, hard: number)
		local s = self.sketch
		if s.pencil then
			rolls(self)
		end
		for _, p in s.pages do
			local r = self.riders[p.id]
			if p.step == "draws" and not p.hush and p.n < p.of and r and self.t - p.shook > self.tune.DRAW_SHOOK then
				p.shook = self.t
				if #p.art.jerks < Picture.JERKS then
					table.insert(p.art.jerks, {
						step = p.n,
						way = s.rng:int(0, 7),
						hard = hard,
						made = if s.rng:chance(0.6) then s.rng:int(1, #Picture.MADE) else 0,
					})
					p.n += 1
				end
				-- it looks at the line, then it goes on
				p.next = self.t + self.tune.DRAW_LOOKS + self.tune.DRAW_STEP
				news(self, "jerk", p.id)
				if not p.had and p.n < p.of and hard > 1 and not loud(self) then
					needs(self, p, if s.gap or s.rng:chance(0.5) then "sharp" else "color")
				else
					says(self, "k_draw_jerk_" .. s.rng:int(1, 3), p.id)
				end
			end
		end
	end
	function Drawing.bump(self: any)
		shake(self, 2)
	end
	function Drawing.brake(self: any)
		shake(self, 1)
	end

	local function wish(self: any, p: Page, r: any)
		local s = self.sketch
		if self.hushed or p.had or p.need or loud(self) or p.fake or p.n < 1 or p.n >= p.of - 1 then
			return
		end
		if self:dark(H.seatAt(self, r.seat)) or self.mode == "dive" then
			needs(self, p, "light")
		elseif p.art.topic == "you" and p.n == 1 then
			needs(self, p, "pose")
		elseif p.n == 2 and s.asked < self.tune.DRAW_MOST and s.rng:chance(self.tune.DRAW_JOIN) then
			for _, o in H.list(self) do
				local bench = self.bus.SEATS[o.seat].bench
				if
					o ~= r
					and bench == self.bus.SEATS[r.seat].bench
					and not o.alien
					and free(self, o)
					and rides(self, o)
				then
					p.had = true
					asks(self, o, true)
					return
				end
			end
		elseif p.n == 3 and not s.gap and s.rng:chance(self.tune.DRAW_LOSES) then
			needs(self, p, "color")
		end
	end
	-- whoever stands before it without moving
	local function poses(self: any, r: any): number?
		local s = self.sketch
		local at = H.seatAt(self, r.seat)
		for _, u in self.order do
			local m = self.members[u]
			local q = s.still[u]
			if not m.at or not m.inside or self.driver == u or m.curled or H.flat(m.at, at) > 7.5 then
				s.still[u] = nil
			elseif not q or H.flat(q.at, m.at) > 0.5 then
				s.still[u] = { at = m.at, since = self.t }
			elseif self.t - q.since >= self.tune.DRAW_POSE then
				return u
			end
		end
		return nil
	end
	local function draws(self: any, p: Page, r: any, dt: number)
		if p.need then
			local by = if p.need == "pose" then poses(self, r) else nil
			if by then
				p.art.animals = { self.members[by].animal }
				solved(self, p, by)
				return
			end
			if not loud(self) then
				p.needLeft -= dt
			end
			if p.needLeft <= 0 then
				-- nobody came: then another way
				if p.need == "color" then
					p.art.lacks = true
				end
				p.need = nil
				p.next = self.t + self.tune.DRAW_STEP * 0.5
				news(self, "goes", p.id)
			end
			return
		end
		if self.t < p.next then
			return
		end
		if p.n >= p.of then
			shows(self, p, r)
			return
		end
		p.n += 1
		p.next = self.t + (if p.n >= p.of then 1.4 else self.tune.DRAW_STEP)
		news(self, "line", p.id)
		wish(self, p, r)
	end

	-- ------------------------------------------------------------ the case
	local function caseHome(self: any)
		self.sketch.case = { at = "home" }
		news(self, "case")
	end
	local function inUse(self: any): boolean
		for _, p in self.sketch.pages do
			if p.step == "draws" or p.join then
				return true
			end
		end
		return false
	end
	-- Nobody draws and the case still lies on a seat: a thing like any other, nobody sits on it. While the kid that drew sits there,
	-- it is beside it or on its lap (Trip.boxPlace) and is in nobody's way
	function Drawing.blocks(self: any, taken: { [number]: any })
		local case = self.sketch.case
		if case.at ~= "seat" or inUse(self) then
			return
		end
		local r = self.riders[case.owner or 0]
		if not r or r.seat ~= case.seat then
			taken[case.seat] = "case"
		end
	end
	local function hangs(self: any, p: Page, place: number, by: number?)
		-- the list is also that of the run: it hangs there from now on
		Keepsakes.hang(self.keepHave or {}, place, p.rider.kid, p.look, Picture.pack(p.art))
		local r = self.riders[p.id]
		if r then
			r.mood = 1
		end
		forget(self, p)
		news(self, "hung", p.id, {
			place = place,
			kid = p.rider.kid,
			look = p.look,
			art = Picture.pack(p.art),
			by = by,
		})
	end
	-- somebody lets go of a picture: back to whoever drew it, and if that one is at home already, up on the wall
	local function letGo(self: any, user: number)
		for _, p in self.sketch.pages do
			if p.step == "taken" and p.by == user then
				local r = self.riders[p.id]
				p.by = nil
				if r and not r.up then
					p.step = "shows"
					r.picture = { look = p.look, art = Picture.pack(p.art) }
					news(self, "back", p.id)
				else
					hangs(self, p, Keepsakes.walls(self.keepHave or {})[1] or 1, user)
				end
				return
			end
		end
	end
	function Drawing.dropped(self: any, m: any, item: string)
		if item == "case" then
			caseHome(self)
		elseif item == "pencil" then
			rolls(self, m.at or self.bus.IN)
		elseif item == "picture" then
			letGo(self, m.user)
		end
	end
	-- the trip is over: nobody loses a picture that was still in somebody's paws
	function Drawing.ends(self: any)
		for _, p in table.clone(self.sketch.pages) do
			if p.step == "taken" then
				hangs(self, p, Keepsakes.walls(self.keepHave or {})[1] or 1, p.by)
			end
		end
	end
	function Drawing.homeward(self: any, r: any, _: string)
		local p = pageOf(self, r.rider.id)
		if p and p.step ~= "taken" then
			forget(self, p)
			news(self, "gone", p.id)
		end
		if r.picture then
			self.greeted = true
			H.say(self, "fam_draw_" .. self.sketch.rng:int(1, 2), "family")
		end
	end

	function Drawing.use(self: any, m: any, kind: string, n: number?): boolean?
		local s = self.sketch
		local function no(): boolean
			H.tell(self, "no", { job = kind .. (if n then ":" .. n else "") }, m.user)
			return true
		end
		if kind == "case" then
			if not H.counts(self) then
				return no()
			end
			if m.item == "case" then
				if not H.near(self, m, self.bus.CASE.Position, 5) then
					return no()
				end
				H.drop(self, m)
				return true
			end
			local at = if s.case.at == "home"
				then self.bus.CASE.Position
				elseif s.case.at == "seat" then H.seatAt(self, s.case.seat)
				else nil
			if not at or m.item == "alien" or inUse(self) or not H.near(self, m, at, 5) then
				return no()
			end
			H.drop(self, m)
			s.case = { at = "hand", user = m.user }
			H.carry(self, m, "case")
			news(self, "case")
			return true
		elseif kind == "draw" then
			local p = pageOf(self, n)
			local r = n and self.riders[n]
			if not p or not r or not H.near(self, m, H.seatAt(self, r.seat), 5) then
				return no()
			end
			if p.step == "asks" and not p.hush and (p.join and inUse(self) or m.item == "case") then
				m.did = self.t
				H.credit(self, m.user, "comfort", 0.5, "draw")
				if not p.join then
					H.carry(self, m, nil)
					s.case = { at = "seat", seat = r.seat, owner = r.rider.id }
				end
				starts(self, p, r, m.user)
			elseif p.step == "draws" and p.need == "color" and m.item == "pencil" then
				H.carry(self, m, nil)
				s.gap = nil
				solved(self, p, m.user)
			elseif p.step == "shows" and m.item ~= "alien" then
				H.drop(self, m)
				p.step, p.by, r.picture = "taken", m.user, nil
				m.did = self.t
				news(self, "taken", p.id, { by = m.user }) -- first: a screen has to know which picture it is
				H.carry(self, m, "picture")
			elseif p.step == "taken" and p.by == m.user then
				H.drop(self, m)
			else
				return no()
			end
			return true
		elseif kind == "pencil" then
			if not s.pencil or m.item == "alien" or not H.near(self, m, s.pencil.at, 4) then
				return no()
			end
			H.drop(self, m)
			H.loose.gone(self, s.pencil)
			s.pencil = nil
			H.carry(self, m, "pencil")
			news(self, "case")
			return true
		elseif kind == "reading" then
			local p = pageOf(self, n)
			local r = n and self.riders[n]
			if not p or not r or p.need ~= "light" or not H.near(self, m, H.seatAt(self, r.seat), 5) then
				return no()
			end
			s.lights[r.seat] = true
			solved(self, p, m.user)
			return true
		elseif kind == "letgo" then
			if m.item == "case" or m.item == "pencil" or m.item == "picture" then
				H.drop(self, m)
			end
			return true
		elseif kind == "hang" then
			local keep = n and self.bus.KEEPS[n]
			local walls = Keepsakes.walls(self.keepHave or {})
			if
				not n
				or m.item ~= "picture"
				or not keep
				or not table.find(walls, n)
				or not H.near(self, m, keep.at.Position, 5)
			then
				return no()
			end
			for _, p in s.pages do
				if p.step == "taken" and p.by == m.user then
					H.carry(self, m, nil)
					m.did = self.t
					hangs(self, p, n, m.user)
					break
				end
			end
			return true
		end
		return nil
	end
	function Drawing.hold(self: any, _: any, kind: string, n: number?): { any }?
		if kind == "sharpen" then
			local p, r = pageOf(self, n), n and self.riders[n]
			if p and r and p.need == "sharp" then
				return { self.tune.DRAW_SHARPEN, H.seatAt(self, r.seat), 5 }
			end
		end
		return nil
	end
	function Drawing.done(self: any, kind: string, n: number?, by: number): boolean?
		if kind ~= "sharpen" then
			return nil
		end
		local p = pageOf(self, n)
		if p and p.need == "sharp" then
			solved(self, p, by)
		end
		return true
	end

	-- ------------------------------------------------------------ the clock
	function Drawing.leg(self: any, _: any)
		self.sketch.began = self.sketch.began or self.t
	end
	-- may this happen to it now? Trip asks before every wish
	function Drawing.spares(_: any, r: any, what: string): boolean?
		return if r.page and not STRONGER[what] then true else nil
	end
	local function watch(self: any, dt: number)
		local s = self.sketch
		s.storm = s.storm or self.waving or self.phase == "caught"
		s.drove = self.driver or s.drove
		if self.work and self.work.id == "tree" and self.work.done >= 1 and not s.tree then
			local who = {}
			for _, u in self.order do
				local m = self.members[u]
				if not m.inside and #who < 2 then
					table.insert(who, m.animal)
				end
			end
			s.tree = if #who > 0 then who else nil
		end
		-- the wheel torn from side to side
		if self.phase == "road" and self.driver and self.speed > 30 then
			s.swerved = math.max(0, s.swerved - dt * 0.6) + math.abs(self.x - s.lane)
			if s.swerved > self.tune.DRAW_SKID then
				s.swerved = 0
				shake(self, 1)
			end
		else
			s.swerved = 0
		end
		s.lane = self.x
		if (self.phase == "caught") ~= s.caught then
			s.caught = self.phase == "caught"
			if s.caught then
				shake(self, 2)
			end
		end
	end
	function Drawing.step(self: any, dt: number)
		local s, tune = self.sketch, self.tune
		watch(self, dt)
		local noisy = loud(self)
		for _, p in table.clone(s.pages) do
			local r = self.riders[p.id]
			if p.step == "taken" then
				continue
			elseif not r or r.rider ~= p.rider then
				-- it has got off, or it was never what it looked like
				forget(self, p)
				news(self, "gone", p.id)
				continue
			end
			local away = r.arms ~= nil or r.want ~= nil or r.loo ~= nil or r.helps ~= nil or r.packed == true
			if p.step == "asks" then
				if r.up or p.join and not inUse(self) then
					forget(self, p)
					news(self, "gone", p.id)
					continue
				end
				local hush = noisy or away
				if hush ~= p.hush then
					p.hush = hush
					news(self, if hush then "waits" else "asks", p.id)
				end
				if not hush and self.phase == "road" then
					p.left -= dt
					if p.left <= 0 then
						r.bored = true -- for whoever has a use for a kid with nothing to do
						forget(self, p)
						news(self, "bored", p.id)
					end
				end
			elseif p.step == "draws" then
				if r.up then
					-- its stop: the last lines are quick ones
					shows(self, p, r)
				elseif away then
					p.hush, p.next = true, self.t + tune.DRAW_STEP
				else
					p.hush = false
					if s.case.at == "seat" and #s.pages == 1 then
						s.case.seat = r.seat -- somebody has led it to another bench
					end
					draws(self, p, r, dt)
				end
			end
		end
		-- does somebody want to?
		if self.plan.trip < tune.DRAW_FROM or s.asked >= s.most then
			return
		end
		for _, p in s.pages do
			if p.step == "asks" or p.step == "draws" then
				return
			end
		end
		s.calm = if calm(self) then s.calm + dt else 0
		if s.calm < tune.DRAW_CALM or self.t < s.rest then
			return
		end
		s.calm = 0
		local kids, fakes = {}, {}
		for _, r in H.list(self) do
			if free(self, r) and pane(self, r) and rides(self, r) and not s.shy[r.rider.id] then
				table.insert(if r.alien then fakes else kids, r)
			end
		end
		local from = if #fakes > 0 and (#kids == 0 or s.rng:chance(0.5)) then fakes else kids
		if #from > 0 then
			asks(self, s.rng:pick(from))
		end
	end

	-- ------------------------------------------------------------ the tester panel: "ask" "done" "bump" "fake"
	function Drawing.test(self: any, what: string, value: any): boolean?
		if what ~= "draw" or not H.counts(self) then
			return nil
		end
		local s = self.sketch
		local function begin(fake: boolean): boolean
			for _, r in H.list(self) do
				local seated = not r.up and not r.arms and not r.rider.costume and not r.picture and not r.page
				if seated and (r.alien ~= nil) == fake and not pageOf(self, r.rider.id) then
					if r.want then
						H.want(self, r, nil)
					end
					asks(self, r)
					return true
				end
			end
			return false
		end
		if value == "ask" then
			begin(false)
		elseif value == "fake" then
			if not begin(true) then
				self:test("alien", "copy")
				s.fakeSoon = true
			end
		elseif value == "bump" then
			shake(self, 2)
		elseif value == "done" then
			for _, p in table.clone(s.pages) do
				local r = self.riders[p.id]
				if r and p.step == "asks" then
					s.case = { at = "seat", seat = r.seat, owner = r.rider.id }
					starts(self, p, r, nil)
				end
				if r and p.step == "draws" then
					shows(self, p, r)
				end
			end
		end
		return true
	end
	-- the fake the tester asked for has sat down
	function Drawing.late(self: any)
		local s = self.sketch
		if s.fakeSoon then
			for _, r in H.list(self) do
				if r.alien and r.alien.mode == "kid" and self.t > r.busy then
					s.fakeSoon = nil
					Drawing.test(self, "draw", "fake")
					break
				end
			end
		end
	end
	return Drawing
end

return { piece = piece }
