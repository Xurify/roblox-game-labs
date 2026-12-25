--!strict
--[[ Scenes: every change in the order of a trip, for everybody on board at once. Ride tells what the server said, this decides
how it feels: the picture, the light, the weight of the bus, and the sound that belongs to it.
Nothing here stops the game. A moment that moves the picture is short, any key ends it, and the calm setting has a small version.

  Scenes.before(hook, Ride, sound)   before anything is built: the title picture stands already behind the wet glass
  Scenes.start()                     lights and prints are made
  Scenes.moment(name, data) -> s     kit.moment. Gives back how long the picture is busy
  Scenes.hear(topic, data)           what the server said, after Ride has done its part
  Scenes.step(dt)                    once a frame ]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BusPlan = require(ReplicatedStorage.Shared.BusPlan)
local Glide = require(ReplicatedStorage.Shared.Sim.Glide)
local Shots = require(ReplicatedStorage.Shared.Sim.Shots)
local Client = script.Parent.Parent
local Hands = require(Client.Hands)
local Look = require(Client.Road.Look)
local Moments = require(script.Parent)
local Carry = require(script.Parent.Carry)
local Chase = require(Client.Crew.Chase)
local Prints = require(script.Parent.Prints)

local Scenes = {}
local Rig, Mood = Moments.rig, Moments.mood
local v3 = Vector3.new
local clamp, exp, sin = math.clamp, math.exp, math.sin
local rgb = Color3.fromRGB
local me = Players.LocalPlayer

local hook: any
local Ride: any
local sound: any
local trip: any -- Sounds/Trip: what sounds by itself
local waiting = true -- the title is there
local DOOR = BusPlan.DOOR.Position

local function hear(name: string, at: Vector3?, volume: number?)
	if hook and hook.deps then
		hook.deps.sound(name, at, volume)
	end
end
local function call(o: any, name: string, ...: any): any
	return hook.guard(name, o and o[name], o, ...)
end
local function now(): any
	return Ride.now()
end
local function later(seconds: number, f: () -> ())
	task.delay(seconds, function()
		hook.guard("later", f)
	end)
end
-- somebody else on this bus, if there is anybody
local function friend(): Vector3?
	local best, near = nil :: Vector3?, 60
	for _, p in Players:GetPlayers() do
		local c = if p ~= me then p.Character else nil
		local root = c and c:FindFirstChild("HumanoidRootPart") :: BasePart?
		if root then
			local d = (root.Position - Rig.head.Position).Magnitude
			if d < near and d > 3 then
				best, near = root.Position + v3(0, 2.2, 0), d
			end
		end
	end
	return best
end
-- everybody looks at each other for a moment: who sits at the wheel keeps the road
local function glance(seconds: number)
	if not Hands.driving and not Rig.calm and friend() then
		Rig.notice(friend, seconds)
	end
end

-- ---------------------------------------------------------------- light that belongs to a moment
local function lamp(name: string, angle: number, range: number, color: Color3): (Part, SpotLight)
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = true, false, false, false, false
	p.Transparency = 1
	p.Size = v3(0.2, 0.2, 0.2)
	local l = Instance.new("SpotLight")
	l.Face = Enum.NormalId.Front
	l.Angle, l.Range, l.Color = angle, range, color
	l.Brightness, l.Enabled = 0, false
	l.Parent = p
	return p, l
end
local WARM = rgb(255, 196, 128)
-- what falls through the open door: the light of the place
local spill, spillLight = lamp("DoorLight", 46, 46, WARM)
spill.CFrame = CFrame.lookAt(DOOR + v3(17, 7.5, -2.5), DOOR + v3(-5, 1.2, 0.8))
-- and a small lamp over the step, so that whoever stands in front of the door can be seen
local porch, porchLight = lamp("StepLight", 100, 24, rgb(255, 204, 144))
porch.CFrame = CFrame.lookAt(DOOR + v3(-1, 9, 0), DOOR + v3(6.5, 1.5, 0))
-- what comes through the windscreen and wanders to the back: the evening behind the gate, Lou's lamps, the end of the storm
local flood, floodLight = lamp("Flood", 74, 60, WARM)
local spillK = 0
type Sweep = { t: number, long: number, power: number, color: Color3, from: number, to: number }
local sweep: Sweep? = nil
local function shine(color: Color3, power: number, seconds: number, from: number?, to: number?)
	sweep = { t = 0, long = seconds, power = power, color = color, from = from or -52, to = to or 30 }
end

-- the colour of a place is the colour of its strongest lamps
local function colourOf(place: any): Color3
	local r, g, b, sum = 0, 0, 0, 0
	local model = place and place.model
	if typeof(model) == "Instance" then
		for _, d in model:GetDescendants() do
			if d:IsA("Light") and d.Enabled then
				local k = d.Brightness * (d :: any).Range
				r, g, b, sum = r + d.Color.R * k, g + d.Color.G * k, b + d.Color.B * k, sum + k
			end
		end
	end
	if sum < 1 then
		return rgb(226, 206, 214)
	end
	local h, s, v = Color3.new(r / sum, g / sum, b / sum):ToHSV()
	return Color3.fromHSV(h, math.min(0.6, s), math.max(v, 0.95))
end

-- ---------------------------------------------------------------- the gate in front of the bus
local gate = { k = 0, to = 0 }
local function setGate(k: number)
	local shop = hook.shop
	if not shop then
		return
	end
	local at = shop.model:GetPivot().Position
	call(shop, "gate", k)
	-- Ride rolls the hall away by the places it wrote down at the start
	local off = shop.roll and shop.roll.off
	if off then
		for _, g in shop.gates or {} do
			if off[g.part] then
				off[g.part] = g.part.CFrame - at
			end
		end
	end
end

-- ---------------------------------------------------------------- the title, and into the bus
local SHOT = Shots.TITLE
local function titleShot(t: number): { number }
	local k = if Rig.calm then 0 else 1
	if Ride and Ride.viewing then
		local o = Shots.OUTSIDE
		return Rig.pose(
			v3(o[1] + sin(t * 0.13) * 1.6 * k, o[2] + sin(t * 0.21) * 0.35 * k, o[3] + sin(t * 0.09) * 1.2 * k),
			v3(o[4], o[5], o[6]),
			0,
			o[7]
		)
	end
	return Rig.pose(
		v3(
			SHOT[1] + sin(t * 0.23) * 0.5 * k,
			SHOT[2] + sin(t * 0.37) * 0.1 * k,
			SHOT[3] - (1 - exp(-t * 0.35)) * 1.5 * k
		),
		v3(SHOT[4] + sin(t * 0.19) * 0.7 * k, SHOT[5], SHOT[6]),
		sin(t * 0.23) * 0.004 * k,
		SHOT[7]
	)
end

local moments: { [string]: (any) -> number? } = {}
function moments.title()
	return 0
end
-- somebody sits down at the wheel: the engine starts
function moments.ignite()
	local cold = trip and trip.state().engine == 0
	if trip then
		trip.start(cold)
	end
	if cold then
		-- it coughs, thinks about it, and runs. The lamps feel it, too
		hear("engine_cough")
		for i, at in { 0.12, 0.42, 0.7 } do
			later(at, function()
				Mood.kick("bright", -0.05 - 0.01 * i)
				Mood.to({ bright = 0 }, 0.35)
				Rig.nod(0.05 + 0.02 * i)
			end)
		end
		later(1.2, function()
			Rig.nod(0.16)
			if trip then
				trip.shake(0.8)
			end
		end)
	end
	return 0
end

-- out through the door backwards: you stand beside the bus and see where to get on
function moments.enter(d: any)
	waiting = false
	if d and d.cut then
		-- the title stood outdoors and a dark moment lies between: you simply stand beside the bus
		Rig.track(nil, 0.01)
		Rig.place()
		return 0
	end
	local shot = Shots.ENTER
	Moments.play({
		name = "enter",
		length = shot.length,
		big = true,
		track = Glide.track(if Rig.calm then shot.calm else shot.keys),
		enter = shot.enter,
		leave = shot.leave,
	})
	task.defer(function()
		if Moments.big() then
			Hands.away(true) -- Main gives them free in the same breath
		end
	end)
	return 1
end

-- the gate goes up, the evening comes in through every window
function moments.leave()
	gate.k, gate.to = 0, 1
	setGate(0.001)
	hear("engine_rev")
	later(0.1, function()
		Rig.nod(-0.14)
	end)
	call(hook.shop, "tap")
	shine(rgb(255, 190, 116), 2.6, 3.2)
	Mood.kick("bright", 0.03)
	Mood.to({ bright = 0 }, 1.6)
	return 0
end

-- ---------------------------------------------------------------- a stop
function moments.arrive()
	Rig.nod(0.2)
	hear("bus_dip", v3(6, 0, -14))
	hear("clink", BusPlan.TEA.Position)
	return 0
end

-- ---------------------------------------------------------------- the storm
local caught = false
function moments.wave(d: any)
	if d and d.on then
		hear("siren", v3(-30, 20, 60))
		Rig.nod(0.12)
		Mood.to({ saturation = -0.1, contrast = 0.05 }, 3)
	else
		Mood.to({ saturation = 0, contrast = 0 }, 2)
	end
	return 0
end
-- into the covered bridge: everything stops. Only drops, and everybody breathes
function moments.bridge()
	if trip then
		trip.cover(6)
	end
	hear("bridge_in")
	Mood.kick("bright", -0.06)
	Mood.to({ bright = 0, saturation = 0.05, contrast = 0 }, 1.4)
	later(1.1, function()
		hear("all_breathe")
		glance(1.8)
	end)
	return 0
end
function moments.caught()
	caught = true
	hear("storm_hit")
	Rig.nod(0.42)
	if trip then
		trip.shake(1)
	end
	Mood.kick("bright", -0.12)
	Mood.to({ bright = -0.02, saturation = -0.16, contrast = 0.08 }, 1.2)
	Prints.come(hear)
	return 0
end
-- everybody pulled together, and it lets go
function moments.free()
	caught = false
	hear("storm_free")
	Prints.leave(0)
	Rig.nod(-0.3)
	shine(rgb(255, 214, 150), 3, 2.6)
	Mood.kick("bright", 0.07)
	Mood.to({ bright = 0, saturation = 0, contrast = 0 }, 1.5)
	later(0.5, function()
		glance(2)
	end)
	return 0
end
-- the end of a shift. Nobody loses: the storm takes the bus under its arm and carries it home to Lou
function moments.over()
	caught = false
	hear("storm_carry")
	Prints.leave(0.4)
	Rig.nod(-0.35)
	Carry.start(hook.deps.things, hook.deps.parent, hook.deps.bus)
	Mood.to({ bright = 0.015, saturation = 0.06, contrast = 0 }, 2)
	return 0
end
function moments.again()
	return 0
end

-- ---------------------------------------------------------------- wheels, floats
function moments.boat(d: any)
	local n = now()
	local leg = n.plan and n.state and n.plan.legs[n.state.leg]
	local fromAir = d.to == "dry" and leg ~= nil and leg.land == "SKY"
	hear(
		if d.to == "dive"
			then "to_dive"
			elseif d.from == "dive" then (if d.to == "dry" then "to_wheels" else "to_surface")
			elseif d.to == "air" then "to_blimp"
			elseif fromAir then "from_blimp"
			elseif d.to == "dry" then "to_wheels"
			else "to_boat"
	)
	if d.to == "dive" or d.from == "dive" then
		-- the nose goes down into it, or up out of it
		local down = if d.to == "dive" then 1 else -1
		Rig.nod(0.5 * down)
		later(1.6, function()
			Rig.nod(0.32 * down)
		end)
	end
	Rig.nod(0.3)
	later(0.9, function()
		Rig.nod(-0.16)
	end)
	local shot = if d.to == "air" then Shots.BLIMP else Shots.BOAT
	if not (d.to == "boat" or d.to == "air") or d.from == "dive" or Rig.calm then
		return 0
	end
	local function play()
		Moments.play({
			name = if d.to == "air" then "blimp" else "boat",
			outside = true,
			length = shot.length,
			track = Glide.track(shot.keys),
			enter = shot.enter,
			leave = shot.leave,
		})
	end
	-- alone you have only just got up from the wheel, and sit down again at once. The balloon does not wait for a view that is still
	if Rig.resting() or d.to == "air" and Rig.free() then
		play()
		return shot.length
	end
	return 0
end

-- the wheels leave the ground: the nose comes up a little, and for a moment it is brighter
function moments.liftoff()
	Rig.nod(-0.22)
	later(1.1, function()
		Rig.nod(0.1)
	end)
	Mood.kick("bright", 0.03)
	Mood.to({ bright = 0 }, 1.5)
	shine(rgb(255, 226, 176), 1.6, 2)
	return 0
end

-- trip 20: the little bus of the fakes goes home. Whoever stands outside looks after it
function moments.wreck()
	shine(rgb(214, 240, 170), 2, 2.4)
	Mood.kick("bright", 0.05)
	Mood.to({ bright = 0 }, 1.5)
	local shot = Shots.WRECK
	local p = Rig.shown.Position
	local outside = math.abs(p.X) > BusPlan.WIDTH / 2 or math.abs(p.Z) > BusPlan.LENGTH / 2
	if outside and not Rig.calm and Rig.resting() then
		Moments.play({
			name = "wreck",
			outside = true,
			length = shot.length,
			track = Glide.track(shot.keys),
			enter = shot.enter,
			leave = shot.leave,
		})
		return shot.length
	end
	return 0
end

-- ---------------------------------------------------------------- small ones
local function nod(k: number, shake: number?): (any) -> number
	return function(_: any)
		Rig.nod(k)
		if shake and trip then
			trip.shake(shake)
		end
		return 0
	end
end
moments.plop = nod(0.1)
moments.sat = nod(0.34, 0.9)
moments.foam = nod(0.12)
moments.inbox = nod(0.25)
moments.spill = nod(0.06)
moments.broken = nod(0.3, 1)
moments.curl = function(d: any)
	if d and d.user == me.UserId then
		-- the hood snaps shut
		Mood.kick("bright", -0.3)
		Mood.to({ bright = -0.05, saturation = -0.12 }, 0.7)
		Rig.nod(0.3)
	end
	return 0
end
moments.getup = function(d: any)
	if d and d.user == me.UserId then
		Mood.kick("bright", 0.1)
		Mood.to({ bright = 0, saturation = 0 }, 0.8)
		Rig.nod(-0.2)
		later(0.2, function()
			glance(1.6)
		end)
	end
	return 0
end
moments.rope = function(d: any)
	-- the server has put me inside already. The picture runs after the bus, jumps onto the back step and comes in at the back
	if d and d.from then
		local way = Chase.new(d.from, now().state.mode == "boat")
		local keys = {}
		local n = math.ceil(way.long / 0.11)
		for i = 0, n do
			local t = way.long * i / n
			local foot, ahead, high = way.at(t)
			local bob = if Rig.calm or high then 0 else (if i % 2 == 0 then 0.16 else -0.16)
			-- the eyes are on the back door as soon as it can be seen
			local seen = clamp((foot.Z - 22) / 10, 0, 1)
			local look = (foot + ahead * 9):Lerp(v3(0, 1, 16), seen)
			keys[i + 1] = { t, foot.X, foot.Y + 5.3 + bob, foot.Z, look.X, look.Y + 4.2, look.Z, 74 }
		end
		Moments.play({ name = "rope", length = way.long, track = Glide.track(keys), enter = 0.15, leave = 0.35 })
		later(way.long - 0.4, function()
			Rig.nod(0.3)
		end)
		return way.long
	end
	local from = d and d.from or Rig.shown.Position
	local shot = Shots.ROPE
	local to = if d and d.how == "back" then BusPlan.BACK_LOCK.Position - v3(0, 0, 3) else BusPlan.IN
	from = v3(from.X, from.Y + 3.4, from.Z)
	to += v3(0, 4.9, 0)
	if (from - to).Magnitude < 3 then
		return 0
	end
	local keys = {}
	for i = 0, 4 do
		local k = i / 4
		local p = from:Lerp(to, k) + v3(0, sin(k * math.pi) * (if Rig.calm then 0.5 else shot.high) * 0.4, 0)
		local look = to + (to - from).Unit * 6
		keys[i + 1] = { k * shot.length, p.X, p.Y, p.Z, look.X, look.Y - 1, look.Z, 74 }
	end
	Moments.play({
		name = "rope",
		length = shot.length,
		track = Glide.track(keys),
		enter = shot.enter,
		leave = shot.leave,
	})
	later(shot.length - 0.1, function()
		Rig.nod(0.3)
	end)
	return shot.length
end
-- a sleeping kid in your arms: everything whispers
moments.lift = function(d: any)
	if sound then
		sound.hush(0.45, 2.5)
	end
	if d and d.by == me.UserId then
		Mood.kick("bright", 0.02)
		Mood.to({ bright = 0 }, 1.5)
	end
	return 0
end
moments.handover = function()
	Mood.kick("bright", 0.035)
	Mood.to({ bright = 0 }, 1.8)
	return 0
end

function Scenes.moment(name: string, data: any?): number
	local f = moments[name]
	return if f then f(data) or 0 else 0
end

-- ---------------------------------------------------------------- what the server said
local before = ""
local topics: { [string]: (any) -> () } = {}
local function atLous()
	-- home. The lamps of the hall slide through the bus from the front to the back, the gate falls shut behind it
	if not waiting and before ~= "workshop" and before ~= "" then
		hear("lou_in")
		Rig.nod(0.24)
		shine(rgb(255, 184, 108), 2.4, 2.4)
		Mood.kick("bright", 0.03)
		Mood.to({ bright = 0, saturation = 0, contrast = 0 }, 1.6)
		local shop = hook.shop
		if shop and shop.behind and shop.fall then
			call(shop, "behind", 0)
			later(0.7, function()
				call(shop, "fall")
			end)
		end
		later(2.4, function()
			hear("coffee")
			glance(1.6)
		end)
	end
end
local function changed(phase: string)
	if phase == before then
		return
	end
	if Carry.on() then
		Carry.stop()
		hear("bus_down")
		Rig.nod(0.5)
		if trip then
			trip.shake(1)
		end
	end
	if phase ~= "caught" and caught then
		caught = false
		Prints.leave(0)
	end
	if phase == "workshop" then
		gate.k, gate.to = 0, 0
		atLous()
	end
	before = phase
end
function topics.phase(d)
	changed(d.phase)
end
function topics.state()
	changed(now().phase)
end
function topics.caught(d)
	if d.on then
		Prints.left(1 - clamp(d.done / math.max(d.need, 1), 0, 1), hear)
	end
end
function topics.bump()
	Rig.nod(0.26)
	if trip then
		trip.shake(1)
	end
end
function topics.off(d)
	if not d.home then
		return
	end
	-- it walks to the door, the window lights up, the family cheers, and its photograph gets the stamp
	later(2.1, function()
		hear("kid_home", BusPlan.FRONT_DOOR.Position + v3(0, 4, 0))
		Mood.kick("bright", 0.018)
		Mood.to({ bright = 0 }, 1.4)
	end)
end
function topics.danger(d)
	if d.step == "wrong" then
		Mood.kick("bright", -0.14)
		Mood.to({ bright = 0 }, 1)
		Rig.nod(0.2)
	elseif d.step == "right" then
		Mood.kick("bright", 0.03)
		Mood.to({ bright = 0 }, 1)
	end
end
function Scenes.hear(topic: string, data: any)
	local f = topics[topic]
	if f and now().state then
		f(data)
	end
end

-- ---------------------------------------------------------------- once a frame
local lastSpeed = 0
local outside = 0
function Scenes.step(dt: number)
	dt = clamp(dt, 1e-4, 0.1)
	local n = now()
	if not n.state then
		return
	end
	-- the weight of the bus: it nods when it brakes and leans in a bend; the river rocks it, the storm shakes it
	local a = (n.speed - lastSpeed) / dt
	lastSpeed = n.speed
	local t = os.clock()
	local side = (n.x or 0) * 0.5 * clamp(n.speed / BusPlan.DRIVE, 0, 1)
	local push = clamp(a, -70, 40)
	if n.state.mode == "dive" then
		-- slower than on top: the swell goes through everything, and more when the storm is above
		side += sin(t * 0.52) * 0.34 + Look.surge * 1.5
		push += sin(t * 0.41) * 6 + Look.surge * 16
	elseif n.state.mode == "boat" then
		side += sin(t * 1.3) * 0.5
		push += sin(t * 0.9) * 9
	end
	if (n.high or 0) > 0.5 then
		-- under its balloon it lies softer than on the river, and leans into the wind
		local k = clamp(n.high / 8, 0, 1)
		side += (sin(t * 0.61) * 0.35 + (n.bank or 0) * 0.8) * k
		push += sin(t * 0.9 + 1) * 6 * k
	end
	if caught then
		side += sin(t * 2.1) * 0.7 + math.noise(t * 1.7) * 1.2
		push += math.noise(t * 1.3, 9) * 34
	end
	local drift = Carry.step(dt)
	if drift > 0 then
		side += sin(t * 0.8) * 1.6 * drift
		push += sin(t * 0.6) * 26 * drift
	end
	if trip then
		trip.away(drift)
	end
	Rig.push(push, side)

	if gate.k ~= gate.to and n.phase ~= "workshop" then
		gate.k = math.min(1, gate.k + dt / 0.9)
		setGate(gate.k)
	end

	-- the light that wanders through the bus
	local s = sweep
	if s then
		s.t += dt
		local k = s.t / s.long
		if k >= 1 then
			sweep = nil
			floodLight.Enabled = false
		else
			local z = s.from + (s.to - s.from) * Glide.ease(0.25, 1, k)
			flood.CFrame = CFrame.lookAt(v3(0, 10, z - 6), v3(0, 3, z + 26))
			floodLight.Color = s.color
			floodLight.Brightness = s.power * sin(math.min(1, k * 1.15) * math.pi) ^ 1.3
			floodLight.Enabled = true
		end
	end
	-- the door
	local stands = n.phase == "stop" or n.phase == "trouble"
	local want = if n.state.door and stands then 1 else 0
	if want > 0 and spillK < 0.01 then
		spillLight.Color = colourOf(hook.places[#hook.places])
	end
	spillK += (want - spillK) * (1 - exp(-dt * 5))
	spillLight.Brightness, spillLight.Enabled = 1.7 * spillK, spillK > 0.02
	porchLight.Brightness, porchLight.Enabled = 1.3 * spillK, spillK > 0.02

	-- in or out: warm and close, or cold and wide. The eye needs a moment
	local p = Rig.shown.Position
	local out = math.abs(p.X) > BusPlan.WIDTH / 2 or math.abs(p.Z) > BusPlan.LENGTH / 2
	local goal = if out then (if n.phase == "workshop" then 0.25 else 1) else 0
	if goal ~= outside then
		if (goal > 0) ~= (outside > 0) and not waiting and not Moments.playing() then
			Mood.kick("bright", if goal > 0 then -0.045 else 0.04)
			Mood.to({ bright = 0 }, 0.7)
			hear(if goal > 0 then "step_out" else "step_in", DOOR)
		end
		outside = goal
		Mood.to({ outside = goal }, 0.45)
	end
	Prints.step(dt)
end

-- ---------------------------------------------------------------- the beginning
function Scenes.before(h: any, ride: any, s: any)
	hook, Ride, sound = h, ride, s
	trip = s and s.trip
	Rig.track(titleShot, 0.01)
	Rig.place()
	-- into the driver's seat around its side, not through its back
	Rig.way = function(from: Vector3, to: Vector3): Vector3?
		local seat = BusPlan.DRIVER.Position
		if math.abs(to.X - seat.X) < 1.6 and math.abs(to.Z - seat.Z) < 2 and from.Z > seat.Z + 1.5 then
			return v3(2, 0.35, 0.4)
		end
		return nil
	end
end
function Scenes.start()
	for _, p in { spill, porch, flood } do
		p.Parent = hook.deps.parent
	end
	Prints.load(hook.deps.parent)
end
Scenes.waiting = function(): boolean
	return waiting
end

return Scenes
