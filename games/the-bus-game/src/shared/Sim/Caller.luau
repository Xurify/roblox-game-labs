--!strict
--[[ Caller: somebody in the coat of Arthur Cole stands at the school and asks for something (docs/people.md, "The false boss"). Once in a
run it is not him: then what he asks for makes no sense, and one thing about him is always wrong, something the crew has seen before.
On another trip it is him, so that nobody can press the same button every time.
  yes, to the false one   the floor gets wet or a lamp goes out, and a little time is lost
  no, to the false one    it is embarrassed and goes, and the real one says thanks with some coins
  yes, to the real one    a check, as on his own trips
  no, to the real one     he is offended. It costs nothing
Whoever does nothing misses nothing. A part of the piece Sim/Boss: H is what Trip lends it. It never uses the dice of the trip.
  Caller.who(seed, trip, had, tune) -> "false" | "real" | nil     had = { ["false"] = true? , real = true? } in this run ]]
local Rng = require("./Rng")
local Stories = require("./Stories") :: any

local Caller = {}
Caller.LOOKS = { "badge", "boots", "curl" } -- a drawn bus on tape, two rubber boots, a green curl on its head
Caller.ASKS = { "floor", "lamp" }
Caller.CHANCE = 0.6
-- the trips that bring something new of their own (tests/news.spec), and the big ones, have enough to look at
local BUSY: { [number]: boolean } = { [14] = true, [16] = true, [18] = true, [19] = true, [22] = true }

function Caller.free(trip: number, tune: any): boolean
	return trip >= tune.CALLER_FROM and trip % 5 ~= 0 and not BUSY[trip]
end
function Caller.who(seed: number, trip: number, had: { [string]: boolean }, tune: any): string?
	local both = had["false"] == true and had.real == true
	if both or not Caller.free(trip, tune) then
		return nil
	end
	local dice = Rng.new(seed * 41 + trip * 389)
	if not dice:chance(Caller.CHANCE) then
		return nil
	end
	local first = if seed % 2 == 0 then "false" else "real"
	return if had[first] then (if first == "real" then "false" else "real") else first
end

function Caller.piece(H: any): any
	local Piece = {}
	local function told(self: any, step: string, more: any?)
		local d = more or {}
		d.step = step
		H.tell(self, "caller", d)
	end
	local function plan(self: any, who: string)
		local dice = Rng.new(self.plan.seed * 59 + self.plan.trip * 233)
		local leg = Stories.place(self, "school", true)
		-- a stop where somebody of a story stands, or the boss himself is on board, is taken
		local taken = self.tale and self.tale.leg == leg or self.bossLeg == leg
		self.caller = if leg and not taken
			then {
				who = who,
				leg = leg,
				look = if who == "real" then 1 else dice:int(2, #Caller.LOOKS + 1),
				asks = Caller.ASKS[dice:int(1, #Caller.ASKS)],
			}
			else nil
	end
	function Piece.new(self: any, _: any, env: any)
		self.caller = nil
		self.callerWho = if self.on.caller ~= false then env.caller else nil
	end
	-- the stories take their stop after this piece was made, so it looks for its own when it is first asked
	local function find(self: any): any
		if self.callerWho then
			local who = self.callerWho
			self.callerWho = nil
			plan(self, who)
		end
		return self.caller
	end
	local function says(c: any): { { any } }
		if c.who == "real" then
			return { { 0.8, "boss_on_2" } }
		end
		return { { 0.8, "boss_false_1" }, { 3.6, if c.asks == "floor" then "boss_false_3" else "boss_false_2" } }
	end
	-- what the false one gets when somebody does what it says
	local function obeyed(self: any, c: any)
		if c.asks == "floor" then
			H.pieces(self, "lay", "water", H.vec(self, 0, -8))
		else
			self:loseLamp("hand")
		end
		H.setLead(self, -self.tune.CALLER_COST, "caller")
	end
	function Piece.step(self: any, _: number)
		local c = find(self)
		if not c then
			return
		elseif not c.at then
			local here = self.phase == "stop" and self.leg == c.leg and not self.story
			if here and self.t - self.since > 1.6 then
				c.at, c.line = self.t, 1
				told(self, "on", { look = c.look })
			end
			return
		end
		local t = self.t - c.at
		if self.phase ~= "stop" and not c.off then
			c.off, c.open = true, false
			told(self, "off")
		end
		local line = if c.off or c.how then nil else says(c)[c.line]
		if line and t >= line[1] then
			c.line += 1
			H.say(self, line[2], "caller")
			if not says(c)[c.line] then
				c.open = true
				told(self, "ask")
			end
		end
		-- what is said about it, a moment later
		local reply = c.reply
		if reply and self.t >= reply[1] and self.t >= self.speech then
			c.reply = nil
			H.say(self, reply[2], reply[3])
			if reply[4] then
				self.coins += reply[4]
			end
		end
	end
	function Piece.use(self: any, m: any, kind: string, _: number?, answer: string): boolean?
		if kind ~= "caller" then
			return nil
		end
		local c = self.caller
		local ok = c
			and c.open
			and (answer == "yes" or answer == "no")
			and H.near(self, m, Stories.spots(self.bus).door, 8)
		if not ok then
			H.tell(self, "no", { job = "caller:" .. tostring(answer) }, m.user)
			return true
		end
		local real, yes, tune = c.who == "real", answer == "yes", self.tune
		c.open, c.how, m.did = false, answer, self.t
		told(self, "did", { how = answer, real = real, by = m.user })
		if real and yes then
			self.coins += tune.BOSS_TICK
			H.say(self, "boss_leave_ok_3", "caller")
		elseif real then
			H.say(self, "boss_real_3", "caller")
		elseif yes then
			obeyed(self, c)
			H.say(self, "boss_false_6", "caller")
			c.reply = { self.t + 5, "boss_real_1", "boss" }
		else
			H.say(self, if c.look == 4 then "a_cat_06" else "a_cat_07", "caller")
			c.reply = { self.t + 5, "boss_real_2", "boss", tune.CALLER_THANKS }
			H.credit(self, m.user, "catcher", 1, "caller")
		end
		return true
	end
	function Piece.state(self: any, state: any)
		local c = find(self)
		state.caller = c and c.at and not c.off and { look = c.look, ask = c.open == true, how = c.how } or nil
		state.callerLook = c and c.look or nil -- so that it can be carved beforehand
	end
	-- the tester panel: at the next school stop, or right here when the bus stands at one
	function Piece.test(self: any, what: string, value: any): boolean?
		if what ~= "caller" then
			return nil
		end
		local who, look = string.match(tostring(value), "^(%a+):?(%d*)$")
		self.callerWho = nil
		self.tale = nil
		plan(self, if who == "real" then "real" else "false")
		local c = self.caller
		if c then
			c.look = if c.who == "real" then 1 else tonumber(look) or c.look
			H.legStart(self, c.leg)
			self.troubleDone, self.dangerDone = true, true
			self.dist = H.length(self)
		end
		return true
	end
	return Piece
end

return Caller
