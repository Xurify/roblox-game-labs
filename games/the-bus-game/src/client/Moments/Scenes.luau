--!strict
--[[ Scenes: every change in the order of a night. Ride tells what the server said, this decides how it looks.

  Scenes.start(deps)            deps = { bus, parent, sound, music }
  Scenes.title(done)            the wet glass is wiped away, the bus stands there; done() shows the button. Waits for Scenes.enter()
  Scenes.enter()                in one movement from the sign along the bus, through the door, into my place
  Scenes.waiting()              true until then
  Scenes.leave()                the depot: lamps down, the painted night rolls up
  Scenes.arrived(stand, drove)  a stop: the door, the light of that place on the floor, I get up and look there
  Scenes.home(drove)            the depot: the same, and the gate comes down behind us
  Scenes.door(open)             the server's door. It never opens before the bus really stands
  Scenes.cord(on, figures)      heads turn, the brake, the breath
  Scenes.off(figure, right)     it gets up, walks past me and out. The one who never got on unfolds on the step
  Scenes.walk(folk)             moves the one who gets off, by the clock of the server. false = somebody else moves it
  Scenes.tail(figure, right)    and look back at them on the road, in the red light
  Scenes.behind(folk, studs)    moves the one we look back at. nil = not that one, or nobody looks; "gone" = it is over
  Scenes.lost(drove, dark)          lamps out from the back; dark() is called when nothing can be seen; a match
  Scenes.again()                the same bus, the engine runs already
  Scenes.step(dt, info)         once per frame, see Info ]]
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BusPlan = require(ReplicatedStorage.Shared.BusPlan)
local Gate = require(script.Parent.Gate)
local Glass = require(script.Parent.Glass)
local Glide = require(ReplicatedStorage.Shared.Sim.Glide)
local Gloves = require(script.Parent.Gloves)
local Look = require(script.Parent.Parent.Road.Look)
local Moments = require(script.Parent)
local Rules = require(ReplicatedStorage.Shared.Sim.Ride)
local Shots = require(ReplicatedStorage.Shared.Sim.Shots)

local Scenes = {}
local Rig, Mood = Moments.rig, Moments.mood
local v3 = Vector3.new

export type Info = {
	phase: string,
	studs: number, -- of this leg
	rest: number, -- studs until the end of it
	speed: number,
	pull: number, -- the bend, -1 to 1
	ending: string,
	laid: boolean, -- the landscape of this leg is there
	depot: any?, -- Plain/Depot's table while the hall stands somewhere
	stand: any?, -- the stop that comes or is here
	mine: boolean, -- I drive
}

local bus: any
local road: any
local parent: Instance
local sound: (string, Vector3?, number?) -> ()
local music: (string?) -> ()

local DOOR = BusPlan.DOOR.Position
local OUTSIDE = v3(15, 3.4, -16) -- what I look at when the door opens

local function call(o: any, name: string, ...: any)
	if o[name] then
		o[name](o, ...)
	end
end
-- a sound is a little ahead of its picture
local function hear(name: string, at: Vector3?, volume: number?)
	sound(name, at, volume)
end

-- ---------------------------------------------------------------- lamps of the bus
local STEP = 0.8 -- driving at night: one step down, so that the windows win. The driver's own lamp stays as it is
Scenes.STEP = STEP
local function lamps(k: number, from: number, gap: number, down: boolean?)
	-- a wave through the bus: from = 0 begins at the front, 5 at the back
	task.spawn(function()
		for i = 0, 5 do
			local row = if from == 0 then i else 5 - i
			call(bus, "setLamp", row, if row == 0 and k > 0 then 1 else k)
			if not down or gap > 0 then
				task.wait(gap)
			end
		end
	end)
end

-- ---------------------------------------------------------------- the door, and the light that comes in with it
local door = { x = 0, v = 0, to = 0, wait = 0 }
local spill = Instance.new("Part")
spill.Name = "DoorLight"
spill.Anchored, spill.CanCollide, spill.CanTouch, spill.CanQuery = true, false, false, false
spill.Transparency = 1
spill.Size = v3(0.2, 0.2, 0.2)
-- so far out that the shine of it on the boards lies in front of the door, and what falls in is a long shape of light
spill.CFrame = CFrame.lookAt(DOOR + v3(19, 7, -2.5), DOOR + v3(-4, 1.5, 0.6))
local beam = Instance.new("SpotLight")
beam.Face = Enum.NormalId.Front
beam.Angle = 44
beam.Range = 46
beam.Brightness = 0
beam.Shadows = true
beam.Parent = spill
local spillK, spillTo = 0, 0
-- and the other way round: a lamp over the step, so that whoever stands in front of the door can be seen
local porch = spill:Clone()
porch.Name = "StepLight"
porch.CFrame = CFrame.lookAt(DOOR + v3(-1.6, 8.4, 0), DOOR + v3(5.5, 2.6, 0))
local porchLight = porch:FindFirstChildOfClass("SpotLight") :: SpotLight
porchLight.Angle, porchLight.Range, porchLight.Shadows = 104, 26, false
porchLight.Color = Color3.fromRGB(255, 200, 134)
local WARM = Color3.fromRGB(255, 188, 112)

local function openDoor()
	door.to = 1
	hear("dooropen", DOOR)
	spillTo = 1
end
function Scenes.door(open: boolean)
	if open then
		if door.to < 1 then
			door.wait = 0.001 -- step() opens it when the bus stands
		end
	else
		door.wait = 0
		if door.to > 0 then
			hear("doorshut", DOOR)
		end
		door.to = 0
		spillTo = 0
	end
end

-- the colour of a place is the colour of its strongest lamps
local function colourOf(place: Instance?): Color3
	local r, g, b, sum = 0, 0, 0, 0
	if place then
		for _, d in place:GetDescendants() do
			if d:IsA("Light") and d.Enabled then
				local p = d.Parent
				local near = if p and p:IsA("BasePart") then 60 / (30 + (p.Position - DOOR).Magnitude) else 1
				local k = d.Brightness * (d :: any).Range * near
				r, g, b, sum = r + d.Color.R * k, g + d.Color.G * k, b + d.Color.B * k, sum + k
			end
		end
	end
	if sum < 1 then
		return Lighting.ColorShift_Top:Lerp(Color3.fromRGB(190, 208, 255), 0.5)
	end
	local c = Color3.new(r / sum, g / sum, b / sum)
	local h, s, v = c:ToHSV()
	return Color3.fromHSV(h, math.min(1, s * 1.15), math.max(v, 0.95))
end

-- ---------------------------------------------------------------- a stop comes out of the dark
type Dim = { light: Light, full: number }
local dims: { Dim }? = nil
local dimOf: any = nil
local dimK = 1
local function dim(stand: any?, k: number)
	if stand ~= dimOf then
		dimOf, dims, dimK = stand, nil, 1
	end
	if not stand or not stand.built then
		return
	end
	if not dims then
		if k >= 1 then
			return
		end
		local list = {}
		for _, d in stand.place:GetDescendants() do
			if d:IsA("Light") then
				table.insert(list, { light = d, full = d.Brightness })
			end
		end
		dims, dimK = list, 1
	end
	if math.abs(k - dimK) > 0.004 or (k == 1 and dimK ~= 1) then
		dimK = k
		for _, l in dims :: { Dim } do
			l.light.Brightness = l.full * k
		end
	end
end

-- ---------------------------------------------------------------- red light behind the bus
local tail = Instance.new("Part")
tail.Name = "TailLight"
tail.Anchored, tail.CanCollide, tail.CanTouch, tail.CanQuery = true, false, false, false
tail.Transparency = 1
tail.Size = v3(0.2, 0.2, 0.2)
tail.CFrame = CFrame.lookAt(v3(0, 4.5, 25), v3(3, -1, 70))
local red = Instance.new("SpotLight")
red.Face = Enum.NormalId.Front
red.Color = Color3.fromRGB(255, 52, 36)
red.Angle = 110
red.Range = 60
red.Brightness = 0
red.Shadows = false
red.Parent = tail
local redTo = 0

-- ---------------------------------------------------------------- a lamp at the front corner that looks for the stop
-- The moon goes in and this one takes over: the place comes out of the dark, and its shadows run over the ground.
local seek = Instance.new("Part")
seek.Name = "SeekLight"
seek.Anchored, seek.CanCollide, seek.CanTouch, seek.CanQuery = true, false, false, false
seek.Transparency = 1
seek.Size = v3(0.2, 0.2, 0.2)
local seekLight = Instance.new("SpotLight")
seekLight.Face = Enum.NormalId.Front
seekLight.Color = Color3.fromRGB(255, 226, 176)
seekLight.Angle, seekLight.Range, seekLight.Brightness, seekLight.Shadows = 78, 60, 0, true
seekLight.Enabled = false
seekLight.Parent = seek
local seekK = { x = 0, v = 0 }
local seekTo = 0
local SEEK = v3(31, 2, -14) -- where a stop has its middle, seen from the bus that stands there

-- ---------------------------------------------------------------- state
local waitingKey = false
local ground = { x = 1, v = 0 } -- Look.hall: 1 in the depot
local stage = "" -- what of the arrival was already done
local lastSpeed = 0
local headTo = 1
local head = { x = 1, v = 0 }
local follow: { folk: any, at: number }? = nil
local flame: { [string]: any }? = nil

function Scenes.start(deps: any)
	bus, road, parent, sound, music = deps.bus, deps.road, deps.parent, deps.sound, deps.music
	spill.Parent = parent
	porch.Parent = parent
	tail.Parent = parent
	seek.Parent = parent
	Mood.set("outside", 0)
	local seat = BusPlan.DRIVER.Position
	Rig.way = function(from: Vector3, to: Vector3): Vector3?
		local a, b = (from - seat) * v3(1, 0, 1), (to - seat) * v3(1, 0, 1)
		if math.min(a.Magnitude, b.Magnitude) > 1.6 or (a - b).Magnitude < 1.5 then
			return nil
		end
		-- the aisle side of the driver's seat, not through its back
		return if math.max(a.Z, b.Z) > 1.2 then v3(2.3, 0.15, -1.3) else nil
	end
	-- the light of the depot, before any landscape is there
	Look.apply(Look.HALL :: any, 0)
	Look.hall(1)
end

local function headOf(folk: any): Vector3?
	local m = folk and folk.model
	if not m or not m.Parent then
		return nil
	end
	local J = folk.J
	local h = J and (J.head or J.torso)
	return if h then h.Position else m:GetPivot().Position + v3(0, 3, 0)
end

-- ---------------------------------------------------------------- loading, title, into the bus
local function titleShot(): { number }
	-- it breathes: a hand that holds the camera
	local t = os.clock()
	local a = Shots.TITLE
	local calm = if Rig.calm then 0 else 1
	return Rig.pose(
		v3(a[1] + math.sin(t * 0.37) * 0.32 * calm, a[2] + math.sin(t * 0.53 + 1) * 0.14 * calm, a[3]),
		v3(a[4], a[5] + math.sin(t * 0.29) * 0.1 * calm, a[6]),
		0,
		a[7]
	)
end

function Scenes.title(done: (() -> ())?)
	waitingKey = true
	require(script.Parent.Parent.Hands).away(true)
	Rig.track(titleShot, 0.01)
	Rig.place()
	call(bus, "setHeadlights", 0)
	headTo, head.x = 0, 0
	-- where the two lamps will be on the screen
	task.spawn(function()
		local since = os.clock()
		while not Glass.painted() and Glass.on() and os.clock() - since < 3 do
			task.wait()
		end
		task.wait(0.15)
		local cam = workspace.CurrentCamera
		local list = {}
		for _, x in { -3.75, 3.75 } do
			local p, on = cam:WorldToViewportPoint(v3(x, 1.75, -24.9))
			if on then
				local size = 1.1 / (p.Z * 2 * math.tan(math.rad(cam.FieldOfView) / 2))
				table.insert(list, { p.X / cam.ViewportSize.X, p.Y / cam.ViewportSize.Y, size })
			end
		end
		hear("lampon")
		Glass.lamps(list)
		headTo = 1
		task.wait(0.95)
		hear("wiper")
		task.wait(0.14)
		Glass.wipe(function()
			if done then
				done()
			end
		end)
		task.wait(0.55)
		if waitingKey and not done then
			Moments.any = Scenes.enter
		end
	end)
end

Scenes.inside = false -- true as soon as the picture has come through the door for the first time
Scenes.going = function() end -- set by Main: the button goes, somebody gets on (I, or a friend who starts the night)
Scenes.entered = function() end -- set by Ride: what may only be seen from then on
function Scenes.waiting(): boolean
	return waitingKey
end

function Scenes.enter()
	if not waitingKey then
		return
	end
	waitingKey = false
	Moments.any = nil
	Scenes.going()
	local calm = Rig.calm
	Moments.play({
		name = "enter",
		big = true,
		length = if calm then 1.4 else Shots.ENTER.length,
		track = Glide.track(if calm then Shots.ENTER.calm else Shots.ENTER.keys),
		enter = Shots.ENTER.enter,
		leave = Shots.ENTER.leave,
		cues = {
			{
				0.02,
				function()
					hear("engine", BusPlan.DRIVER.Position, 0.5)
				end,
			},
			{
				Shots.ENTER.door - 0.12,
				function()
					hear("dooropen", DOOR)
				end,
			},
			{
				Shots.ENTER.door,
				function()
					if not calm then
						door.to = 1
					end
				end,
			},
			{
				Shots.ENTER.step - 0.1,
				function()
					hear("creak", DOOR)
				end,
			},
			{
				Shots.ENTER.step,
				function()
					Rig.nod(-0.12)
				end,
			},
			{
				if calm then 1 else Shots.ENTER.step + 0.5,
				function()
					Scenes.inside = true
					Scenes.entered()
				end,
				true,
			},
			{
				Shots.ENTER.length - 0.55,
				function()
					if door.to > 0 then
						hear("doorshut", DOOR)
					end
					door.to = 0
				end,
				true,
			},
		},
	})
end

-- ---------------------------------------------------------------- leaving the depot
local leaving = 0 -- seconds since the lever went down, 0 = not leaving
function Scenes.free(): boolean
	return leaving == 0 or Gate.clear()
end
function Scenes.leave()
	Scenes.door(false)
	if waitingKey then
		-- a friend has started the night: come along
		Scenes.enter()
	end
	stage = ""
	leaving = 1e-3
	Rig.nod(0.09)
	task.delay(0.15, function()
		lamps(STEP, 0, 0.07)
		Gate.light(0.62, 0.7)
	end)
end

-- ---------------------------------------------------------------- arriving
local function getUp(drove: boolean)
	if drove then
		-- one movement: out of the seat, round to the door
		Rig.turn(OUTSIDE, 0.95)
	else
		local h = Rig.head
		if h.Position.Z < -6 and math.abs(h.Position.X) < 6 then
			Rig.notice(OUTSIDE, 1.3)
		end
	end
end

function Scenes.arrived(stand: any?, drove: boolean)
	beam.Color = colourOf(stand and stand.place)
	dim(stand, 1)
	stage = "there"
	-- the eye gets used to it, the lamp has done its work
	Mood.to({ world = 1 }, 2.4)
	seekTo = 0
	getUp(drove)
end

function Scenes.home(drove: boolean)
	beam.Color = WARM
	stage = "there"
	getUp(drove)
	lamps(1, 0, 0.09)
	Gate.light(1, 0.8)
	task.delay(0.9, function()
		hear("shutter", v3(0, 14, 56), 0.6)
		Gate.back(false)
	end)
end

-- ---------------------------------------------------------------- the cord, and somebody gets off
function Scenes.cord(on: boolean, figures: { [any]: any })
	if not on then
		return
	end
	stage = ""
	beam.Color = Lighting.ColorShift_Top:Lerp(Color3.fromRGB(190, 208, 255), 0.5)
	hear("clink", BusPlan.TEA.Position)
	for _, f in figures do
		local folk = f.folk
		task.delay(0.1 + math.random() * 0.3, function()
			call(folk, "brake", 1)
			if folk.nextLook then
				-- every head turns to whoever pulled it
				folk.look, folk.perk = "you", 1
				folk.nextLook = (folk.t or 0) + 2.6
			end
			task.wait(1.1)
			call(folk, "brake", 0)
		end)
	end
end

-- Whoever gets off is out when the server says so, however long the way is and however slow this computer
type Off = { folk: any, right: boolean, last: number, t: number, over: number, shut: boolean }
local off: Off? = nil
local UNFOLD = 4.04 -- seconds the passengers take for it by themselves
local FAST = 2.1 -- here it is done in half of that
local STAND = v3(9.5, BusPlan.GROUND, DOOR.Z) -- on the edge of the road, in the light of the door
function Scenes.off(f: any, right: boolean)
	local folk: any = f.folk
	follow = { folk = folk, at = 0 }
	local able: boolean = folk.act ~= nil -- not the simple stand-ins of Plain
	if able then
		off = { folk = folk, right = right, last = os.clock(), t = 0, over = Rules.WALK_OFF, shut = false }
		local z = folk.root.Position.Z
		-- past somebody who stands in the aisle, not through them
		local me = Rig.head.Position
		local side = if math.abs(me.X) > 2 or me.Z > z then 0 elseif me.X > 0.3 then -1.3 else 1.3
		call(folk, "want", nil)
		folk:clear()
		folk.todo, folk.at, folk.index = {}, 0, 1
		folk.asleep, folk.calm, folk.sad = false, 0, not right
		if not right then
			folk:mood(0)
		end
		if folk.s > 0 then
			folk:queue({ kind = "stand" })
		end
		folk:queue({
			kind = "walk",
			points = {
				v3(side, 0, z - (if folk.seat then 1.75 else 0)),
				v3(math.max(side, 0.4), 0, DOOR.Z),
				DOOR,
				STAND,
			},
		})
		if right then
			folk:queue({
				kind = "call",
				call = function()
					hear("reveal", folk.root.Position + v3(0, 5, 0))
					folk:reveal()
					folk:queue({ kind = "face" }) -- it turns round to the bus while it unfolds
				end,
			})
		else
			folk:queue({ kind = "face" })
			folk:queue({ kind = "look", t = 3 })
		end
	else
		folk:leave(if right then "wrong" else "sad")
	end
	Rig.notice(function()
		return headOf(folk)
	end, Rules.WALK_OFF - 0.2)
end

function Scenes.walk(folk: any): boolean
	local o = off
	if not o or o.folk ~= folk then
		return false
	end
	-- the real time, also when a frame took long
	local clock = os.clock()
	local real = math.min(clock - o.last, 0.6)
	o.last = clock
	o.t += real
	local left = o.over - o.t
	local pace = 1
	local step = folk.todo[1]
	if folk.true_ then
		pace = FAST
		if left < 0.75 and not o.shut then
			-- it is out: the door folds, and the bus has not moved yet
			o.shut = true
			Scenes.door(false)
		end
	elseif step and step.kind == "walk" then
		local at, way = folk.root.Position, 0
		for i = folk.index, #step.points do
			way += ((step.points[i] - at) * v3(1, 0, 1)).Magnitude
			at = step.points[i]
		end
		local time = left - (if o.right then UNFOLD / FAST + 0.6 else 2)
		-- heavy feet when there is time, never slower than it would walk by itself
		pace = math.clamp(way / math.max(time, 0.3) / (folk.rig.speed * 0.85), 1, 4)
	elseif step and step.kind == "stand" then
		pace = 1.15
	end
	local n = math.clamp(math.ceil(real * pace / 0.05), 1, 12)
	for _ = 1, n do
		folk:step(real * pace / n)
	end
	return true
end

-- While we look back at somebody it stands on the road, turns to us and looks after the bus. The road is not straight.
type Back = { folk: any, mark: any, right: boolean, t: number, last: number, z: number, from: Vector3, over: boolean }
local back: Back? = nil
function Scenes.behind(folk: any, studs: number): string?
	local o: Back? = back
	if not o or o.folk ~= folk then
		return nil
	end
	local clock = os.clock()
	local real = math.min(clock - o.last, 0.3)
	o.last = clock
	o.t += real
	o.z += studs
	if o.over then
		back = nil
		return if o.right then "gone" else nil
	end
	local spot: CFrame? = if o.mark then road:spot(o.mark) else nil
	local pose = spot or CFrame.new(0, 0, o.z)
	-- it steps into the middle of the road while the picture is still on its way to the back window
	local k = Glide.ease(0, 0.75, o.t)
	local at = o.from:Lerp(v3(2.4, BusPlan.GROUND, o.from.Z), k)
	local before: CFrame = folk.root
	local new = pose * CFrame.new(at) * CFrame.Angles(0, (1 - k) * math.pi / 2, 0)
	folk.root = new
	local w = folk.true_
	if w then
		w.still = true
		local by = new.Position - before.Position
		for _, foot in w.feet do
			foot.p, foot.from, foot.to = foot.p + by, foot.from + by, foot.to + by
		end
	else
		folk.look, folk.nextLook = "you", (folk.t or 0) + 1
	end
	folk.todo = {}
	folk:step(real)
	return "here"
end

function Scenes.tail(f: any, right: boolean)
	follow, off = nil, nil
	local folk = f.folk
	redTo = 5
	local real: boolean, winding: boolean = folk.act ~= nil, road.mark ~= nil
	if real then
		back = {
			folk = folk,
			mark = if winding then road:mark() else nil,
			right = right,
			t = 0,
			last = os.clock(),
			z = 0,
			from = folk.root.Position,
			over = false,
		}
	end
	local function vanish()
		if folk.model then
			folk.model.Parent = nil
		end
	end
	local gone = false
	Moments.play({
		name = "tail",
		big = true,
		length = Shots.TAIL.length,
		from = Shots.TAIL.from,
		track = Glide.track(Shots.TAIL.keys),
		enter = Shots.TAIL.enter,
		leave = Shots.TAIL.leave,
		cues = {
			{
				0.9,
				function()
					-- my own head looks down the aisle meanwhile, so that the way back is one straight pull
					Rig.turn(v3(0, 4.7, 24), 0.5)
				end,
			},
			{
				Shots.TAIL.gone - 0.08,
				function()
					if right then
						hear("lampout", v3(0, 3, 25), 0.5)
					end
				end,
			},
			{
				Shots.TAIL.gone,
				function()
					if right then
						-- the red lamps blink once, and there is nobody
						red.Brightness, redTo = 0, 0
					end
				end,
			},
			{
				Shots.TAIL.gone + 0.13,
				function()
					if right then
						vanish()
					end
					gone = true
					redTo = 5
				end,
			},
		},
		done = function()
			redTo = 0
			local o = back
			local function over()
				if o then
					o.over = true
				end
			end
			if right and not gone then
				-- somebody was in a hurry: it goes when nobody looks that way any more
				task.delay(0.7, function()
					vanish()
					over()
				end)
			else
				over()
			end
		end,
	})
end

-- ---------------------------------------------------------------- lost
local function strike(): { [string]: any }
	local m = Instance.new("Model")
	m.Name = "Match"
	local function part(name: string, size: Vector3, colour: Color3, material: Enum.Material): Part
		local p = Instance.new("Part")
		p.Name = name
		p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = true, false, false, false, false
		p.Size, p.Color, p.Material = size, colour, material
		p.Parent = m
		return p
	end
	local stick = part("Stick", v3(0.035, 0.62, 0.035), Color3.fromRGB(214, 170, 112), Enum.Material.Wood)
	local tip = part("Tip", v3(0.06, 0.09, 0.06), Color3.fromRGB(44, 24, 24), Enum.Material.SmoothPlastic)
	tip.Shape = Enum.PartType.Ball
	local function tongue(name: string, w: number, h: number, colour: Color3): Part
		local p = part(name, v3(w, h, w), colour, Enum.Material.Neon)
		local mesh = Instance.new("SpecialMesh")
		mesh.MeshType = Enum.MeshType.Sphere
		mesh.Parent = p
		return p
	end
	local outer = tongue("Flame", 0.15, 0.34, Color3.fromRGB(186, 92, 26))
	outer.Transparency = 0.25
	local inner = tongue("Heart", 0.075, 0.18, Color3.fromRGB(196, 158, 92))
	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(255, 166, 84)
	light.Range, light.Brightness, light.Shadows = 13, 0, true
	light.Parent = outer
	local smoke = Instance.new("ParticleEmitter")
	smoke.Texture = "rbxasset://textures/particles/smoke_main.dds"
	smoke.Rate = 0
	smoke.Lifetime = NumberRange.new(0.9, 1.5)
	smoke.Speed = NumberRange.new(0.5, 0.9)
	smoke.EmissionDirection = Enum.NormalId.Top
	smoke.Size = NumberSequence.new(0.06, 0.5)
	smoke.Transparency = NumberSequence.new(0.65, 1)
	smoke.Parent = tip
	m.Parent = parent
	return {
		model = m,
		stick = stick,
		tip = tip,
		outer = outer,
		inner = inner,
		light = light,
		smoke = smoke,
		t = 0,
		out = false,
	}
end

local function burn(dt: number)
	local f = flame
	if not f then
		return
	end
	f.t += dt
	local t: number = f.t
	local cam = workspace.CurrentCamera.CFrame
	-- up from the box, held still, then shaken out
	local rise = Glide.ease(0, 0.4, t)
	local shake = if f.out then math.sin((t - f.outAt) * 42) * 0.07 * math.max(0, 1 - (t - f.outAt) * 2) else 0
	local at = cam * CFrame.new(0.62 + shake, -1.15 + rise * 0.62, -1.9) * CFrame.Angles(-0.15, 0, 0.3 + shake)
	f.stick.CFrame = at
	f.tip.CFrame = at * CFrame.new(0, 0.33, 0)
	local top = at * v3(0, 0.36, 0)
	-- it flares, then settles to a small steady flame
	local flare = if t < 0.05 then 0 else 1 + math.exp(-(t - 0.05) * 7) * 1.5
	if f.out then
		flare *= math.max(0, 1 - (t - f.outAt) / 0.12)
	end
	local flick = 1 + math.noise(t * 9, 3) * 0.22
	local h = 0.27 * flare * flick
	f.outer.Size = v3(0.13 * math.min(flare, 1.5), math.max(h, 0.01), 0.13 * math.min(flare, 1.5))
	f.inner.Size = f.outer.Size * 0.5
	f.outer.CFrame = CFrame.new(top + v3(math.noise(t * 5, 8) * 0.03, h * 0.42, 0))
	f.inner.CFrame = CFrame.new(top + v3(0, h * 0.25, 0))
	f.outer.Transparency = if flare > 0.02 then 0.25 else 1
	f.inner.Transparency = if flare > 0.02 then 0 else 1
	f.light.Brightness = 0.45 * math.min(flare, 1.9) * flick
	if f.out and t - f.outAt > 1.6 then
		f.model:Destroy()
		flame = nil
	end
end

function Scenes.lost(drove: boolean, dark: () -> ())
	follow, off, back = nil, nil, nil
	stage = "lost"
	local T = Shots.LOST
	local calm = Rig.calm
	local cues: { Moments.Cue } = {
		{
			0,
			function()
				-- a lamp that flickered a moment ago is on again: they go out one by one
				for row = 0, 5 do
					call(bus, "setLamp", row, if row == 0 then 1 else STEP)
				end
				Mood.to({ bright = 0, world = 1 }, 0.25)
				if calm then
					Rig.turn(if drove then BusPlan.MIRROR.Position else BusPlan.DRIVER.Position + v3(1, 3.2, 1.6), 0.6)
				end
			end,
		},
	}
	for i = 0, 4 do
		local row = 5 - i
		table.insert(cues, {
			T.first + i * T.gap - 0.1,
			function()
				hear("lampout", v3(0, 9, BusPlan.ROW_Z[row]))
			end,
		})
		table.insert(cues, {
			T.first + i * T.gap,
			function()
				call(bus, "setLamp", row, 0)
				-- and the night comes in, a bit more with every lamp
				Mood.to({ world = 0.8 - i * 0.15 }, 0.35)
			end,
			true,
		})
	end
	local function black()
		call(bus, "setLamp", 0, 0)
		headTo = 0
		Mood.to({ world = 0 }, 0.4)
	end
	table.insert(cues, {
		T.last - 0.1,
		function()
			hear("lampout", BusPlan.DRIVER.Position)
		end,
	})
	table.insert(cues, { T.last, black, true })
	table.insert(cues, {
		T.last + 0.12,
		function()
			-- the outside goes with the last lamp: the road is only there because the lamps show it
			Mood.to({ tint = 0 }, 0.34)
		end,
		true,
	})
	table.insert(cues, {
		T.swap,
		function()
			Mood.set("tint", 0)
			Gate.light(0, 0)
			Gate.front(false, true)
			Gate.back(false, true)
			ground.x = 1
			dark()
			-- back into my own head, which looks to the front. Nobody can see it
			Rig.turn(v3(0.6, 5.2, -40), 0.02)
			Moments.back()
		end,
		true,
	})
	table.insert(cues, {
		T.match - 0.14,
		function()
			hear("match")
		end,
	})
	table.insert(cues, {
		T.match,
		function()
			if not flame then
				flame = strike()
			end
			Mood.to({ tint = 1 }, 0.22)
		end,
		true,
	})
	table.insert(cues, {
		T.light,
		function()
			hear("lampon")
			lamps(1, 0, 0.09)
			Gate.light(1, 1.1)
			Mood.to({ world = 1 }, 0.9)
			headTo = 1
		end,
		true,
	})
	table.insert(cues, {
		T.light + 0.35,
		function()
			local f = flame
			if f then
				f.out, f.outAt = true, f.t
				f.smoke:Emit(5)
			end
		end,
		true,
	})
	Moments.play({
		name = "lost",
		big = not calm,
		length = T.length,
		track = if calm then nil else Glide.track(T.keys),
		enter = T.enter,
		hurry = T.last,
		cues = cues,
	})
end

-- ---------------------------------------------------------------- the next night
function Scenes.again()
	hear("engine", BusPlan.DRIVER.Position, 0.6)
	Scenes.door(false)
end

-- ---------------------------------------------------------------- every frame
local function spring(o: { x: number, v: number }, to: number, seconds: number, dt: number)
	local x, v = Glide.settle(o.x - to, o.v, Glide.rate(seconds), dt)
	o.x, o.v = to + x, v
	if math.abs(x) < 5e-4 and math.abs(v) < 5e-3 then
		o.x, o.v = to, 0
	end
end

function Scenes.step(dt: number, i: Info)
	dt = math.clamp(dt, 1e-4, 0.1)
	-- the weight of the bus
	local a = (i.speed - lastSpeed) / dt
	lastSpeed = i.speed
	Rig.push(math.clamp(a, -70, 40), i.pull)

	-- the painted night goes up as soon as there is a real one behind it
	if leaving > 0 then
		local was = leaving
		leaving += dt
		if not i.laid then
			leaving = math.min(leaving, 0.12)
		elseif was <= 0.13 and leaving > 0.13 then
			hear("shutter", v3(0, 14, -58))
		elseif was <= 0.3 and leaving > 0.3 then
			Gate.front(true)
		elseif i.phase ~= "road" or i.studs > 90 then
			leaving = 0
		end
	end

	-- the last seconds before something
	if i.phase == "road" and i.ending ~= "fork" and i.studs > 60 then
		if i.rest < 235 and stage == "" then
			stage = "near"
			if i.ending == "stop" then
				Mood.to({ world = if Rig.calm then 0.8 else 0.42 }, 2.2)
				seekTo = 1
			end
			if i.ending == "depot" then
				hear("shutter", v3(0, 14, 0), 0.5)
				Gate.back(true)
			end
		elseif i.rest < 62 and stage == "near" then
			stage = "brake"
			hear("brake", BusPlan.DRIVER.Position)
			hear("clink", BusPlan.TEA.Position)
		elseif i.rest < 0.6 and i.speed < 0.8 and stage == "brake" then
			-- it stands. Nothing for a second
			stage = "breath"
			music(nil)
			hear("hiss", v3(5, 0, -10))
			call(bus, "setLever", 1)
		end
	elseif i.phase == "road" and i.studs > 4 and i.studs < 40 then
		call(bus, "setLever", 0)
	end
	if i.stand and i.phase == "road" and i.ending == "stop" then
		dim(i.stand, 0.12 + 0.88 * (1 - math.clamp((i.rest - 14) / 170, 0, 1)) ^ 1.6)
	end

	-- the door waits until the bus stands
	if door.wait > 0 and i.speed < 0.6 then
		door.wait += dt
		if door.wait > 0.16 then
			door.wait = 0
			openDoor()
		end
	end
	local before = door.x
	spring(door, door.to, if door.to > 0.5 then 0.62 else 0.45, dt)
	if door.x ~= before then
		call(bus, "setDoor", math.clamp(door.x, 0, 1))
	end
	spillK += (spillTo * door.x - spillK) * (1 - math.exp(-dt * 9))
	local k = if spillK < 0.01 then 0 else spillK
	beam.Brightness = 1.9 * k
	beam.Enabled = k > 0
	porchLight.Brightness = 2.6 * math.clamp(door.x, 0, 1)
	porchLight.Enabled = door.x > 0.01

	if seekTo > 0 and i.phase ~= "road" and i.phase ~= "cord" then
		seekTo = 0
		Mood.to({ world = 1 }, 1)
	end
	if seekK.x ~= seekTo then
		spring(seekK, seekTo, if seekTo > 0 then 1.6 else 2.2, dt)
		seekLight.Enabled = seekK.x > 0.01
		seekLight.Brightness = 3.4 * math.max(seekK.x, 0)
	end
	if seekK.x > 0.01 then
		local from = v3(5.4, 3.4, -24.4)
		local to = SEEK - v3(0, 0, if i.phase == "road" then math.clamp(i.rest, 0, 170) else 0)
		seek.CFrame = CFrame.lookAt(from, to)
	end
	spring(head, headTo, 0.35, dt)
	if head.v ~= 0 or head.x ~= headTo then
		call(bus, "setHeadlights", math.clamp(head.x, 0, 1.3))
	end
	if redTo > 0 or red.Brightness > 0 then
		local r = red.Brightness + (redTo - red.Brightness) * (1 - math.exp(-dt * 14))
		red.Brightness = if redTo == 0 and r < 0.02 then 0 else r
		-- the light of the lamps does not reach that far. It goes along, so that you see who stands there
		local o = back
		local at: Vector3? = if o then (o.folk.root :: CFrame).Position else nil
		local from = v3(0, 4.5, 25)
		if at and at.Z > 34 and (at - from).Magnitude > 32 then
			from = at + (from - at).Unit * 32 + v3(0, 3, 0)
			tail.CFrame = CFrame.lookAt(from, at + v3(0, 3, 0))
		else
			tail.CFrame = CFrame.lookAt(from, v3(3, -1, 70))
		end
	end

	-- in the depot its own light counts; out on the road the landscape's
	local depot = i.depot
	local inHall = 0
	if depot and depot.model:IsDescendantOf(workspace) then
		inHall = 1 - Glide.ease(48, 118, math.abs(depot.z))
	end
	if ground.x ~= inHall then
		ground.x = inHall
		Look.hall(inHall)
	end
	Gate.step(depot, dt)

	-- in or out: warm and close, or cold and wide. The eye needs a moment
	local p = Rig.shown.Position
	local out = math.abs(p.X) > 6.7 or math.abs(p.Z) > 25 or p.Y > BusPlan.ROOF_Y
	local want = if out then (if inHall > 0.5 then 0.3 else 1) else 0
	if want ~= Scenes.outside then
		if (want > 0) ~= (Scenes.outside > 0) and not waitingKey and Moments.playing() ~= "tail" then
			Mood.kick("bright", if want > 0 then -0.055 else 0.05)
		end
		Scenes.outside = want
		Mood.to({ outside = want }, 0.45)
		Mood.to({ bright = 0 }, 0.7)
	end

	-- somebody gets off: the step creaks
	local f = follow
	if f and f.at == 0 then
		local at = headOf(f.folk)
		if at and at.X > 3.2 and at.Z < -12 then
			f.at = 1
			hear("creak", DOOR)
		end
	end
	burn(dt)
	-- the hands come when I sit, not while I still walk around the seat
	local there = (Rig.shown.Position - Rig.head.Position).Magnitude < 1.4
	Gloves.hold(i.mine and there and Moments.playing() ~= "lost")
	Gloves.step(bus, dt)
end
Scenes.outside = 0

return Scenes
