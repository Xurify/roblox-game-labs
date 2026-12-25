--!strict
--[[ Stations: on which roads of a plan a petrol station stands, and where (a share of the road). The simulation turns the bus in
there (Petrol) and the road keeps the ground there free, so both have to know the same places.
  Stations.of(plan, tune) -> { [leg]: share } ]]
local Stations = {}

function Stations.of(plan: any, tune: any): { [number]: number }
	local out: { [number]: number } = {}
	if plan.trip < tune.FUEL_FROM or plan.sunny then
		return out
	end
	local fit: { number }, home = {}, 1
	for i, l in plan.legs do
		if l.stop.kind == "home" and home == 1 then
			home = i
		end
		if i > 1 and i < #plan.legs and not l.wave and not l.change and not l.turn and l.seconds >= tune.SHORT then
			table.insert(fit, i)
		end
	end
	-- one after the first home, one on the last stretch
	for _, i in fit do
		if i > home then
			out[i] = tune.STATION_AT
			break
		end
	end
	if #fit > 0 then
		out[fit[#fit]] = tune.STATION_AT
	end
	return out
end

return Stations
