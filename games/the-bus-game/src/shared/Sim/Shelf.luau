--!strict
--[[ Shelf: big things go up, favourite things stay on the lap. A kid with something big blocks the place beside it until somebody
of the crew lifts that onto a shelf over a window. At its stop it wants it back. Wild driving shakes things down. Which kid
brings what: Own. The numbers: Tune.SHELF. The places: BusPlan.SHELVES.
A piece of Sim/Trip: H is what Trip lends it. Nothing in here ends a trip.

A thing is in one place at a time: where = "seat" (n = seat), "lap" (n = rider), "shelf" (n = shelf, by = who put it
up), "floor" (at), "paw" (by = user), or "away" (it has left the bus with its kid, who comes back; nobody is told). owner = the rider on board who wants it.
A blanket or an extinguisher on a shelf is in the same list, with tool = true.

  jobs, all of them `use`: "pick:<thing>" take it, "shelf:<n>" put up what is in the paws, "own:<rider>" give it back
  item "own_<what>" in the paws, with the number of the thing in `carry` and in the crew list. The numbers begin at 1001, so that
  whoever else uses "pick" and "own" (what rolls down the aisle) can tell what is his
  wishes "shelf" (put it up, please) and "mine" (that one is mine)
  tell "shelf" { list, stands }     all of it, whenever something has changed; the same in state.shelf
  tell "shrug" { id, by }           this is not mine
  tell "forgot" { kid, what, keeper }, "thanks" { id, kid, by }     Run writes them into the save of the keeper ]]
local Own = require("./Own")
local Papers = require("./Papers")
local Town = require("../Town")

return function(H: any): any
	local Shelf = {}

	-- ------------------------------------------------------------ where things are
	local function find(self: any, ok: (any) -> boolean): any
		for _, th in self.own do
			if ok(th) then
				return th
			end
		end
		return nil
	end
	local function byId(self: any, id: number?): any
		return find(self, function(th)
			return th.id == id
		end)
	end
	local function onShelf(self: any, n: number): any
		return find(self, function(th)
			return th.where == "shelf" and th.n == n
		end)
	end
	local function inPaw(self: any, user: number): any
		return find(self, function(th)
			return th.where == "paw" and th.by == user
		end)
	end
	local function blocked(self: any, seat: number): boolean
		return find(self, function(th)
			return th.where == "seat" and th.n == seat
		end) ~= nil
	end
	-- it has it: on its lap, or on the seat beside it
	local function has(th: any, r: any): boolean
		local id = r.rider.id
		return th.where == "lap" and th.n == id or th.where == "seat" and th.owner == id
	end
	-- its own thing, and it is somewhere else
	local function misses(self: any, r: any): any
		return find(self, function(th)
			return th.owner == r.rider.id and (th.where == "shelf" or th.where == "floor" or th.where == "paw")
		end)
	end
	Shelf.misses = misses
	local function place(self: any, th: any): any
		if th.where == "shelf" then
			return self.bus.SHELVES[th.n]
		elseif th.where == "seat" then
			return H.seatAt(self, th.n)
		elseif th.where == "floor" then
			return th.at
		elseif th.where == "lap" then
			local r = self.riders[th.n]
			return r and H.seatAt(self, r.seat)
		end
		return nil
	end
	Shelf.place = place

	local function snapshot(self: any): any
		local list, stands = {}, {}
		for _, th in self.own do
			if th.where ~= "away" then
				table.insert(list, {
					id = th.id,
					what = th.what,
					home = th.home,
					kid = th.kid,
					big = th.big,
					where = th.where,
					n = th.n,
					at = th.at,
					by = th.by,
					owner = th.owner,
					kept = th.kept,
					tool = th.tool,
					ext = th.ext,
					shaky = th.falls ~= nil or nil,
				})
			end
		end
		for _, r in H.list(self) do
			if r.stands then
				table.insert(stands, r.rider.id)
			end
		end
		return { list = list, stands = stands }
	end
	local function told(self: any)
		H.tell(self, "shelf", snapshot(self))
	end
	local function put(self: any, th: any, where: string, n: number?, at: any?, by: number?)
		th.where, th.n, th.at, th.by, th.falls = where, n, at, by, nil
		-- the extinguisher is also one of the things of the trip: whoever looks for it has to find it
		for _, x in if th.ext then self.things else {} do
			if x.id == th.ext then
				x.at = place(self, th)
			end
		end
	end
	local function remove(self: any, th: any)
		local i = table.find(self.own, th)
		if i then
			table.remove(self.own, i)
		end
		for _, x in if th.ext then self.things else {} do
			if x.id == th.ext then
				x.at = nil
			end
		end
	end
	local function add(self: any, what: string, kid: string?, home: string?): any
		self.ownId += 1
		local th: any = { id = self.ownId, what = what, kid = kid, home = home, big = Own.IS[what] == "big", askAt = 0 }
		table.insert(self.own, th)
		return th
	end
	-- a free place in the aisle beside this one
	local function drops(self: any, th: any, at: any)
		local side = if at.X < 0 then -1.7 else 1.7
		local z = math.clamp(at.Z, -12, 19)
		for _ = 1, 12 do
			local used = find(self, function(o)
				return o ~= th and o.where == "floor" and math.abs(o.at.Z - z) < 1.6 and (o.at.X < 0) == (side < 0)
			end)
			if not used then
				break
			end
			z = if z > 17 then -12 else z + 1.7
		end
		put(self, th, "floor", nil, H.vec(self, side, z), nil)
	end

	-- ------------------------------------------------------------ getting on
	-- where something big can lie: beside its kid, else on another free place, else where the kid itself should sit. Then the kid
	-- stands in the aisle beside it until it is up
	local function layDown(self: any, th: any, r: any)
		local free = H.openSeats(self)
		local own = r.seat
		local best, far = own, math.huge
		for _, n in free do
			local taken = false
			for _, m in self.members do
				taken = taken or m.seat == n
			end
			local d = if n == (if own % 2 == 1 then own + 1 else own - 1)
				then -1
				else H.flat(H.seatAt(self, n), H.seatAt(self, own))
			if n ~= own and not taken and d < far then
				best, far = n, d
			end
		end
		put(self, th, "seat", best)
		th.askAt = r.busy + 1.5
	end
	local function comes(self: any, th: any, r: any)
		th.owner = r.rider.id
		if th.big then
			layDown(self, th, r)
		else
			put(self, th, "lap", r.rider.id)
		end
	end
	function Shelf.new(self: any, secret: any, env: any)
		self.own, self.ownId, self.ownAt = {}, 1000, {} :: { [number]: number }
		self.shakeAt, self.brakeAt = -99, -99
		self.lane, self.swerved = 0, 0
		self.claimed = false
		local kept: { [string]: any } = {}
		for _, k in env.kept or {} do
			kept[k.kid] = k
		end
		self.deal = Own.deal(self.plan, secret, self.plan.players, kept, self.tune.SHELF)
		if self.plan.trip < self.tune.SHELF.KEPT_FROM then
			return
		end
		-- what was forgotten before: first what belongs to somebody who rides along today
		local homes: { [string]: boolean }, kids: { [string]: boolean } = {}, {}
		for _, l in self.plan.legs do
			for _, w in l.stop.waiting do
				homes[w.rider.home], kids[w.rider.kid] = true, true
			end
		end
		local list = table.clone(env.kept or {})
		local function rank(k: any): number
			return if kids[k.kid] then 0 elseif homes[Town.KIDS[k.kid].home] then 1 else 2
		end
		table.sort(list, function(a: any, b: any)
			return if rank(a) ~= rank(b) then rank(a) < rank(b) else a.kid < b.kid
		end)
		-- at the back first, where nobody needs a shelf
		local at = { 5, 9, 4 }
		local S = self.tune.SHELF
		-- big things count together with the ones that are brought today
		local most, lies = S.BIG_MOST[math.clamp(self.plan.players, 1, 4)], 0
		for _, k in list do
			local big = Own.IS[k.what] == "big"
			if lies < math.min(S.KEPT_MOST, #at) and (lies < S.KEPT_IDLE or rank(k) < 2) and (not big or most > 0) then
				lies += 1
				most -= if big then 1 else 0
				local th = add(self, k.what, k.kid, Town.KIDS[k.kid].home)
				th.kept, th.keeper = true, k.user
				put(self, th, "shelf", at[lies])
			end
		end
		local ids = {}
		for id, what in self.deal do
			if Own.IS[what] == "big" then
				table.insert(ids, id)
			end
		end
		table.sort(ids)
		while #ids > most do
			self.deal[table.remove(ids) :: number] = nil
		end
	end
	-- a place is taken as long as something lies on it
	function Shelf.blocks(self: any, taken: { [number]: any })
		for _, th in self.own do
			if th.where == "seat" then
				taken[th.n] = true
			end
		end
	end
	-- everything is full: the places under something big. Whoever gets one stands beside it for now
	function Shelf.behind(self: any): { number }?
		local list = {}
		for _, th in self.own do
			local used = false
			for _, r in self.riders do
				used = used or r.seat == th.n
			end
			if th.where == "seat" and not used then
				table.insert(list, th.n)
			end
		end
		table.sort(list)
		return if #list > 0 then list else nil
	end
	-- with something big it looks for an empty bench
	function Shelf.seatFor(self: any, rider: any, free: { number }): number?
		local what = self.deal[rider.id]
		if not what or Own.IS[what] ~= "big" then
			return nil
		end
		local list = {}
		for _, n in free do
			if n % 2 == 1 and table.find(free, n + 1) then
				table.insert(list, n)
			end
		end
		return if #list > 0 then self.rng:pick(list) else nil
	end
	function Shelf.boarded(self: any, r: any)
		if r.alien then
			return
		end
		local id = r.rider.id
		local changed: boolean = false
		local what = self.deal[id]
		self.deal[id] = nil
		if what then
			comes(self, add(self, what, r.rider.kid, r.rider.home), r)
			changed = true
		end
		for _, th in self.own do
			if th.where == "away" and th.owner == id then
				comes(self, th, r)
				changed = true
			end
		end
		-- something of its own, or of its family, has been waiting for it
		local function waits(ok: (any) -> boolean): any
			return find(self, function(th)
				return if th.kept and not th.owner and Own.fits(r.rider.home, th) then ok(th) else false
			end)
		end
		local old = waits(function(th)
			return th.kid == r.rider.kid
		end) or waits(function()
			return true
		end)
		if old and not misses(self, r) then
			old.owner, old.askAt = id, r.busy + 3
			changed = true
		end
		if changed then
			told(self)
		end
	end

	-- ------------------------------------------------------------ getting off
	local function thanks(self: any, th: any, r: any, by: number?)
		H.tell(self, "thanks", { id = r.rider.id, kid = th.kid, by = by })
		th.kept, th.keeper = nil, nil
		if by then
			self.coins += self.tune.SHELF.THANKS
			self.stats.thanks = (self.stats.thanks or 0) + 1
			r.mood = 1
			local m = self.members[by]
			if m then
				H.braver(self, m, self.tune.SHELF.THANKS_COURAGE, "kid")
			end
		end
	end
	local function forget(self: any, th: any)
		th.owner, th.kept, th.keeper = nil, true, self.order[1]
		self.stats.forgotten = (self.stats.forgotten or 0) + 1
		H.tell(self, "forgot", { kid = th.kid, what = th.what, keeper = th.keeper })
	end
	-- It would go now. It waits a little when its thing is still somewhere on the bus
	function Shelf.letOff(self: any, r: any): boolean?
		if r.alien or r.rider.costume then
			return nil
		end
		local th = find(self, function(x)
			return x.owner == r.rider.id and not x.kept and not has(x, r)
		end)
		if not th or self.hornAt then
			return nil
		end
		if not r.waitsFor then
			r.waitsFor = self.t
			H.want(self, r, "mine")
		end
		local most = self.tune.SHELF.OFF_WAIT * (if th.where == "paw" then 2 else 1)
		return if self.t - r.waitsFor < most then true else nil
	end
	-- it is home now, with what it has
	function Shelf.leaves(self: any, r: any)
		if r.alien then
			return
		end
		local changed = false
		for _, th in table.clone(self.own) do
			if has(th, r) then
				if th.kept then
					thanks(self, th, r, nil)
				end
				remove(self, th)
				changed = true
			elseif th.owner == r.rider.id then
				if th.kept then
					th.owner = nil -- it did not know that it was here
				else
					r.mood = math.max(0, r.mood + self.tune.SHELF.FORGOT)
					forget(self, th)
				end
				changed = true
			end
		end
		if changed then
			told(self)
		end
	end
	-- off the bus in any other way. A fake lets go of what is not his, a kid comes back with it
	function Shelf.out(self: any, r: any)
		local changed = false
		for _, th in self.own do
			if has(th, r) then
				if r.alien then
					drops(self, th, H.seatAt(self, r.seat))
				else
					put(self, th, "away", r.rider.id)
				end
				changed = true
			end
		end
		if changed then
			told(self)
		end
	end
	-- the trip is over. Whoever is on board still has its things; all others are forgotten
	function Shelf.ends(self: any)
		for _, th in table.clone(self.own) do
			local m = if th.where == "paw" then self.members[th.by] else nil
			if m then
				H.carry(self, m, nil)
			end
			if not th.tool and not th.kept and th.where ~= "away" and not self.riders[th.owner or 0] then
				forget(self, th)
			end
			if th.what == "blanket" and self.rack then
				self.rack.dry += 1
			end
			remove(self, th)
		end
		told(self)
	end
	function Shelf.arrive(self: any)
		Shelf.ends(self)
	end
	-- somebody of the crew goes, and what they keep for a kid goes with them
	function Shelf.left(self: any, user: number)
		local changed = false
		for _, th in table.clone(self.own) do
			if th.kept and th.keeper == user then
				local m = if th.where == "paw" then self.members[th.by] else nil
				if m then
					H.carry(self, m, nil)
				end
				remove(self, th)
				changed = true
			end
		end
		if changed then
			told(self)
		end
	end

	-- ------------------------------------------------------------ what the crew does
	-- the paws let go of it: it lies in the aisle
	function Shelf.dropped(self: any, m: any, item: string)
		local th = string.sub(item, 1, 4) == "own_" and inPaw(self, m.user)
		if th then
			drops(self, th, if m.inside and m.at then m.at else self.bus.IN)
			told(self)
		end
	end
	local function calmed(self: any, r: any)
		if r.want == "shelf" or r.want == "mine" then
			H.want(self, r, nil)
		end
	end
	-- brothers and sisters: this one has it now, so the other one gets what this one would have got
	local function handOver(self: any, th: any, r: any)
		local mine = misses(self, r)
		if mine and mine ~= th and th.owner and th.owner ~= r.rider.id then
			mine.owner = th.owner
		end
		th.owner = r.rider.id
		put(self, th, "lap", r.rider.id)
	end
	local function takes(self: any, m: any, id: number): boolean
		local th = byId(self, id)
		local at = th and place(self, th)
		if not at or m.item == "alien" or not H.near(self, m, at, 5) then
			return false
		end
		if m.item == "kid" then
			-- one paw is free for what belongs to the kid at the other one
			local r = self.riders[m.itemId]
			if not r or not r.up or th.tool or has(th, r) or not Own.fits(r.rider.home, th) or th.where == "lap" then
				return false
			end
			handOver(self, th, r)
			told(self)
			if th.kept then
				thanks(self, th, r, m.user)
			end
			H.credit(self, m.user, "comfort", 1, "own")
			H.tell(self, "care", { id = r.rider.id, item = "own", by = m.user })
			return true
		end
		if th.tool then
			if m.item then
				H.drop(self, m)
			end
			remove(self, th)
			told(self)
			H.carry(self, m, th.what, th.ext)
			return true
		end
		if th.where == "lap" then
			local r = self.riders[th.n]
			if r.arms or r.up then
				return false
			end
			if not r.alien then
				r.mood = math.max(0, r.mood + self.tune.SHELF.TAKEN)
			end
		end
		if m.item then
			H.drop(self, m)
		end
		put(self, th, "paw", nil, nil, m.user)
		-- first whose it is, then that it is in the paw
		told(self)
		H.carry(self, m, "own_" .. th.what, th.id)
		return true
	end
	local function puts(self: any, m: any, n: number): boolean
		local at = self.bus.SHELVES[n]
		if not at or onShelf(self, n) or not H.near(self, m, at, 5) then
			return false
		end
		local th = inPaw(self, m.user)
		if th then
			put(self, th, "shelf", n, nil, m.user)
			th.askAt = self.t + 4
			told(self)
			H.carry(self, m, nil)
			local r = th.owner and self.riders[th.owner]
			if r and th.big and r.want == "shelf" then
				H.want(self, r, nil)
			end
			if r and th.big and not th.done then
				th.done = true
				r.mood = math.min(1, r.mood + self.tune.SHELF.UP_MOOD)
				self.stats.up = (self.stats.up or 0) + 1
				H.credit(self, m.user, "comfort", 1, "shelf")
				H.tell(self, "care", { id = r.rider.id, item = "own", by = m.user })
			end
			return true
		end
		if self.plan.trip < self.tune.SHELF.PARK_FROM or m.item ~= "blanket" and m.item ~= "extinguisher" then
			return false
		end
		th = add(self, m.item)
		th.tool, th.ext = true, if m.item == "extinguisher" then m.itemId else nil
		put(self, th, "shelf", n, nil, m.user)
		told(self)
		H.carry(self, m, nil)
		return true
	end
	local function gives(self: any, m: any, id: number): boolean
		local r = self.riders[id]
		local th = inPaw(self, m.user)
		if not r or not th or r.rider.costume or not H.near(self, m, H.seatAt(self, r.seat), 5) then
			return false
		end
		if r.alien then
			if r.want ~= "mine" then
				return false
			end
			-- He has it now. Whose it really is still misses it
			put(self, th, "lap", id)
			told(self)
			H.carry(self, m, nil)
			H.want(self, r, nil)
			H.tell(self, "care", { id = id, item = "own", by = m.user })
			self.stats.fooled = (self.stats.fooled or 0) + 1
			return true
		end
		if not Own.fits(r.rider.home, th) or th.big and not th.kept and not r.up then
			H.tell(self, "shrug", { id = id, by = m.user })
			return true
		end
		handOver(self, th, r)
		told(self)
		H.carry(self, m, nil)
		H.credit(self, m.user, "comfort", 1, "back")
		r.mood = math.min(1, r.mood + self.tune.CARE)
		if th.kept then
			thanks(self, th, r, m.user)
			th.big = false -- it holds on to it from now on
		end
		if r.want == "scared" and not th.big then
			H.want(self, r, nil)
			H.braver(self, m, self.tune.COMFORT, "kid")
			H.stormJob(self)
		else
			calmed(self, r)
		end
		H.tell(self, "care", { id = id, item = "own", by = m.user })
		return true
	end
	function Shelf.use(self: any, m: any, kind: string, n: number?): boolean?
		if kind == "ext" and n and m.item ~= "extinguisher" then
			-- it is up there, or it has fallen down: the same job as at its hook
			local th = find(self, function(x)
				return x.ext == n
			end)
			if not th then
				return nil
			end
			kind, n = "pick", th.id
		end
		if
			kind ~= "shelf"
			and not (kind == "pick" and byId(self, n))
			and not (kind == "own" and inPaw(self, m.user))
		then
			return nil
		end
		local ok = n ~= nil
			and self.phase ~= "workshop"
			and self.phase ~= "over"
			and m.inside
			and self.t - (self.ownAt[m.user] or -99) >= self.tune.SHELF.EVERY
		if ok then
			ok = if kind == "pick"
				then takes(self, m, n :: number)
				elseif kind == "shelf" then puts(self, m, n :: number)
				else gives(self, m, n :: number)
		end
		if ok then
			self.ownAt[m.user], m.did = self.t, self.t
		else
			H.tell(self, "no", { job = `{kind}:{n}` }, m.user)
		end
		return true
	end
	-- a kid that hugs its favourite thing is not so easily frightened
	function Shelf.hugs(self: any, r: any): boolean?
		local id = r.rider.id
		local th = find(self, function(x)
			return x.where == "lap" and x.n == id
		end)
		return if th and not r.alien and self.rng:chance(self.tune.SHELF.HUG) then true else nil
	end
	-- so many kids at the door wait for something
	function Shelf.atDoor(self: any): number?
		local n = 0
		for _, r in self.riders do
			n += if r.up and r.waitsFor and misses(self, r) then 1 else 0
		end
		return n
	end

	-- ------------------------------------------------------------ driving
	local function loose(self: any): any
		local list = {}
		for _, th in self.own do
			if th.where == "shelf" and not th.falls then
				table.insert(list, th)
			end
		end
		return if #list > 0 then self.rng:pick(list) else nil
	end
	-- Wild driving: a bump that was hit, a hard brake, or right across the road in one go. One thing begins to wobble
	local function jolt(self: any)
		local S = self.tune.SHELF
		if
			self.plan.trip < S.FALL_FROM
			or self.waving
			or self.phase ~= "road"
			or self.t - self.shakeAt < S.SHAKE_GAP
		then
			return
		end
		local th = loose(self)
		if th then
			self.shakeAt = self.t
			th.falls = self.t + S.WOBBLE
			told(self)
		end
	end
	function Shelf.bump(self: any)
		jolt(self)
	end
	-- the pedal at full speed. Hard is only when it stays down: a short go shakes nothing
	function Shelf.brake(self: any)
		self.brakeAt = self.t
	end
	local function braking(self: any)
		local S = self.tune.SHELF
		local m = self.driver and self.members[self.driver]
		if not m or not m.slow or self.t - self.brakeAt > S.BRAKE then
			self.brakeAt = -99
		elseif self.speed <= S.SLOW then
			self.brakeAt = -99
			jolt(self)
		end
	end
	-- right across the road within a moment: the same measure as for what rolls down the aisle
	local function swerving(self: any, dt: number)
		if self.driver and self.phase == "road" and self.speed > 35 then
			self.swerved = math.max(0, self.swerved - dt * 0.6) + math.abs(self.x - self.lane)
			if self.swerved > self.tune.SWERVE then
				self.swerved = 0
				jolt(self)
			end
		else
			self.swerved = 0
		end
		self.lane = self.x
	end
	local function falling(self: any): boolean
		local changed = false
		for _, th in self.own do
			if th.falls and self.t >= th.falls then
				self.stats.fell = (self.stats.fell or 0) + 1
				drops(self, th, self.bus.SHELVES[th.n])
				th.askAt = self.t + 2
				changed = true
			end
		end
		return changed
	end

	-- ------------------------------------------------------------ every step
	-- whoever has got a place under something big stands beside it. It sits down as soon as there is room
	local function standing(self: any): boolean
		local changed = false
		for _, r in H.list(self) do
			local stands = blocked(self, r.seat) and not r.up and not r.arms
			if stands then
				for _, n in H.openSeats(self) do
					local mine = false
					for _, m in self.members do
						mine = mine or m.seat == n
					end
					if not mine then
						r.seat, stands = n, false
						H.tell(self, "seat", { id = r.rider.id, seat = n })
						break
					end
				end
			end
			if stands then
				r.busy = math.max(r.busy, self.t + 1) -- it wants nothing and does nothing until it sits
			end
			if stands ~= (r.stands == true) then
				r.stands = if stands then true else nil
				changed = true
			end
		end
		return changed
	end
	local function asks(self: any)
		local S = self.tune.SHELF
		local quiet = not self.waving and self.phase ~= "caught" and not H.chase(self)
		for _, th in self.own do
			local r = th.owner and self.riders[th.owner]
			if not r or th.where == "paw" or r.up then
				continue
			end
			local what = if th.big and (th.where == "seat" or th.where == "floor")
				then "shelf"
				elseif not has(th, r) and (not th.big or th.kept) then "mine"
				else nil
			if not what then
				continue
			end
			if r.want == what then
				if self.t - r.since > S.ASK then
					-- nobody has time. It is quiet for a while, and nothing else happens
					H.want(self, r, nil)
					r.mood = math.max(0, r.mood + (if th.kept then 0 else S.ASK_MOOD))
					th.askAt = self.t + S.ASK_AGAIN
				end
			elseif
				quiet
				and not r.want
				and self.t > th.askAt
				and (self.t > r.busy or r.stands)
				and not r.arms
				and not r.frozen
				and not r.iced
				and not r.helps
			then
				H.want(self, r, what)
			end
		end
	end
	-- Later on a fake says that something is his. The number on it is not the one on his card, and not the one of his cap
	local function claims(self: any)
		local S = self.tune.SHELF
		for _, a in self.aliens do
			local r = self.riders[a.id]
			if not r or a.mode ~= "kid" then
				continue
			end
			if r.want == "mine" then
				if self.t - r.since > S.CLAIM then
					H.want(self, r, nil)
				end
			elseif
				not self.claimed
				and self.plan.trip >= S.TRICK_FROM
				and self.phase == "road"
				and not self.waving
				and not r.want
				and not r.up
				and self.t > r.busy + S.CLAIM_AFTER
			then
				local card = r.card or Papers.honest(r.rider)
				local th = find(self, function(x)
					return x.where == "shelf"
						and not x.tool
						and x.home ~= r.rider.home
						and Town.HOMES[x.home].number ~= Papers.number(card)
				end)
				if th then
					self.claimed = true
					self.stats.claims = (self.stats.claims or 0) + 1
					H.want(self, r, "mine")
				end
			end
		end
	end
	function Shelf.step(self: any, dt: number)
		local changed: boolean = false
		for _, th in self.own do
			-- somebody holds something else now, however that came
			if th.where == "paw" then
				local m = self.members[th.by]
				if not m or m.item ~= "own_" .. th.what or m.itemId ~= th.id then
					drops(self, th, if m and m.inside and m.at then m.at else self.bus.IN)
					changed = true
				end
			end
		end
		braking(self)
		swerving(self, dt)
		changed = falling(self) or changed
		changed = standing(self) or changed
		if changed then
			told(self)
		end
		asks(self)
		claims(self)
	end
	function Shelf.state(self: any, state: any)
		state.shelf = snapshot(self)
	end

	-- ------------------------------------------------------------ the tester panel, on any trip
	local function kid(self: any): any
		return H.list(self, function(r: any)
			return not r.alien
				and not r.up
				and not r.arms
				and not r.rider.costume
				and self.t > r.busy
				and find(self, function(th)
					return th.owner == r.rider.id
				end) == nil
		end)[1]
	end
	local function empty(self: any): number
		for n = 1, #self.bus.SHELVES do
			if not onShelf(self, n) then
				return n
			end
		end
		return 1
	end
	local function upThere(self: any, what: string, r: any): any
		local th = add(self, what, r.rider.kid, r.rider.home)
		th.owner = r.rider.id
		local n = self.bus.shelf(r.seat)
		put(self, th, "shelf", if onShelf(self, n) then empty(self) else n)
		return th
	end
	function Shelf.test(self: any, what: string, value: any): boolean?
		if what ~= "shelf" then
			return nil
		end
		local r = kid(self)
		if value == "big" and r then
			local th = add(self, Own.BIG[self.ownId % #Own.BIG + 1], r.rider.kid, r.rider.home)
			comes(self, th, r)
			th.askAt = 0
		elseif value == "falls" then
			local th = loose(self) or r and upThere(self, "pack", r)
			if th then
				th.falls = self.t + self.tune.SHELF.WOBBLE
			end
		elseif value == "teddy" and r then
			if r.want then
				H.want(self, r, nil)
			end
			upThere(self, "teddy", r).askAt = math.huge
			H.want(self, r, "scared")
		elseif value == "kept" and r then
			local th = upThere(self, "teddy", r)
			th.kept, th.keeper = true, self.order[1]
		elseif value == "claim" then
			for _, a in self.aliens do
				local f = self.riders[a.id]
				if f and a.mode == "kid" and not f.up then
					local other = H.list(self, function(o: any)
						return not o.alien
							and o.rider.home ~= f.rider.home
							and Town.HOMES[o.rider.home].number ~= Papers.number(f.card or Papers.honest(f.rider))
					end)[1]
					if other and not misses(self, other) then
						upThere(self, "kite", other)
					end
					self.claimed = true
					H.want(self, f, "mine")
					break
				end
			end
		end
		told(self)
		return true
	end
	return Shelf
end
