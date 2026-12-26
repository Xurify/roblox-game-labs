--!strict
--[[ Picture: what a kid has drawn on this trip, as one short word that fits into the save beside the kid's name (Sim/Keepsakes):
what is on it, and every jerk the bus left in it. Sim/Drawing makes it, client/Cosy/Draw draws it. No Roblox globals.

  Picture.pack(art) -> "ba2000" ..      Picture.read(word) -> art?      nil for whatever is not one
  Picture.steps(look) -> 5 to 7         in so many steps it grows; the last one is the whole picture
  Picture.house(home) -> art            the house as it really is
  Picture.wrong(home, rng) -> art       only for a fake: the number or the color belongs to somebody else
  Picture.fits(art, home) -> boolean    is this the house of whoever lives there? ]]
local Town = require("../Town")

local Picture = {}

export type Jerk = {
	step: number, -- so many steps were done when the bus shook
	way: number, -- 0 to 7: where the line shot off to
	hard: number, -- 1 a skid, 2 a bump
	made: number, -- what the kid made of it: 0 nothing, else Picture.MADE
}
export type Art = {
	topic: string,
	weather: string?, -- bus: "dry" "rain" "boat" "dive" "air"
	animals: { string }, -- who of the crew is on it
	kind: string?, -- friend: what the one beside it is
	color: string?, -- house: whose color it has
	number: string?, -- house: whose number stands on it
	lacks: boolean?, -- one color was gone, so it took another one
	neat: boolean?, -- drawn by somebody who never had to learn it
	jerks: { Jerk },
}

local TOPICS = { b = "bus", h = "house", s = "storm", y = "you", f = "friend", t = "tree", x = "believed", w = "whale" }
local WEATHER = { "dry", "rain", "boat", "dive", "air" }
local ANIMALS = { "bear", "goose", "toad", "badger", "goat" }
-- only ever add to the end: the number of a kind stands in saves
local KINDS = {
	"hare",
	"fox",
	"hedgehog",
	"duckling",
	"mouse",
	"owl",
	"cat",
	"frog",
	"goldfish",
	"pufferfish",
	"seahorse",
	"cow",
	"shark",
}
local LETTER: { [string]: string } = {}
for k, topic in TOPICS do
	LETTER[topic] = k
end
Picture.TOPICS, Picture.ANIMALS = LETTER, ANIMALS
Picture.MADE = { "flower", "bird", "snail", "star" }
Picture.JERKS = 3 -- more of them and nobody could tell what it was going to be

local function digit(list: { string }, what: string?): string
	return tostring(math.min(9, table.find(list, what or "") or 0))
end
-- "fam_07" -> "07", the Lantern House -> "00"
local function homeWord(home: string?): string
	return if home and #home == 6 then string.sub(home, 5, 6) else "00"
end
local function homeOf(word: string): string?
	local id = if word == "00" then "lantern" else "fam_" .. word
	return if Town.HOMES[id] then id else nil
end

function Picture.pack(a: Art): string
	local body
	if a.topic == "house" then
		body = homeWord(a.color) .. homeWord(a.number)
	elseif a.topic == "friend" then
		body = string.format("%02d00", table.find(KINDS, a.kind or "") or 0)
	else
		body = digit(WEATHER, a.weather) .. digit(ANIMALS, a.animals[1]) .. digit(ANIMALS, a.animals[2]) .. "0"
	end
	local letter: string = LETTER[a.topic] or "b"
	local word = letter .. body .. tostring((if a.lacks then 1 else 0) + (if a.neat then 2 else 0))
	for i = 1, math.min(#a.jerks, Picture.JERKS) do
		local j = a.jerks[i]
		word ..= string.format("%d%d%d%d", j.step, j.way, j.hard, j.made)
	end
	return word
end

function Picture.read(word: any): Art?
	if type(word) ~= "string" or #word > 6 + 4 * Picture.JERKS then
		return nil
	end
	local letter, body, flag, rest = string.match(word, "^(%l)(%d%d%d%d)([0-3])(%d*)$")
	local topic: string? = if letter then TOPICS[letter] else nil
	if not topic or not body or not rest or #rest % 4 ~= 0 then
		return nil
	end
	local n = tonumber(flag) or 0
	local art: Art = { topic = topic, animals = {}, jerks = {}, lacks = n % 2 == 1 or nil, neat = n >= 2 or nil }
	if topic == "house" then
		art.color, art.number = homeOf(string.sub(body, 1, 2)), homeOf(string.sub(body, 3, 4))
		if not art.color or not art.number then
			return nil
		end
	elseif topic == "friend" then
		art.kind = KINDS[tonumber(string.sub(body, 1, 2)) or 0] or "hare"
	else
		art.weather = WEATHER[tonumber(string.sub(body, 1, 1)) or 0]
		for i = 2, 3 do
			local animal = ANIMALS[tonumber(string.sub(body, i, i)) or 0]
			if animal then
				table.insert(art.animals, animal)
			end
		end
	end
	for i = 1, #rest, 4 do
		local step, way, hard, made = string.match(string.sub(rest, i, i + 3), "^([0-7])([0-7])([12])([0-4])$")
		if not step then
			return nil
		end
		table.insert(art.jerks, {
			step = tonumber(step) :: number,
			way = tonumber(way) :: number,
			hard = tonumber(hard) :: number,
			made = tonumber(made) :: number,
		})
	end
	return art
end

function Picture.steps(look: number): number
	return 5 + look % 3
end

-- ---------------------------------------------------------------- whose house
-- the number of a house stands in Town.HOMES since feat/bus-card-check. Without it a house is known by its color alone
local function numberOf(home: string?): number?
	local h: any = home and Town.HOMES[home]
	return h and h.number
end
local function colorOf(home: string?): string?
	local h = home and Town.HOMES[home]
	return if h then h.colour else nil
end
Picture.numberOf, Picture.colorOf = numberOf, colorOf

function Picture.house(home: string): Art
	return { topic = "house", color = home, number = home, animals = {}, jerks = {} }
end
function Picture.wrong(home: string, rng: any): Art
	local art = Picture.house(home)
	art.neat = true
	local others, far = {}, {}
	for id, h in Town.HOMES do
		if id ~= home then
			table.insert(others, id)
			-- a color nobody could argue about
			local d = 0
			for i = 1, 5, 2 do
				local a, b = string.sub(h.colour, i, i + 1), string.sub(colorOf(home) or "808080", i, i + 1)
				d += math.abs((tonumber(a, 16) or 0) - (tonumber(b, 16) or 0))
			end
			if d > 190 then
				table.insert(far, id)
			end
		end
	end
	table.sort(others)
	table.sort(far)
	if numberOf(home) and rng:chance(0.5) then
		art.number = rng:pick(others)
	else
		art.color = rng:pick(if #far > 0 then far else others)
	end
	return art
end
function Picture.fits(art: Art, home: string): boolean
	return art.topic ~= "house" or colorOf(art.color) == colorOf(home) and numberOf(art.number) == numberOf(home)
end

return Picture
