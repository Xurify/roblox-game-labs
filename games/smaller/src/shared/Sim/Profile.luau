--!strict
-- What stays between the evenings.
local Town = require("./Town")
local Room = require("./Room")

local Profile = {}
export type Data = {
	v: number,
	things: { [string]: number }, -- how many of each stand in the town
	bulbs: number,
	rounds: number,
	kept: string?, -- the one preparation that is already done next evening
	tired: string?, -- the tool of the way they came home last time: it is not there next evening, unless it was kept
}

function Profile.new(): Data
	return { v = 1, things = {}, bulbs = 0, rounds = 0, kept = nil }
end

local function whole(x: any, max: number): number
	return if type(x) == "number" and x == x then math.clamp(math.floor(x), 0, max) else 0
end

-- anything a store may hand back becomes a sound profile
function Profile.read(raw: any): Data
	local d = Profile.new()
	if type(raw) ~= "table" then
		return d
	end
	if type(raw.things) == "table" then
		for _, t in Town.Things do
			local n = whole(raw.things[t.id], 999)
			if n > 0 then
				d.things[t.id] = n
			end
		end
	end
	d.bulbs = whole(raw.bulbs, 99999)
	d.rounds = whole(raw.rounds, 99999)
	if type(raw.kept) == "string" and Room.PrepOf[raw.kept] and raw.kept ~= "cat" then
		d.kept = raw.kept
	end
	for _, tool in Room.ToolOf do
		if raw.tired == tool then
			d.tired = tool
		end
	end
	return d
end

-- the end of an evening: did = what they prepared, via = the way they came. Returns what is worth keeping: a lever for
-- a wagon that will not be there is not
function Profile.evening(d: Data, got: string?, bulbs: number, did: { string }, via: string?): { string }
	if got then
		d.things[got] = (d.things[got] or 0) + 1
	end
	d.bulbs += bulbs
	d.rounds += 1
	d.tired = if got and via then Room.ToolOf[via] else nil
	local worth = {}
	for _, id in did do
		local way = Room.PrepOf[id].way
		if way and (Room.ToolOf[way] ~= d.tired or id == d.tired) then
			table.insert(worth, id)
		end
	end
	d.kept = worth[#worth] -- until they choose another one
	return worth
end

function Profile.count(d: Data): number
	local n = 0
	for _, k in d.things do
		n += k
	end
	return n
end

return Profile
