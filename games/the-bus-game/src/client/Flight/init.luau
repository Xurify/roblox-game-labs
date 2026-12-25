--!strict
--[[ Flight: the bus in the air on trips 16 to 20. It gives the landscape's height and room for the wings to the bus, and leans it.
  local f = Flight.new(bus, road)
  f:step(dt)       once a frame, after road:step
  f.high           studs above the street, 0 on wheels
  f.bank           -1 to 1, how far it leans into a bend of the way. The camera takes both from Ride.now (Moments/Scenes) ]]
local Flight = {}
Flight.__index = Flight

export type Flight = typeof(setmetatable({} :: { bus: any, road: any, high: number, bank: number }, Flight))

function Flight.new(bus: any, road: any): Flight
	return setmetatable({ bus = bus, road = road, high = 0, bank = 0 }, Flight)
end

function Flight.step(self: Flight, dt: number)
	local road = self.road
	if road.kind ~= "SKY" then
		if self.high ~= 0 then
			self.high = 0
			self.bus:fly(1, 0)
		end
		return
	end
	self.high = road.lift or 0
	self.bus:fly(road.wings or 0, self.high)
	local k = math.clamp(self.high / 8, 0, 1)
	self.bank += ((road.pull or 0) * k - self.bank) * (1 - math.exp(-dt * 1.4))
end

return Flight
