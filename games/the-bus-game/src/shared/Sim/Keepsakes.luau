--!strict
--[[ Keepsakes: the bus remembers. Now and then a kid you brought home leaves something small at its door: a drawing, a sticker,
a knitted cushion, a plant, a paper star, a scarf. It is yours from that moment on, whatever becomes of the trip, and hangs in the
bus from the next trip on. Nobody can buy one, and no day or clock has to do with it. The places are BusPlan.KEEPS.

Saved in the profile as a list of short words, the oldest first, never more than there are places:
  "7:sticker:kid_12:3" = place, what, who made it, look (1 to LOOKS)
  "2:drawing:kid_12:3:b120002410" = the same, and what the kid drew on a trip (Sim/Picture)
No Roblox globals. Keepsakes.piece(H) is the part of it that Sim/Trip plays: who gives something, and the goodbye at the door. ]]
local Picture = require("./Picture")
local Rng = require("./Rng")
local Town = require("../Town")

local Keepsakes = {}
export type Keep = { place: number, what: string, kid: string, look: number, art: string? }

-- how many places each kind of thing has, in the order of BusPlan.KEEPS
Keepsakes.PLACES = {
	{ "drawing", 6 },
	{ "sticker", 6 },
	{ "star", 4 },
	{ "cushion", 3 },
	{ "plant", 3 },
	{ "scarf", 2 },
} :: { { any } }
Keepsakes.LOOKS = 9
local AT: { string } = {} -- place -> what belongs there
for _, q in Keepsakes.PLACES do
	for _ = 1, q[2] :: number do
		table.insert(AT, q[1] :: string)
	end
end
Keepsakes.AT = AT
Keepsakes.MOST = #AT

-- what each kind of animal likes to give, the dearest first. After some trips one knows it
Keepsakes.LIKES = {
	hedgehog = { "cushion", "drawing", "star", "sticker" },
	hare = { "scarf", "drawing", "sticker", "plant" },
	fox = { "star", "sticker", "drawing", "cushion" },
	duckling = { "sticker", "plant", "drawing", "star" },
	mouse = { "cushion", "star", "drawing", "sticker" },
	owl = { "star", "drawing", "plant", "sticker" },
	cat = { "scarf", "sticker", "drawing", "cushion" },
	frog = { "plant", "drawing", "sticker", "star" },
	cow = { "plant", "scarf", "drawing", "cushion" },
	goldfish = { "drawing", "sticker", "star", "plant" },
	pufferfish = { "cushion", "drawing", "sticker", "star" },
	seahorse = { "star", "scarf", "drawing", "sticker" },
	shark = { "sticker", "star", "drawing", "scarf" },
} :: { [string]: { string } }
local ANY = { "drawing", "sticker", "star", "plant" }

function Keepsakes.pack(k: Keep): string
	return string.format("%d:%s:%s:%d", k.place, k.what, k.kid, k.look) .. (if k.art then ":" .. k.art else "")
end
-- nil for whatever is not one: an old name, a kid nobody knows, a place that belongs to something else
function Keepsakes.unpack(raw: any): Keep?
	if type(raw) ~= "string" or #raw > 40 then
		return nil
	end
	local place, what, kid, look, art = string.match(raw, "^(%d%d?):(%l+):(kid_%d%d):(%d):?(%w*)$")
	local n, l = tonumber(place), tonumber(look)
	if not n or not l or not what or not kid or AT[n] ~= what or not Town.KIDS[kid] or l < 1 or l > Keepsakes.LOOKS then
		return nil
	end
	-- a picture that can not be read any more is still a drawing by this kid
	local own = if what == "drawing" and Picture.read(art) then art else nil
	return { place = n, what = what, kid = kid, look = l, art = own }
end
-- a saved list: only what is one, each place once, never more than there are places
function Keepsakes.read(raw: any): { string }
	local out: { string } = {}
	local used: { [number]: boolean } = {}
	if type(raw) == "table" then
		for i = 1, math.min(#raw, 200) do
			local k = Keepsakes.unpack(raw[i])
			if k and not used[k.place] then
				used[k.place] = true
				table.insert(out, Keepsakes.pack(k))
			end
		end
	end
	return out
end

-- One more. It goes to a free place of its kind; when all of them are taken, the oldest of its kind makes room
function Keepsakes.add(list: { string }, what: string, kid: string, look: number): Keep?
	if not Town.KIDS[kid] or not table.find(AT, what) then
		return nil
	end
	local used: { [number]: boolean } = {}
	local oldest: number? = nil
	for i, raw in list do
		local k = Keepsakes.unpack(raw)
		if k then
			used[k.place] = true
			if k.what == what and not oldest then
				oldest = i
			end
		end
	end
	local place: number? = nil
	for n, kind in AT do
		if kind == what and not used[n] then
			place = n
			break
		end
	end
	if not place then
		local old = oldest and Keepsakes.unpack(list[oldest])
		if not old or not oldest then
			return nil
		end
		place = old.place
		table.remove(list, oldest)
	end
	local k: Keep = {
		place = place :: number,
		what = what,
		kid = kid,
		look = math.clamp(math.floor(look), 1, Keepsakes.LOOKS),
	}
	table.insert(list, Keepsakes.pack(k))
	return k
end

-- A picture somebody hangs up with their own paws: in this very place, whatever hung there
function Keepsakes.hang(list: { string }, place: number, kid: string, look: number, art: string): boolean
	if AT[place] ~= "drawing" or not Town.KIDS[kid] or not Picture.read(art) then
		return false
	end
	for i = #list, 1, -1 do
		local k = Keepsakes.unpack(list[i])
		if k and k.place == place then
			table.remove(list, i)
		end
	end
	table.insert(list, Keepsakes.pack({ place = place, what = "drawing", kid = kid, look = look, art = art }))
	return true
end
-- Where a picture may go: the free places. When there is none left, only that of the oldest one
function Keepsakes.walls(list: { string }): { number }
	local used: { [number]: boolean } = {}
	local oldest: number? = nil
	for _, raw in list do
		local k = Keepsakes.unpack(raw)
		if k and k.what == "drawing" then
			used[k.place] = true
			oldest = oldest or k.place
		end
	end
	local out = {}
	for n, kind in AT do
		if kind == "drawing" and not used[n] then
			table.insert(out, n)
		end
	end
	if #out == 0 and oldest then
		table.insert(out, oldest)
	end
	return out
end

-- Whose things are seen when friends play together: the same rule as for the parts of the bus. Everybody's count, and where two
-- have something in the same place, it is the one of whoever was on board first
function Keepsakes.shown(lists: { { string } }): { string }
	local used: { [number]: boolean } = {}
	local out: { string } = {}
	for _, list in lists do
		for _, raw in list do
			local k = Keepsakes.unpack(raw)
			if k and not used[k.place] then
				used[k.place] = true
				table.insert(out, raw)
			end
		end
	end
	return out
end

-- What this kid makes: something it likes, best something there is still room for on this bus
function Keepsakes.choose(kid: string, list: { string }, rng: any): (string, number)
	local kind = (Town.KIDS[kid] or { kind = "" }).kind
	local likes = Keepsakes.LIKES[kind] or ANY
	local full: { [string]: number } = {}
	for _, raw in list do
		local k = Keepsakes.unpack(raw)
		if k then
			full[k.what] = (full[k.what] or 0) + 1
		end
	end
	local room: { [string]: boolean } = {}
	for _, q in Keepsakes.PLACES do
		room[q[1]] = (full[q[1]] or 0) < q[2]
	end
	local pick: string? = nil
	for _, what in likes do
		-- the dearest most often, but not every time
		if room[what] and (not pick or rng:chance(0.35)) then
			pick = what
		end
	end
	return pick or rng:pick(likes), rng:int(1, Keepsakes.LOOKS)
end

-- Does somebody leave something on this trip? "sure" for whoever has nothing yet and has been on a trip before
function Keepsakes.due(have: number, trips: number, tune: any, rng: any): boolean
	local roll = rng:next()
	if have == 0 then
		return trips >= 1 or roll < tune.KEEP_FIRST
	end
	return roll < tune.KEEP
end

-- ---------------------------------------------------------------- at the door. env.keep = { due, have: { string } }
function Keepsakes.piece(H: any): any
	local Piece = {}

	function Piece.new(self: any, _: any, env: any)
		self.keepDue = env.keep ~= nil and env.keep.due == true
		self.keepHave = if env.keep then env.keep.have else {}
		self.keepRng = Rng.new(self.plan.seed * 73 + self.plan.trip * 911)
	end
	-- who brought it: the one who has its hand, else whoever is nearest to the door
	local function by(self: any, r: any): number?
		if r.arms and self.members[r.arms] then
			return r.arms
		end
		local best, far = nil, math.huge
		for _, u in self.order do
			local m = self.members[u]
			if m.at and not m.late and not m.curled then
				local d = H.flat(m.at, self.bus.IN)
				if d < far then
					best, far = u, d
				end
			end
		end
		return best
	end
	-- kids who may still come to a door on this trip, this one too: all of them have the same chance
	local function left(self: any): number
		local n = 0
		for _, r in self.riders do
			n += if r.alien or r.rider.costume then 0 else 1
		end
		for i = self.leg + 1, #self.plan.legs do
			local l = self.plan.legs[i]
			for _, w in l.stop.waiting do
				n += if H.byId(self, w.rider.id) then 0 else 1
			end
			for _, k in if l.wave then l.wave.kids else {} do
				n += if H.byId(self, k.wait.rider.id) then 0 else 1
			end
		end
		return math.max(n, 1)
	end
	function Piece.homeward(self: any, r: any, _: string)
		local gift = nil
		-- a kid that has its own picture for whoever opens the door has its paws full
		if self.keepDue and not r.picture and not r.rider.costume and r.mood >= self.tune.KEEP_MOOD then
			if self.keepSure == r.rider.id or self.keepRng:chance(1 / left(self)) then
				local what, look = Keepsakes.choose(r.rider.kid, self.keepHave, self.keepRng)
				gift = { what = what, look = look }
				self.keepDue = false
			end
		end
		H.tell(self, "bye", { id = r.rider.id, kid = r.rider.kid, by = by(self, r), gift = gift, picture = r.picture })
	end
	function Piece.test(self: any, what: string): boolean?
		if what ~= "goodbye" then
			return nil
		end
		-- the next front door, a few seconds away, and somebody who lives there has something in its paw
		if self.phase ~= "road" then
			return true
		end
		for i = math.max(self.leg, 1), #self.plan.legs - 1 do
			local stop = self.plan.legs[i].stop
			if stop.kind == "home" or stop.kind == "lantern" then
				for _, r in H.list(self) do
					if not r.alien and not r.rider.costume and not r.frozen and not r.arms then
						if i ~= self.leg then
							H.legStart(self, i)
						end
						r.rider.home = stop.home or "lantern"
						r.mood, self.keepDue = 1, true
						self.keepSure = r.rider.id
						self.troubleDone, self.dangerDone, self.waveNext = true, true, 99
						self.dist = math.max(self.dist, H.length(self) - 330)
						return true
					end
				end
			end
		end
		return true
	end
	return Piece
end

return Keepsakes
