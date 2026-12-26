--!strict
--[[ Cast: who rides today, when a story needs somebody. A finished plan keeps its roads, its stops, its fakes and how many kids get on
and off where; only the names change: one house of the trip becomes the house of this family, and the kids who get off there become
its kids. So a trip with a story is as long and as hard as the same trip without it. No Roblox globals.
  Cast.find(plan, aliens, parts, score) -> cast?   parts = { { home, kids } }. The kids are real on this trip: boarded before the storm,
                                                   no fake looks like them. score(legs, takes) -> number?: legs[i] is where parts[i] gets off,
                                                   nil = not like this. The best one wins
                                                   visit = they may also sleep over at a friend's house today
  Cast.put(plan, aliens, cast)                     does it ]]
local Plan = require("./Plan")
local Town = require("../Town")
local Tune = require("./Tune")

local Cast = {}
export type Part = { home: string, kids: { string }, visit: boolean? }
export type Take = { house: string, home: string, leg: number, names: { [string]: string }, visits: boolean? }
export type Cast = { Take }

local LANTERN = "lantern"

function Cast.each(plan: any, fn: (w: any, leg: number, line: boolean) -> ())
	for i, l in plan.legs do
		for _, w in l.stop.waiting do
			fn(w, i, l.stop.kind == "school" or l.stop.kind == "shelter")
		end
		for _, k in if l.wave then l.wave.kids else {} do
			fn(k.wait, i, false)
		end
	end
end

-- May this family live at this stop? The Kyutis live in the lake: at the dock while the town is dry or the bus is a boat, at their
-- front door when it dives
local function fits(plan: any, home: string, stop: any): boolean
	if home == LANTERN then
		return stop.kind == LANTERN
	elseif stop.kind ~= "home" then
		return false
	elseif Town.HOMES[home].wet then
		return if plan.trip < Tune.FISH_FROM then true else Plan.deep(plan.trip) and stop.level == "dive"
	end
	-- nobody who lives under water has a house on land that somebody else could move into
	return stop.home == home or not Town.HOMES[stop.home].wet
end

local function members(home: string, trip: number): { string }
	local list = {}
	for id, kid in Town.KIDS do
		if kid.home == home and Town.rides(id, trip) then
			table.insert(list, id)
		end
	end
	table.sort(list) -- so Lana comes last: she is only there when there are four
	return list
end

-- every way this part can be played
local function ways(plan: any, aliens: { any }, part: Part): { Take }
	local out: { Take } = {}
	local here: { [string]: boolean }, own: number? = {}, nil
	local stops: { [string]: number } = {}
	for i, l in plan.legs do
		local id = if l.stop.kind == LANTERN then LANTERN else l.stop.home
		if id then
			stops[id] = i
			own = if id == part.home then i else own
		end
	end
	local false_: { [string]: boolean } = {} -- names that are not only one kid's today
	for _, a in aliens do
		if a.real then
			false_[a.real] = true
		end
	end
	local fakes: { [number]: boolean } = {}
	for _, a in aliens do
		fakes[a.rider or a.id] = true
	end
	Cast.each(plan, function(w)
		here[w.rider.kid], here[w.card.kid] = true, true
		if fakes[w.rider.id] or w.card.alive then
			false_[w.rider.kid] = true
			false_[w.card.kid] = true -- its photo on the card of a fake: that must not be a kid of the story either
		end
	end)
	local function way(house: string, leg: number, visits: boolean)
		local free: { string } = {}
		Cast.each(plan, function(w, i, line)
			local r = w.rider
			local lives = r.home == house and Town.KIDS[r.kid].home == house
			if line and i < leg and lives and not r.costume and not false_[r.kid] then
				table.insert(free, r.kid)
			end
		end)
		if #free < #part.kids then
			return
		end
		local names: { [string]: string } = {}
		if house == part.home or visits then
			-- they are at home here already: some of them only change places
			local taken: { [string]: boolean } = {}
			for _, kid in part.kids do
				if table.find(free, kid) then
					taken[kid] = true
				end
			end
			local fine = true
			for _, kid in part.kids do
				if taken[kid] then
					continue
				end
				local now = nil :: string?
				for _, id in free do
					now = now or (if not taken[id] then id else nil)
				end
				if now then
					taken[now] = true
					names[now] = kid
					-- whoever had that name, also a fake, has the other one now
					names[kid] = if here[kid] then now else nil
				else
					fine = false
				end
			end
			if not fine then
				return
			end
		else
			local left = members(part.home, plan.trip)
			for i, kid in part.kids do
				names[free[i]] = kid
				local at = table.find(left, kid)
				if at then
					table.remove(left, at)
				end
			end
			local old, fine = {}, true
			for id, kid in Town.KIDS do
				if kid.home == house and here[id] then
					table.insert(old, id)
				end
			end
			table.sort(old)
			for _, id in old do
				if not names[id] then
					-- more kids than the family has: the last one is a friend and stays over
					names[id] = table.remove(left, 1) or id
				end
			end
			-- one of the family who would have slept somewhere else today gets one of the names that are free now
			for _, id in members(part.home, 1e6) do
				if here[id] and #old > 0 then
					local to = table.remove(old)
					fine = fine and to ~= nil
					names[id] = to or id
				end
			end
			if not fine then
				return
			end
		end
		table.insert(out, {
			house = house,
			home = if visits then house else part.home,
			leg = leg,
			names = names,
			visits = visits or nil,
		})
	end
	for house, leg in stops do
		if (not own or house == part.home) and fits(plan, part.home, plan.legs[leg].stop) then
			way(house, leg, false)
		end
		if part.visit and house ~= part.home then
			way(house, leg, true)
		end
	end
	table.sort(out, function(a: Take, b: Take)
		return if a.leg == b.leg then b.visits == true and a.visits ~= true else a.leg < b.leg
	end)
	return out
end

-- Several houses at once: does everybody still have a name of its own, does every kid of the story ride, and is it real?
local function whole(plan: any, aliens: { any }, parts: { Part }, cast: Cast): boolean
	local fakes: { [number]: boolean }, owner: { [string]: string } = {}, {}
	for _, a in aliens do
		fakes[a.rider or a.id] = true
	end
	local function name(kid: string): string
		for _, take in cast do
			kid = take.names[kid] or kid
		end
		return kid
	end
	local fine = true
	Cast.each(plan, function(w)
		for _, kid in { w.rider.kid, w.card.kid } do
			local new = name(kid)
			fine = fine and (owner[new] or kid) == kid
			owner[new] = kid
		end
	end)
	local real: { [string]: boolean } = {}
	Cast.each(plan, function(w)
		local new = name(w.rider.kid)
		real[new] = real[new] ~= false and not fakes[w.rider.id]
		if fakes[w.rider.id] then
			real[name(w.card.kid)] = false
		end
	end)
	for _, part in parts do
		for _, kid in part.kids do
			fine = fine and real[kid] == true
		end
	end
	return fine
end

function Cast.find(plan: any, aliens: { any }, parts: { Part }, score: ({ number }, Cast) -> number?): Cast?
	if plan.all then
		return nil -- today everybody is the same animal
	end
	local best: any, most = nil, -math.huge
	local lists: { { Take } } = {}
	for i, part in parts do
		lists[i] = ways(plan, aliens, part)
	end
	local now: Cast, legs: { number } = {}, {}
	local function try(i: number)
		if i > #parts then
			local k = score(legs, now)
			if k and k > most and whole(plan, aliens, parts, now) then
				best, most = table.clone(now), k
			end
			return
		end
		for _, way in lists[i] do
			local clash = false
			for k = 1, i - 1 do
				local o = now[k]
				clash = clash or o.house == way.house or o.home == way.house or o.house == way.home
			end
			if not clash then
				now[i], legs[i] = way, way.leg
				try(i + 1)
				now[i], legs[i] = nil :: any, nil :: any
			end
		end
	end
	try(1)
	return best
end

function Cast.put(plan: any, aliens: { any }, cast: Cast)
	for _, take in cast do
		local names, moved = take.names, take.house ~= take.home
		local new: { [string]: boolean } = {}
		for _, kid in names do
			new[kid] = true
		end
		local function home(id: string): string
			return if not moved
				then id
				elseif id == take.house then take.home
				elseif id == take.home then take.house
				else id
		end
		Cast.each(plan, function(w)
			local r, card = w.rider, w.card
			local before = r.home
			local clear = (card.home or Town.KIDS[card.kid].home) == before -- a wrong house on a card stays wrong
			r.home = home(r.home)
			card.home = if card.home then home(card.home) else nil
			if names[r.kid] then
				r.kid = names[r.kid]
				r.kind = plan.all or Town.KIDS[r.kid].kind
				r.look = (tonumber(string.sub(r.kid, 5)) or 1) * 7 + 3 -- as Plan does it
			end
			card.kid = names[card.kid] or card.kid
			-- away from home tonight: then the card says so
			if clear and (new[r.kid] or r.home ~= before) and card.kid == r.kid then
				card.home = if r.home ~= Town.KIDS[r.kid].home then r.home else nil
			end
		end)
		for _, l in plan.legs do
			local s = l.stop
			if s.card then
				s.card = names[s.card] or s.card
				s.place = Town.HOMES[Town.KIDS[s.card].home].place
			end
			if s.home then
				s.home = home(s.home)
				s.place = Town.HOMES[s.home].place
			end
			if l.danger and l.danger.kid then
				l.danger.kid = names[l.danger.kid] or l.danger.kid
			end
		end
		for _, a in aliens do
			a.real = if a.real then names[a.real] or a.real else nil
		end
	end
end

return Cast
