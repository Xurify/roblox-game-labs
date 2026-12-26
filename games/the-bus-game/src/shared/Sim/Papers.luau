--!strict
--[[ Papers: the bus cards. What stands on one, what is wrong with it, and which fake gets which mistake. An honest card is always
right. At first every fake that sits there as a kid has a card with at least one mistake. From Tune.CLEVER_FROM on
some have a card without one (fault "none"): those are only told by how they behave or by what they draw.

  Papers.deal(plan, secret)          the last step of Plan.make: a mistake for every fake, never the same kind for all of a trip
  Papers.copy(plan, id, turn, rider, last?) -> card, fault    for a fake that changes into somebody on the way
  Papers.forge(plan, rng, rider, fault) -> card, fault        one mistake of this kind
  Papers.wrong(rider, card, route) -> { photo?, colour?, number?, line? }     what anybody who looks can see
  Papers.public(plan) -> plan        what the clients get: without the cards nobody has shown yet
The same seed deals the same cards. A generator of its own: the rest of a trip stays as it was. ]]
local Rng = require("./Rng")
local Course = require("./Course")
local Tune = require("./Tune")
local Town = require("../Town")

local Papers = {}

Papers.FAULTS = { "photo", "colour", "number" }
Papers.NONE = "none"
-- numbers no house of the town has
Papers.STRAY = { 2, 6, 19, 26, 33, 38, 44, 55, 61, 67, 75, 88, 93, 99 }

function Papers.home(card: any): string
	local kid = Town.KIDS[card.kid]
	return card.home or (if kid then kid.home else "lantern")
end
function Papers.number(card: any): number?
	local h = Town.HOMES[Papers.home(card)]
	return card.number or (if h then h.number else nil)
end
function Papers.honest(rider: any): any
	local kid = Town.KIDS[rider.kid]
	return {
		id = rider.id,
		kid = rider.kid,
		home = if kid and kid.home ~= rider.home then rider.home else nil, -- it lives with friends
	}
end

-- the homes at which somebody gets off today, in the order of the trip
function Papers.route(plan: any): { string }
	local out = {}
	for _, l in plan.legs do
		local home = l.stop.home or (if l.stop.kind == "lantern" then "lantern" else nil)
		if home and not table.find(out, home) then
			table.insert(out, home)
		end
	end
	return out
end

function Papers.wrong(rider: any, card: any, route: { string }): { [string]: boolean }
	local out: { [string]: boolean } = {}
	if card.kid ~= rider.kid then
		out.photo = true
	end
	if Papers.home(card) ~= rider.home then
		out.colour = true
	end
	local here = false
	for _, home in route do
		local h = Town.HOMES[home]
		here = here or h ~= nil and h.number == Papers.number(card)
	end
	if not here then
		out.number = true
	end
	if card.line or card.alive then
		out.line = true
	end
	return out
end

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

-- somebody of this trip who is another animal: the photo is wrong at a glance
local function stranger(plan: any, rng: any, rider: any): string?
	local can = {}
	everybody(plan, function(w)
		if w.rider.kind ~= rider.kind and not table.find(can, w.rider.kid) then
			table.insert(can, w.rider.kid)
		end
	end)
	return if #can > 0 then rng:pick(can) else nil
end

-- the card of this rider with one mistake of this kind. When that kind cannot be made today it is another one
function Papers.forge(plan: any, rng: any, rider: any, fault: string): (any, string)
	local card = Papers.honest(rider)
	if fault == Papers.NONE then
		return card, fault
	end
	if fault == "photo" then
		local kid = stranger(plan, rng, rider)
		if kid then
			return { id = rider.id, kid = kid, home = rider.home }, fault
		end
		fault = "colour"
	end
	if fault == "colour" then
		local other = {}
		for _, home in Papers.route(plan) do
			if home ~= rider.home then
				table.insert(other, home)
			end
		end
		if #other > 0 then
			card.home = rng:pick(other)
			return card, fault
		end
	end
	card.number = rng:pick(Papers.STRAY)
	return card, "number"
end

local function clever(plan: any, rng: any): boolean
	return plan.trip >= Tune.CLEVER_FROM and rng:chance(Course.over(plan.trip, Tune).CLEVER)
end

function Papers.copy(plan: any, id: number, turn: number, rider: any, last: string?): (any, string)
	local rng = Rng.new(plan.seed * 263 + plan.trip * 4481 + id * 59 + turn * 7)
	local can = {}
	for _, fault in Papers.FAULTS do
		if fault ~= last then
			table.insert(can, fault)
		end
	end
	local fault = rng:pick(can)
	if last ~= Papers.NONE and clever(plan, rng) then
		fault = Papers.NONE
	end
	return Papers.forge(plan, rng, rider, fault)
end

function Papers.deal(plan: any, secret: any)
	local rng = Rng.new(plan.seed * 101 + plan.trip * 3001)
	local fakes: { [number]: any } = {}
	for _, a in secret.aliens do
		fakes[a.rider] = a
	end
	local kinds, last = 0, nil :: string?
	local deck = rng:shuffle(table.clone(Papers.FAULTS))
	local n, sly = 0, false
	everybody(plan, function(w)
		local a = fakes[w.rider.id]
		if not a then
			w.card.home = Papers.honest(w.rider).home
			return
		end
		n += 1
		local fault = deck[(n - 1) % #deck + 1]
		if a.real then
			-- It has stolen the card of a real kid, who waits further on: the photo is wrong anyway. The house on it is the one of
			-- its cap, another one, or none at all
			if fault == "photo" then
				w.card.home = w.rider.home
			elseif fault == "colour" then
				w.card.home = nil
				if Papers.home(w.card) == w.rider.home then
					w.card.home = Papers.forge(plan, rng, w.rider, "colour").home
				end
			else
				w.card.home, w.card.number = w.rider.home, rng:pick(Papers.STRAY)
			end
			a.fault = fault
		else
			if not sly and clever(plan, rng) then
				sly, fault = true, Papers.NONE -- one of them a trip is enough
			end
			w.card, a.fault = Papers.forge(plan, rng, w.rider, fault)
		end
		if a.fault ~= last and a.fault ~= Papers.NONE then
			kinds, last = kinds + 1, a.fault
		end
	end)
	-- when a kind could not be made two may have got the same one
	if kinds == 1 and n > (if sly then 2 else 1) then
		everybody(plan, function(w)
			local a = fakes[w.rider.id]
			if a and not a.real and a.fault ~= Papers.NONE then
				w.card, a.fault = Papers.forge(plan, rng, w.rider, if last == "number" then "colour" else "number")
			end
		end)
	end
end

function Papers.public(plan: any): any
	local out = table.clone(plan)
	out.legs = table.clone(plan.legs)
	for i, l in out.legs do
		if l.wave then
			local kids = {}
			for k, kid in l.wave.kids do
				kids[k] = { at = kid.at, wait = { rider = kid.wait.rider } }
			end
			local leg, wave = table.clone(l), table.clone(l.wave)
			wave.kids, leg.wave = kids, wave
			out.legs[i] = leg
		end
	end
	return out
end

return Papers
