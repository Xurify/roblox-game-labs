--!strict
--[[ Follow: what a screen knows. The server sends one whole state, then only news; this keeps the state true to the news.
Ride calls Follow.hear before drawing and Follow.after afterwards. Pure: tests replay real trips via Follow.replay.
  Follow.hear(state, topic, data)
  Follow.after(state, topic, data)
  Follow.show(state, topic, data, draw, spawn)   both, around the drawing of it
  Follow.replay(state, topic, data) ]]
local Follow = {}

local function rider(state: any, id: any): any
	for _, r in state.riders do
		if r.rider.id == id then
			return r
		end
	end
	return nil
end

local function upsertExposed(state: any, id: number, at: any, by: number?)
	state.exposed = state.exposed or {}
	for _, entry in state.exposed do
		if entry.id == id then
			if at ~= nil then
				entry.at = at
			end
			entry.by = by
			return
		end
	end
	table.insert(state.exposed, { id = id, at = at, by = by })
end

local function removeExposed(state: any, id: number)
	if not state.exposed then
		return
	end
	for i = #state.exposed, 1, -1 do
		if state.exposed[i].id == id then
			table.remove(state.exposed, i)
		end
	end
end

local on: { [string]: (any, any) -> () } = {}
-- a wish begins or ends
function on.want(state, d)
	local r = rider(state, d.id)
	if r then
		r.want, r.with = d.want, d.with
	end
end
-- how full the bowl of a fish is
function on.water(state, d)
	local r = rider(state, d.id)
	if r then
		r.water = d.level
	end
end
-- a kid that is no fish puts on its bowl of air, or takes it off
function on.bowl(state, d)
	local r = rider(state, d.id)
	if r then
		r.bowl = d.on or nil
	end
end
function on.walkie(state, d)
	local r = rider(state, d.id)
	if r then
		r.walkie = d.how
	end
end
function on.moods(state, d)
	for id, k in d do
		local r = rider(state, tonumber(id))
		if r then
			r.mood = k
		end
	end
end
function on.kicked(state, d)
	local r = rider(state, d.id)
	if r then
		r.blanket = nil
	end
end
-- what it will tell at home
function on.gripe(state, d)
	local r = rider(state, d.id)
	if r then
		r.gripes = d.list
	end
end
function on.candy(state, d)
	if d.id then
		local r = rider(state, d.id)
		if r and d.sweet then
			r.sweet = true
		end
	end
	if d.left ~= nil then
		state.candy = d.left
	end
end
function on.call(state, d)
	state.calls = d.n
end
-- one of us sits down or gets up
function on.sit(state, d)
	for _, m in state.crew or {} do
		if m.user == d.user then
			m.seat = d.seat
		end
	end
end
-- the case, the pencils and every picture under way: always told whole
function on.draw(state, d)
	state.draw = d.all
end
-- its stop is here
function on.up(state, d)
	local r = rider(state, d.id)
	if r then
		r.up = true
	end
end
function on.woke(state, d)
	local r = rider(state, d.id)
	if r then
		r.want, r.woke = nil, true
	end
end
function on.stays(state, d)
	local r = rider(state, d.id)
	if r then
		r.up, r.woke = nil, nil
	end
end
function on.phase(state, d)
	-- a stop tells of everybody who got off or stays; only the storm and the end of the trip do not
	if d.phase == "caught" or d.phase == "over" or d.phase == "workshop" then
		for _, r in state.riders do
			r.up, r.woke = nil, nil
		end
	end
	if d.phase ~= "road" then
		state.waving = false
	end
	if d.phase == "workshop" then
		state.danger, state.packer, state.walker, state.station = nil, nil, nil, nil
		state.exposed, state.leaks, state.broken, state.work, state.wreck = {}, {}, nil, nil, nil
		state.boxOpen = false
		state.bold = nil
	end
end
-- storm wave and floor leaks
function on.wave(state, d)
	state.waving = d.on == true
end
function on.leak(state, d)
	state.leaks = state.leaks or {}
	local idx = table.find(state.leaks, d.n)
	if d.open and not idx then
		table.insert(state.leaks, d.n)
	elseif not d.open and idx then
		table.remove(state.leaks, idx)
	end
end
-- exposed fakes on the bus
function on.pop(state, d)
	upsertExposed(state, d.id, nil, nil)
	if d.card then
		state.cards = state.cards or {}
		if not table.find(state.cards, d.card) then
			table.insert(state.cards, d.card)
		end
	end
	if state.spots then
		for i = #state.spots, 1, -1 do
			if state.spots[i].id == d.id then
				table.remove(state.spots, i)
			end
		end
	end
end
function on.refuse(state, d)
	if d.card then
		state.cards = state.cards or {}
		if not table.find(state.cards, d.card) then
			table.insert(state.cards, d.card)
		end
	end
	if state.spots then
		for i = #state.spots, 1, -1 do
			if state.spots[i].id == d.id then
				table.remove(state.spots, i)
			end
		end
	end
end
function on.plop(state, d)
	-- it is no rider any more, and whatever it wished for was a trick
	for i, r in state.riders do
		if r.rider.id == d.id then
			table.remove(state.riders, i)
			break
		end
	end
	upsertExposed(state, d.id, d.at, nil)
	if d.card then
		state.cards = state.cards or {}
		if not table.find(state.cards, d.card) then
			table.insert(state.cards, d.card)
		end
	end
end
function on.hop(state, d)
	upsertExposed(state, d.id, d.to, nil)
end
function on.got(state, d)
	upsertExposed(state, d.id, nil, d.by)
end
function on.boxed(state, d)
	state.boxed = d.n
	state.boxOpen = false
	removeExposed(state, d.id)
end
function on.lid(state, d)
	state.boxOpen = d.open == true
	if d.boxed ~= nil then
		state.boxed = d.boxed
	end
end
function on.seat(state, d)
	local r = rider(state, d.id)
	if r then
		r.seat = d.seat
	end
end
function on.aliens(state, d)
	state.boxed = d.boxed
	local list = {}
	for _, a in d.exposed or {} do
		table.insert(list, { id = a.id, at = a.at, by = a.by })
	end
	state.exposed = list
end
function on.change(state, d)
	removeExposed(state, d.id)
end
function on.carry(state, d)
	if d.item ~= "alien" and state.exposed then
		for _, entry in state.exposed do
			if entry.by == d.user then
				entry.by = nil
			end
		end
	end
end
-- a fake walks to the front, or is there
function on.bold(state, d)
	if d.step == "front" then
		state.bold = if d.off then nil else { step = "front", id = d.id, what = d.what, at = d.at, on = d.on }
	end
end
-- the dark stretch, the windscreen and who runs after the bus (Cockpit)
function on.dim(state, d)
	state.dim = d.on or nil
end
function on.screen(state, d)
	state.screen = d.k
end
function on.runner(state, d)
	state.runner = d.step == "runs" or nil
end
function on.roof(state, d)
	state.roof = if d.step == "loose" or d.step == "fell"
		then { step = d.step, what = d.what, side = d.side, left = d.left, owner = d.owner }
		else nil
end
-- the last road of the quiet trip: the storm comes back
function on.clouds(state)
	state.sunny = nil
end
-- the fake in a coat of the crew (Copycat): there, somewhere else, and who looks at its card
function on.copycat(state, d)
	if d.step == "on" then
		state.copycat = { id = d.id, who = d.who, animal = d.animal, stripe = d.stripe, at = d.at, looks = {} }
	elseif d.step == "off" then
		state.copycat = nil
	elseif state.copycat and d.step == "at" then
		local c = state.copycat
		c.at, c.job, c.item, c.seat = d.at, d.job, d.item, d.seat
	elseif state.copycat and d.step == "check" then
		local looks = {}
		for _, user in state.copycat.looks do
			if user ~= d.by then
				table.insert(looks, user)
			end
		end
		if d.on then
			table.insert(looks, d.by)
		end
		table.sort(looks)
		state.copycat.looks, state.copycat.card = looks, if #looks > 0 then d.card or state.copycat.card else nil
	end
end
-- who looks at whose card
function on.check(state, d)
	local list = {}
	for _, c in state.checks or {} do
		if c.by ~= d.by then
			table.insert(list, c)
		end
	end
	if d.on then
		table.insert(list, { id = d.id, by = d.by, card = d.card })
	end
	state.checks = list
end
-- the kids' own things and what lies on the shelves: always all of it
function on.shelf(state, d)
	state.shelf = d
end
-- by somebody's paw, and let go again
function on.lift(state, d)
	local r = rider(state, d.id)
	if r then
		r.arms, r.friend, r.side = d.by, nil, d.side
	end
end
-- a friend has its other paw, or lets go of it
function on.paw(state, d)
	local r = rider(state, d.id)
	if r then
		r.friend = d.by
	end
end
function on.lay(state, d)
	local r = rider(state, d.id)
	if r then
		r.arms, r.friend, r.side = nil, nil, nil
		if d.how ~= "seat" then
			r.want, r.woke = nil, nil
		end
	end
end
function on.frozen(state, d)
	local r = rider(state, d.id)
	if r then
		r.frozen = d.seconds
	end
end
function on.thaw(state, d)
	local r = rider(state, d.id)
	if r then
		r.frozen, r.iced = nil, d.late == true
		r.want = if r.iced then r.want else nil
	end
end
-- the control panel, and what else came with it
function on.panel(state, d)
	state.panel = d
end
function on.lean(state, d)
	state.leans = state.leans or {}
	local i = table.find(state.leans, d.user)
	if d.on and not i then
		table.insert(state.leans, d.user)
	elseif not d.on and i then
		table.remove(state.leans, i)
	end
end
function on.silly(state, d)
	state.silly = if d.what then { what = d.what, seconds = d.seconds } else nil
end
function on.lock(state, d)
	if d.left then
		state.lock = { seconds = d.left, by = state.lock and state.lock.by, soon = true }
	else
		state.lock = if d.seconds > 0 then { seconds = d.seconds, by = d.by } else nil
	end
end
function on.rolled(state, d)
	for i, x in state.loose or {} do
		if x.id == d.id then
			table.remove(state.loose, i)
			break
		end
	end
end
function on.roll(state, d)
	state.loose = state.loose or {}
	on.rolled(state, d)
	table.insert(state.loose, { id = d.id, what = d.what, owner = d.owner, at = d.at })
end
-- the round door at the back, and who comes after the bus
function on.hatch(state, d)
	state.hatch = d.open
end
function on.late(state, d)
	if d.step == "runs" then
		state.late = { step = "runs", id = d.id, rider = d.rider, left = d.left }
	elseif d.step == "rope" and state.late then
		state.late.step = "rope"
	else
		state.late = nil
	end
end
function on.cloth(state, d)
	state.cloth = d.on == true
end
function on.rover(state, d)
	state.rover = if d.step == "home" then nil else { id = d.id, step = d.step }
end
function on.thawing(state, d)
	local r = rider(state, d.id)
	if r then
		r.thaw = d.k
	end
end
-- a kid that packs its bag, and one that walks beside the road
function on.packs(state, d)
	state.packer = if d.on then d.id else nil
	if not d.on then
		state.walker = nil
	end
end
function on.walker(state, d)
	if state.packer == d.id then
		state.packer = nil
	end
	state.walker = if d.step == "off" then { id = d.id, at = d.at } else nil
end
-- gone for good
function on.off(state, d)
	if state.packer == d.id then
		state.packer = nil
	end
	if state.loo == d.id then
		state.loo = nil
	end
end
-- the little house at the gas station
function on.loo(state, d)
	if d.back then
		state.loo = nil
	elseif not d.knock then
		state.loo = d.id
	end
end
-- in a message `at` is a place, in the state it is the time it began: the clock of the alarm runs from when it is heard
function on.danger(state, d)
	state.danger = if d.step == "gone"
		then nil
		else { id = d.id, step = d.step, kind = d.kind, kid = d.kid, n = d.n, side = d.side, position = d.at }
end
-- trip 20: the broken bus of the fakes
function on.caller(state, d)
	if d.step == "on" then
		state.caller = { look = d.look, ask = false }
	elseif d.step == "off" then
		state.caller = nil
	elseif state.caller then
		state.caller.ask = d.step == "ask"
		state.caller.how = d.how or state.caller.how
	end
end
function on.wreck(state, d)
	if d.step == "broken" then
		state.wreck = { step = d.step, done = { 0, 0, 0 }, box = d.box }
		state.boxed = 0
	elseif state.wreck and (d.step == "lever" or d.step == "chosen") then
		state.wreck.lever = if d.step == "lever" then d else nil
		state.wreck.how = d.how
		state.fakes = d.how or state.fakes
	elseif state.wreck then
		state.wreck.step = if d.step == "mended" then state.wreck.step else d.step
		if d.n then
			state.wreck.done[d.n] = 1
		end
	end
end
-- a step of a small story, and the fakes who have stayed
function on.marge(state, d)
	if d.step == "off" then
		state.marge = nil
	elseif d.step == "cocoa" and state.marge then
		state.marge.cocoa = true
	end
end
function on.story(state, d)
	state.stories = state.stories or {}
	if d.step == "on" then
		state.story = { id = d.id, n = d.n, part = d.part, back = d.back }
	elseif d.step == "ask" and state.story then
		state.story.ask = d.what
	elseif d.step == "did" and state.story then
		state.story.ask, state.story.how = nil, d.how
		state.aboard = if d.id == "trainee" and d.how == "ride" then d.n else state.aboard
	elseif d.step == "done" then
		state.stories[d.id] = math.max(state.stories[d.id] or 0, d.n)
		if d.id == "sky" then
			state.saw = d.n -- now it can be told to somebody
		elseif d.id == "nika" then
			state.lean, state.choice = d.lean, d.choice
		end
	elseif d.step == "lean" then
		state.lean = d.lean
	elseif d.step == "fork" then
		state.choice = d.choice
		if state.story then
			state.story.ask = nil
		end
	elseif d.step == "part" and state.story then
		state.story.part = d.part
	elseif d.step == "tell" then
		state.saw = nil
	elseif d.step == "off" then
		state.story = nil
	elseif d.step == "leaves" then
		state.aboard = nil
	elseif d.step == "guests" then
		state.guests, state.benno = d.n, d.benno
	end
end
function on.broken(state, d)
	state.broken = if d.on then d.id else nil
end
function on.blimp(state, d)
	state.sacks = d.sacks
	state.blimp = if d.on then { heat = d.heat, hole = d.hole, heavy = d.heavy } else nil
end
function on.mode(state, d)
	state.dives = d.pull == "now" and d.to == "dive" or nil
	if d.pull == "done" then
		state.water = d.to
		state.mode = if d.to == "dry" then "wheels" elseif d.to == "dive" or d.to == "air" then d.to else "boat"
	end
end

-- Fields that Ride.luau diffs against their old values are synced here after Ride's handler runs (and in Follow.replay)
local after: { [string]: (any, any) -> () } = {}
function after.phase(state, d)
	state.phase, state.leg, state.since = d.phase, d.leg, d.since
	state.hurry = nil
	if d.phase == "stop" then
		state.waiting, state.spots = nil, {}
	end
end
function after.cards(state, d)
	state.spots = d.spots
	state.waiting = d.waiting or state.waiting
end
function after.board(state, d)
	if state.spots then
		for i = #state.spots, 1, -1 do
			if state.spots[i].id == d.rider.id then
				table.remove(state.spots, i)
			end
		end
	end
	for _, seated in state.riders do
		if seated.rider.id == d.rider.id then
			return
		end
	end
	table.insert(state.riders, { rider = d.rider, seat = d.seat, mood = 0.7 })
end
function after.off(state, d)
	for i, seated in state.riders do
		if seated.rider.id == d.id then
			table.remove(state.riders, i)
			break
		end
	end
end
after.toss = after.off
after.plop = after.off -- out of its disguise it sits nowhere any more
function after.change(state, d)
	for i, seated in state.riders do
		if seated.rider.id == d.id then
			table.remove(state.riders, i)
			break
		end
	end
	if d.rider then
		table.insert(state.riders, { rider = d.rider, seat = d.seat, mood = 0.7 })
	end
end
function after.carry(state, d)
	for _, m in state.crew or {} do
		if m.user == d.user then
			m.item = d.item
			m.thing = d.thing
		end
	end
end
function after.wheel(state, d)
	state.driver = d.user
	state.relieve = nil
end
function after.crew(state, d)
	state.crew = d.list
end
function after.curl(state, d)
	for _, m in state.crew or {} do
		if m.user == d.user then
			m.curled = d.on
		end
	end
end
function after.lamp(state, d)
	state.lamps[d.n] = d.on
end
function after.window(state, d)
	state.windows[d.n] = { open = d.open, curtain = d.curtain }
end
function after.rack(state, d)
	state.rack = d
end
function after.broken(state, d)
	state.broken = if d.on then d.id else nil
end
function after.trouble(state, d)
	state.work = if d.on then { id = d.id, done = 0 } else nil
	if d.id == "petrol" and not d.on then
		state.station, state.flow = nil, nil
	end
end
function after.work(state, d)
	if d.job == "work" and state.work then
		state.work.done = d.done
	end
end
function after.station(state, d)
	if d.step == "sign" or d.step == "in" then
		state.station = d
	elseif d.step ~= "spill" then
		state.station = nil
	end
end
function after.fuel(state, d)
	local was = state.flow
	state.fuel, state.flow = d.k, d.on
	if was and not d.on and state.work and state.work.id == "petrol" then
		state.work.done = 1
	end
end
function after.horn(state, d)
	if d.seconds > 0 then
		state.hurry = nil
	end
end

function Follow.hear(state: any, topic: string, data: any)
	local f = on[topic]
	if f and state then
		f(state, data)
	end
end

function Follow.after(state: any, topic: string, data: any)
	local f = after[topic]
	if f and state then
		f(state, data)
	end
end

-- One piece of news: draw() shows it and may take seconds, because a kid still has to be built. The state follows as
-- soon as draw() waits for the first time: otherwise "the bus stands" is written over "the bus drives on", which came
-- in the meantime. Returns when all is drawn; the second value is the mistake, if there was one
function Follow.show(state: any, topic: string, data: any, draw: (any) -> (), spawn: (thread) -> ()): (boolean, any)
	Follow.hear(state, topic, data)
	local ok, why, drawn = true, nil :: any, false
	local waits: thread? = nil
	spawn(coroutine.create(function()
		ok, why = pcall(draw, data)
		drawn = true
		if waits then
			spawn(waits)
		end
	end))
	Follow.after(state, topic, data)
	if not drawn then
		waits = coroutine.running()
		coroutine.yield()
	end
	return ok, why
end

function Follow.replay(state: any, topic: string, data: any)
	Follow.hear(state, topic, data)
	Follow.after(state, topic, data)
end

return Follow
