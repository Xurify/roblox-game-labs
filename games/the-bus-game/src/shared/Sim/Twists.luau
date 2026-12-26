--!strict
--[[ Twists: from trip 21 on every trip has one, from trip 30 on two (docs/story.md). This file knows which ones there are, picks
them, and changes the plan of the trip where a twist needs other kids at the stops. What happens while you drive is in Twist.
The same seed picks the same twist on every machine. Whoever calls gives Rng.
A quiet trip has none, and a big one has one less: it has something of its own (Course).

  Twists.pick(Rng, seed, trip) -> { id }          {} before trip 21
  Twists.read(text) -> { id }?                    "cake" or "cake+dark" from the tester panel. "" = none, nil = no such twist
  Twists.apply(plan, secret, order, { Rng, seats, off? })      the last line of Plan.make ]]
local Course = require("./Course")

local Twists = {}

Twists.FROM = 21 -- trip
Twists.TWO_FROM = 30

export type Twist = { id: string, line: string }
-- line = what Marge says when the gate opens. The order is the order in the tester panel, never change it: seeds count on it
Twists.LIST = {
	{ id = "hedgehogs", line = "rad_tw_01" }, -- every kid is a hedgehog. A bump or a hard brake and two roll up
	{ id = "cake", line = "rad_tw_02" }, -- three layers for the party at Lantern House. It leans when you steer
	{ id = "dark", line = "rad_tw_03" }, -- the power is out: every lamp you light burns for a while only
	{ id = "asleep", line = "rad_tw_04" }, -- they fall asleep in their seats. A bump wakes them, at home somebody walks them to the door
	{ id = "class", line = "rad_tw_05" }, -- real twins. They always want the same thing at the same moment
	{ id = "bags", line = "rad_tw_06" }, -- every kid has another one's bag on its lap
	{ id = "fakes", line = "rad_tw_08" }, -- three fake cards at one door, three kids under one tree
	{ id = "fog", line = "rad_tw_09" }, -- the mirror mists up. Wipe it, or leave a window open
	{ id = "wind", line = "rad_tw_10" }, -- gusts push the bus aside and throw windows open
} :: { Twist }

-- two that would ask for the same pair of paws at the same time, or take each other's kids away
local APART = {
	{ "asleep", "hedgehogs" },
	{ "asleep", "class" },
	{ "asleep", "bags" },
	{ "class", "fakes" },
	{ "dark", "fog" },
	{ "cake", "wind" },
}
function Twists.together(a: string, b: string): boolean
	if a == b then
		return false
	end
	for _, p in APART do
		if p[1] == a and p[2] == b or p[1] == b and p[2] == a then
			return false
		end
	end
	return true
end

function Twists.find(id: string?): Twist?
	for _, t in Twists.LIST do
		if t.id == id then
			return t
		end
	end
	return nil
end

function Twists.many(trip: number): number
	if trip < Twists.FROM or Course.quiet(trip) then
		return 0
	end
	return (if trip >= Twists.TWO_FROM then 2 else 1) - (if Course.big(trip) then 1 else 0)
end
-- A shuffled deck: nobody sees a twist again before all the others have been there, and never the same one twice in a row
local function deck(Rng: any, seed: number, round: number): { string }
	local ids = {}
	for i, t in Twists.LIST do
		ids[i] = t.id
	end
	return Rng.new(seed * 193 + round * 7907):shuffle(ids)
end
-- the how manieth trip with a twist this is: the quiet ones do not use up a card
local function nth(trip: number): number
	local n = 0
	for i = Twists.FROM, trip - 1 do
		n += if Twists.many(i) > 0 then 1 else 0
	end
	return n
end
local function main(Rng: any, seed: number, trip: number): string
	local n = #Twists.LIST
	local at = nth(trip)
	local ids = deck(Rng, seed, at // n)
	if at >= n then
		-- only the first card can repeat the last one of the deck before. That one was dealt after the same swap
		local before = deck(Rng, seed, at // n - 1)
		if before[n] == ids[1] then
			ids[1], ids[2] = ids[2], ids[1]
		end
	end
	return ids[at % n + 1]
end
function Twists.pick(Rng: any, seed: number, trip: number): { string }
	local many = Twists.many(trip)
	if many == 0 then
		return {}
	end
	local one = main(Rng, seed, trip)
	if many == 1 then
		return { one }
	end
	-- the second one goes with the first and was not the first of the trip before, nor will it be of the next one
	local function beside(step: number): string?
		local i = trip + step
		while i > Twists.FROM and Twists.many(i) == 0 do
			i += step
		end
		return if Twists.many(i) > 0 then main(Rng, seed, i) else nil
	end
	local last, next_ = beside(-1), beside(1)
	local can = {}
	for _, t in Twists.LIST do
		if Twists.together(one, t.id) and t.id ~= last and t.id ~= next_ then
			table.insert(can, t.id)
		end
	end
	return { one, Rng.new(seed * 389 + trip * 6101):pick(can) }
end

function Twists.read(text: string): { string }?
	local ids = {}
	for id in string.gmatch(text, "%a+") do
		if not Twists.find(id) or #ids >= 2 or ids[1] and not Twists.together(ids[1], id) then
			return nil
		end
		table.insert(ids, id)
	end
	return ids
end

-- ---------------------------------------------------------------- the plan
local function everybody(plan: any, tell: (any) -> ())
	for _, l in plan.legs do
		for _, w in l.stop.waiting do
			tell(w)
		end
		for _, k in if l.wave then l.wave.kids else {} do
			tell(k.wait)
		end
	end
end
local function find(plan: any, kind: string): (number, any)
	for i, l in plan.legs do
		if l.stop.kind == kind then
			return i, l.stop
		end
	end
	return 0, nil
end
local function fresh(plan: any): () -> number
	local top = 0
	everybody(plan, function(w)
		top = math.max(top, w.rider.id)
	end)
	return function()
		top += 1
		return top
	end
end

-- two more fakes in the line. Their cards belong to two kids who should stand there, and now wait under the tree with the third
local function fakes(plan: any, secret: any, rng: any)
	local leg, school = find(plan, "school")
	local _, rescue = find(plan, "rescue")
	if not school or not rescue then
		return
	end
	local copied: { [string]: number } = {} -- a fake has the name of whom it copies: those two stay
	everybody(plan, function(w)
		copied[w.rider.kid] = (copied[w.rider.kid] or 0) + 1
	end)
	local id = fresh(plan)
	local can = {}
	for i, w in school.waiting do
		if i > 1 and not w.rider.costume and not w.card.alive and copied[w.rider.kid] == 1 then
			table.insert(can, w)
		end
	end
	rng:shuffle(can)
	for i = 1, math.min(2, #can - 2) do
		local w, mask = can[i], can[#can + 1 - i]
		if w == mask then
			break
		end
		local new = id()
		school.waiting[table.find(school.waiting, w) :: number] = {
			rider = {
				id = new,
				kid = mask.rider.kid,
				kind = mask.rider.kind,
				look = mask.rider.look,
				home = mask.rider.home,
			},
			card = { id = new, kid = w.rider.kid, alive = 3 },
		}
		table.insert(rescue.waiting, { rider = w.rider, card = { id = w.rider.id, kid = w.rider.kid } })
		table.insert(secret.aliens, {
			rider = new,
			leg = leg,
			real = w.rider.kid,
			turns = if i == 1 then { "thing", "copy" } else { "copy", "thing" },
		})
	end
end

-- half as many different kids, and each of them twice
local function class(plan: any, rng: any, seats: number)
	local _, school = find(plan, "school")
	local _, shelter = find(plan, "shelter")
	if not school then
		return
	end
	local id = fresh(plan)
	local first, rest, other = {} :: { any }, {} :: { any }, {} :: { any }
	local homes: { [string]: boolean } = {}
	for _, w in school.waiting do
		if w.rider.costume or w.card.kid ~= w.rider.kid then
			table.insert(other, w)
		elseif homes[w.rider.home] then
			table.insert(rest, w)
		else
			-- one from every house first, so that no family waits for nobody
			homes[w.rider.home] = true
			table.insert(first, w)
		end
	end
	table.move(rest, 1, #rest, #first + 1, first)
	-- one seat for the kid under the tree, three for the storm
	local room = seats - 4 - #other - (if shelter then #shelter.waiting else 0)
	local line = {}
	for i = 1, math.min(#first, math.max(2, room // 2)) do
		local w = first[i]
		local r = table.clone(w.rider)
		r.id = id()
		table.insert(line, w)
		table.insert(line, { rider = r, card = { id = r.id, kid = r.kid } })
	end
	for _, w in other do
		table.insert(line, rng:int(2, #line + 1), w)
	end
	school.waiting = line
end

-- a seat for everybody at any time. Whoever is too many stays at home today: first kids from the storm, never a fake
local function fit(plan: any, seats: number)
	local on: { [number]: any } = {}
	local function room(more: number): number
		local n = 0
		for _ in on do
			n += 1
		end
		return seats - n - more
	end
	for _, l in plan.legs do
		local wave = l.wave
		if wave then
			for i = #wave.kids, 1, -1 do
				local w = wave.kids[i].wait
				if room(#wave.kids) >= 0 then
					break
				end
				-- a copy of somebody has the same name as somebody on board
				local double = false
				for _, r in on do
					double = double or r.kid == w.rider.kid
				end
				if not double then
					table.remove(wave.kids, i)
				end
			end
			for _, k in wave.kids do
				on[k.wait.rider.id] = k.wait.rider
			end
		end
		local list = l.stop.waiting
		while #list > 1 and l.stop.kind == "rescue" and room(#list) < 0 do
			table.remove(list)
		end
		for _, w in list do
			on[w.rider.id] = w.rider
		end
		for id, r in on do
			if l.stop.kind == "lantern" or l.stop.kind == "home" and r.home == l.stop.home then
				on[id] = nil
			end
		end
	end
end

Twists.fit = fit
-- the board at the depot: this trip and the four after it, as they will be on this run
function Twists.ahead(Rng: any, seed: number, trip: number): { Course.Sign }
	local list = {}
	for i = trip, trip + 4 do
		table.insert(list, Course.sign(i, Twists.pick(Rng, seed, i)))
	end
	return list
end

function Twists.apply(plan: any, secret: any, o: any, with: { Rng: any, seats: number, off: boolean? }): (any, any)
	if with.off then
		return plan, secret
	end
	local forced = if o.twist then Twists.read(o.twist) else nil
	local ids: { string } = forced or Twists.pick(with.Rng, o.seed, o.trip)
	if not forced and plan.big == "nine" then
		-- its kids already take every seat there is
		local calm: { string } = {}
		for _, id in ids do
			if id ~= "fakes" and id ~= "class" then
				table.insert(calm, id)
			end
		end
		ids = calm
	end
	local rng = with.Rng.new(o.seed * 61 + o.trip * 4099)
	if #ids == 0 then
		return plan, secret
	end
	plan.twists = ids
	if table.find(ids, "fakes") then
		fakes(plan, secret, rng)
	end
	if table.find(ids, "class") then
		class(plan, rng, with.seats)
	end
	if table.find(ids, "hedgehogs") then
		plan.all = "hedgehog"
		everybody(plan, function(w)
			w.rider.kind = "hedgehog"
		end)
	end
	if table.find(ids, "fakes") or table.find(ids, "class") then
		fit(plan, with.seats)
	end
	return plan, secret
end

return Twists
