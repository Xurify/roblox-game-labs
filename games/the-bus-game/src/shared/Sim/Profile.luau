--!strict
--[[ Profile: what stays when you leave: coins, parts, how often you brought which kid home, the log book. And the shop.
No Roblox globals. Everything a loaded save says is checked, so an old or broken one never stops the game. ]]
local Hand = require("./Hand")
local Own = require("./Own")
local Record = require("./Record")
local Keepsakes = require("./Keepsakes")
local Mess = require("./Mess")
local Town = require("../Town")
local Tune = require("./Tune")

local Profile = {}

export type Data = {
	v: number,
	coins: number,
	parts: { [string]: boolean },
	paint: string,
	small: { [string]: number },
	animal: string,
	stripe: number,
	home: { [string]: number }, -- kid -> how often it came home with you
	log: { [string]: boolean }, -- dangers you know
	trainee: string?, -- "driver" or "boss": what your crew decided about Benno in the spare raincoat
	stories: { [string]: number }, -- so many steps of each small story, Sim/Stories
	fakes: string?, -- what your crew decided on trip 20: "back" or "ship", in old saves "home" or "stay" (Sim/Stories)
	lean: number, -- what Nika leans to after her talks with your crew: above 0 she wants to give the walkie-talkie back
	choice: string?, -- "back" or "keep": how that ended
	kinds: { [string]: boolean }, -- ... and those whose kinder answer you found: the second half of the page
	best: number, -- the highest trip that was finished
	reached: number, -- 1, 6, 11 ...
	trips: number, -- all trips ever
	given: { [string]: boolean }, -- what somebody has handed to you: never twice (Sim/Hand)
	crews: { string }, -- "key:trip": how far you got with whom, the newest last (Sim/Record)
	done: { [string]: number }, -- how often you have done which job, up to three: after that nobody explains it any more
	album: { string }, -- the kids' drawings of you, "badger:3:cocoa:12" = animal, stripe, what for, trip. The newest last
	set: { [string]: number }, -- the settings, 0 to 1 each. Only what was changed
	kept: { [string]: string }, -- kid -> what it forgot on the bus while you were there. Only one of the crew keeps it
	keeps: { string }, -- what kids have left in your bus, the oldest first: Sim/Keepsakes. Never more than there are places
	dirt: { string }, -- what lies about in the bus you rode in last: Sim/Mess
}

Profile.ANIMALS = { "bear", "goose", "toad", "badger", "goat" }
Profile.STORIES = {
	trainee = 3,
	ira = 5,
	park = 5,
	lana = 5,
	nika = 6,
	greta = 3,
	sky = 5,
	benno = 1,
	boat = 4,
	pigeon = 4,
	ticket = 4,
} :: { [string]: number } -- how many steps each one has
local FAKES: { [string]: boolean } = { back = true, ship = true, home = true, stay = true }
Profile.PAINTS = { "sun", "mint", "rose", "sky", "plum", "ember" }

-- ---------------------------------------------------------------- the shop. round: exists from this round of building on
export type Part = { id: string, price: number, small: boolean?, two: boolean?, round: number }
Profile.PARTS = {
	{ id = "thermos", price = 25, small = true, round = 1 },
	{ id = "bell", price = 20, small = true, round = 1 },
	{ id = "bread", price = 20, small = true, round = 2 },
	{ id = "spare", price = 20, small = true, round = 2 },
	{ id = "paint", price = 80, round = 1 },
	{ id = "rack5", price = 120, round = 1 },
	{ id = "curtains", price = 160, round = 1 },
	{ id = "horns", price = 160, round = 1 },
	{ id = "rackfan", price = 200, round = 1 },
	{ id = "fuse4", price = 220, round = 1 },
	{ id = "lamps", price = 240, round = 1 },
	{ id = "rackup", price = 260, round = 1 },
	{ id = "cocoa2", price = 280, round = 1 },
	{ id = "seats", price = 320, round = 1 },
	{ id = "winch", price = 320, round = 1 },
	{ id = "door", price = 360, two = true, round = 1 },
	{ id = "stairs", price = 700, two = true, round = 2 },
	{ id = "floor2", price = 1400, two = true, round = 2 },
} :: { Part }

function Profile.part(id: any): Part?
	for _, p in Profile.PARTS do
		if p.id == id then
			return p
		end
	end
	return nil
end

function Profile.can(data: Data, id: any, round: number): boolean
	local p = Profile.part(id)
	if not p or p.round > round or data.coins < p.price then
		return false
	end
	if p.small then
		return (data.small[p.id] or 0) < 3
	end
	if p.id == "floor2" and not data.parts.stairs then
		return false
	end
	return p.id == "paint" or not data.parts[p.id]
end

function Profile.buy(data: Data, id: any, round: number): boolean
	if not Profile.can(data, id, round) then
		return false
	end
	local p = Profile.part(id) :: Part
	data.coins -= p.price
	if p.small then
		data.small[p.id] = (data.small[p.id] or 0) + 1
	elseif p.id == "paint" then
		local at = table.find(Profile.PAINTS, data.paint) or 1
		data.paint = Profile.PAINTS[at % #Profile.PAINTS + 1]
	else
		data.parts[p.id] = true
	end
	return true
end

-- After trip 1 and trip 2 Lou bolts something on for nothing: what you need on the next one (docs/polish.md, number 9).
-- mch_gift_1 is about the lamp, mch_gift_2 about the mugs. Gives back what it was, or nil when it is yours already
Profile.GIFTS = { "lamps", "cocoa2" }
function Profile.gift(data: Data, trip: number): string?
	local id = Profile.GIFTS[trip]
	if not id or data.parts[id] then
		return nil
	end
	data.parts[id] = true
	return id
end

function Profile.shop(data: Data, round: number): { any }
	local list = {}
	for _, p in Profile.PARTS do
		if p.round <= round then
			table.insert(list, {
				id = p.id,
				price = p.price,
				own = not p.small and p.id ~= "paint" and data.parts[p.id] == true,
				can = Profile.can(data, p.id, round),
			})
		end
	end
	return list
end
-- what hangs under the sheet: the cheapest big part of the next round
function Profile.sheet(round: number): string
	for _, p in Profile.PARTS do
		if p.round == round + 1 and not p.small then
			return p.id
		end
	end
	return "floor2"
end

-- ---------------------------------------------------------------- the kids you know. Each has four marks, the last one takes weeks
Profile.MARKS = { 1, 10, 50, 200 }
function Profile.marks(data: Data, kid: string): number
	local n = 0
	for i, need in Profile.MARKS do
		if (data.home[kid] or 0) >= need then
			n = i
		end
	end
	return n
end

-- ---------------------------------------------------------------- after a trip or a run
function Profile.earn(data: Data, coins: number, kids: { string })
	data.coins += math.max(0, math.floor(coins))
	for _, kid in kids do
		data.home[kid] = (data.home[kid] or 0) + 1
	end
end
function Profile.finished(data: Data, trip: number)
	data.trips += 1
	data.best = math.max(data.best, trip)
	-- the next stage can be the beginning of a run as soon as its first trip lies ahead
	data.reached = math.max(data.reached, trip // 5 * 5 + 1)
end

Profile.ALBUM = 40 -- so many drawings are kept, the oldest go first
function Profile.drawn(data: Data, animal: string, stripe: number, what: string, trip: number)
	table.insert(data.album, string.format("%s:%d:%s:%d", animal, stripe, what, trip))
	while #data.album > Profile.ALBUM do
		table.remove(data.album, 1)
	end
end
function Profile.learned(data: Data, jobs: { [string]: number }?)
	for job, n in jobs or {} do
		data.done[job] = math.min(3, (data.done[job] or 0) + n)
	end
end

-- ---------------------------------------------------------------- saving
function Profile.new(): Data
	return {
		v = 2,
		coins = 0,
		parts = {},
		paint = "sun",
		small = {},
		animal = "",
		stripe = 1,
		home = {},
		log = {},
		kinds = {},
		stories = {},
		lean = 0,
		best = 0,
		reached = 1,
		trips = 0,
		done = {},
		album = {},
		set = {},
		kept = {},
		keeps = {},
		dirt = {},
		given = {},
		crews = {},
	}
end

-- the sheet "Settings" (client/Ui/Board). true: something is different now
Profile.SET = { "sound", "music", "voices", "engine", "weather", "hands", "signs", "look", "bubbles", "radio", "still" }
function Profile.choose(data: Data, values: any): boolean
	local new = false
	if type(values) == "table" then
		for _, name in Profile.SET do
			local v = values[name]
			if type(v) == "number" and v == v then
				v = math.clamp(math.round(v * 100) / 100, 0, 1)
				new = new or data.set[name] ~= v
				data.set[name] = v
			end
		end
	end
	return new
end

local function whole(x: any, low: number, most: number): number
	if type(x) ~= "number" or x ~= x then
		return low
	end
	return math.clamp(math.floor(x), low, most)
end

function Profile.read(raw: any): Data
	local d = Profile.new()
	if type(raw) ~= "table" or raw.v ~= 2 then
		return d
	end
	d.coins = whole(raw.coins, 0, 1e9)
	d.best, d.trips = whole(raw.best, 0, 1e6), whole(raw.trips, 0, 1e9)
	d.reached = whole(raw.reached, 1, 1e6)
	d.reached = (d.reached - 1) // 5 * 5 + 1
	d.stripe = whole(raw.stripe, 1, 6)
	if table.find(Profile.ANIMALS, raw.animal) then
		d.animal = raw.animal
	end
	if table.find(Profile.PAINTS, raw.paint) then
		d.paint = raw.paint
	end
	local function each(from: any, f: (string, any) -> ())
		if type(from) == "table" then
			for k, v in from do
				if type(k) == "string" and #k < 24 then
					f(k, v)
				end
			end
		end
	end
	each(raw.parts, function(k, v)
		local p = Profile.part(k)
		if p and not p.small and v == true then
			d.parts[k] = true
		end
	end)
	each(raw.small, function(k, v)
		local p = Profile.part(k)
		if p and p.small then
			d.small[k] = whole(v, 0, 3)
		end
	end)
	each(raw.home, function(k, v)
		if Town.KIDS[k] then
			d.home[k] = whole(v, 0, 1e6)
		end
	end)
	each(raw.done, function(k, v)
		d.done[k] = whole(v, 0, 3)
	end)
	if type(raw.album) == "table" then
		for i = math.max(1, #raw.album - Profile.ALBUM + 1), #raw.album do
			local a = raw.album[i]
			if type(a) == "string" and string.match(a, "^%a+:%d:%a+:%d+$") then
				table.insert(d.album, a)
			end
		end
	end
	Profile.choose(d, raw.set)
	d.keeps = Keepsakes.read(raw.keeps)
	d.dirt = Mess.read(raw.dirt, Tune.MESS.MOST)
	-- until December 2026 somebody called Nikita had this place
	local trainee = if raw.trainee ~= nil then raw.trainee else raw.nikita
	d.trainee = if trainee == "driver" or trainee == "boss" then trainee else nil
	each(raw.kept, function(k, v)
		if Town.KIDS[k] and type(v) == "string" and Own.IS[v] then
			d.kept[k] = v
		end
	end)
	d.fakes = if type(raw.fakes) == "string" and FAKES[raw.fakes] then raw.fakes else nil
	d.lean = if type(raw.lean) == "number" and raw.lean == raw.lean
		then math.clamp(math.round(raw.lean), -12, 12)
		else 0
	d.choice = if raw.choice == "back" or raw.choice == "keep" then raw.choice else nil
	each(raw.stories, function(k, v)
		local most = Profile.STORIES[k]
		if most then
			d.stories[k] = whole(v, 0, most)
		end
	end)
	if type(raw.stories) == "table" and raw.stories.nikita ~= nil and raw.stories.trainee == nil then
		d.stories.trainee = whole(raw.stories.nikita, 0, Profile.STORIES.trainee)
	end
	-- the fork is behind them, but nobody knows how it ended: then she kept it, as she does when nobody says anything
	local nika = d.stories.nika or 0
	d.choice = if nika >= 4 then d.choice or "keep" else nil
	each(raw.kinds, function(k, v)
		if v == true then
			d.kinds[k] = true
		end
	end)
	each(raw.given, function(k, v)
		if v == true and Hand.find(k) then
			d.given[k] = true
		end
	end)
	d.crews = Record.read(raw.crews)
	each(raw.log, function(k, v)
		if v == true then
			d.log[k] = true
		end
	end)
	return d
end

-- Somebody played while the save could not be read: `session` began as a new profile. Both together, nothing is lost
function Profile.merge(saved: any, session: Data): Data
	local d = Profile.read(saved)
	local s = Profile.read(session)
	d.coins += s.coins
	d.trips += s.trips
	d.best, d.reached = math.max(d.best, s.best), math.max(d.reached, s.reached)
	if s.animal ~= "" then
		d.animal, d.stripe = s.animal, s.stripe
	end
	if s.paint ~= "sun" then
		d.paint = s.paint
	end
	for _, what in { "parts", "log", "kinds", "given" } do
		for id in (s :: any)[what] do
			(d :: any)[what][id] = true
		end
	end
	for id, n in s.small do
		d.small[id] = math.min(3, (d.small[id] or 0) + n)
	end
	for kid, what in s.kept do
		d.kept[kid] = what
	end
	for kid, n in s.home do
		d.home[kid] = (d.home[kid] or 0) + n
	end
	Profile.learned(d, s.done)
	for _, a in s.album do
		table.insert(d.album, a)
	end
	Profile.choose(d, s.set)
	for _, raw in s.keeps do
		local k = Keepsakes.unpack(raw)
		if k then
			Keepsakes.add(d.keeps, k.what, k.kid, k.look)
		end
	end
	-- the bus of this session is the newer one, if it has been anywhere
	if s.trips > 0 or #s.dirt > 0 then
		d.dirt = s.dirt
	end
	d.trainee = s.trainee or d.trainee
	d.fakes = s.fakes or d.fakes
	if (s.stories.nika or 0) > (d.stories.nika or 0) then
		d.lean, d.choice = s.lean, s.choice
	end
	d.crews = Record.join(d.crews, s.crews)
	for id, n in s.stories do
		d.stories[id] = math.max(d.stories[id] or 0, n)
	end
	return Profile.read(d) -- the limits again
end

return Profile
