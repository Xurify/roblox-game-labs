--!strict
--[[ What is remembered between visits. Being caught never takes anything away.

Profile.new() -> Data            Profile.read(raw) -> Data   anything in, something usable out (old saves keep their settings)
Profile.win(p, result) -> gift?, paint?, best   a night is done; also fills result.best and result.gift
Profile.pour(p, buttons) -> paint?   into the jar
Profile.set(p, settings)         sound, scary, look, captions: booleans or numbers
Profile.setPaint(p, name) -> boolean
Profile.glass(jar) -> 0..1       how full the jar looks: the way from the last paint to the next, 1 when you have them all
Profile.merge(p, other)          two servers at once: nobody loses anything
]]
local Config = require("../Config")
local Contract = require("../Contract")

local Profile = {}

-- By night: what the rescued person gives you.
Profile.gifts = { "scarf", "hat", "lantern", "wings", "hands" }
-- The first is there from the start, the others at Config.Jar buttons.
Profile.paints = { "wood", "china", "gold", "moss", "lacquer" }

export type Data = {
	v: number,
	nights: number, -- the highest night won; nights + 1 can be played
	stars: { number }, -- by night: 1 person, 2 treasure, 4 the third goal, added up
	best: { number }, -- by night: seconds, 0 = none
	gifts: { string },
	jar: number, -- buttons, all of them
	paints: { string },
	paint: string,
	caught: number,
	settings: { [string]: any },
}

local DEFAULTS: { [string]: any } = { sound = true, scary = 2, look = 1, captions = false }

function Profile.new(): Data
	return {
		v = 2,
		nights = 0,
		stars = {},
		best = {},
		gifts = {},
		jar = 0,
		paints = { "wood" },
		paint = "wood",
		caught = 0,
		settings = table.clone(DEFAULTS),
	}
end

local function whole(v: any, low: number, high: number): number?
	return if type(v) == "number" and v == v then math.clamp(math.floor(v), low, high) else nil
end

function Profile.set(p: Data, settings: any)
	if type(settings) ~= "table" then
		return
	end
	for key, old in DEFAULTS do
		local v = settings[key]
		if type(v) == "boolean" then
			p.settings[key] = v
		elseif type(v) == "number" and v == v and type(old) ~= "boolean" then
			p.settings[key] = math.clamp(v, 0, 10)
		elseif type(v) == "number" and v == v then
			p.settings[key] = math.clamp(v, 0, 1)
		end
	end
end

local function fill(p: Data): string?
	local new: string? = nil
	for i, name in Profile.paints do
		if p.jar >= (Config.Jar[i - 1] or 0) and not table.find(p.paints, name) then
			table.insert(p.paints, name)
			new = name
		end
	end
	if new then
		p.paint = new
	end
	return new
end

function Profile.glass(jar: number): number
	local from = 0
	for _, to in Config.Jar do
		if jar <= to then
			return math.max(0, jar - from) / (to - from)
		end
		from = to
	end
	return 1
end

function Profile.pour(p: Data, buttons: number): string?
	p.jar = math.min(1e7, p.jar + math.max(0, math.floor(buttons)))
	return fill(p)
end

function Profile.read(raw: any): Data
	local p = Profile.new()
	if type(raw) ~= "table" then
		return p
	end
	p.caught = whole(raw.caught, 0, 1e7) or 0
	if raw.v ~= 2 then
		-- the first game had floors, not nights: only how it was set up still means something
		Profile.set(p, { captions = raw.captions, scary = raw.strength })
		return p
	end
	Profile.set(p, raw.settings)
	p.nights = whole(raw.nights, 0, 100000) or 0
	p.jar = whole(raw.jar, 0, 1e7) or 0
	local function list(from: any, into: { number }, high: number)
		if type(from) == "table" then
			for i = 1, math.min(p.nights, 1000) do
				into[i] = whole(from[i], 0, high) or 0
			end
		end
	end
	list(raw.stars, p.stars, 7)
	list(raw.best, p.best, 1e6)
	if type(raw.gifts) == "table" then
		for _, g in Profile.gifts do
			if table.find(raw.gifts, g) then
				table.insert(p.gifts, g)
			end
		end
	end
	fill(p)
	p.paint = "wood"
	if type(raw.paint) == "string" and table.find(p.paints, raw.paint) then
		p.paint = raw.paint
	end
	return p
end

function Profile.win(p: Data, r: Contract.Result): (string?, string?, boolean)
	local n = r.night
	local bits = 1 + (if r.stars[2] then 2 else 0) + (if r.stars[3] then 4 else 0)
	-- a tester may have jumped ahead: no holes
	for i = 1, n do
		p.stars[i] = p.stars[i] or 0
		p.best[i] = p.best[i] or 0
	end
	p.stars[n] = bit32.bor(p.stars[n], bits)
	local seconds = math.max(1, math.floor(r.seconds))
	local best = p.best[n] == 0 or seconds < p.best[n]
	if best then
		p.best[n] = seconds
	end
	p.nights = math.max(p.nights, n)
	local gift: string? = Profile.gifts[n]
	if gift and table.find(p.gifts, gift) then
		gift = nil
	elseif gift then
		table.insert(p.gifts, gift)
	end
	local paint = Profile.pour(p, r.buttons)
	r.best = best
	r.gift = gift
	return gift, paint, best
end

function Profile.setPaint(p: Data, name: any): boolean
	if type(name) == "string" and table.find(p.paints, name) then
		p.paint = name
		return true
	end
	return false
end

function Profile.merge(p: Data, other: Data)
	p.nights = math.max(p.nights, other.nights)
	p.jar = math.max(p.jar, other.jar)
	p.caught = math.max(p.caught, other.caught)
	for i = 1, math.min(p.nights, 1000) do
		p.stars[i] = bit32.bor(p.stars[i] or 0, other.stars[i] or 0)
		local a, b = p.best[i] or 0, other.best[i] or 0
		p.best[i] = if a == 0 then b elseif b == 0 then a else math.min(a, b)
	end
	for _, g in other.gifts do
		if not table.find(p.gifts, g) then
			table.insert(p.gifts, g)
		end
	end
	local paint = p.paint
	fill(p)
	p.paint = paint
end

return Profile
