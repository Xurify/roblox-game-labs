--!strict
--[[ Night: everything that sounds by itself. It looks at the game once a frame and moves the faders: the engine, the wheels, the
wind, the rain, the four landscapes, the hall, the big quiet moments, steps, cups in bends, breath under blankets.
Nobody has to call it for that. Sound.luau gives it what Ride.now() and the road say.

What muffles what:
  you sit inside      the outside comes through the wall (dull, quieter); the open door lets it in, the more the nearer you are
  you stand outside   the bus sounds shut in; the open door lets it out
  you are on the roof the outside is open, the bus is under your feet ]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BusPlan = require(ReplicatedStorage.Shared.BusPlan)
local Gearbox = require(ReplicatedStorage.Shared.Sim.Gearbox)
local Rules = require(ReplicatedStorage.Shared.Sim.Ride)
local Kit = require(script.Parent.Parent.SoundKit)
local Desk = require(script.Parent.Desk)
local Library = require(script.Parent.Library)

local Night = {}

type Say = (string, Vector3?, number?, number?) -> () -- name, where, loudness, pitch

local v3 = Vector3.new
local me = Players.LocalPlayer
local L = Library.LOOPS
local RADIO = v3(24, 3.5, 20) -- beside the stove in the hall
Night.RADIO = RADIO

-- ---------------------------------------------------------------- the beds
local motor = Kit.stream(L.motor, { on = "cabin" })
local exhaust = Kit.stream(L.exhaust, { on = "out" })
local wheels = Kit.stream(L.wheels, { on = "out" })
local rattle = Kit.stream(L.rattle, { on = "cabin", low = 3200 })
local windows = Kit.stream(L.windows, { on = "cabin", low = 5000 })
local rainRoof = Kit.stream(L.rainroof, { on = "cabin", low = 7000 })
local rainGround = Kit.stream(L.rainground, { on = "out" })
local wind = Kit.stream(L.wind, { on = "cabin", low = 2600 })
local gusts = Kit.stream(L.gusts, { on = "out" })
local sea = Kit.stream(L.sea, { on = "out" })
local fields = Kit.stream(L.fields, { on = "out", high = 160 })
local crickets = Kit.stream(L.crickets, { on = "out", high = 1500 })
local hallAir = Kit.stream(L.hall, { on = "out", low = 420 })
local wipers = Kit.stream(L.wipers, { on = "cabin", high = 70 })
local radio = Kit.stream(L.radio, { group = "music", on = "out", from = 0, high = 330, low = 3300 })
local bed = Kit.stream(L.bed, { group = "music", on = "music", from = 0 })
-- the inside of the bus is always the same few beds; the test looks at these by name
Night.beds = {
	motor = motor,
	exhaust = exhaust,
	wheels = wheels,
	rattle = rattle,
	windows = windows,
	rainroof = rainRoof,
	rainground = rainGround,
	wind = wind,
	gusts = gusts,
	sea = sea,
	fields = fields,
	crickets = crickets,
	hall = hallAir,
	wipers = wipers,
	radio = radio,
	bed = bed,
} :: { [string]: Kit.Stream }
Night.MOST = 10 -- beds at once, planned; two more for the seconds in which one place goes over into the next

-- how a landscape sounds: rain, breeze, whistle at the seams, water, field, insects, and what the ground is
local LANDS: { [string]: { [string]: any } } = {
	TOWN = { rain = 1, gusts = 0.05, wind = 0.35, ground = "wet" },
	SEA = { sea = 0.16, gusts = 0.1, wind = 0.8, ground = "stone" },
	PAPER = { gusts = 0.07, wind = 0.6, ground = "paper", paper = 1 },
	WIRES = { gusts = 0.07, wind = 0.75, fields = 0.12, crickets = 0.045, ground = "grass" },
}
local NONE: { [string]: any } = { ground = "stone" }
-- stops with weather of their own. The place of a stop also hears its landscape
local STOPS: { [string]: { [string]: any } } = {
	Shelter = { rain = 1.15, ground = "wet" },
	Count = { gusts = 0.09, fields = 0.1, ground = "stone" },
	Page = { gusts = 0.08, ground = "paper", paper = 1 },
	Small = { ground = "none" }, -- the kitchen makes the steps itself, they change with your size
}

local GROUND: { [Enum.Material]: string } = {
	[Enum.Material.Wood] = "wood",
	[Enum.Material.WoodPlanks] = "wood",
	[Enum.Material.Metal] = "tin",
	[Enum.Material.DiamondPlate] = "tin",
	[Enum.Material.CorrodedMetal] = "tin",
	[Enum.Material.Grass] = "grass",
	[Enum.Material.LeafyGrass] = "grass",
	[Enum.Material.Ground] = "dirt",
	[Enum.Material.Mud] = "dirt",
	[Enum.Material.Sand] = "dirt",
	[Enum.Material.Cardboard] = "paper",
	[Enum.Material.Concrete] = "stone",
	[Enum.Material.Slate] = "stone",
	[Enum.Material.Cobblestone] = "stone",
	[Enum.Material.Brick] = "stone",
	[Enum.Material.Pavement] = "stone",
}

-- ---------------------------------------------------------------- what it remembers
local box = Gearbox.new()
local ear = { cabin = 1, roof = 0, out = 0, door = 0, hall = 1 }
local mix: { [string]: number } = {} -- the landscape, going over slowly into the next one
local visual, lean, shake = 0, 0, 0
local drive = 0 -- how fast the engine believes it goes
local phase = ""
local since = 0 -- seconds in this phase
local engine = 0 -- 0 off, 1 runs
local engineAt = 0
local clock = 0
local nextCreak, nextDrip, nextBang, nextPaper = 3, 1, 6, 5
local blinker, blinkSide = 0, false
local lastMoment = 0
local radioZ = 0 -- the hall stays behind when the bus leaves
local cups: { [number]: number } = {}
local lungs: { [number]: number } = {}
local arriving = false
local blackAt: number? = nil -- when the last lamp went out
local calm = 1 -- everything steps back while something big and quiet goes by
Night.ground = nil :: string?
Night.wipers = false -- the title may switch them on
Night.quiet = false -- the scenes may ask for silence: engine at idle, no beds

local function toward(a: number, b: number, dt: number, seconds: number): number
	return a + (b - a) * math.min(1, dt * 3 / math.max(seconds, 0.02))
end

-- ---------------------------------------------------------------- steps
type Feet = { at: Vector3, way: number, left: boolean }
local feet: { [Model]: Feet } = {}
local function ground(pos: Vector3, human: Humanoid, kind: { [string]: any }, hall: boolean): string
	local zone = Desk.zone(pos)
	if zone == "roof" then
		return "tin"
	elseif zone == "cabin" then
		return "wood"
	end
	if kind.ground == "none" then
		return "none"
	end
	return Night.ground or GROUND[human.FloorMaterial] or (if hall then "stone" else kind.ground or "stone")
end
local function walk(say: Say, dt: number, kind: { [string]: any }, hall: boolean)
	for _, p in Players:GetPlayers() do
		local c = p.Character
		local root = c and c:FindFirstChild("HumanoidRootPart") :: BasePart?
		local human = c and c:FindFirstChildOfClass("Humanoid")
		if c and root and human then
			local at = root.Position
			local f = feet[c]
			if not f then
				f = { at = at, way = 0, left = false }
				feet[c] = f
				c.Destroying:Once(function()
					feet[c] = nil
				end)
			end
			local move = (at - f.at) * v3(1, 0, 1)
			f.at = at
			local far = move.Magnitude
			if far > 4 or human.Sit or human.FloorMaterial == Enum.Material.Air then
				-- put somewhere else, sitting, in the air
				f.way = math.max(f.way, 2.6)
			else
				f.way += far
				if far / math.max(dt, 1e-3) < 0.5 then
					-- he stands: the next step comes soon after he starts
					f.way = math.max(f.way, 3)
				end
				-- long enough apart that a run does not sound like a drum
				if f.way > 5.2 then
					f.way = 0
					f.left = not f.left
					local under = ground(at, human, kind, hall)
					if under ~= "none" then
						local loud, pitch = if p == me then 1 else 0.8, if f.left then 1.03 else 0.97
						say("step_" .. under, at - v3(0, 2.6, 0), loud, pitch)
					end
				end
			end
		end
	end
end

-- ---------------------------------------------------------------- the big quiet things
local PULLS = 5
local function smooth(x: number, a: number, b: number): number
	local t = math.clamp((x - a) / (b - a), 0, 1)
	return t * t * (3 - 2 * t)
end
-- p = 0 to 1 while it goes by, was = p one frame ago, side = where it is as far as the ears are concerned
local function moments(say: Say, kind: string, p: number, was: number, side: () -> Vector3)
	local function past(at: number): boolean
		return was < at and p >= at
	end
	if kind == "SEA" then
		-- Road/Sea.luau: its back is out of the water until 0.35, the tail comes up at 0.74 and goes down at 0.95
		if past(0.2) then
			say("whale", side(), 0.85)
		elseif past(0.5) then
			say("whale", side(), 1, 0.88)
		elseif past(0.78) then
			say("whale_tail", side(), 0.45)
		elseif past(0.955) then
			say("whale_tail", side())
		end
	elseif kind == "PAPER" then
		-- somebody hauls the moon up, pull by pull (Road/Paper.luau: 0.17 to 0.47)
		for i = 0, PULLS - 1 do
			if past(0.17 + i * 0.06) then
				say("rope_pull", side(), 1, 1 + i * 0.03)
			end
		end
	elseif kind == "WIRES" then
		-- four legs, a stride of 96 studs, 430 studs in all (Road/Wires.luau)
		local a, b = math.floor(was * 430 / 24), math.floor(p * 430 / 24)
		if a ~= b then
			say("giant_step", side(), 0.55 + 0.45 * math.sin(p * math.pi), if b % 2 == 0 then 1 else 0.94)
		end
	elseif kind == "TOWN" then
		-- the lamplighter goes 26 steps over the roofs and lights a star at 0.6 (Road/Town.luau)
		local function way(x: number): number
			return math.floor((smooth(x, 0, 0.36) * 0.62 + smooth(x, 0.86, 1) * 0.38) * 26)
		end
		if way(was) ~= way(p) then
			say("roof_step", side(), 0.8)
		end
		if past(0.595) then
			say("star", side())
		end
	end
end

-- ---------------------------------------------------------------- once a frame
--[[ now = Ride.now(), road = the road (kind, moment, pull, big, lands), door = 0 shut to 1 open ]]
function Night.step(say: Say, dt: number, now: any, road: any, door: number)
	clock += dt
	local cam = workspace.CurrentCamera
	local at = if cam then cam.CFrame.Position else Vector3.zero
	if now.phase ~= phase then
		local was = phase
		phase, since = now.phase, 0
		arriving = false
		if was == "lost" and phase ~= "lost" then
			say("match")
		end
		if (was == "depot" or was == "home") and phase == "road" then
			say("hall_doors")
		end
		if was == "road" and (phase == "stop" or phase == "home") then
			-- it stands. The air goes out, then a second of nothing before the door
			say("hiss")
			say("arrive_silence")
		end
	end
	since += dt
	local leg = now.leg
	local rest = leg.length - now.dist
	local moving = phase == "road" or phase == "cord"
	local speed = if moving then now.speed * math.clamp(rest / 5, 0, 1) else 0
	visual = toward(visual, speed, dt, 0.5)
	local home = phase == "depot" or phase == "home" or phase == "wait"

	-- ------------------------------------------------ where you are
	local zone = Desk.zone(at)
	ear.cabin = toward(ear.cabin, if zone == "cabin" then 1 else 0, dt, 0.35)
	ear.roof = toward(ear.roof, if zone == "roof" then 1 else 0, dt, 0.35)
	ear.out = math.clamp(1 - ear.cabin - ear.roof, 0, 1)
	ear.door = door
	local nearDoor = math.clamp(1 - (at - (BusPlan.DOOR.Position + v3(0, 4, 0))).Magnitude / 34, 0, 1)
	local open = door * (0.35 + 0.65 * nearDoor)
	-- the hall comes and goes with the bus: behind it when it leaves, ahead when it comes home
	local fromHall = if home then 0 elseif leg.first or radioZ > 0 then radioZ else 400
	if home then
		radioZ = 0.001
	elseif radioZ > 0 then
		radioZ += visual * 46 * dt
		if radioZ > 260 then
			radioZ = 0
		end
	end
	if leg.ending == "depot" and phase == "road" and rest < 9 then
		fromHall = math.min(fromHall, visual * 46 * rest * 0.7)
	end
	local hall = math.clamp(1 - fromHall / 55, 0, 1)
	ear.hall = toward(ear.hall, hall, dt, 0.4)
	local lost = phase == "lost"
	-- lost: when the last lamp is out there is nothing at all until the match
	if not lost then
		blackAt = nil
	elseif not blackAt and since > 4 then
		blackAt = clock
	end
	local alive = if blackAt then math.clamp(1 - (clock - blackAt) / 0.25, 0, 1) else 1

	local c, r, o = ear.cabin, ear.roof, ear.out
	Desk.set(
		"out",
		(c * (0.4 + 0.5 * open) + r + o) * alive,
		math.exp(c * math.log(700 + 7000 * open ^ 1.5) + (1 - c) * math.log(20000))
	)
	Desk.set(
		"cabin",
		(c + r * 0.3 + o * (0.38 + 0.4 * open)) * alive,
		math.exp(c * math.log(20000) + r * math.log(480) + o * math.log(750 + 6000 * open ^ 1.5))
	)
	Desk.set("roof", (c * 0.8 + r + o * 0.6) * alive, math.exp(c * math.log(1500) + (1 - c) * math.log(20000)))
	Desk.room("cabin", 0.16, ear.hall * (0.05 + 0.2 * open))
	Desk.room("out", 0, ear.hall * 0.42)
	Desk.room("roof", 0, ear.hall * 0.42)

	-- ------------------------------------------------ the engine
	if engine == 0 then
		if moving or phase == "fork" or phase == "stop" or (home and now.driver and phase ~= "home") then
			engine, engineAt = 1, clock
			if home or since < 1 then
				say(if math.random() < 0.3 then "engine_cough" else "engine_start")
			end
		end
	elseif phase == "home" and since > 2.6 or phase == "depot" and not now.driver and since > 1 then
		engine = 0
		say("engine_off")
	end
	-- The bus is at its speed after two seconds, but an old engine is not: three gears in two seconds sound like a toy.
	-- It pulls for six, works a little harder in bends, and up and down the hills nobody sees
	local hill = math.noise(clock * 0.09, 7.3) * 0.16 * visual - math.abs(lean) * 0.1
	drive = if visual < 0.02 then 0 elseif visual < drive then visual else math.min(visual, drive + dt * 0.15)
	Gearbox.step(box, math.clamp(drive + hill * drive, 0, 1.1), dt)
	if box.shift then
		say("gear")
	end
	local runs = if engine == 1 then math.clamp((clock - engineAt - 0.5) / 0.9, 0, 1) else 0
	if lost then
		-- somebody else drives: it sinks
		box.turn = math.max(0.55, box.turn - dt * 0.22)
	end
	local hush = if Night.quiet then 0.5 else calm
	motor.level(runs * (0.085 + 0.1 * box.load + 0.02 * visual) * hush, 0.25)
	motor.pitch(box.turn)
	motor.low(3400 - 2500 * math.clamp((at.Z + 17) / 40, 0, 1))
	motor.move(v3(0, 1, -23), 60)
	exhaust.level(runs * (0.14 + 0.16 * box.load + 0.04 * visual) * hush, 0.25)
	exhaust.pitch(box.turn * 0.97)
	exhaust.move(v3(3, -1.2, 26), 130)
	wheels.level(0.34 * visual ^ 1.4 * hush, 0.3)
	wheels.pitch(0.7 + 0.34 * visual)
	wheels.move(v3(0, -2.2, math.clamp(at.Z, -20, 22)), 120)

	-- ------------------------------------------------ bends, bumps
	local pull = if moving then (road.pull or Rules.bend(leg.seed, now.dist)) * visual else 0
	local swing = math.abs(pull - lean) / math.max(dt, 1e-3)
	lean = pull
	local rough = if math.abs(now.x) > 1 and moving then visual else 0
	shake = math.max(shake - dt * 1.4, rough * 0.7)
	local work = math.abs(lean) * 0.5 + swing * 0.18 + shake
	rattle.level((0.035 * visual + 0.09 * shake) * hush, 0.3)
	windows.level(math.min(0.03 * visual * (0.3 + work) + 0.1 * shake, 0.12) * hush, 0.3)
	nextCreak -= dt * (0.15 + work * 1.6) * (if visual > 0.1 then 1 else 0.35)
	if nextCreak < 0 then
		nextCreak = 0.7 + math.random() * 1.1
		local side = if math.random() < 0.5 then -1 else 1
		say("body_creak", v3(side * 6, 2 + math.random() * 6, -18 + math.random() * 40), 0.5 + math.min(work, 0.6))
	end

	-- ------------------------------------------------ outside
	local kind = road.kind or leg.kind
	kind = if kind then string.upper(kind) else "TOWN"
	local land = LANDS[kind] or NONE
	local stop = if phase == "stop" and now.stop then STOPS[now.stop] or NONE else NONE
	local outside = 1 - math.clamp((hall - 0.4) / 0.5, 0, 1) -- a roof over the hall
	for _, name in { "rain", "gusts", "wind", "sea", "fields", "crickets", "paper" } do
		local want = math.max(land[name] or 0, stop[name] or 0)
		mix[name] = toward(mix[name] or 0, want, dt, 3)
	end
	local rain = mix.rain * outside
	rainRoof.level((0.15 * rain + 0.05 * mix.rain * ear.hall) * (if calm < 1 then 0.75 else 1), 0.8)
	rainGround.level(0.2 * rain, 0.8)
	sea.level(mix.sea * outside, 1)
	fields.level(mix.fields * outside, 1)
	crickets.level(mix.crickets * outside * (1 - 0.7 * visual), 1.5)
	gusts.level((mix.gusts * (0.5 + 1.6 * visual) + 0.1 * visual * r) * outside, 0.8)
	wind.level(mix.wind * (0.012 + 0.05 * visual + 0.05 * math.abs(lean)) * calm * outside, 0.8)
	wind.pitch(0.8 + 0.22 * visual)
	wipers.level(if Night.wipers then 0.14 else 0, 0.3)
	if mix.paper > 0.5 and phase ~= "lost" then
		nextPaper -= dt * (0.4 + visual)
		if nextPaper < 0 then
			nextPaper = 3 + math.random() * 5
			say("paper_rise", v3(if math.random() < 0.5 then -26 else 26, 4, -20 + math.random() * 40), 0.5)
		end
	end

	-- ------------------------------------------------ the hall
	hallAir.level(0.09 * ear.hall, 0.6)
	radio.level(if hall > 0.02 and not lost then 0.13 else 0, if home then 2.5 else 1.2)
	local away = if home then 0 elseif radioZ > 0 then radioZ else -fromHall
	radio.move(RADIO + v3(0, 0, away), 95)
	if ear.hall > 0.6 then
		nextDrip -= dt
		if nextDrip < 0 then
			nextDrip = 1.2 + math.random() * 4
			say("drip", v3(-26 + math.random() * 10, 0, -30 + math.random() * 50))
		end
		nextBang -= dt
		if nextBang < 0 then
			nextBang = 14 + math.random() * 22
			say("hall_bang", v3(-60, 6, 40 - math.random() * 80))
		end
	end

	-- ------------------------------------------------ coming home, coming to a stop
	if phase == "road" and now.speed > 0.3 and not arriving then
		if leg.ending == "depot" and rest < 6 then
			say("hall_doors")
		end
		if leg.ending ~= "fork" and rest < 3.4 then
			arriving = true
			say("arrive_brake")
		end
	end

	-- the indicator ticks while you choose at the fork
	if phase == "fork" and since > 0.4 then
		blinker -= dt
		if blinker < 0 then
			blinker = 0.42
			blinkSide = not blinkSide
			say(if blinkSide then "blinker_tick" else "blinker_tock", v3(-3.6, 4, -20))
		end
	end

	-- ------------------------------------------------ the big quiet thing
	local p: number? = if moving then road.moment else nil
	if p then
		moments(say, kind, p, lastMoment, function(): Vector3
			-- it is far away; the ears get it from beside the road, in its direction
			local big = road.big and road.big[kind]
			local model = big and big.model
			if typeof(model) == "Instance" and model:IsA("Model") then
				local to = model:GetBoundingBox().Position - at
				if to.Magnitude > 1 then
					return at + to.Unit * 60
				end
			end
			return v3(-60, 14, -30)
		end)
		lastMoment = p
		local up = math.clamp((p - 0.08) / 0.3, 0, 1) * math.clamp((1 - p) / 0.2, 0, 1)
		bed.level(0.2 * up, 1.6)
		calm = toward(calm, 1 - 0.5 * up, dt, 1.5)
	else
		lastMoment = 0
		bed.level(0, 2)
		calm = toward(calm, 1, dt, 2)
	end

	-- ------------------------------------------------ what gives the wrong one away
	-- A cup rings in every bend, a sleeper under a blanket breathes. The wrong one does neither. Nobody's cup rings before
	-- you may see whether the tea helped, or the ears would know it before the eyes.
	for id, f in now.figures do
		local care = f.care
		local folk = f.folk
		if care and care.done and care.honest and f.seated and folk.item == care.item then
			local seat = BusPlan.seat(f.card.row, f.card.side).Position
			if care.item == "tea" then
				local e = (cups[id] or 0) + dt * (0.12 * visual + math.abs(lean) * 0.35 + swing * 0.9 + shake * 3)
				if e > 1 then
					e = -0.25 * math.random()
					say("cup_ring", seat + v3(0, 2, -0.6), 0.75 + math.min(work, 0.5))
				end
				cups[id] = e
			elseif care.item == "blanket" and folk.lung then
				-- with its own chest: it breathes out when the chest sinks
				local lung = folk.lung % (math.pi * 2)
				local was = lungs[id] or lung
				if was < 1.7 and lung >= 1.7 then
					say("breath", seat + v3(0, 3, -0.6), 1, 0.82)
				end
				lungs[id] = lung
			end
		else
			cups[id], lungs[id] = nil, nil
		end
	end

	walk(say, dt, if phase == "stop" and stop.ground then stop else land, ear.hall > 0.5)
end

-- the last lamp is out
function Night.black()
	blackAt = blackAt or clock
end

-- in the last seconds before a place, where a brake is a soft one
function Night.coming(): boolean
	return arriving
end

-- the bus hits something: windows and cups feel it
function Night.shake(k: number)
	shake = math.max(shake, k)
end

-- numbers for the test
function Night.state(): { [string]: number }
	return {
		cabin = ear.cabin,
		roof = ear.roof,
		hall = ear.hall,
		door = ear.door,
		turn = box.turn,
		gear = box.gear,
		engine = engine,
		speed = visual,
		calm = calm,
	}
end

return Night
