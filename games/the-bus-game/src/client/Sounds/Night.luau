--!strict
--[[ Trip: everything that sounds by itself. It looks at the game once a frame and moves the faders: the engine and its gears, the
wheels, the wind, rain on the roof, the landscapes, the river, Lou's hall, the kids who hum, the storm that is heard before it is
seen, steps. Nobody has to call it for that. Sound.luau gives it Ride.now().

What muffles what:
  you stand inside    the outside comes through the wall (dull, quieter); the open door lets it in, the more the nearer you are
  you stand outside   the bus sounds shut in; the open door lets it out
  a covered bridge    takes everything outside away

  Trip.step(say, dt, now, swing)     Trip.shake(k)     Trip.cover(seconds)     Trip.start(cough)     Trip.away(k)
  Trip.state()  Trip.beds           for the tests ]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BusPlan = require(ReplicatedStorage.Shared.BusPlan)
local Gearbox = require(ReplicatedStorage.Shared.Sim.Gearbox)
local Kit = require(script.Parent.Parent.SoundKit)
local Desk = require(script.Parent.Desk)
local Library = require(script.Parent.Library)

local Trip = {}

type Say = (string, Vector3?, number?, number?) -> () -- name, where, loudness, pitch

local v3 = Vector3.new
local clamp, exp, log = math.clamp, math.exp, math.log
local me = Players.LocalPlayer
local L = Library.LOOPS
local STOVE = v3(37, 1.5, 5.5) -- Lou's stove, with the radio on the shelf beside it
local DOOR = BusPlan.DOOR.Position + v3(0, 4, 0)
local DRIVE: number = BusPlan.DRIVE

-- ---------------------------------------------------------------- the beds
local playground = Kit.stream(L.playground, { bus = "Voices", on = "out", high = 190, low = 2900 })
local doves = Kit.stream(L.doves, { on = "out", high = 140, low = 4000 })
local cobbles = Kit.stream(L.cobbles, { bus = "Engine", on = "out", low = 4200 })
local timber = Kit.stream(L.timber, { on = "cabin", low = 3600 })
local neon = Kit.stream(L.neon, { on = "out", low = 2800 })
local transformer = Kit.stream(L.transformer, { on = "cabin", low = 1000 })
local burner = Kit.stream(L.burner, { on = "cabin", low = 5300 })
local diesel = Kit.stream(L.diesel, { bus = "Engine", on = "cabin", high = 80, low = 1800 })
local motor = Kit.stream(L.motor, { bus = "Engine", on = "cabin" })
local exhaust = Kit.stream(L.exhaust, { bus = "Engine", on = "out" })
local wheels = Kit.stream(L.wheels, { bus = "Engine", on = "out" })
local rattle = Kit.stream(L.rattle, { bus = "Engine", on = "cabin", low = 3200 })
local windows = Kit.stream(L.windows, { bus = "Engine", on = "cabin", low = 5000 })
local rainRoof = Kit.stream(L.rainroof, { on = "cabin", low = 7000 })
local rainGround = Kit.stream(L.rainground, { on = "out" })
local wind = Kit.stream(L.wind, { on = "cabin", low = 2600 })
local gusts = Kit.stream(L.gusts, { on = "out" })
local howl = Kit.stream(L.howl, { on = "cabin", low = 1800 })
local storm = Kit.stream(L.storm, { on = "out", low = 300 })
local river = Kit.stream(L.river, { on = "out" })
local hull = Kit.stream(L.hull, { on = "cabin", low = 900 })
local underwater = Kit.stream(L.underwater, { on = "cabin", low = 700 })
local fields = Kit.stream(L.fields, { on = "out", high = 160 })
local crickets = Kit.stream(L.crickets, { on = "out", high = 1500 })
local hallAir = Kit.stream(L.hall, { on = "out", low = 420 })
local fire = Kit.stream(L.fire, { on = "out" })
local walla = Kit.stream(L.walla, { bus = "Voices", group = "folk", on = "cabin", high = 260, low = 1500 })
Trip.beds = {
	playground = playground,
	doves = doves,
	cobbles = cobbles,
	timber = timber,
	neon = neon,
	transformer = transformer,
	burner = burner,
	diesel = diesel,
	motor = motor,
	exhaust = exhaust,
	wheels = wheels,
	rattle = rattle,
	windows = windows,
	rainroof = rainRoof,
	rainground = rainGround,
	wind = wind,
	gusts = gusts,
	howl = howl,
	storm = storm,
	river = river,
	hull = hull,
	underwater = underwater,
	fields = fields,
	crickets = crickets,
	hall = hallAir,
	fire = fire,
	walla = walla,
} :: { [string]: Kit.Stream }

-- how a landscape sounds: rain, breeze, whistle at the seams, water, field, insects, and what the ground is
type Land = { [string]: any }
local LANDS: { [string]: Land } = {
	HILL = { gusts = 0.05, wind = 0.4, fields = 0.13, crickets = 0.086, ground = "stone" },
	LOW = { rain = 0.35, gusts = 0.06, wind = 0.5, ground = "wet", drips = 1 },
	RIVER = { river = 0.16, gusts = 0.09, wind = 0.6, fields = 0.05, ground = "wet" },
	BRIDGE = { ground = "wood", drips = 1.6 },
}
LANDS.TOWN = { rain = 0.8, gusts = 0.05, wind = 0.35, ground = "wet" }
LANDS.LAKE = LANDS.RIVER
-- above the clouds: no field, no insects, only air at the seams
LANDS.SKY = { gusts = 0.1, wind = 0.7, ground = "stone" }
local NONE: Land = { ground = "stone" }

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
}

-- ---------------------------------------------------------------- what it remembers
local box = Gearbox.new()
local ear = { cabin = 1, roof = 0, window = 0, out = 0, door = 0, hall = 1, sub = 0 }
local mix: { [string]: number } = {} -- the landscape, going over slowly into the next one
local visual, lean, shake = 0, 0, 0
local drive = 0 -- how fast the engine believes it goes
local phase = ""
local since = 0 -- seconds in this phase
local engine = 0 -- 0 off, 1 runs
local engineAt = 0
local clock = 0
local runClock = 0 -- seconds since leaving the title, for the calm first-minute ramp
local opening = 0.35
local nextSpring = 0
local nextCreak, nextDrip, nextKid, nextThunder = 3, 1, 9, 6
local nextGroan = 4
local hallAway = 400 -- studs to Lou's hall: it stays behind when the bus leaves
local danger = 0 -- engine ducks when a danger approaches
local weather = 0 -- the storm: 0 far away, 1 it is here
local covered = 0 -- until then the bus is under a roof
local carried = 0 -- the storm carries the bus home: engine off, only air
local boat = 0
local aloft = 0 -- 1 when the wheels have left the street
local arriving = false
Trip.soft = 0 -- 1 in the quiet stretch (Cosy): the rain steps back
Trip.quiet = false -- somebody asks for silence: engine at idle, no beds
Trip.title = true -- nobody has pressed yet: the engine is off

local function toward(a: number, b: number, dt: number, seconds: number): number
	return a + (b - a) * math.min(1, dt * 3 / math.max(seconds, 0.02))
end

-- ---------------------------------------------------------------- steps
type Feet = { at: Vector3, way: number, left: boolean }
local feet: { [Model]: Feet } = {}
local function ground(pos: Vector3, human: Humanoid, kind: Land, hall: boolean): string
	local zone = Desk.zone(pos)
	if zone == "roof" then
		return "tin"
	elseif zone == "cabin" then
		return "wood"
	elseif hall then
		return "wood" -- Lou's planks
	end
	if kind.ground == "stone" and math.abs(pos.Z - BusPlan.DOOR.Position.Z) > 26 then
		return "grass" -- beside the paved yard
	end
	return GROUND[human.FloorMaterial] or kind.ground or "stone"
end
local weight: { [string]: number } = { bear = 1.18, goose = 0.83, badger = 1.02, goat = 0.93, toad = 0.9 }
local function walk(say: Say, dt: number, kind: Land, hall: boolean, crew: any)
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
				if f.way > 5.6 then
					f.way = 0
					f.left = not f.left
					-- a big animal in rubber boots: deeper than a person
					local loud, pitch = if p == me then 0.5 else 0.45, if f.left then 0.86 else 0.81
					local under = ground(at, human, kind, hall)
					local member = crew and crew[p.UserId]
					local k = if member then weight[member.animal] or 1 else 1
					say("step_" .. under, at - v3(0, 2.6, 0), loud * k, pitch / math.sqrt(k))
				end
			end
		end
	end
end

-- ---------------------------------------------------------------- the kids by themselves
local function kids(say: Say, dt: number, now: any, inside: number)
	local awake: { any } = {}
	local asleep: { any } = {}
	for _, fig in now.figures do
		if
			fig.seat
			and fig.seat > 0
			and not fig.arms
			and not fig.alien
			and not fig.out
			and not fig.loo
			and not fig.packed
		then
			table.insert(if fig.want == "asleep" then asleep else awake, fig)
		end
	end
	local n = #awake
	walla.level(if n > 1 then math.min(0.016 * n, 0.08) * inside * (1 - 0.8 * weather) * opening else 0, 2)
	nextKid -= dt
	if nextKid < 0 and n + #asleep > 0 then
		nextKid = 9 + math.random() * 9
		-- a kid that needs you is heard before one that only hums
		local needs: { any } = {}
		for _, fig in awake do
			if fig.want or fig.frozen then
				table.insert(needs, fig)
			end
		end
		local i = math.random(n + #asleep)
		local fig = if needs[1] then needs[math.random(#needs)] elseif i <= n then awake[i] else asleep[i - n]
		local at = BusPlan.SEATS[fig.seat] and BusPlan.SEATS[fig.seat].at.Position + v3(0, 2, 0)
		if at then
			local want = fig.want
			say(
				if want == "asleep"
					then "kid_snore"
					elseif fig.f and fig.f.cold then "kid_sniff"
					elseif fig.frozen or want == "cold" or want == "frozen" then "kid_shiver"
					elseif want == "fight" then "kid_squabble"
					elseif want == "scared" or weather > 0.6 then "kid_whimper"
					elseif want then "kid_ask"
					elseif math.random() < 0.55 then "kid_hum"
					else "kid_murmur",
				at,
				0.55 + math.random() * 0.3
			)
		end
	end
end

-- Ride exposes progress rather than emitting a cue for each server update.
-- Listen for edges only. A state snapshot, e.g. on late join, starts silently.
local snapshot: any = nil
local mugs: { number } = {}
local mess: { [number]: Vector3 } = {}
local lastWork = 0
local function jobs(say: Say, state: any)
	local changed = snapshot ~= state
	if changed then
		snapshot = state
		table.clear(mugs)
		table.clear(mess)
		lastWork = 0
	end
	for i, k in state.mugs or {} do
		local old = mugs[i]
		if old and k > old then
			if k >= 1 then
				say("mug_full", BusPlan.MUGS[i])
			elseif old == 0 then
				say("mug_fill", BusPlan.MUGS[i])
			end
		end
		mugs[i] = k
	end
	local puddles = state.mess
	if puddles then
		for _, m in puddles do
			if not changed and not mess[m.id] and (m.what == "water" or m.what == "cocoa") then
				say("mess_spill", m.at)
			end
			mess[m.id] = m.at
		end
		for id, at in mess do
			local found = false
			for _, m in puddles do
				if m.id == id then
					found = true
					break
				end
			end
			if not found then
				if phase ~= "workshop" then
					say("mess_clean", at)
				end
				mess[id] = nil
			end
		end
	end
	local work = state.work
	local done = if work and work.id == "tyre" then work.done or 0 else 0
	-- Tyre.snd owns each pump, nut and impact. Only seat the wrench once
	-- as the jack reaches the top, just before the first nut comes off.
	if not changed and done >= 0.29 and lastWork < 0.29 then
		say("ratchet", BusPlan.FIX.tyre[1])
	end
	lastWork = done
end

-- ---------------------------------------------------------------- once a frame
--[[ now = Ride.now(): state, plan, figures, speed, dist, x, phase, wave, danger. swing = -1 to 1, the bend ]]
function Trip.step(say: Say, dt: number, now: any, swing: number)
	clock += dt
	if not Trip.title then
		runClock += dt
	end
	-- Calm opening: quiet title (0.35), gentle ramp over the first minute (0.48 -> 1.0).
	-- Storm waves and alarms bypass this envelope so urgency still cuts through.
	opening = if Trip.title then 0.35 else clamp(0.48 + 0.52 * (runClock / 65), 0.48, 1)
	local state = now.state
	local cam = workspace.CurrentCamera
	local at = if cam then cam.CFrame.Position else Vector3.zero
	if now.phase ~= phase then
		local was = phase
		phase, since = now.phase, 0
		arriving = false
		if was == "road" and (phase == "stop" or phase == "trouble" or phase == "workshop") then
			-- it stands. The air goes out, then a second of nothing before the door
			say("hiss")
			if phase == "stop" then
				say("arrive_silence")
			end
		end
	end
	since += dt
	local leg = now.plan and now.plan.legs[math.max(state.leg, 1)]
	local moving = phase == "road" or phase == "caught"
	visual = toward(visual, if moving then clamp(now.speed / DRIVE, 0, 1.2) else 0, dt, 0.4)
	local home = phase == "workshop"

	-- ------------------------------------------------ where you are
	local zone = Desk.zone(at)
	ear.cabin = toward(ear.cabin, if zone == "cabin" then 1 else 0, dt, 0.35)
	ear.roof = toward(ear.roof, if zone == "roof" then 1 else 0, dt, 0.35)
	ear.out = clamp(1 - ear.cabin - ear.roof, 0, 1)
	ear.door = toward(ear.door, if state.door or state.broken == "door" then 1 else 0, dt, 0.5)
	local nearDoor = clamp(1 - (at - DOOR).Magnitude / 34, 0, 1)
	local gap = 0
	for i, window in state.windows or {} do
		if window.open and BusPlan.WINDOWS[i] then
			local d = (at - BusPlan.WINDOWS[i].at.Position).Magnitude
			gap += (if window.curtain then 0.3 else 0.62) * clamp(1 - d / 32, 0, 1)
		end
	end
	ear.window = toward(ear.window, math.min(0.9, gap), dt, 0.38)
	local open = math.max(ear.window, ear.door * (0.35 + 0.65 * nearDoor))
	hallAway = if home then 0 else hallAway + visual * DRIVE * dt
	local hall = clamp(1 - hallAway / 62, 0, 1)
	ear.hall = toward(ear.hall, hall, dt, 0.4)
	local under = if clock < covered then 1 else 0
	local alive = 1 - 0.75 * carried

	local subDepth = clamp(
		if now.waterLevel == "dive" and (now.waterY or -40) > 20
			then 1
			elseif (now.waterY or -40) > at.Y - 1 then (now.waterY - at.Y + 1) / 8
			else 0,
		0,
		1
	)
	ear.sub = toward(ear.sub, subDepth, dt, 0.55)
	local sub = ear.sub
	Desk.setUnderwater(sub)

	local c, r, o = ear.cabin, ear.roof, ear.out
	local outCut = exp(c * log(700 + 7000 * open ^ 1.5) + (1 - c) * log(20000)) * (1 - 0.6 * carried)
	local cabCut = exp(c * log(20000) + r * log(480) + o * log(750 + 6000 * open ^ 1.5))
	local roofCut = exp(c * log(1500) + (1 - c) * log(20000))
	local blendHz = function(airHz: number, wetHz: number): number
		return exp(log(math.max(airHz, 60)) * (1 - sub) + log(wetHz) * sub)
	end
	Desk.set("out", (c * (0.4 + 0.5 * open) + r + o) * (1 - 0.45 * sub), blendHz(outCut, 380))
	Desk.set("cabin", (c + r * 0.3 + o * (0.38 + 0.4 * open)) * (1 - 0.08 * sub), blendHz(cabCut, 820))
	Desk.set("roof", (c * 0.8 + r + o * 0.6) * (1 - 0.35 * sub), blendHz(roofCut, 420))
	Desk.set("flat", 1, blendHz(20000, 14000))
	local big = math.max(ear.hall, under * 0.9) * (1 - sub)
	Desk.room("cabin", 0.16 * (1 - 0.6 * sub), big * (0.05 + 0.2 * open), 0.38 * sub)
	Desk.room("out", 0, big * 0.42, 0.65 * sub)
	Desk.room("roof", 0, big * 0.42, 0.55 * sub)

	-- ------------------------------------------------ the engine
	if engine == 0 then
		if not Trip.title and (moving or phase == "stop" or home and state.driver) then
			Trip.start(false)
			say("engine_start")
		end
	elseif home and not state.driver and since > 1.4 then
		engine = 0
		say("engine_off")
	end
	-- The bus is at its speed after two seconds, but an old engine is not: it pulls for six, works a little harder in bends,
	-- and up and down the hills nobody sees
	local pull = if moving then swing * visual else 0
	local swung = math.abs(pull - lean) / math.max(dt, 1e-3)
	lean = pull
	local hill = math.noise(clock * 0.09, 7.3) * 0.16 * visual - math.abs(lean) * 0.1
	drive = if visual < 0.02 then 0 elseif visual < drive then visual else math.min(visual, drive + dt * 0.15)
	Gearbox.step(box, clamp(drive + hill * drive, 0, 1.1), dt)
	if box.shift then
		say("gear")
	end
	local runs = if engine == 1 then clamp((clock - engineAt - 0.5) / 0.9, 0, 1) else 0
	-- a sick bus sounds sick
	local sick = state.broken == "tyre" or state.broken == "boil" or state.fuel == 0
	local cough = if sick then 0.8 + 0.2 * math.sin(clock * 9) * math.sin(clock * 2.3) else 1
	runs *= cough * alive * (if carried > 0.5 then 0.15 else 1)
	local hush = (if Trip.quiet then 0.5 else 1) * (1 - 0.35 * danger) * opening
	motor.level(runs * (0.114 + 0.138 * box.load + 0.029 * visual) * hush, 0.25)
	motor.pitch(box.turn * (if sick then 0.94 else 1))
	motor.low(3400 - 2500 * clamp((at.Z + 17) / 40, 0, 1))
	motor.move(v3(0, 1, -23), 60)
	-- Interior under load. The clutch takes the strain off before each shift.
	diesel.level(runs * hush * box.load * (0.126 + 0.046 * visual), 0.24)
	diesel.pitch(0.72 + 0.24 * box.turn)
	diesel.move(v3(0, -1, -13), 68)
	exhaust.level(runs * (0.162 + 0.186 * box.load + 0.046 * visual) * hush, 0.25)
	exhaust.pitch(box.turn * 0.97)
	exhaust.move(v3(3, -1.2, 26), 130)
	boat = toward(boat, if state.mode == "boat" or state.mode == "dive" then 1 else 0, dt, 2)
	-- wheels that hang in the air make no sound on a street
	aloft = clamp(((now.high or 0) - 0.4) / 2.5, 0, 1)
	local rolling = visual ^ 1.4 * hush * (1 - boat) * (1 - aloft) * alive
	local rough = if leg and leg.land == "HILL" then 0.22 + 0.15 * math.noise(now.dist / 56, 3.3) else 0
	wheels.level(0.336 * rolling * (1 - rough), 0.3)
	cobbles.level(0.42 * rolling * rough, 0.48)
	cobbles.pitch(0.73 + 0.34 * visual)
	cobbles.move(v3(0, -2, 14), 104)
	wheels.pitch(0.7 + 0.34 * visual)
	wheels.move(v3(0, -2.2, clamp(at.Z, -20, 22)), 120)

	-- ------------------------------------------------ bends, bumps, wood
	shake = math.max(shake - dt * 1.4, 0)
	local work = math.abs(lean) * 0.5 + swung * 0.1 + shake
	if clock >= nextSpring and (shake > 0.6 or work > 0.43 and visual > 0.4) and boat < 0.3 then
		nextSpring = clock + 1.2 + math.random()
		say("suspension", v3(if pull > 0 then 7 else -7, -1, 14), math.min(1, 0.45 + work * 0.6))
	end
	rattle.level(0.09 * shake * hush, 0.3)
	windows.level(math.min(0.1 * shake + 0.03 * weather, 0.12) * hush, 0.3)
	-- the lake leans on the hull: now and then something gives way by a hair
	nextGroan -= dt * sub
	if nextGroan < 0 then
		nextGroan = 6 + math.random() * 9
		say("sub_creak", v3(if math.random() < 0.5 then -8 else 8, 3 + math.random() * 7, math.random() * 40 - 20), 0.8)
	end
	nextCreak -= dt * (work * 0.6 + boat * 0.25) * (if visual > 0.1 then 1 else 0)
	if nextCreak < 0 then
		nextCreak = 0.7 + math.random() * 1.3
		local side = if math.random() < 0.5 then -1 else 1
		say("body_creak", v3(side * 7, 2 + math.random() * 7, -18 + math.random() * 38), 0.45 + math.min(work, 0.6))
	end

	-- ------------------------------------------------ the storm. The ears know it ten seconds before the eyes
	local lead = state.lead or 75
	local nears = if home or Trip.title
		then 0
		elseif phase == "caught" then 1
		elseif now.wave then 0.92
		else clamp((46 - lead) / 46, 0, 0.8)
	local wave = leg and leg.wave
	if wave and not now.wave and phase == "road" then
		-- before the wave: it comes up from behind
		local rest = (wave.from * leg.seconds * DRIVE - now.dist) / DRIVE
		if rest > 0 and rest < 11 then
			nears = math.max(nears, 0.75 * (1 - rest / 11))
		end
	end
	weather = toward(weather, if carried > 0 then 0.45 else nears, dt, 1.6)
	local s = weather * (1 - 0.9 * under)
	storm.level(1.22 * s ^ 1.2 * (1 - 0.35 * carried), 0.8)
	storm.low(170 + 2300 * s ^ 2)
	storm.move(v3(0, 16, 70 - 40 * s), 220)
	howl.level((0.28 * s + 0.24 * s * visual) * (1 - 0.25 * danger), 0.8)
	howl.pitch(0.86 + 0.24 * s)
	nextThunder -= dt * s
	if nextThunder < 0 then
		nextThunder = 2.2 + math.random() * 5
		say(
			if s > 0.7 then "thunder_near" else "thunder_far",
			v3(-60 + math.random() * 120, 40, 60),
			0.5 + 0.5 * s,
			0.92 + math.random() * 0.16
		)
	end

	-- ------------------------------------------------ outside
	local kind = if leg then string.upper(leg.land) else "HILL"
	local land = if under > 0 then LANDS.BRIDGE elseif home then NONE else LANDS[kind] or NONE
	local outside = (1 - clamp((hall - 0.4) / 0.5, 0, 1)) * (1 - under) -- a roof over the hall
	for _, name in { "rain", "gusts", "wind", "river", "fields", "crickets", "drips" } do
		mix[name] = toward(mix[name] or 0, land[name] or 0, dt, 2.5)
	end
	-- Bring the yard in as the bus draws up. Footsteps and voices stay in front.
	local stop = leg and leg.stop and leg.stop.kind
	local near = if phase == "stop"
		then 1
		elseif phase == "road" and leg then clamp(1 - (leg.seconds * DRIVE - now.dist) / 80, 0, 1)
		else 0
	-- Spray begins as the lamps of the Rain Shelter come into view, even
	-- on a first trip with no storm. Never bring it under a covered bridge.
	local shower = if stop == "shelter" then 0.58 * near else 0
	-- Boost dry evening and ambient beds so countryside stays alive within +/-2 LU of the mix plan.
	local rain = math.max(if Trip.title then 0.2 else 0.72 * mix.rain, shower, clamp(weather * 0.55 - 0.1, 0, 0.45))
		* outside
	local air = (1 - 0.9 * sub) * opening
	-- Quiet distant rain on the title screen; steady calm blanket once driving.
	local rainBed = if Trip.title then 0.08 else rain * (1 - 0.45 * Trip.soft)
	-- in Lou's hall it rains on a roof far above
	rainRoof.level((0.72 * rainBed * (1 - 0.3 * carried) + (if Trip.title then 0.03 else 0) * ear.hall) * air, 0.8)
	rainGround.level(0.8 * rainBed * air, 0.8)
	timber.level(0.25 * rainBed * (1 - 0.35 * carried) * air, 0.75)
	local here = now.danger and now.danger.step == "here"
	local radio = now.danger and now.danger.id == "hitchhiker"
	transformer.level(if radio then 0.14 else 0, 0.5)
	transformer.move(BusPlan.RADIO.Position, 90)
	burner.level(if here and now.danger.id == "fire" then 0.19 else 0, 0.28)
	burner.move(BusPlan.TEA.Position + v3(0, 3, 0), 86)
	playground.level(if stop == "school" then 0.095 * near * air else 0, 1.6)
	playground.move(DOOR + v3(16, 1, -6), 105)
	-- on the quiet trip one hears birds all the way, and no crickets: it is day
	local day = if state.sunny then 1 else 0
	doves.level(math.max(if stop == "lantern" then 0.085 * near else 0, 0.06 * day * outside) * air, 1.5)
	doves.move(DOOR + v3(9, 9, -12), if day > 0 then 220 else 105)
	neon.level(if state.work and state.work.id == "petrol" then 0.09 else 0, 0.6)
	neon.move(BusPlan.PETROL + v3(0, 10, 0), 60)
	river.level(math.max(mix.river, 0.2 * boat, 0.08 * sub) * (if sub > 0.1 then 1 else outside), 1)
	river.low(exp(log(20000) * (1 - sub) + log(300) * sub))
	hull.level(math.max(0.065 * boat, 0.055 * sub) * (0.4 + 0.6 * visual), 1)
	hull.low(900 - 480 * sub)
	hull.pitch(1 - 0.32 * sub)
	underwater.level(0.065 * sub, 0.9)
	underwater.low(520 + 240 * visual)
	local evening = (1 - s) * math.max(0, 1 - rain) * air
	fields.level(2.4 * mix.fields * outside * evening, 1)
	crickets.level(2.5 * mix.crickets * outside * evening * (1 - 0.6 * visual) * (1 - day), 1.5)
	local gust = if state.twist and state.twist.gust then 0.34 else 0 -- the twist "wind"
	gusts.level((mix.gusts * (1.15 + 2.25 * visual) + gust + 0.28 * visual * r + 0.24 * s) * outside * air, 0.8)
	wind.level(mix.wind * (0.115 * visual + 0.125 * math.abs(lean)) * outside * air, 0.8)
	wind.pitch(0.8 + 0.22 * visual)

	-- ------------------------------------------------ Lou's hall
	hallAir.level(0.02 * big * opening, 0.6)
	local behind = v3(0, 0, hallAway)
	fire.level(0.06 * hall * opening, 0.8)
	fire.move(STOVE + behind, 50)
	nextDrip -= dt * mix.drips * 0.4 * (0.3 + 0.7 * o + 0.3 * open)
	if nextDrip < 0 then
		nextDrip = 0.7 + math.random() * 2.6
		say("drip", at + v3(math.random() * 24 - 12, -4, math.random() * 24 - 12), 0.8)
	end

	-- ------------------------------------------------ the last seconds before a place
	if phase == "road" and leg and visual > 0.3 and not arriving then
		local rest = (leg.seconds * DRIVE - now.dist) / DRIVE
		if rest > 0 and rest < 2.2 then
			arriving = true
			say("arrive_brake")
		end
	end

	-- ------------------------------------------------ make room for danger signs
	danger = toward(danger, if now.danger and phase == "road" then 1 elseif phase == "caught" then 0.8 else 0, dt, 1.5)

	jobs(say, state)
	kids(say, dt, now, c + 0.5 * open * o)
	walk(say, dt, if rain > 0.32 then LANDS.LOW else land, hall > 0.5, now.crew)
end

function Trip.start(cough: boolean?)
	Trip.title = false
	engine, engineAt = 1, clock + (if cough then 0.9 else 0)
end
-- the storm carries the bus: 0 to 1
function Trip.away(k: number)
	carried = k
end
-- a roof over the bus for so long
function Trip.cover(seconds: number)
	covered = clock + seconds
end
-- the bus hits something: windows and cups feel it
function Trip.shake(k: number)
	shake = math.max(shake, k)
end

-- numbers for the test
function Trip.state(): { [string]: number }
	return {
		cabin = ear.cabin,
		roof = ear.roof,
		hall = ear.hall,
		door = ear.door,
		turn = box.turn,
		gear = box.gear,
		engine = engine,
		speed = visual,
		storm = weather,
		danger = danger,
		boat = boat,
		sub = ear.sub,
	}
end

return Trip
