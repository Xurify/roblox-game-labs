--!strict
--[[ Own: the things that belong to the kids. Which ones there are, and who brings what today. Big things go up on a shelf,
favourite things stay on the lap. What happens with them: Shelf.
  Own.deal(plan, secret, players, kept, S) -> { [rider id] = what }     the same seed deals the same. S = Tune.SHELF
  Own.fits(home, thing) -> boolean      brothers and sisters have one number, so either thing is right for them ]]
local Rng = require("./Rng")
local Town = require("../Town")

local Own = {}
Own.BIG = { "kite", "ring", "pack" } -- a kite, a swim ring, a stuffed backpack
Own.SMALL = { "teddy", "satchel" }
Own.IS = { kite = "big", ring = "big", pack = "big", teddy = "small", satchel = "small" } :: { [string]: string }

function Own.fits(home: string, thing: any): boolean
	return thing.home == home
end

function Own.deal(plan: any, secret: any, players: number, kept: { [string]: any }, S: any): { [number]: string }
	local out: { [number]: string } = {}
	local trip = plan.trip
	if trip < S.BIG_FROM then
		return out
	end
	-- a generator of its own: the rest of the trip stays as it was
	local rng = Rng.new(plan.seed * 71 + trip * 2003)
	local fake: { [number]: boolean } = {}
	for _, a in secret.aliens do
		fake[a.rider] = true
	end
	-- who gets on at the first doors: they ride long enough for it to matter
	local kids, seen = {}, {} :: { [string]: boolean }
	for _, l in plan.legs do
		if l.stop.kind == "shelter" or l.stop.kind == "school" then
			for _, w in l.stop.waiting do
				local r = w.rider
				-- whoever lives with friends today brings nothing: the number would be another one tomorrow
				local own = Town.KIDS[r.kid] ~= nil and Town.KIDS[r.kid].home == r.home
				if own and not fake[r.id] and not r.costume and not kept[r.kid] and not seen[r.kid] then
					seen[r.kid] = true
					table.insert(kids, r.id)
				end
			end
		end
	end
	rng:shuffle(kids)
	players = math.clamp(players, 1, 4)
	local most = S.BIG_MOST[players]
	-- every fifth trip is full already: the boss rides along, and the big storm comes
	local big = if trip % 5 == 0
		then 0
		elseif trip <= S.BIG_FROM + 1 then 1
		elseif rng:chance(S.BIG[players]) then rng:int(1, most)
		else 0
	local what = rng:shuffle(table.clone(Own.BIG))
	for i = 1, big do
		local id = table.remove(kids) :: number?
		if id then
			out[id] = what[(i - 1) % #what + 1]
		end
	end
	-- with the wrong bags on every lap there is no room for anything else
	if trip >= S.OWN_FROM and not table.find(plan.twists or {}, "bags") then
		local small = rng:shuffle(table.clone(Own.SMALL))
		for i = 1, rng:int(1, S.OWN_MOST) do
			local id = table.remove(kids) :: number?
			if id then
				out[id] = small[(i - 1) % #small + 1]
			end
		end
	end
	return out
end

return Own
