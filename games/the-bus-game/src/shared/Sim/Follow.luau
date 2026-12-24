--!strict
--[[ Follow: what a screen knows. The server sends one whole state, then only news; this keeps the state true to the news.
Ride calls it before it draws anything. The sign with the next step and the alarms look only at this state, so whatever
is forgotten here is never said to the player (kids' wishes were, until 24 December). Pure: tests replay real trips.
  Follow.hear(state, topic, data) ]]
local Follow = {}

local function rider(state: any, id: any): any
	for _, r in state.riders do
		if r.rider.id == id then
			return r
		end
	end
	return nil
end

local on: { [string]: (any, any) -> () } = {}
-- a wish begins or ends
function on.want(state, d)
	local r = rider(state, d.id)
	if r then
		r.want, r.with = d.want, d.with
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
-- what it will tell at home
function on.gripe(state, d)
	local r = rider(state, d.id)
	if r then
		r.gripes = d.list
	end
end
function on.candy(state, d)
	local r = rider(state, d.id)
	if r then
		r.sweet = true
	end
	state.candy = d.left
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
-- its stop is here
function on.up(state, d)
	local r = rider(state, d.id)
	if r then
		r.up = true
	end
end
function on.stays(state, d)
	local r = rider(state, d.id)
	if r then
		r.up = nil
	end
end
function on.phase(state, d)
	if d.phase ~= "stop" then
		for _, r in state.riders do
			r.up = nil
		end
	end
	if d.phase == "workshop" then
		state.danger, state.packer, state.walker, state.station = nil, nil, nil, nil
	end
end
-- in somebody's arms and out of them again
function on.lift(state, d)
	local r = rider(state, d.id)
	if r then
		r.arms = d.by
	end
end
function on.lay(state, d)
	local r = rider(state, d.id)
	if r then
		r.arms = nil
		if d.how ~= "seat" then
			r.want = nil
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
on.toss = on.off
-- the little house at the gas station
function on.loo(state, d)
	if d.back then
		state.loo = nil
	elseif not d.knock then
		state.loo = d.id
	end
end
function on.danger(state, d)
	state.danger = if d.step == "gone" then nil else { id = d.id, step = d.step, kind = d.kind, kid = d.kid }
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
function on.broken(state, d)
	state.broken = if d.on then d.id else nil
end
function on.mode(state, d)
	if d.pull == "done" then
		state.mode = if d.to == "dry" then "wheels" else "boat"
	end
end

function Follow.hear(state: any, topic: string, data: any)
	local f = on[topic]
	if f and state then
		f(state, data)
	end
end

return Follow
