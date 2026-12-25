--!strict
--[[ Mess: what a trip leaves behind in the bus, until somebody cleans it. A spot comes from something that really happened, stays
from trip to trip (Run) and in the save (Profile.dirt). Never more than Tune.MESS.MOST in the whole bus.
From trip FROM on; before that there are only puddles, and Lou takes them away.

  what       comes from                                              goes with
  water      a window, a leak                                        mop
  cocoa      a mug that tipped over                                  mop
  paws       a stop in the rain, pushing the bus out of the mud      mop
  crumbs     the cake, a backpack that fell from its shelf           broom
  wrapper    a candy                                                 broom
  tissue     a kid that sneezes                                      broom
  boots      somebody nobody sees (Sim/Strange)                      mop
  sticky     a candy that was forgotten on a seat (seat = which)     cloth ("rag")

A spot = { id, what, at, seat?, old? }, old = it was there when the trip began. All of them lie in trip.mess.
Job: hold "mess:<id>", also in the workshop. tell "mess" { id, at, what, seat? }, "clean" { id, by, last? }
What kids gave, hung up, forgot or drew is never mess: nothing here touches it.
A piece of Sim/Trip: H is what Trip lends it. ]]
local Rng = require("./Rng")

local Mess = {}

export type Spot = { id: number, what: string, at: any, seat: number?, old: boolean? }
Mess.TOOL = {
	water = "mop",
	cocoa = "mop",
	paws = "mop",
	crumbs = "broom",
	wrapper = "broom",
	tissue = "broom",
	sticky = "rag",
	boots = "mop",
} :: { [string]: string }
Mess.TOOLS = { mop = true, broom = true, rag = true } :: { [string]: boolean }
-- a puddle of this trip is urgent: it wets the boots of whoever sits there (Calls), and the crew's list of jobs counts it
local PUDDLE = { water = true, cocoa = true, boots = true }
function Mess.puddle(m: any): boolean
	return not m.old and (m.what == nil or PUDDLE[m.what] == true)
end
-- how long it takes to wipe
function Mess.seconds(m: any, item: string?, tune: any): number
	return (if item == Mess.TOOL[m.what or "water"] then tune.MESS.TOOL else tune.MESS.PAWS_ONLY)
		* (if Mess.puddle(m) then 1 else tune.MESS.DRIED)
end
function Mess.puddles(list: { any }): number
	local n = 0
	for _, m in list do
		n += if Mess.puddle(m) then 1 else 0
	end
	return n
end

export type Level = "clean" | "messy" | "filthy"
function Mess.level(n: number, tune: any): Level
	return if n >= tune.MESS.FILTHY then "filthy" elseif n >= tune.MESS.MESSY then "messy" else "clean"
end

-- ---------------------------------------------------------------- the save: "cocoa:12:-40" in tenths of a stud, "sticky:5" = a seat
function Mess.pack(m: any): string
	return if m.seat then `{m.what}:{m.seat}` else `{m.what}:{math.round(m.at.X * 10)}:{math.round(m.at.Z * 10)}`
end
-- vec makes a place out of x and z. Whatever is not a spot inside this bus is left out
function Mess.unpack(raw: any, bus: any, vec: (number, number) -> any): Spot?
	if type(raw) ~= "string" or #raw > 24 then
		return nil
	end
	local seat = tonumber(string.match(raw, "^sticky:(%d%d?)$"))
	if seat then
		return if bus.SEATS[seat]
			then { id = 0, what = "sticky", at = bus.SEATS[seat].at.Position, seat = seat }
			else nil
	end
	local what, x, z = string.match(raw, "^(%a+):(%-?%d+):(%-?%d+)$")
	if not what or what == "sticky" or not Mess.TOOL[what] then
		return nil
	end
	local px, pz = (tonumber(x) :: number) / 10, (tonumber(z) :: number) / 10
	if math.abs(px) > bus.INNER_X or pz < -20 or pz > 23 then
		return nil
	end
	return { id = 0, what = what, at = bus.stand(vec(px, pz)) }
end
-- a loaded list, checked: texts only, each once, never more than there may be
function Mess.read(raw: any, most: number): { string }
	local out: { string } = {}
	if type(raw) == "table" then
		for i = 1, math.min(#raw, 40) do
			local s = raw[i]
			local ok = type(s) == "string"
				and #s <= 24
				and (string.match(s, "^sticky:%d%d?$") or string.match(s, "^%a+:%-?%d+:%-?%d+$"))
			if ok and Mess.TOOL[string.match(s, "^%a+") :: string] and #out < most and not table.find(out, s) then
				table.insert(out, s)
			end
		end
	end
	return out
end

-- ---------------------------------------------------------------- the way of a kid round what lies in the aisle
local ROUND = 1.7 -- studs from the middle of a spot to the middle of a kid
-- way = corners on the floor. Where a straight piece along the aisle leads through a spot, two corners beside it are put in
function Mess.around(way: { any }, list: { any }, vec: (number, number, number) -> any): { any }
	local out = { way[1] }
	for i = 2, #way do
		local a, b = way[i - 1], way[i]
		local along = b.Z - a.Z
		if math.abs(along) > 1 and math.abs(b.X - a.X) < 1 and math.abs(a.X) < 2 and a.Y == b.Y then
			local hit = {}
			for _, m in list do
				local far = (m.at.Z - a.Z) / along
				if
					not m.seat
					and far > 0
					and far < 1
					and math.abs(m.at.X - a.X) < ROUND
					and math.abs(m.at.Y - a.Y) < 2
				then
					table.insert(hit, m)
				end
			end
			table.sort(hit, function(p: any, q: any)
				return if p.at.Z == q.at.Z then p.id < q.id else (p.at.Z - q.at.Z) * along < 0
			end)
			for _, m in hit do
				-- to the side with more room. The aisle is 6.6 wide, a kid about 1.6
				local x = math.clamp(m.at.X + (if m.at.X > 0 then -ROUND else ROUND), -2.4, 2.4)
				table.insert(out, vec(x, a.Y, m.at.Z))
			end
		end
		table.insert(out, b)
	end
	return out
end

-- so much of the pay of this trip is gone: a part of COINS, as big as the part of the kids who rode in a filthy bus
function Mess.cut(coins: number, rode: { number }, tune: any): number
	if rode[1] < 1 or coins < 1 then
		return 0
	end
	return math.floor(coins * tune.MESS.COINS * math.clamp(rode[2] / rode[1], 0, 1))
end

-- ---------------------------------------------------------------- in a trip
function Mess.piece(H: any): any
	local Piece = {}

	local function begun(self: any): boolean
		return self.on.mess == true and self.plan.trip >= self.tune.MESS.FROM
	end
	local function level(self: any): Level?
		return if begun(self) then Mess.level(#self.mess, self.tune) else nil
	end
	Piece.level = level

	-- env.dirt: what was there before, with the ids Run gave it
	function Piece.new(self: any, _: any, env: any)
		self.messRng = Rng.new(self.plan.seed * 67 + self.plan.trip * 1543)
		self.messSaid, self.messAt, self.messLine = 0, -99, nil :: any
		self.messTold = false -- Marge has called about it
		self.messCall = nil :: number?
		self.messRode = { 0, 0 } -- kids who came home, and those of them who got on a filthy bus
		if begun(self) then
			for _, m in env.dirt or {} do
				table.insert(self.mess, { id = m.id, what = m.what, at = m.at, seat = m.seat, old = true })
				self.messId = math.max(self.messId, m.id)
			end
		end
		self.messLou = env.lou :: string?
	end

	-- one more. Not into another one, not under a bench, and never the ninth
	function Piece.lay(self: any, what: string, at: any, seat: number?): any
		local M = self.tune.MESS
		if what ~= "boots" and #self.mess >= (if begun(self) then M.MOST else M.PUDDLES) then
			return nil
		end
		if PUDDLE[what] then
			if what ~= "boots" and Mess.puddles(self.mess) >= M.PUDDLES then
				return nil
			end
		elseif not begun(self) then
			return nil
		end
		if seat then
			for _, m in self.mess do
				if m.seat == seat then
					return nil
				end
			end
			at = H.seatAt(self, seat)
		else
			local first = self.bus.stand(at)
			local place = nil
			for k = 0, 16 do
				-- here, a step to the back, a step to the front, two steps to the back ...
				local z = first.Z + (k + 1) // 2 * (if k % 2 == 1 then 1 else -1) * (M.APART + 0.05)
				local to = if k == 0 then first else self.bus.stand(H.vec(self, first.X, z))
				local free = k == 0 or z > -15 and z < 21
				for _, m in self.mess do
					free = free and (m.seat ~= nil or H.flat(m.at, to) >= M.APART)
				end
				if free then
					place = to
					break
				end
			end
			if not place then
				return nil
			end
			at = place
		end
		self.messId += 1
		local m: Spot = { id = self.messId, what = what, at = at, seat = seat }
		table.insert(self.mess, m)
		H.tell(self, "mess", { id = m.id, at = at, what = what, seat = seat })
		return m
	end
	local lay = Piece.lay

	-- nobody sits down on something sticky
	function Piece.blocks(self: any, taken: { [number]: any })
		for _, m in self.mess do
			if m.seat then
				taken[m.seat] = "sticky"
			end
		end
	end

	-- ------------------------------------------------------------ where it comes from
	function Piece.wiped(self: any, m: any, by: number)
		local last = #self.mess == 0 or nil
		H.tell(self, "clean", { id = m.id, by = by, at = m.at, last = last })
		if last and self.phase == "workshop" and begun(self) then
			H.say(self, "mch_clean_" .. self.messRng:int(1, 4), "lou")
		end
	end
	-- a candy: the paper falls down a moment later, and now and then the candy stays on the seat (Piece.out)
	function Piece.sweets(self: any, r: any)
		if not r.alien and self.messRng:chance(self.tune.MESS.WRAPPER) then
			r.wrapAt = self.t + 5
		end
	end
	function Piece.out(self: any, r: any)
		if r.sucks and not r.alien and self.messRng:chance(self.tune.MESS.STICKY) then
			lay(self, "sticky", nil, r.seat)
		end
	end
	function Piece.fell(self: any, th: any)
		if th.what == "pack" then
			lay(self, "crumbs", th.at)
		end
	end
	function Piece.sneezed(self: any, r: any)
		r.sniffs = (r.sniffs or 0) + 1
		if r.sniffs == 2 then
			lay(self, "tissue", H.seatAt(self, r.seat))
		end
	end
	-- is it wet outside at this stop? Under water always, over the clouds never
	local function rains(self: any): boolean
		if self.mode == "dive" or self.mode == "air" then
			return self.mode == "dive"
		end
		return not self.plan.sunny and (self.lead < self.tune.MESS.RAIN or self.leg * 2 > #self.plan.legs)
	end
	function Piece.boarded(self: any, r: any)
		local M = self.tune.MESS
		local how = level(self)
		if self.phase == "stop" and rains(self) and self.messLeg ~= self.leg then
			-- one wet pair of boots at a stop is enough to tell of the rain
			self.messLeg = self.leg
			if self.messRng:chance(M.PAWS) then
				lay(self, "paws", H.vec(self, 1.4, -11 + self.messRng:next() * 3))
			end
		end
		if r.alien or not how then
			return
		end
		r.sucks = r.hadCandy
		if how == "clean" then
			r.mood = math.min(1, r.mood + M.CLEAN_MOOD)
		elseif how == "filthy" then
			r.mood = math.max(0, r.mood + M.FILTHY_MOOD)
			r.waded = true
		end
		if how ~= "clean" and self.messSaid < M.SAYS and self.t - self.messAt > 20 then
			-- the first one on its way, or the one nearest to its place
			local to = H.seatAt(self, r.seat)
			local best, far = nil, math.huge
			for _, m in self.mess do
				local d = H.flat(m.at, to)
				if m.at.Z < to.Z + 2 and d < far then
					best, far = m, d
				end
			end
			if best then
				self.messRng = Rng.new(self.plan.seed * 67 + self.plan.trip * 1543)
				self.messSaid, self.messAt = self.messSaid + 1, self.t
				self.messLine = { id = r.rider.id, what = best.what, at = self.t + 2.6 }
			end
		end
	end
	-- pushed out of the mud: whoever comes back in brings some of it along
	function Piece.muddied(self: any)
		lay(self, "paws", H.vec(self, 0.9, -12))
	end

	-- ------------------------------------------------------------ what it does
	function Piece.homeward(self: any, r: any, home: string)
		if r.alien or r.rider.costume then
			return
		end
		self.messRode[1] += 1
		if not r.waded then
			return
		end
		self.messRode[2] += 1
		if not (r.gripes and #r.gripes > 0) and self.messRng:chance(self.tune.MESS.COMPLAIN) then
			self.stats.grumbles = (self.stats.grumbles or 0) + 1
			H.tell(self, "complain", { id = r.rider.id, home = home, what = "mess", soft = true })
			self.messCall = self.messCall or self.t + self.tune.CALLS_AFTER
		end
	end
	-- Marge passes it on, once a trip. It is no call for the record: a messy bus alone never costs anybody the job
	local function rings(self: any)
		self.messTold = true
		H.say(self, "rad_dirty_" .. self.messRng:int(1, 3), "radio")
	end
	function Piece.step(self: any)
		if self.phase == "stop" and not self.messOut and rains(self) then
			for _, m in self.members do
				if not m.inside and not m.late then
					self.messOut = true
				end
			end
		end
		for _, r in H.list(self) do
			-- not in the quiet stretch (Sim/Lull): the paper falls when it is over
			if r.wrapAt and self.t > r.wrapAt and not self.lull then
				r.wrapAt, r.sucks = nil, true
				lay(self, "wrapper", H.seatAt(self, r.seat))
			end
		end
		local l = self.messLine
		if l and self.t > l.at then
			self.messLine = nil
			local r = self.riders[l.id]
			if r and not r.up then
				self.speech = self.t + 5
				H.say(self, "k_mess_" .. l.what, l.id)
			end
		end
		if
			self.messCall
			and not self.messTold
			and self.t > self.messCall
			and self.phase == "road"
			and not self.hushed
			and not self.danger
			and not self.waving
			and not H.chase(self)
		then
			rings(self)
		end
	end
	function Piece.leg(self: any)
		-- whoever of the crew ran out into the rain has brought some of it back in
		if self.messOut and self.messLeg ~= self.leg - 1 then
			lay(self, "paws", H.vec(self, -1.2, -10.5 + self.messRng:next() * 3))
		end
		self.messOut = nil
	end
	function Piece.arrive(self: any)
		if self.messCall and not self.messTold then
			rings(self)
		end
		local cut = Mess.cut(self.coins, self.messRode, self.tune)
		self.stats.messCut = cut
		if cut > 0 then
			self.coins -= cut
			H.tell(self, "fine", { coins = cut, what = "mess" })
		end
	end
	-- Lou after trips 1 and 2: he has gone over the floor, and says that it was the last time
	function Piece.rest(self: any)
		if self.messLou and self.t - self.since > self.tune.MESS.LOU then
			H.say(self, self.messLou, "lou")
			self.messLou = nil
		end
	end

	-- ------------------------------------------------------------ the tester panel, on any trip
	function Piece.test(self: any, what: string, value: any): boolean?
		if what ~= "mess" then
			return nil
		end
		self.plan.trip = math.max(self.plan.trip, self.tune.MESS.FROM)
		if value == "clean" then
			for _, m in table.clone(self.mess) do
				table.remove(self.mess, table.find(self.mess, m) or 1)
				Piece.wiped(self, m, self.order[1])
			end
		elseif value == "seats" then
			-- something on every seat nobody sits on: sticky, and damp blankets on what is left
			local k = self.rack
			for i, n in H.openSeats(self) do
				if k and i % 3 == 0 and k.dry > 0 or #self.mess >= self.tune.MESS.MOST then
					if k then
						k.dry = math.max(0, k.dry - 1)
						table.insert(k.damp, n)
					end
				else
					lay(self, "sticky", nil, n)
				end
			end
			H.rackTold(self)
		else
			local all = { "cocoa", "paws", "wrapper", "crumbs", "tissue", "water", "sticky", "crumbs" }
			for i = 1, if value == "filthy" then self.tune.MESS.MOST else 1 do
				local kind = all[(self.messId + i) % #all + 1]
				local free = H.openSeats(self)
				if kind == "sticky" and #free > 0 then
					lay(self, kind, nil, self.rng:pick(free))
				else
					lay(
						self,
						if kind == "sticky" then "paws" else kind,
						H.vec(self, self.rng:next() * 4 - 2, self.rng:int(-11, 18))
					)
				end
			end
		end
		return true
	end
	return Piece
end

return Mess
