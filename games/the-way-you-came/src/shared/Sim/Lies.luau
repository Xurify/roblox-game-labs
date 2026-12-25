--!strict
--[[ What the house lies about, night by night. The dolls and the red prints never lie, and no lie ever costs anything.

Lies.little(plan) -> { x, z }?      where the little house stands in the entrance hall: you are in it, and somebody looks in
Lies.rooms(plan) -> { number }      rooms that are another room when you look back
Lies.fools(night, won) -> boolean   the garden is not the garden yet. won = nights the player has ever won
]]
local Contract = require("../Contract")
local House = require("./House")

local Lies = {}
Lies.Half = 3.2 -- the table of the little house, from its middle to its edge
Lies.Exit = -34 -- z of the real way out of the false garden

local ROOMS: { [number]: number } = { [1] = 2 } -- how many rooms change

local function toYarn(plan: Contract.Night, x: number, z: number): number
	local best = math.huge
	for i = 2, #plan.route do
		local a, b = plan.route[i - 1], plan.route[i]
		local dx, dz = b.x - a.x, b.z - a.z
		local k = math.clamp(((x - a.x) * dx + (z - a.z) * dz) / math.max(dx * dx + dz * dz, 1e-6), 0, 1)
		best = math.min(best, math.sqrt((a.x + dx * k - x) ^ 2 + (a.z + dz * k - z) ^ 2))
	end
	return best
end

function Lies.little(plan: Contract.Night): { x: number, z: number }?
	if plan.night ~= 1 then
		return nil
	end
	local room = plan.rooms[1]
	local best: { x: number, z: number }?, worth = nil, 0
	-- far enough in that you stand between it and the front door: whoever looks in stands in the garden
	for x = room.x * 10 + Lies.Half + 1, (room.x + room.w) * 10 - Lies.Half - 1, 0.5 do
		for z = room.z * 10 + 11, (room.z + room.d) * 10 - Lies.Half - 1, 0.5 do
			local free = toYarn(plan, x, z) - 7.5 -- room to step aside for a doll
			for _, id in room.doors do
				local d = plan.doors[id]
				free = math.min(free, math.sqrt((d.x - x) ^ 2 + (d.z - z) ^ 2) - 8)
			end
			for _, it in room.items do
				free = math.min(free, math.sqrt((it.x - x) ^ 2 + (it.z - z) ^ 2) - 5.5)
			end
			for _, list in { plan.buttons, plan.traps } :: { any } do
				for _, o in list do
					free = math.min(free, math.sqrt((o.x - x) ^ 2 + (o.z - z) ^ 2) - 5)
				end
			end
			if free > worth then
				best, worth = { x = x, z = z }, free
			end
		end
	end
	return best
end

function Lies.rooms(plan: Contract.Night): { number }
	local most = ROOMS[plan.night] or 0
	local list: { number } = {}
	for i = #plan.route, 1, -1 do
		local p = plan.route[i]
		local r = House.roomAt(plan, p.x, p.z)
		if
			r
			and #list < most
			and r.kind ~= "hall"
			and r.kind ~= "entry"
			and r.kind ~= "court"
			and not table.find(list, r.id)
		then
			table.insert(list, r.id)
		end
	end
	return list
end

function Lies.fools(night: number, won: number): boolean
	return night == 2 and won < 2
end

return Lies
