--!strict
-- What stays between rounds: how many, how many won, the strongest fright. No Roblox globals.
local Config = require("../Config")
local Fright = require("./Fright")

local Profile = {}

export type Data = { v: number, rounds: number, wins: number, lost: number, best: number }
export type After = {
	record: boolean, -- a new strongest fright
	before: number,
	mark: number?, -- the next one
	unlocked: string?, -- a new thing stands in the house from the next round on
	nextIn: number?, -- rounds until the next new thing
}

function Profile.new(): Data
	return { v = 1, rounds = 0, wins = 0, lost = 0, best = 0 }
end

local function number(v: any, most: number): number
	return if type(v) == "number" and v == v then math.clamp(math.floor(v), 0, most) else 0
end

function Profile.read(raw: any): Data
	local d = Profile.new()
	if type(raw) == "table" then
		d.rounds = number(raw.rounds, 1e7)
		d.wins = number(raw.wins, 1e7)
		d.lost = number(raw.lost, 1e7)
		d.best = number(raw.best, 100)
	end
	return d
end

function Profile.merge(a: Data, b: Data)
	a.rounds = math.max(a.rounds, b.rounds)
	a.wins = math.max(a.wins, b.wins)
	a.lost = math.max(a.lost, b.lost)
	a.best = math.max(a.best, b.best)
end

function Profile.extras(rounds: number): { string }
	local list = {}
	for id, need in Config.Extras do
		if rounds >= need then
			table.insert(list, id)
		end
	end
	table.sort(list)
	return list
end

function Profile.finish(d: Data, won: boolean, best: number): After
	local before = d.best
	local had = #Profile.extras(d.rounds)
	d.rounds += 1
	if won then
		d.wins += 1
	else
		d.lost += 1
	end
	d.best = math.max(d.best, best)
	local unlocked: string? = nil
	local nextIn: number? = nil
	for id, need in Config.Extras do
		if need == d.rounds and #Profile.extras(d.rounds) > had then
			unlocked = id
		elseif need > d.rounds then
			nextIn = math.min(nextIn or 99, need - d.rounds)
		end
	end
	return { record = best > before, before = before, mark = Fright.mark(d.best), unlocked = unlocked, nextIn = nextIn }
end

-- autumn, winter, autumn ...
function Profile.family(d: Data): number
	return 1 + d.rounds % 2
end

-- how good the bots of the others are: easy at first, then it follows what you win and lose
function Profile.skill(d: Data): number
	if d.rounds == 0 then
		return 0.25
	end
	return math.clamp(0.4 + 0.07 * (d.wins - d.lost), 0.25, 0.9)
end

return Profile
