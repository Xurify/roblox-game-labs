--!strict
--[[ CrewShelf: what the simulated players of Crews do with the kids' things and the shelves (Sim/Shelf). They see what a real one
sees: the wish over a head, what lies where, and the number on it. K = the ways Crews has to move: go, act, sleep.
  CrewShelf.tasks(bot, trip, me, add, K)      add(key, at, value, run) as in Crews
  CrewShelf.fetch(bot, trip, id, K)           with this kid by the paw: its thing from the shelf
  CrewShelf.parked(trip, what) -> thing?      a tool that somebody has put up
  CrewShelf.ease(bot, trip, slow) -> slow     a careful foot: the pedal in short goes, so that nothing falls down ]]
local CrewShelf = {}

local function spot(trip: any, th: any): any
	return trip.PIECES.shelf.place(trip, th)
end
local function free(bot: any, trip: any): number?
	local best, far = nil :: number?, math.huge
	for n, at in bot.bus.SHELVES do
		local used = false
		for _, th in trip.own do
			used = used or th.where == "shelf" and th.n == n
		end
		local d = math.abs(at.Z - bot.at.Z)
		if not used and d < far then
			best, far = n, d
		end
	end
	return best
end
function CrewShelf.parked(trip: any, what: string): any
	for _, th in trip.own do
		if th.tool and th.what == what then
			return th
		end
	end
	return nil
end
function CrewShelf.fetch(bot: any, trip: any, id: number, K: any): boolean
	for _, th in trip.own do
		if th.owner == id and (th.where == "shelf" or th.where == "floor") then
			K.go(bot, spot(trip, th))
			K.sleep(bot, 0.3)
			K.act(bot, "use", "pick:" .. th.id)
			return true
		end
	end
	return false
end

function CrewShelf.tasks(bot: any, trip: any, me: any, add: (string, any, number, (any) -> (), number?) -> (), K: any)
	local bus, style = bot.bus, bot.style
	if #trip.own == 0 and not (me.item == "extinguisher" or me.item == nil) then
		return
	end
	local function give(id: number)
		local r = trip.riders[id]
		if not r then
			return -- gone, while this one was still making up its mind
		end
		K.go(bot, bus.SEATS[r.seat].at.Position)
		K.sleep(bot, 0.3)
		if trip.riders[id] then
			K.act(bot, "use", "own:" .. id)
		end
	end
	local function up()
		local n = free(bot, trip)
		if n then
			K.go(bot, bus.SHELVES[n])
			K.sleep(bot, 0.4) -- both paws over the head
			K.act(bot, "use", "shelf:" .. n)
		end
	end
	local function take(th: any): boolean
		local at = spot(trip, th)
		if not at then
			return false
		end
		K.go(bot, at)
		K.sleep(bot, 0.3)
		K.act(bot, "use", "pick:" .. th.id)
		return th.where == "paw" and th.by == bot.user
	end
	if string.sub(me.item or "", 1, 4) == "own_" then
		for _, th in trip.own do
			if th.id == me.itemId then
				local r = th.owner and trip.riders[th.owner]
				local fake = bot.believes and trip.riders[bot.believes]
				add("carries" .. bot.user, bot.at, 22, function()
					if fake and fake.want == "mine" then
						give(bot.believes)
					elseif r and (r.up or not th.big or th.kept) and bot.wrongly ~= th.id then
						give(th.owner)
					else
						up()
					end
				end)
			end
		end
		return
	end
	local stands = false
	for _, r in trip.riders do
		stands = stands or r.stands == true
	end
	local room = free(bot, trip) ~= nil
	for _, th in trip.own do
		local r = th.owner and trip.riders[th.owner]
		if th.tool or th.where == "paw" or th.where == "away" then
			continue
		end
		local on = th.where == "seat" or th.where == "lap"
		if r and r.up and not on and not r.arms and r.want ~= "asleep" and not r.woke then
			-- it stands at its seat and waits
			add("own" .. th.id, spot(trip, th), 14.5, function()
				if take(th) and trip.riders[th.owner] then
					give(th.owner)
				end
			end)
		elseif th.big and not th.kept and (th.where == "seat" or th.where == "floor") and room and not (r and r.up) then
			local asks = r and r.want == "shelf"
			local value = if trip.phase == "stop"
				then 13.5 -- everybody is in: while the bus stands anyway, not on the road
				elseif stands and th.where == "seat" then 10
				elseif asks then math.min(9, 7.3 + (trip.t - r.since) * 0.05)
				else 3
			add("own" .. th.id, spot(trip, th), value, function()
				if take(th) then
					up()
				end
			end)
		elseif r and not on and (r.want == "mine" or r.want == "scared" and (not th.big or th.kept)) and not r.up then
			-- something big is no comfort: it only shrugs
			add("own" .. th.id, spot(trip, th), 7.4, function()
				if take(th) and trip.riders[th.owner] then
					give(th.owner)
				end
			end)
		elseif not on and th.where == "floor" and room then
			add("own" .. th.id, spot(trip, th), 3, function()
				if take(th) then
					up()
				end
			end)
		elseif
			-- a favourite thing that somebody careless puts away, because big things go up
			th.where == "lap"
			and r
			and not th.kept
			and not th.wasUp
			and style.see > 2
			and trip.phase == "road"
			and bot.rng:chance(0.0015)
		then
			th.wasUp = true
			add("own" .. th.id, spot(trip, th), 5, function()
				if take(th) then
					bot.wrongly = th.id
					up()
					bot.wrongly = nil
				end
			end)
		end
	end
	-- Somebody says "mine". Whoever compares the number up there with the one on the cap sees when it is not true
	for id, r in trip.riders do
		if r.want ~= "mine" or r.up then
			continue
		end
		local its, other = nil, nil
		for _, th in trip.own do
			if th.where == "shelf" and not th.tool then
				if th.home == r.rider.home then
					its = th
				else
					other = th
				end
			end
		end
		if its or not other or trip.t - r.since < style.see + 1 then
			continue
		end
		if bot.crew.claim ~= r.since then
			bot.crew.claim = r.since
			if bot.rng:chance((1 + style.card) / 2) then
				bot.crew.hint[tostring(id)] = 2 -- now his card
			else
				bot.believes = id
			end
		end
		if bot.believes == id then
			add("own" .. other.id, spot(trip, other), 7.4, function()
				if take(other) and trip.riders[id] then
					give(id)
				end
				bot.believes = nil
			end)
		end
	end
	-- the extinguisher hangs over the rows, where it is nearer to everybody
	local tune = trip.tune.SHELF
	if trip.plan.trip >= tune.PARK_FROM and trip.phase == "road" and not trip.danger and style.know > 0.7 then
		local first = trip.things[1]
		if me.item == "extinguisher" and room then
			add("park", bus.SHELVES[4], 6, up)
		elseif
			not me.item
			and not bot.parks
			and first
			and first.id == 101
			and not first.at
			and bot.rng:chance(0.004)
		then
			bot.parks = true
			add("park", bus.THINGS[1], 5, function()
				K.go(bot, bus.THINGS[1])
				K.act(bot, "use", "ext:101")
				if K.me(bot).item == "extinguisher" then
					up()
				end
			end)
		end
	end
end

function CrewShelf.ease(bot: any, trip: any, slow: boolean): boolean
	if not slow or trip.waving or bot.style.know < 0.7 then
		bot.foot = nil
		return slow
	end
	-- 0.3 s down, 0.25 s up, until it is slow
	local since = bot.foot or trip.t
	bot.foot = since
	return trip.t - since > 1.4 or (trip.t - since) % 0.55 < 0.3
end

return CrewShelf
