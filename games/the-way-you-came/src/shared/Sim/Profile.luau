--!strict
-- What is remembered between visits. Being caught never takes anything away.
local Profile = {}

export type Data = {
	v: number,
	climbed: number, -- floors, one lit window each
	caught: number,
	closest: number?, -- metres, nearest it ever came without touching
	finds: { string },
	last: { mood: string, plan: string }?,
	captions: boolean,
	strength: number, -- 1 gentle, 2 normal, 3 strong
}

function Profile.new(): Data
	return { v = 1, climbed = 0, caught = 0, finds = {}, captions = true, strength = 2 }
end

-- Accepts anything, returns something usable.
function Profile.read(raw: any): Data
	local p = Profile.new()
	if type(raw) ~= "table" then
		return p
	end
	local function num(v: any, low: number, high: number): number?
		return if type(v) == "number" and v == v then math.clamp(math.floor(v), low, high) else nil
	end
	p.climbed = num(raw.climbed, 0, 100000) or 0
	p.caught = num(raw.caught, 0, 1e7) or 0
	p.strength = num(raw.strength, 1, 3) or 2
	if type(raw.closest) == "number" and raw.closest == raw.closest then
		p.closest = raw.closest
	end
	if type(raw.captions) == "boolean" then
		p.captions = raw.captions
	end
	if type(raw.finds) == "table" then
		for _, f in raw.finds do
			if type(f) == "string" and #p.finds < 200 and not table.find(p.finds, f) then
				table.insert(p.finds, f)
			end
		end
	end
	if type(raw.last) == "table" and type(raw.last.mood) == "string" and type(raw.last.plan) == "string" then
		p.last = { mood = raw.last.mood, plan = raw.last.plan }
	end
	return p
end

function Profile.done(p: Data, metres: number?, mood: string, plan: string)
	p.climbed += 1
	p.last = { mood = mood, plan = plan }
	if metres and (p.closest == nil or metres < (p.closest :: number)) then
		p.closest = math.floor(metres * 100) / 100
	end
end

function Profile.caught(p: Data, mood: string, plan: string)
	p.caught += 1
	p.last = { mood = mood, plan = plan }
end

function Profile.found(p: Data, id: string): boolean
	if table.find(p.finds, id) then
		return false
	end
	table.insert(p.finds, id)
	return true
end

return Profile
