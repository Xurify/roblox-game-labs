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
	return d
end

function Profile.count(d: Data): number
	local n = 0
	for _, k in d.things do
		n += k
	end
	return n
end

return Profile
