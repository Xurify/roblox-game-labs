--!strict
--[[ Funnel: where people stop playing. The steps of somebody's first three trips, counted once each by server/Count.
Every step is something the player did or reached. Never renumber them: Roblox keeps the history by number, so new steps go
to the end. No Roblox globals.

  Funnel.step(user, trips, topic, data) -> number?, string?     topic, data: what the rules just said. trips: finished before ]]
local Funnel = {}

Funnel.TRIPS = 3
Funnel.PARTS = { "at the wheel", "drove off", "first stop", "let someone on", "first kid home", "done" }
Funnel.JOINED = 1

function Funnel.number(trip: number, part: number): number
	return Funnel.JOINED + (trip - 1) * #Funnel.PARTS + part
end
function Funnel.name(trip: number, part: number): string
	return string.format("Trip %d: %s", trip, Funnel.PARTS[part])
end

local function part(user: number, topic: string, data: any): number?
	if topic == "wheel" and data.user == user then
		return 1
	elseif topic == "phase" and data.phase == "road" and data.leg == 1 then
		return 2
	elseif topic == "phase" and data.phase == "stop" and data.leg == 1 then
		return 3
	elseif topic == "board" then
		return 4
	elseif topic == "off" and data.home then
		return 5
	elseif topic == "ticket" then
		return 6
	end
	return nil
end

function Funnel.step(user: number, trips: number, topic: string, data: any): (number?, string?)
	local n = part(user, topic, data)
	if not n then
		return nil, nil
	end
	-- the report comes when the trip is already counted
	local trip = if topic == "ticket" then trips else trips + 1
	if trip < 1 or trip > Funnel.TRIPS then
		return nil, nil
	end
	return Funnel.number(trip, n), Funnel.name(trip, n)
end

return Funnel
