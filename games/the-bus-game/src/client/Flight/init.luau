--!strict
--[[ Flight: the bus in the air. It gives the landscape's height and room for the balloon to the bus, and leans it.
  local f = Flight.new(bus, road)
  f:step(dt, blimp?, sacks?)   once a frame, after road:step. blimp = state.blimp
  f:rest(figures)              kids who sit at a window look down at the clouds now and then
  f.high           studs above the street, 0 on wheels
  f.bank           -1 to 1, how far it leans into a bend of the way. The camera takes both from Ride.now (Moments/Scenes)
  f.off            set it: called when the wheels leave the ground for the first time on a trip ]]
local Flight = {}
Flight.__index = Flight

export type Flight = typeof(setmetatable(
	{} :: {
		bus: any,
		road: any,
		high: number,
		bank: number,
		fire: number,
		sink: number,
		left: boolean,
		off: (() -> ())?,
		nextLook: number,
	},
	Flight
))

function Flight.new(bus: any, road: any): Flight
	return setmetatable({
		bus = bus,
		road = road,
		high = 0,
		bank = 0,
		fire = 1,
		sink = 0,
		left = false,
		off = nil :: (() -> ())?,
		nextLook = 0,
	}, Flight)
end

function Flight.step(self: Flight, dt: number, blimp: any?)
	local road = self.road
	if road.kind ~= "SKY" then
		if self.high ~= 0 or self.left then
			self.high, self.left = 0, false
			self.bus:fly(1, 0)
		end
		return
	end
	if not blimp then
		self.left = false -- on its wheels: the next time counts again
	end
	-- it sinks as slowly as a fire burns down, and a gust pushes it down for a moment
	local want = if blimp then blimp.heat * (if blimp.heavy > 0 then 0.35 else 1) else 1
	self.fire += (want - self.fire) * (1 - math.exp(-dt * 0.8))
	road.fire = self.fire
	self.high = road.lift or 0
	self.bus:fly(road.room or 0, self.high)
	if blimp and self.high > 0.6 and not self.left then
		self.left = true
		if self.off then
			self.off()
		end
	end
	local k = math.clamp(self.high / 8, 0, 1)
	-- an open seam pulls it to one side
	local lean = (road.pull or 0) + (if blimp and blimp.hole then 0.45 else 0)
	self.bank += (lean * k - self.bank) * (1 - math.exp(-dt * 1.4))
end

function Flight.rest(self: Flight, figures: { [any]: any }, now: number)
	if self.high < 6 or now < self.nextLook then
		return
	end
	self.nextLook = now + 1.6 + math.random() * 2.4
	local calm: { any } = {}
	for _, fig in figures do
		local f = fig.f
		if f and f.root and not fig.want and not fig.up and math.abs(f.root.Position.X) > 5.5 then
			table.insert(calm, f)
		end
	end
	if #calm > 0 then
		local f = calm[math.random(#calm)]
		local p: Vector3 = f.root.Position
		f.gaze = { at = p + Vector3.new(if p.X > 0 then 16 else -16, -15, -7) }
		f.nextGaze = f.t + 3 + math.random() * 2
	end
end

return Flight
