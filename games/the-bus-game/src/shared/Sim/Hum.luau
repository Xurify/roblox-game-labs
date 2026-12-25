--!strict
--[[ Hum: a happy bus. When nobody on board has needed anything for a while, the kids begin one after the other to hum the same
small tune. It stops as soon as one of them needs something, for a danger, for a word on the radio and for the song of the crew.
Nothing is counted and no mood gets better by it. The server says when, who and which variation, so that everybody hears the
same bus; the notes are here, and Cosy/Hum on the screen plays them. A fake comes in a little late or a little beside the note.
A piece of Sim/Trip: H is what Trip lends it. ]]
local Rng = require("./Rng")

-- { half tones over the lowest note, beats }. No number: a rest
type Note = { any }
local A: { Note } = { { 7, 1 }, { 4, 1 }, { 0, 2 }, { 2, 1 }, { 4, 1 }, { 7, 2 } }
local B: { Note } = { { 9, 1 }, { 7, 1 }, { 4, 2 }, { 2, 1 }, { 4, 1 }, { 2, 2 } }
local C: { Note } = { { 7, 1 }, { 9, 1 }, { 7, 2 }, { 4, 1 }, { 2, 1 }, { 0, 2 } }
local D: { Note } = { { 4, 1.5 }, { 2, 0.5 }, { 4, 2 }, { 7, 1.5 }, { 4, 0.5 }, { 2, 2 } }

local Hum = {}
Hum.BEAT = 0.62 -- seconds
Hum.ENTER = 4 -- beats from one kid to the next that joins in
Hum.TUNES = { { A, B, A, C }, { D, B, D, C }, { A, C, B, C }, { D, C } }

export type Played = { at: number, long: number, half: number }
-- a variation as notes: seconds from its beginning, seconds long, half tones
function Hum.notes(tune: number): ({ Played }, number)
	local list: { Played } = {}
	local at = 0
	for _, phrase in Hum.TUNES[tune] or Hum.TUNES[1] do
		for _, n in phrase do
			local long = (n[2] :: number) * Hum.BEAT
			table.insert(list, { at = at, long = long, half = n[1] :: number })
			at += long
		end
	end
	return list, at
end

function Hum.piece(H: any): any
	local Piece = {}

	function Piece.new(self: any)
		self.hum, self.humSince = nil, self.t
		self.humAt = self.t + self.tune.HUM_FIRST
		self.humLast, self.humEnd, self.humMost = 0, -99, self.tune.HUM_MOST
		self.humRng = Rng.new(self.plan.seed * 59 + self.plan.trip * 3571)
		self.stats.hums, self.stats.humTime = 0, 0
	end

	-- does somebody on board need something?
	local function content(self: any): boolean
		for _, r in self.riders do
			if
				r.want and r.want ~= "asleep"
				or r.frozen
				or r.iced
				or r.packed
				or r.gripes and #r.gripes > 0
				or r.mood < self.tune.HUM_MOOD
			then
				return false
			end
		end
		return true
	end
	-- may there be music now?
	local function free(self: any): boolean
		if
			self.phase ~= "road"
			or self.danger
			or self.waving
			or self.pullTo
			or self.boss
			or self.broken
			or self.lead < self.tune.HUM_LEAD
			or self.t - (self.saidAt or -99) < self.tune.HUM_SAID
			or H.chase(self)
		then
			return false
		end
		for _, m in self.members do
			if m.curled then
				return false
			end
		end
		for key in self.holds do
			if key == "sing" then
				return false
			end
		end
		return true
	end
	Piece.content, Piece.free = content, free

	local function singers(self: any): { any }
		return H.list(self, function(r: any)
			return not r.want and not r.up and not r.arms and not r.loo and self.t > r.busy
		end)
	end
	local function begin(self: any, list: { any })
		local rng = self.humRng
		rng:shuffle(list)
		local n = rng:int(1, #Hum.TUNES - 1)
		if n >= self.humLast and self.humLast > 0 then
			n += 1 -- never the same one twice running
		end
		self.humLast = n
		local _, long = Hum.notes(n)
		-- however many they are, all of them are in before half of the tune is over
		local steps = math.max(1, math.floor(long / Hum.BEAT / 2 / Hum.ENTER))
		local each = math.ceil(#list / steps)
		local who = {}
		for i, r in list do
			local late, off = rng:next() * 0.03, (rng:next() - 0.5) * 0.16
			if r.alien then
				-- late, or beside the note. Never both: it is a small sign, and not the only one
				if rng:chance(0.5) then
					late = 0.17 + rng:next() * 0.12
				else
					off = (if rng:chance(0.5) then 1 else -1) * (0.7 + rng:next() * 0.4)
				end
			end
			table.insert(who, { id = r.rider.id, beat = (i - 1) // each * Hum.ENTER, late = late, off = off })
		end
		self.stats.hums += 1
		self.hum = { tune = n, at = self.t + 0.5, who = who, till = self.t + 0.5 + long }
		H.tell(self, "hum", { on = true, tune = n, at = self.hum.at, who = who })
	end
	local function stop(self: any)
		local q = self.hum
		if not q then
			return
		end
		self.stats.humTime += self.t - q.at
		self.hum = nil
		self.humSince, self.humEnd = self.t, self.t
		self.humAt = self.t + self.tune.HUM_PAUSE * (0.8 + self.humRng:next() * 0.4)
		H.tell(self, "hum", { on = false, done = self.t >= q.till })
	end
	Piece.stop = stop

	function Piece.step(self: any)
		local ok = free(self) and content(self)
		if self.hum then
			if not ok or self.t > self.hum.till then
				stop(self)
			end
			return
		end
		if not ok then
			self.humSince = self.t
			return
		end
		-- on a clean bus it begins sooner
		local clean = self.on.mess and self.plan.trip >= self.tune.MESS.FROM and #self.mess < self.tune.MESS.MESSY
		local after = if clean then self.tune.MESS.HUM_AFTER else self.tune.HUM_AFTER
		local soon = if self.lull then math.min(self.humAt, self.humEnd + self.tune.HUM_LULL) else self.humAt
		if self.t < soon or self.t - self.humSince < after or self.stats.hums >= self.humMost then
			return
		end
		local list = singers(self)
		if #list >= self.tune.HUM_LEAST then
			begin(self, list)
		end
	end
	function Piece.leg(self: any)
		stop(self)
	end
	function Piece.state(self: any, state: any)
		local q = self.hum
		state.hum = q and { on = true, tune = q.tune, at = q.at, who = q.who }
	end
	function Piece.test(self: any, what: string): boolean?
		if what ~= "hum" then
			return nil
		end
		-- everybody is content at once, and nobody asks for anything for a while
		for _, r in self.riders do
			if r.want then
				H.want(self, r, nil)
			end
			r.gripes, r.mood = nil, math.max(r.mood, 0.8)
		end
		self.wantAt = math.max(self.wantAt, self.t + 30)
		self.humAt, self.humSince, self.saidAt = 0, self.t - 99, nil
		self.humMost = self.stats.hums + 1
		return true
	end
	return Piece
end

return Hum
