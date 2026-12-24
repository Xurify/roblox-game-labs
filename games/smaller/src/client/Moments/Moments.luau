--!strict
-- Every change from one state to another: loading to title, title to playing, taking, shrinking, caught, the little door,
-- the end, and Again. One camera that never jumps: each ride takes over from where the camera is and how fast it goes.
-- Main calls:
--   Moments.first(root, hud, sound)  at once: the closed matchbox in the dark, while the world is still being made
--   Moments.lit()  the label is painted, strike the match
--   Moments.setup(home, village)  the world is there: the box may open. From now on Moments.step
--   Moments.play(done)  into the evening, from the title or backwards out of the town. done() when nobody sees the town
--   Moments.arrive(what, k, from, scale, body, chime)   Moments.late()   Moments.result(r)
--   Moments.take(at)  Moments.quiet()  just taken, no prompts now   Moments.caught()  Moments.hurry()  any key
--   Moments.step(dt, h, body, hands)   once a frame, after Eye
--   Moments.after()  once a frame, after the town has moved
--   Moments.busy()  the player does not steer now     Moments.flap()  hold the cat flap open     Moments.focus(you)   what is sharp
local Lighting = game:GetService("Lighting")
local Workspace = game:GetService("Workspace")

local Client = script.Parent.Parent
local Eye = require(Client.Eye)
local Look = require(Client.Look)
local Things = require(Client.Things)
local TownLook = require(Client.TownLook)
local Paper = require(Client.Ui.Paper)
local Spring = require(Client.Ui.Spring)
local Box = require(script.Parent.Box)
local Hoist = require(script.Parent.Hoist)
local Lamps = require(script.Parent.Lamps)
local Paw = require(script.Parent.Paw)
local Rail = require(script.Parent.Rail)
local Splinters = require(script.Parent.Splinters)
local Spots = require(script.Parent.Spots)
local Swell = require(script.Parent.Swell)

local Moments = {}
local v3, cf, ang = Vector3.new, CFrame.new, CFrame.Angles
type Ctx = {
	root: Instance,
	home: any,
	village: any,
	hud: any,
	sound: (string, any?) -> (),
}
local C: Ctx
local now = "title" -- title, intro, play, arrive, over
local rail: Rail.Rail? = nil
local lastAt, speed = Vector3.zero, Vector3.zero
local hasLast = false
local clock = 0
local match: {
	root: BasePart,
	light: any,
	pools: { PointLight },
	flame: ImageLabel,
	board: BillboardGui,
	parts: { BasePart },
	at: { CFrame },
}
local titleBox: Box.Box
local endBox: Box.Box
local paw: any
local swell: any
local splinters: any
local mood: ColorCorrectionEffect
local dim = Spring.new(0, 0.9, 1)
local breath = Spring.new(0, 0.8, 0.9) -- after taking the thing
local taken = math.huge -- seconds since
local sparks: ParticleEmitter
local glowAt: BasePart
local glowLight: PointLight
local lampsNow: Lamps.Lamps? = nil
local lampsAt = 0
local hoist: any = nil
local hero = 0
local heroFrom = Vector3.zero
local newest: Vector3? = nil
local handsNow: CFrame? = nil
local over = false
local boxIn = Spring.new(0, 0.95, 0.8)
local boxAt = math.huge
local pending: (() -> ())? = nil
local spotClock = 0
local made = false -- the world is there
local late_ = 0 -- seconds the hoist still has to move in this frame

local veils: (Vector3) -> ()
local function soft(u: number): number
	u = math.clamp(u, 0, 1)
	return u * u * u * (u * (u * 6 - 15) + 10)
end
local function camera(): Camera
	return Workspace.CurrentCamera
end

local function makeMatch()
	local m = Instance.new("Folder")
	m.Name = "Match"
	m.Parent = C.root
	local parts, at = {}, {}
	local function add(size: Vector3, c: CFrame, colour: Color3, shape: string): BasePart
		local p = Look.part(m, shape, size, cf(), colour, Enum.Material.Wood)
		p.CastShadow = false
		table.insert(parts, p)
		table.insert(at, c)
		return p
	end
	add(v3(0.05, 0.95, 0.05), cf(0, -0.5, 0), Color3.fromRGB(236, 208, 158), "box")
	add(v3(0.05, 0.16, 0.05), cf(0, -0.08, 0), Color3.fromRGB(70, 44, 34), "box")
	local head = add(v3(0.095, 0.14, 0.095), cf(0, 0.02, 0), Color3.fromRGB(120, 40, 32), "egg")
	local shine = Look.part(m, "box", v3(0.05, 0.05, 0.05), cf(), Color3.new(), nil, 1)
	table.insert(parts, shine)
	table.insert(at, cf(0, 0.2, 0)) -- moved towards the lens below
	local light = Look.light(shine, Color3.fromRGB(255, 196, 132), 0, 12, true)
	local board = Instance.new("BillboardGui")
	board.Size = UDim2.fromScale(0.5, 0.78)
	board.StudsOffset = v3(0, 0.2, 0.05)
	board.LightInfluence = 0
	board.Brightness = 1.6
	board.Adornee = head
	board.ResetOnSpawn = false
	board.Parent = head
	local flame = Paper.image(
		board,
		"flame",
		{ Size = UDim2.fromScale(1, 1), AnchorPoint = Vector2.new(0.5, 0.85), Position = UDim2.fromScale(0.5, 0.85) }
	)
	-- what the flame does to the table: a warm pool of light on each side of the box
	local pools = {}
	for _, q in { { 0.4, -0.95 }, { -1.15, 0.8 } } do
		local spot = Look.part(
			m,
			"box",
			v3(0.05, 0.05, 0.05),
			Spots.Title * cf(q[1] * Box.W, q[2] * Box.H, 0.9),
			Color3.new(),
			nil,
			1
		)
		table.insert(pools, Look.light(spot, Color3.fromRGB(255, 206, 150), 0, 5))
	end
	match = { root = head, light = light, pools = pools, flame = flame, board = board, parts = parts, at = at }
end

function Moments.setup(home: any, village: any)
	C.home, C.village = home, village
	local ctx = C
	endBox = Box.new(nil, false)
	endBox:lit(Color3.fromRGB(255, 246, 232), Color3.fromRGB(224, 200, 182), 60)
	paw = Paw.new()
	splinters = Splinters.new(ctx.root)
	swell = Swell.new(ctx.root, ctx.sound, function()
		ctx.hud.tug()
	end)
	made = true
	mood = Instance.new("ColorCorrectionEffect")
	mood.Name = "Mood"
	mood.Parent = Lighting
	glowAt = Look.part(ctx.root, "ball", v3(0.2, 0.2, 0.2), cf(), Color3.new(1, 1, 1), nil, 1)
	glowLight = Look.light(glowAt, Color3.fromRGB(255, 196, 112), 0, 60)
	sparks = Instance.new("ParticleEmitter")
	sparks.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	sparks.Enabled = false
	sparks.Lifetime = NumberRange.new(0.9, 1.9)
	sparks.Speed = NumberRange.new(9, 26)
	sparks.Drag = 2.4
	sparks.Acceleration = v3(0, 5, 0)
	sparks.SpreadAngle = Vector2.new(180, 180)
	sparks.LightEmission = 1
	sparks.LightInfluence = 0
	sparks.Color = ColorSequence.new(Color3.fromRGB(255, 208, 128))
	sparks.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0),
		NumberSequenceKeypoint.new(0.15, 1.7),
		NumberSequenceKeypoint.new(1, 0),
	})
	sparks.Parent = glowAt
end

-- ------------------------------------------------------------ the title
local struck = math.huge -- clock when the match was struck
local opens = math.huge -- clock when the box begins to open
local TITLE = Spots.Title
local FOV = 64
local function titlePlace(open: number): (CFrame, number)
	local aspect = camera().ViewportSize.X / math.max(1, camera().ViewportSize.Y)
	local t = math.tan(math.rad(FOV / 2))
	-- closed: the label fills most of the height. open: both halves fit beside each other
	local near = math.max(Box.H / 2 / t / 0.66, Box.W / 2 / (t * aspect) / 0.8)
	local both = math.max(Box.H / 2 / t / 0.6, Box.W * 1.99 / 2 / (t * aspect) / 0.86)
	local d = near + (both - near) * open + Box.D / 2
	return TITLE * cf(-Box.W * 0.482 * open, -0.12 * d * 0.32, d), d
end
function Moments.lit()
	struck = clock + 0.25
	C.sound("strike")
end
-- where the match lies in the dark while everything is still being painted: the loading picture shows it there too
local MATCH = cf(1.54, -1.15, -3.1) * ang(0, 0, -0.62)

local function titleStep()
	local t = clock - struck
	if made and t > 1.7 and opens == math.huge then
		opens = clock + 0.15
		C.sound("slide")
	end
	local open = soft((clock - opens) / 1.7)
	local at, _ = titlePlace(open)
	local sway = cf(math.sin(clock * 0.5) * 0.035, math.sin(clock * 0.37) * 0.025, 0)
		* ang(math.sin(clock * 0.41) * 0.004, math.sin(clock * 0.33) * 0.007, 0)
	local cam = camera()
	cam.CFrame = at * sway
	cam.FieldOfView = FOV
	titleBox:place(TITLE, open)
	titleBox.light.Brightness = 0.6 * open
	-- the match: struck along the box, then it burns beside it
	local strike = math.clamp((t + 0.25) / 0.3, 0, 1)
	local stroke = math.sin(strike * math.pi) * 0.42
	local base = cam.CFrame * cf(0.95 * open, -0.2 * open, -0.55 * open) * MATCH * cf(-stroke * 0.6, stroke * 0.5, 0)
	for i, p in match.parts do
		p.CFrame = base * match.at[i]
	end
	match.light.Parent.CFrame = cam.CFrame * cf(0.2 + 0.7 * open, 0.15, -1.1) -- its light comes from in front of the box
	local burn = if t < 0 then 0 else 1 - math.exp(-t * 7) + 1.1 * math.exp(-((t - 0.16) ^ 2) * 60)
	local flick = 1 + 0.07 * math.sin(clock * 19) + 0.05 * math.sin(clock * 31 + 1)
	match.light.Brightness = 0.5 * burn * flick
	match.pools[1].Brightness, match.pools[2].Brightness = 2.6 * burn * flick, 1.5 * burn * flick
	local b = math.min(burn, 1.25) * (0.75 + 0.25 * flick)
	titleBox:lit(
		Color3.fromRGB(12, 9, 10):Lerp(Color3.fromRGB(255, 240, 214), math.min(1, b)),
		Color3.fromRGB(8, 6, 8):Lerp(Color3.fromRGB(214, 176, 150), math.min(1, b)),
		-90 - 58
	)
	match.board.Enabled = t > 0
	match.board.Size = UDim2.fromScale(0.5 * burn, 0.78 * burn * flick)
	match.flame.Rotation = 3 * math.sin(clock * 6)
	C.hud.knot = (titleBox:sleeve() * cf(Box.W * 0.36, -Box.H / 2, -0.1)).Position
	if clock - opens > 1 and not C.hud.titled then
		C.hud.titled = true
		C.hud.title(true)
	end
	C.hud.cover(if t < 0 then 0 else t / 0.3)
end

function Moments.first(root: Instance, hud: any, sound: any): (number) -> ()
	C = { root = root, home = nil, village = nil, hud = hud, sound = sound }
	makeMatch()
	titleBox = Box.new(root, true)
	titleBox.light.Brightness = 0
	return function(dt: number)
		clock += dt
		camera().CameraType = Enum.CameraType.Scriptable
		titleStep()
	end
end

-- ------------------------------------------------------------ rides
local function ride(keys: { Rail.Key }, blend: number?)
	local cam = camera()
	rail = Rail.new(keys, cam.CFrame, speed, cam.FieldOfView, blend)
	hasLast = true
end

function Moments.play(done: (() -> ())?)
	local back = over or now == "over" or now == "arrive"
	pending = done
	if back then
		ride(Spots.Back, 2.2)
		C.sound("rush", { pitch = 0.8 })
	else
		ride(Spots.Into, 1.6)
		C.sound("rush")
		if pending then
			pending()
			pending = nil
		end
	end
	now = "intro"
	over = false
	boxIn.goal = 0
	dim.goal = 0
	swell.reset()
	if hoist then
		hoist.clear()
		hoist = nil
	end
	if lampsNow then
		lampsNow:free()
		lampsNow = nil
	end
end

local function townSpot(): (CFrame, number)
	local wide, up = Spots.Wide, 0.3
	local mid = Spots.Town
	local a = math.pi + math.sin(spotClock * 0.09) * 0.25
	local n = newest
	if n then
		wide, up = if n.X < 512 then 28 else 34, 0.24 -- low: under the string of lights
		-- from the side of the gate, turned towards the middle: more so the nearer it stands to the gate
		local off = math.acos(math.clamp((n.X - Spots.Nearest) / wide, 0.35, 0.97))
		off = math.max(off, math.min(0.36, math.abs(n.Z - mid.Z) * 0.02))
		a = math.pi + (if n.Z > mid.Z + 1 then off elseif n.Z < mid.Z - 1 then -off else 0)
		a += math.sin(spotClock * 0.09) * 0.12
		mid = v3(n.X, 6, n.Z)
	end
	local at = mid + v3(math.cos(a) * wide, wide * up + math.sin(spotClock * 0.13), math.sin(a) * wide)
	at = Spots.valley(v3(math.max(at.X, Spots.Nearest), at.Y, at.Z), 21)
	-- turned a little, so that the box has room beside it
	return cf(at) * ang(0, -0.25, 0) * CFrame.lookAt(at, mid).Rotation, 58
end

local function dark()
	local v = C.village
	local l = Lamps.new({ v.folder }, Spots.Gate)
	l.rang = function(n: number)
		C.sound("bulb", { pitch = 0.75 + n * 0.09, vol = 0.8 })
	end
	l:set(0)
	lampsNow = l
	lampsAt = 0
end

function Moments.arrive(what: string?, k: number, from: CFrame, scale: number, body: any, chime: () -> ())
	now = "arrive"
	clock = 0
	hero = 0
	heroFrom = v3(body.x, body.y, body.z)
	newest = if what then TownLook.place(what, k) else nil
	spotClock = 0
	dark()
	dim.x, dim.goal = math.max(dim.x, 0), 1
	C.sound("hinge")
	handsNow = from
	boxAt = math.huge
	if what then
		C.village:bring(what, k, from, scale, chime)
	end
	ride(Spots.Through, 1.9)
end
function Moments.late()
	now = "arrive"
	clock = 0
	hero = 0
	heroFrom = Spots.Gate
	newest = nil
	spotClock = 0
	dark()
	boxAt = math.huge
	ride(Spots.late(camera().CFrame.Position), 1.9)
end
local result: any = nil
-- the server has counted. The box comes when the town has had its moment
function Moments.result(r: any)
	result = r
end

function Moments.take(at: Vector3)
	taken = 0
	glowAt.Position = at
	glowLight.Brightness = 6
	sparks:Emit(34)
	C.sound("gasp")
end
-- the moment after taking: no other sign on top of it
function Moments.quiet(): boolean
	return taken < 1.6
end
function Moments.caught()
	paw.play()
end
function Moments.hurry()
	local r = rail
	if r and (now == "intro" or now == "arrive") then
		r:hurry()
	end
end
function Moments.busy(): boolean
	return now == "intro" and rail ~= nil and rail.long - rail.t > 0.5
end
function Moments.flap(): boolean
	local x = camera().CFrame.Position.X
	return rail ~= nil and x > 196 and x < 292
end
-- what should be sharp: something in front of the lens, and at the end of the ride up it goes over to yourself
function Moments.focus(you: Vector3): Vector3
	if not rail and now == "play" then
		return you
	end
	local ahead = (camera().CFrame * cf(0, 0, if now == "intro" then -20 else -30)).Position
	local r = rail
	return if r and now == "intro" then ahead:Lerp(you, soft(1 - (r.long - r.t) / 1.6)) else ahead
end
-- where you walk while the town looks on
function Moments.hero(): (Vector3?, number, number)
	if now ~= "arrive" and now ~= "over" then
		return nil, 0, 0
	end
	local n = newest or Spots.Meet
	local a = Spots.Gate + v3(6, 0, 0)
	local b = if newest then Spots.valley(n + v3(-9.5, 0, -5), 23) else n + v3(-3.5, 0, -1)
	local l0, l1 = (a - heroFrom).Magnitude, (b - a).Magnitude
	local d = math.clamp(hero, 0, l0 + l1)
	local p = if d < l0 then heroFrom:Lerp(a, d / math.max(l0, 0.01)) else a:Lerp(b, (d - l0) / math.max(l1, 0.01))
	local way = if d < l0 then a - heroFrom else b - a
	local left = l0 + l1 - d
	if left < 0.05 then
		way = v3(n.X - b.X, 0, n.Z - b.Z)
	end
	return v3(p.X, 0, p.Z), math.atan2(-way.X, -way.Z), if left < 0.05 then 0 else math.min(8.5, left * 3)
end
function Moments.over(): boolean
	return over
end

-- ------------------------------------------------------------ every frame
local function arriveStep(dt: number)
	clock += dt * (if rail then rail.rate else 1)
	local d = dt * (if rail then rail.rate else 1)
	if not rail or rail.long - rail.t < 5.4 then
		local _, _, v = Moments.hero()
		hero += v * d
	end
	-- seconds until the ride ends. The way in from the little door takes 5.4 of them, however long the way there was
	local left = if rail then rail.long - rail.t else 0
	if left < 5.2 and lampsAt < 1 then
		dim.goal = if left > 3.4 then 1 else 0
	end
	local l = lampsNow
	if l and left < 3.4 then
		lampsAt = math.min(1, lampsAt + d / 1.9)
		l:set(lampsAt)
		dim.goal = 0
		if lampsAt >= 1 then
			l:free()
			lampsNow = nil
			C.village:welcome(true, if newest then nil else Spots.Meet)
			C.sound("folk", { pitch = 1.2, vol = 1.2 })
		end
	end
	if C.village.flying and newest and not hoist then
		if left < 1.8 then
			local f = C.village.flying
			hoist = Hoist.new(C.root, C.village, f.model.Name, newest :: Vector3, C.sound)
		else
			-- still in your hands
			C.village.flying.t = 0
			C.village.flying.from = handsNow or C.village.flying.from
		end
	end
	local due = if newest then hoist ~= nil and hoist.done else left < 0.5
	if due and result and boxAt == math.huge then
		boxAt = spotClock
		over = true
		now = "over"
		local what = C.hud.shown(result)
		local m: Model? = nil
		if what then
			m = Things.make(what, nil :: any)
			endBox:fill(m, Things.tall[what])
		else
			endBox:fill(nil, 1)
		end
		endBox.model.Parent = C.root
		boxIn.x, boxIn.v, boxIn.goal = 0, 0, 1
		C.sound("paper", { pitch = 0.8 })
		C.hud.over(result)
		result = nil
	end
end

local function boxStep(dt: number)
	local x = boxIn:step(dt)
	if boxIn.goal == 0 and x < 0.01 then
		if endBox.model.Parent then
			endBox.model.Parent = nil
		end
		return
	end
	local cam = camera()
	local t = spotClock - boxAt
	-- the screen says where its middle is and how wide the label shall be, both as a share of the width
	local u, w, size = C.hud.boxAt()
	local view = cam.ViewportSize
	local tan = math.tan(math.rad(cam.FieldOfView / 2))
	local wide = Box.W / size
	local high = wide * view.Y / view.X
	local z = high / 2 / tan
	local open = soft((t - 0.75) / 0.9) * 0.64 -- half open, as a matchbox lies on a table
	if t > 0.75 and t - dt <= 0.75 then
		C.sound("slide")
	end
	local at = cam.CFrame
		* cf((u - 0.5) * wide - Box.W * 0.48 * open, (0.5 - w) * high - (1 - x) * high * 1.05, -z)
		* ang(-0.12 + (1 - x) * 0.7, -0.1, -0.03 + (1 - x) * 0.3 + math.sin(clock * 0.7) * 0.006)
	endBox.way, endBox.shown = 1, -0.19
	endBox:place(at, open, math.sin(spotClock * 0.6) * 0.45 + 0.25)
	endBox.light.Brightness = 1.6 * open
end

-- a bright pane that stands for the far end of the passage: right from outside, but not to fly through
local panes: { { part: BasePart, was: number } }? = nil
function veils(at: Vector3)
	local list = panes
	if not list then
		list = {}
		for _, o in C.home.folder:GetDescendants() do
			if
				o:IsA("BasePart")
				and o.Material == Enum.Material.Neon
				and o.Position.X > 452
				and o.Size.Magnitude > 2
			then
				table.insert(list :: any, { part = o, was = o.Transparency })
			end
		end
		panes = list
	end
	local k = math.clamp((at - Spots.Gate - v3(0, 1.5, 0)).Magnitude / 26 - 1.1, 0, 1)
	for _, p in list :: any do
		local want = 1 - (1 - p.was) * k
		if math.abs(p.part.Transparency - want) > 0.005 then
			p.part.Transparency = want
		end
	end
end

function Moments.step(dt: number, h: number, body: any, hands: CFrame?)
	local cam = camera()
	if now ~= "arrive" then
		clock += dt
	end
	spotClock += dt
	if now == "title" and not rail then
		titleStep()
	elseif now == "arrive" or now == "over" then
		handsNow = hands or handsNow
		if now == "arrive" then
			arriveStep(dt)
		end
		local spot, wide = townSpot()
		local r = rail
		if r then
			local at, fov = r:step(dt, spot, wide)
			cam.CFrame, cam.FieldOfView = at, fov
			if r.done then
				rail = nil
			end
		else
			cam.CFrame, cam.FieldOfView = spot, wide
		end
		late_ = dt * (if rail then (rail :: Rail.Rail).rate else 1)
	else
		-- in the evening: Eye has put the camera already, the rides end in it
		local back, wide = 0, 0
		if not rail then
			back, wide = swell.step(dt, h, v3(body.x, body.y, body.z), body.y < 0.7 and body.ground, false)
		end
		back *= math.clamp(Eye.near, 0, 1) ^ 6 -- not into the wall behind you
		-- a deep breath: away from it, a moment there, and back
		taken += dt
		breath.goal = if taken < 0.6 then 1.5 else 0
		local b = breath:step(dt)
		local eye, fov = cam.CFrame * cf(0, 0, back + b * h * 0.05), cam.FieldOfView + wide + b * 5
		local r = rail
		if r then
			local at, f = r:step(dt, eye, fov)
			cam.CFrame, cam.FieldOfView = at, f
			local x = at.Position.X
			if x < Spots.Gate.X - 22 then
				if pending then
					pending()
					pending = nil
				end
			end
			if titleBox.model.Parent and at:PointToObjectSpace(TITLE.Position).Z > 0.6 then
				titleBox.model.Parent = nil
				for _, p in match.parts do
					p.Parent = nil
				end
			end
			if r.done then
				rail = nil
				now = "play"
			end
		else
			cam.CFrame, cam.FieldOfView = eye, fov
		end
	end
	boxStep(dt)
	veils(cam.CFrame.Position)
	splinters.step(cam.CFrame.Position)
	paw.step(dt)
	if glowLight.Brightness > 0.01 then
		glowLight.Brightness *= math.exp(-1.3 * dt)
	end
	local k = dim:step(dt)
	mood.TintColor = Color3.new(1, 1, 1):Lerp(Color3.fromRGB(120, 108, 128), k)
	mood.Brightness = -0.05 * k
	-- place and speed, for whoever takes over next
	if hasLast and dt > 0 then
		speed = speed:Lerp((cam.CFrame.Position - lastAt) / dt, 0.5)
	end
	lastAt, hasLast = cam.CFrame.Position, true
	cam.Focus = cf((cam.CFrame * cf(0, 0, -10)).Position)
end
-- after the town has moved: what hangs on the threads is moved by us
function Moments.after()
	if hoist and handsNow and late_ > 0 then
		hoist.step(late_, handsNow :: CFrame)
	end
	late_ = 0
end
-- true while the camera flies
function Moments.flies(): boolean
	return rail ~= nil
end
function Moments.where(): string
	return now
end

return Moments
