--!strict
--[[ Boss: Arthur Cole, a tall strict heron, rides one stretch on trip 5 and every fifth trip after it and looks at three things that
are really there (docs/people.md). A check is worth a few coins, a cross costs nothing. On trip 10 or 15 Benno sits there in the
spare raincoat, and the crew decides: say nothing or give the boss a cocoa, and Benno stays and helps, badly; point at him, and he
comes back as the assistant. Stories says on which trips he comes along (`helper`). A piece of Sim/Trip: H is what Trip lends it. ]]
local Caller = require("./Caller") :: any
local Course = require("./Course")
local Stories = require("./Stories") :: any
type V = Vector3

return function(H: any): any
	local Boss = {} :: { [string]: any }
	local ORDER = { "lamp", "pud", "sulk", "damp" }
	local REPORT = { lamp = "lamp", pud = "cocoa", sulk = "late", damp = "damp" }

	function Boss.new(self: any, _: any, env: any)
		self.boss, self.bossLeg, self.bossSaid = nil, nil, nil
		self.trainee = env.trainee -- nil, "driver" or "boss"
		self.helpAt = self.t + 60
		-- on the big trips after 20 he comes only when it is his turn, and then he looks twice
		local big = self.plan.big
		self.again = big == "boss"
		if if self.plan.trip > 20 then self.again else Course.boss(self.plan.trip, self.tune) then
			Boss.plan(self)
		end
	end
	-- a stretch where nothing else happens. A danger that is planned there stays away
	function Boss.plan(self: any)
		local best, most = nil, -1
		for i, l in self.plan.legs do
			if
				i > math.max(1, self.leg + 1)
				and i < #self.plan.legs
				and not l.wave
				and not l.change
				and not l.trouble
			then
				local k = (if l.danger then 0 else 4) + (if self.plan.legs[i - 1].stop.kind == "school" then 1 else 0)
				-- when he comes twice, the first time is early
				k += if self.again then (#self.plan.legs - i) / 2 else 0
				if l.seconds >= 18 and k > most then
					best, most = i, k
				end
			end
		end
		if best then
			self.bossLeg = best
			self.plan.legs[best].danger = nil
			if self.stations then
				self.stations[best] = nil
			end
			if self.nail and self.nail.leg == best then
				self.nail = nil
			end
		end
	end
	function Boss.leg(self: any)
		if self.leg ~= self.bossLeg then
			return
		end
		self.boss = {
			step = "on",
			since = self.t,
			came = self.t,
			at = H.vec(self, 0, -14),
			hold = 0,
			next = 1,
			ticks = 0,
			crosses = 0,
			asks = Stories.asks(self),
		}
		H.tell(self, "boss", { step = "on", at = self.boss.at, trainee = self.boss.asks })
		H.say(self, "boss_on_" .. self.rng:int(1, 3), "boss")
		self.boss.says = if self.boss.asks
			then { { 1.8, "st1_10", "trainee" }, { 5.6, "st1_11", "trainee" } }
			elseif self.trainee == "boss" and self.helper then {
				{ 2, "st1_20", "trainee" },
				{ 11, "st1_21", "trainee" },
				{ 20, "st1_22", "boss" },
			}
			else {}
	end
	-- what is written for Benno and him, one after the other
	local function speaks(self: any, b: any)
		local line = b.says and b.says[1]
		if line and self.t - b.came > line[1] then
			table.remove(b.says, 1)
			H.say(self, line[2], line[3])
		end
	end
	-- what he looks at, and is it in order?
	local function look(self: any, what: string): (boolean, V?)
		if what == "lamp" then
			for n, on in self.lamps do
				if not on then
					return false, self.bus.LAMPS[n]
				end
			end
		elseif what == "pud" then
			if #self.mess > 0 then
				return false, self.mess[1].at
			end
		elseif what == "sulk" then
			for _, r in self.riders do
				if r.mood < 0.35 and not r.alien then
					return false, H.seatAt(self, r.seat)
				end
			end
		elseif what == "damp" and self.rack and #self.rack.damp > 0 then
			return false, self.bus.damp(self.rack.damp[1])
		end
		return true, nil
	end
	local function decided(self: any, how: string, by: number?)
		local b = self.boss
		b.asks, b.who, b.told = false, nil, nil
		self.trainee, self.helper = how, true
		H.tell(self, "trainee", { step = how, by = by })
		local at, driver = self.t - b.came, how == "driver"
		b.says = {
			{ at + 0.2, if driver then "st1_12" else "st1_14", "boss" },
			{ at + 3, if driver then "st1_13" else "st1_15", "trainee" },
		}
	end
	local function ride(self: any, dt: number)
		local b, tune = self.boss, self.tune
		local since = self.t - b.since
		b.at = H.vec(self, 0, -14 + 26 * math.clamp(since / 22, 0, 1))
		if self.t < b.hold then
			b.since += dt -- a hot cocoa: everything waits
			return
		end
		if b.asks then
			if not b.counted and since > 4 then
				b.counted = true
				H.say(self, "boss_count_" .. self.rng:int(1, 3), "boss")
			elseif not b.who and since > 7.5 then
				b.who = self.t + tune.TRAINEE_TIME
				H.tell(self, "boss", { step = "who", seconds = tune.TRAINEE_TIME })
				H.say(self, "boss_trainee_" .. self.rng:int(1, 3), "boss")
			elseif b.told and self.t > b.told then
				decided(self, "boss", b.by)
			elseif b.who and not b.told and self.t > b.who then
				decided(self, "driver", nil)
			end
			return
		end
		-- a kid that is one block of ice: he sees that at once, whatever is on his list
		if not b.iced and since > 3 then
			for _, r in self.riders do
				if r.iced and not r.arms then
					b.iced = true
					b.crosses += 1
					local fine = math.min(self.tune.ICE_FINE, self.coins)
					self.coins -= fine
					H.tell(self, "boss", {
						step = "check",
						what = "ice",
						ok = false,
						at = H.seatAt(self, r.seat),
						to = b.at,
						fine = fine,
					})
					H.say(self, "boss_ice_" .. self.rng:int(1, 3), "boss")
					break
				end
			end
		end
		local what = ORDER[b.next]
		if b.next <= 3 and since > 4 + (b.next - 1) * 5 then
			-- three of the four things, another one left out every time
			what = ORDER[(b.next + self.plan.trip // 5) % 4 + 1]
			if #self.mess >= self.tune.MESS.FILTHY and self.on.mess or b.floor then
				-- the floor comes before everything else. What stood there takes its turn
				local first = ORDER[(1 + self.plan.trip // 5) % 4 + 1]
				what = if b.next == 1 then "pud" elseif what == "pud" then first else what
				b.floor = true
			end
			b.next += 1
			local ok, at = look(self, what)
			b.ticks += if ok then 1 else 0
			b.crosses += if ok then 0 else 1
			if ok then
				self.coins += tune.BOSS_TICK
				H.say(self, "boss_good_" .. self.rng:int(1, 3), "boss")
			else
				b.first = b.first or what
				H.say(self, "boss_" .. what .. "_" .. self.rng:int(1, 3), "boss")
			end
			H.tell(self, "boss", { step = "check", what = what, ok = ok, at = at, to = b.at })
		elseif b.next == 4 and since > 18.5 and self.boxed > 0 then
			b.next, b.rattle = 5, self.t + 4
			H.tell(self, "boss", { step = "rattle" })
			H.say(self, "boss_box_rattle_" .. self.rng:int(1, 3), "boss")
		elseif b.rattle and self.t > b.rattle then
			b.rattle = nil
			local sits = false
			for _, m in self.members do
				sits = sits or (m.at ~= nil and H.flat(m.at, self.bus.LOST_BOX.Position) < 6)
			end
			H.tell(self, "boss", { step = if sits then "lid" else "open" })
			H.say(self, (if sits then "boss_box_sit_" else "boss_box_open_") .. self.rng:int(1, 3), "boss")
		end
	end
	function Boss.step(self: any, dt: number)
		if self.bossLeg == self.leg + 1 and not self.warned and self.phase == "road" and not self.hushed then
			local left = (H.length(self) - self.dist) / math.max(self.speed, 20)
			if left < 15 then
				self.warned = true
				H.tell(self, "boss", { step = "warn" })
				local first = self.plan.trip == self.tune.BOSS_FROM
				H.say(self, "rad_boss_" .. (if first then "first" else tostring(self.rng:int(1, 5))), "radio")
			end
		end
		local b = self.boss
		if b and self.phase == "road" then
			ride(self, dt)
			speaks(self, b)
		elseif b and (self.phase == "stop" or self.phase == "caught") then
			if b.asks then
				decided(self, "driver", nil)
			end
			self.boss = nil
			self.bossSaid = if b.first then (REPORT :: any)[b.first] else "clean"
			if self.again then
				self.again, self.warned = false, nil
				Boss.plan(self)
			end
			H.tell(self, "boss", { step = "off", ticks = b.ticks, crosses = b.crosses })
			H.say(
				self,
				(if b.crosses > b.ticks then "boss_leave_bad_" else "boss_leave_ok_") .. self.rng:int(1, 3),
				"boss"
			)
		end
		-- Benno helps: now and then a mug is full, and nobody has asked
		if self.trainee == "driver" and self.helper and self.phase == "road" and self.t > self.helpAt then
			self.helpAt = self.t + self.tune.TRAINEE_HELPS
			for n, k in self.mugs do
				if k == 0 and not self.filling[n] and not self.gone["mug" .. n] then
					self.mugs[n] = 1
					H.tell(self, "mug", { n = n, full = 1 })
					H.tell(self, "trainee", { step = "helps", n = n })
					if not self.helped then
						self.helped = true -- once a trip is enough
						H.say(self, if self.plan.trip % 2 == 0 then "st1_16" else "st1_19", "trainee")
					end
					break
				end
			end
		end
	end
	function Boss.use(self: any, m: any, kind: string): boolean?
		if kind ~= "boss" and kind ~= "trainee" then
			return nil
		end
		local b = self.boss
		if kind == "boss" and b and m.item == "cocoa" and H.near(self, m, b.at, 7) then
			H.carry(self, m, nil)
			b.hold = self.t + self.tune.BOSS_COCOA
			H.tell(self, "boss", { step = "cocoa", by = m.user, seconds = self.tune.BOSS_COCOA })
			H.say(self, "boss_cocoa_" .. self.rng:int(1, 3), "boss")
			H.credit(self, m.user, "cocoa", 1, "boss")
			if b.asks then
				decided(self, "driver", m.user)
			end
		elseif kind == "trainee" and b and b.asks and b.who and not b.told and not m.item then
			b.told, b.by = self.t + self.tune.TRAINEE_BACK, m.user
			H.tell(self, "trainee", { step = "told", by = m.user, seconds = self.tune.TRAINEE_BACK })
		else
			H.tell(self, "no", { job = kind }, m.user)
		end
		return true
	end
	function Boss.state(self: any, state: any)
		state.trainee = self.trainee
		state.boss = self.boss
			and { step = "on", at = self.boss.at, trainee = self.boss.asks, who = self.boss.who ~= nil }
	end
	function Boss.test(self: any, what: string, value: any): boolean?
		if what == "ride" then
			self.bossLeg = self.leg
			Boss.leg(self)
			return true
		elseif what == "boss" then
			if value == "trainee" then
				self.trainee, self.helper = nil, nil
				self.stories = self.stories or {}
				self.stories.trainee = Stories.VISITS
				self.plan.trip = math.clamp(self.plan.trip, self.tune.TRAINEE_FROM, Stories.LAST - 1)
			end
			Boss.plan(self)
			self.warned = nil
			return true
		end
		return nil
	end
	-- the one at the school belongs to him: Trip is as long as the type checker can take, so it is asked here
	local caller = Caller.piece(H)
	for name, more in caller do
		local own: ((any, ...any) -> any)? = Boss[name]
		Boss[name] = if own
			then function(self: any, ...: any): any
				local back = own(self, ...)
				if back ~= nil then
					return back
				end
				return more(self, ...)
			end
			else more
	end
	return Boss
end
