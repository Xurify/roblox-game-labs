--!strict
--[[ Stop 1, the shelter. Somebody waits in the rain. Take them along.
One rule: whoever you ask walks with you, as long as you do not run too far ahead. One at a time for each player.
No Roblox globals. Studs as in BusPlan. ]]
local Rng = require("../Rng")

local Shelter = {
	id = "Shelter",
	number = 1,
	leg = "sea" :: "sea",
	seconds = 60,
}

Shelter.PACE = 13 -- studs a second with you. You walk 14: whoever just walks back never loses anybody
Shelter.LOSE = 24 -- farther ahead than this and they sit down where they are
Shelter.ASK = 9
Shelter.HOME = { x = 13, z = -16 } -- near enough to the door: they get on by themselves
Shelter.HOME_RANGE = 7

export type Spot = { x: number, z: number, face: number, what: string } -- what: bench, box, tree, rock
export type Plan = { spots: { Spot }, rain: number }

-- the shelter itself stands straight ahead of the door. Others wait farther away, each with a small light
local AWAY: { Spot } = {
	{ x = 44, z = -52, face = 0.6, what = "box" },
	{ x = 58, z = 6, face = -0.9, what = "tree" },
	{ x = 40, z = 24, face = -1.2, what = "rock" },
	{ x = 74, z = -34, face = 0.2, what = "tree" },
	{ x = 62, z = -68, face = 0.8, what = "rock" },
}

function Shelter.plan(order: { seed: number, players: number, hard: number, most: number }): Plan
	local rng = Rng.new(order.seed)
	local spots: { Spot } = { { x = 31, z = -17, face = 0, what = "bench" } }
	local away = rng:shuffle(table.clone(AWAY))
	for i = 2, order.most do
		-- the first time ever they all sit together
		if order.hard < 0.1 then
			table.insert(spots, { x = 31, z = -17 + (if i == 2 then 5 else -5), face = 0, what = "bench" })
		else
			table.insert(spots, away[i - 1])
		end
	end
	return { spots = spots, rain = 0.5 + order.hard * 0.5 }
end

export type One = { x: number, z: number, with: number?, on: boolean }
export type State = { list: { One } }

function Shelter.start(plan: Plan): State
	local list = {}
	for i, s in plan.spots do
		list[i] = { x = s.x, z = s.z, with = nil, on = false }
	end
	return { list = list }
end

local function far(ax: number, az: number, bx: number, bz: number): number
	return math.sqrt((ax - bx) ^ 2 + (az - bz) ^ 2)
end

-- who = a player's number, x and z = where they stand
function Shelter.ask(state: State, i: number, who: number, x: number, z: number): boolean
	local one = state.list[i]
	if not one or one.on or one.with or far(one.x, one.z, x, z) > Shelter.ASK + 4 then
		return false
	end
	for _, o in state.list do
		if o.with == who then
			return false
		end
	end
	one.with = who
	return true
end

export type News = { what: "on" | "lost", i: number, x: number, z: number }

function Shelter.step(state: State, dt: number, people: { [number]: { x: number, z: number } }): { News }
	local news: { News } = {}
	for i, one in state.list do
		local who = one.with
		if who and not one.on then
			local p = people[who]
			local d = if p then far(one.x, one.z, p.x, p.z) else 1e9
			if d > Shelter.LOSE then
				one.with = nil
				table.insert(news, { what = "lost" :: "lost", i = i, x = one.x, z = one.z })
			elseif p then
				if d > 4 then
					local go = math.min(Shelter.PACE * dt, d - 4)
					one.x += (p.x - one.x) / d * go
					one.z += (p.z - one.z) / d * go
				end
				if far(one.x, one.z, Shelter.HOME.x, Shelter.HOME.z) < Shelter.HOME_RANGE then
					one.on, one.with = true, nil
					table.insert(news, { what = "on" :: "on", i = i, x = one.x, z = one.z })
				end
			end
		end
	end
	return news
end

return Shelter
