--!strict
--[[ Every way from one state of the game to the next: camera, front of the house, light, sound and boards on one clock.
Nothing cuts and nothing fades to black. Any key makes a way go faster (it is still the same way).

  Moments.start(world)                     builds front, board, small frame; shows the foggy window
  Moments.title(profile, play)             wipes the window, or comes back from the end
  Moments.enter(d, apply, done)            into your room. apply() is called while the front is shut
  Moments.out(d, from) / back(d)     out of the house in fright, and in again. from = { cell, x, z }
  Moments.over(world, d, again)            the end: both seasons, both families, the double picture
  Moments.leave(next, shut)                away from the end: the front closes, the seasons change sides
  Moments.step(dt)   Moments.busy()  you cannot walk   Moments.skip() ]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local House = require(ReplicatedStorage.Shared.Sim.House)
local Board = require(script.Board)
local Cam = require(script.Cam)
local Drift = require(script.Drift)
local Eyes = require(script.Eyes)
local Frame = require(script.Frame)
local Front = require(script.Front)
local Pane = require(script.Pane)
local Sky = require(script.Sky)

local client = script.Parent
local Folk = require(client.Look.Folk)
local Hud = require(client.Hud)
local Key = require(client.Ui.Key)
local Painted = require(client.Ui.Painted)
local Season = require(client.Look.Season)
local Sign = require(client.Ui.Sign)
local Sound = require(client.Sound)
local Sfx = require(client.Kit.Sfx)
local Spring = require(client.Ui.Spring)
local Stage = require(client.Stage)
local Ui = require(client.Ui)
local Walk = require(client.Walk)
local Watch = require(client.Watch)
local World = require(client.Look.World)

local Moments = {}
local pi = math.pi
local V = Vector3.new

local function ease(t: number): number
	t = math.clamp(t, 0, 1)
	return t * t * (3 - 2 * t)
end
-- 0 before a, 1 after b
local function span(t: number, a: number, b: number): number
	return ease((t - a) / (b - a))
end

-- ---------------------------------------------------------------- one clock for each way
type Moment = {
	name: string,
	t: number,
	events: { { any } }, -- { time, function }
	update: ((number, number) -> ())?,
	long: number,
	done: (() -> ())?,
	blind: boolean, -- you cannot walk or look
	quick: boolean, -- a key makes it faster
}
local now: Moment? = nil
local function run(name: string, long: number, o: any): Moment
	local m: Moment = {
		name = name,
		t = 0,
		events = o.events or {},
		update = o.update,
		long = long,
		done = o.done,
		blind = o.blind ~= false,
		quick = o.quick ~= false,
	}
	table.sort(m.events, function(a: { any }, b: { any }): boolean
		return a[1] < b[1]
	end)
	now = m
	Watch.beat("way", name)
	return m
end
function Moments.busy(): boolean
	local m = now
	return m ~= nil and m.blind
end
-- somebody is being flown somewhere, and a key makes it faster
function Moments.way(): boolean
	local m = now
	return m ~= nil and m.quick and m.long < 99
end
function Moments.fright(lights: { PointLight })
	Cam.hold(0.1)
	Eyes.duck(lights)
	Hud.duck()
end
function Moments.skip()
	local m = now
	if m and m.quick then
		Cam.want = 5
	end
end

local world: World.World
local front: Front.Front
local board: { show: (boolean) -> (), fold: (number) -> () }
local sky: Sky.Sky
local small: Frame.Frame
local gui = Ui.screen("End", 20)
local plank = Sign.new(gui, "sign", 118)
local key: Key.Key
local pressed: () -> () = function() end
function Moments.press()
	key:turn()
end

-- both seasons at once; w = how much of the other one is there
local function both(family: number, w: number)
	world:merge(family, w)
	Season.merge(family, w)
	sky:show(w, family)
end

local TITLE = { at = V(43, 11, -84), yaw = pi, pitch = 0.105, fov = 38 }
local HOME = { at = V(43, 20.5, -100), yaw = pi, pitch = -0.045, fov = 40 }
local SMALL: CFrame -- the foot of the small frame on the piano
local BIG = CFrame.new(Stage.Centre + V(0, Frame.Low, -1))

local function at(v: Vector3): Vector3
	return World.Origin + v
end
local function toward(from: Vector3, to: Vector3): (number, number)
	local d = to - from
	return math.atan2(-d.X, -d.Z), math.atan2(d.Y, math.sqrt(d.X * d.X + d.Z * d.Z))
end

-- how far from the frame the camera stands so that all of it fits on the screen above the key
local function rest(): Vector3
	local vp = workspace.CurrentCamera.ViewportSize
	local half = math.tan(math.rad(17))
	local below = 150 * Ui.scale(gui) / math.max(vp.Y, 1) -- the part of the screen the key needs
	local wide = (Frame.Wide + 1) / (vp.X / math.max(vp.Y, 1))
	local tall = math.max(wide, (Frame.Tall + 0.6) / (1 - below))
	return V(0, tall * (0.5 - below), -tall / 2 / half)
end
local INTO = V(0, Frame.Tall / 2 + 0.2, -19) -- so close that there is only gold and glass

function Moments.start(w: World.World)
	world = w
	Painted.want({
		"beam",
		"board",
		"plank",
		"lock",
		"bow",
		"label",
		"glow",
		"house",
		"pane",
		"chip",
		"candle",
		"flame",
		"tag",
		"cap",
		"dab",
		"brush",
		"lamp",
		"veil",
		"rope",
		"sign",
		"cog",
		"sky",
	}, true)
	Pane.start()
	front = Front.new(world)
	board = Board.new()
	board.show(true)
	sky = Sky.new()
	SMALL = CFrame.new(at(V(84.75, 5.36, 9))) * CFrame.Angles(0, pi / 2, 0)
	small = Frame.new(world.folder, SMALL, Frame.Scale)
	key = Key.new(gui, "Play", UDim2.new(0.5, 0, 1, -92), function()
		pressed()
	end)
	Cam.base = function()
		return Walk.cf, Walk.fov
	end
	Cam.put({ t = 0, at = at(TITLE.at + V(0, 1.2, -13)), yaw = TITLE.yaw, pitch = TITLE.pitch, fov = TITLE.fov })
end

-- ---------------------------------------------------------------- the title
local info = Ui.picture(gui, "label", { Position = UDim2.new(0.5, 0, 1, 60) }, 1.06)
local infoText = Ui.text(
	info,
	"",
	26,
	{ TextColor3 = Color3.fromRGB(58, 32, 20), FontFace = Ui.Small, Position = UDim2.new(0.5, 0, 0.5, -2) }
);
(infoText:FindFirstChildOfClass("UIStroke") :: UIStroke).Transparency = 0.8
local function tell(text: string?)
	infoText.Text = text or infoText.Text
	Ui.tween(
		info,
		if text then 0.3 else 0.17,
		{ Position = UDim2.new(0.5, 0, 1, if text then -30 else 60) },
		if text then Enum.EasingStyle.Back else nil
	)
	key.at = UDim2.new(0.5, 0, 1, if text then -128 else -92)
end

local first = true
local inside = false -- you are in your room, nobody sees the front
local stands = "title" -- where the camera waits: title, or shut = before the closed front
function Moments.title(profile: any, play: () -> ())
	stands = "title"
	pressed = play
	key.word.Text = "Play"
	key.button.Name = "Play"
	board.show(true)
	both(1, 1)
	Sound.music("title", 2)
	Sound.place("title", 1)
	Eyes.show(true)
	local function arrive(time: number)
		Cam.way({
			{ t = time, at = at(TITLE.at), yaw = TITLE.yaw, pitch = TITLE.pitch, fov = TITLE.fov },
		}, 2.2)
		run("title", time, {
			blind = true,
			events = {
				{
					time * 0.5,
					function()
						key:show()
						if profile.rounds > 0 then
							tell("Level " .. profile.level .. "    Best " .. profile.best)
						end
						Watch.beat("title ready")
					end,
				},
			},
		})
	end
	if first then
		first = false
		task.spawn(function()
			local t = os.clock()
			while not Painted.ready({ "sign", "cog", "sky" }) and os.clock() - t < 30 do
				task.wait()
			end
			Painted.slow()
			Painted.want({
				"sky1",
				"panel",
				"rail",
				"stud",
				"frame",
				"plate",
				"wall",
				"top",
				"tag2",
				"sky2",
				"smoke",
				"disc",
				"leaf",
			})
			Watch.beat("painted", os.clock() - t)
			Pane.wipe(function()
				arrive(1.7)
			end)
		end)
	else
		arrive(1.6)
	end
end

-- ---------------------------------------------------------------- into your room
function Moments.enter(d: any, apply: () -> (), done: () -> ())
	key:hide()
	tell(nil)
	plank:gone()
	local s = d.start
	local eye = at(V(s.x, House.floor(s.cell, s.x) + Config.Eye, s.z))
	local yaw = s.yaw
	local from = d.family
	local titled = stands == "title"
	stands = "in"
	local wait = if titled then 0.5 else 0.05 -- the seasons go back to where they belong while the front is shut
	local y = eye.Y - World.Origin.Y
	Cam.way({
		{
			t = wait + 0.95,
			at = at(V(43 + (s.x - 43) * 0.45, 10 + (y - 10) * 0.5, -38)),
			yaw = pi,
			pitch = 0.03,
			fov = 47,
		},
		{ t = wait + 1.75, at = at(V(s.x, y + 0.1, -4)), yaw = pi, pitch = -0.03, fov = 63 },
		{ t = wait + 2.6, at = eye, yaw = yaw, pitch = -0.04, fov = 74 },
	})
	local applied = false
	run("enter", wait + 2.6, {
		events = {
			{
				0,
				function()
					Sound.play("swing")
				end,
			},
			{
				wait,
				function()
					applied = true
					apply()
				end,
			},
			{
				wait + 1.9,
				function()
					Hud.show(true, d.family)
					Eyes.show(true)
				end,
			},
			{
				wait + 2.3,
				function()
					board.show(false)
					board.fold(0)
				end,
			},
			{
				0.52,
				function()
					if titled then
						Sound.play("heap")
					end
				end,
			},
		},
		update = function(t: number)
			if titled and not applied then
				local w = 1 - span(t, 0, wait)
				both(from, w)
			end
			if titled then -- the board folds down flat, or the front would swing into it
				local a = math.min(1, t / 0.6) ^ 2.4
				if t > 0.6 then
					a -= 0.05 * math.abs(math.sin((t - 0.6) * 11)) * math.exp(-(t - 0.6) * 5)
				end
				board.fold(a)
			end
			front:open(span(t, wait + 0.02, wait + 1.25))
		end,
		done = function()
			Cam.home(0.35)
			inside = true
			-- and it closes behind you
			run("shut", 0.9, {
				blind = false,
				quick = false,
				events = {
					{
						0.78,
						function()
							Sound.play("clap", 0.6)
						end,
					},
				},
				update = function(t: number)
					front:open(1 - span(t, 0, 0.85))
				end,
			})
			done()
		end,
	})
end

-- ---------------------------------------------------------------- out of the house and back
type Place = { cell: string, x: number, z: number }
local heap: Drift.Drift? = nil
local heapT = 0

local function route(a: Place, b: Place): { Vector3 }
	local list = { V(a.x, House.floor(a.cell, a.x), a.z) }
	local ok, path = pcall(House.path, a.cell, a.x, a.z, b.cell, b.x, b.z)
	for _, p in if ok then path else {} do
		local q = V(p.x, House.floor(p.cell, p.x), p.z)
		if (q - list[#list]).Magnitude > 1.5 then
			table.insert(list, q)
		end
	end
	local last = V(b.x, House.floor(b.cell, b.x), b.z)
	if (last - list[#list]).Magnitude < 1.5 and #list > 1 then
		list[#list] = last
	else
		table.insert(list, last)
	end
	return list
end

function Moments.out(d: any, from: Place)
	local list = route(from, { cell = "porch", x = d.x, z = d.z })
	local long = 0
	for i = 2, #list do
		long += (list[i] - list[i - 1]).Magnitude
	end
	local time = math.clamp(0.5 + long / 46, 0.9, 2.5)
	local pace = time / math.max(long, 1)
	local keys: { Cam.Key } = {}
	local t = 0
	for i = 2, #list do
		local step = list[i] - list[i - 1]
		t += math.max(0.05, step.Magnitude * pace)
		local yaw = toward(list[i - 1], list[math.min(i + 1, #list)])
		table.insert(keys, {
			t = t,
			at = at(list[i] + V(0, Config.Eye, 0)),
			yaw = yaw,
			pitch = -0.05,
			fov = 84,
		})
	end
	-- a jump off the porch, into the leaves, and turn round: there stands the house
	local porch = t
	local land = V(d.x, 0, d.z) + Walk.Garden
	t += 0.62
	local arrive = t
	table.insert(
		keys,
		{ t = t - 0.3, at = at(V(d.x, Config.Eye + 0.7, (d.z + land.Z) / 2)), yaw = 1.1, pitch = -0.2, fov = 80 }
	)
	table.insert(keys, { t = t, at = at(land + V(0, Config.Eye - 0.5, 0)), yaw = 2.3, pitch = -0.4, fov = 76 })
	table.insert(keys, { t = t + 0.85, at = at(land + V(0, Config.Eye, 0)), yaw = pi, pitch = 0.2, fov = 74 })
	Cam.way(keys)
	Eyes.show(true)
	inside = false
	run("out", t + 0.85, {
		quick = false,
		events = {
			{
				porch - 0.35,
				function()
					Sound.play("run")
				end,
			},
			{
				arrive,
				function()
					Sound.play("heap")
					if heap then
						heap:destroy()
					end
					heap = Drift.heap(at(land + V(0, -1.45, 0)), Watch.family)
					heapT = 0
				end,
			},
			{
				arrive + 0.75,
				function()
					Sound.play("clap", 0.7)
				end,
			},
		},
		update = function(u: number)
			front:door(span(u, porch - 0.5, porch - 0.15) * (1 - span(u, arrive + 0.4, arrive + 0.8)))
		end,
		done = function()
			Cam.home(0.3)
		end,
	})
end

function Moments.back(d: any)
	Sound.play("open")
	local door = at(V(43, Config.Eye - 0.6, -0.6))
	local goal = at(V(d.x, House.floor(d.cell, d.x) + Config.Eye, d.z))
	local straight = d.cell == "hall"
	local yaw, pitch = toward(door, V(goal.X, door.Y, goal.Z))
	Cam.way({
		{ t = 0.6, at = door, yaw = if straight then yaw else pi, pitch = pitch, fov = 76 },
		{ t = 1.05, at = goal, yaw = d.yaw, pitch = 0, fov = 74 },
	})
	local free = false
	run("back", 1.4, {
		quick = false,
		update = function(t: number)
			front:door(span(t, 0, 0.3) * (1 - span(t, 0.95, 1.3)))
			if t > 0.62 and not free then
				free, inside = true, true
				(now :: Moment).blind = false
				Cam.home(0.45)
			end
		end,
		events = {
			{
				1.15,
				function()
					Sound.play("clap", 0.5)
				end,
			},
		},
	})
	local h = heap
	heap = nil
	if h then
		task.delay(3, function()
			h:destroy()
		end)
	end
end

-- ---------------------------------------------------------------- the end
type Name = { chip: ImageLabel, pop: Spring.Spring }
type Shown = {
	person: Folk.Person,
	at: Vector3,
	yaw: number,
	face: number,
	family: number,
	tag: Name?,
	alpha: number,
	when: number,
}
local NEW = { music = "New in the hall: a music box", jack = "New in the nursery: a jack-in-the-box" }
local people: Folder? = nil
local all: { Shown } = {}
local tags: { GuiObject } = {}
local stage: Stage.Stage? = nil
local candles: ((number, number) -> ())? = nil -- the light round the big frame
local pour: Drift.Drift? = nil
local inFrame = false

local function clean()
	if people then
		people:Destroy()
		people = nil
	end
	all = {}
	for _, g in tags do
		g:Destroy()
	end
	table.clear(tags)
	if stage then
		stage:destroy()
		stage = nil
	end
	candles = nil
	small:move(SMALL, Frame.Scale)
	small:glass(0)
	if pour then
		pour:destroy()
		pour = nil
	end
	inFrame = false
end

local function gather(data: any)
	local folder = Instance.new("Folder")
	folder.Name = "Everybody"
	folder.Parent = workspace
	people = folder
	local mine = data.people[data.you].family
	for i, p in data.people do
		local person = Folk.new(p.name, p.family, folder)
		person:light(false)
		-- those who had run out stand on the porch
		local place = world:at(if p.out then 37 + (i % 4) * 4 else p.x, if p.out then -8 else p.z, p.y)
		for _ = 1, 3 do -- nobody stands in somebody else
			for _, q in all do
				if (q.at - place).Magnitude < 2.6 then
					place += V(if p.x > 43 then -2.7 else 2.7, 0, 0)
				end
			end
		end
		local face, best = p.yaw, math.huge
		for _, q in data.people do
			if q.family ~= p.family then
				local d = (q.x - p.x) ^ 2 + (q.z - p.z) ^ 2 + (q.y - p.y) ^ 2 * 9
				if d < best then
					best, face = d, math.atan2(-(q.x - p.x), -(q.z - p.z))
				end
			end
		end
		-- only people have a name here, not the relatives the game plays. Nothing says more than who lifts a hand
		local tag: Name? = nil
		if not p.bot or p.id == data.you then
			local chip = Ui.picture(gui, "chip", { Name = "Name", Visible = false }, 0.86)
			Ui.text(chip, if p.id == data.you then "You" else p.name, 44, {
				AutomaticSize = Enum.AutomaticSize.None,
				Size = UDim2.fromScale(0.76, 0.62),
				Position = UDim2.fromScale(0.5, 0.5),
				TextScaled = true,
				TextColor3 = Ui.side(p.family),
				FontFace = Ui.Font,
			})
			local size = Ui.make("UIScale", { Scale = 0 }, chip)
			tag = {
				chip = chip,
				pop = Spring.new(0, function(v)
					size.Scale = math.max(0, v)
					chip.Visible = v > 0.01
				end),
			}
			table.insert(tags, chip)
		end
		if p.family ~= mine or p.id == data.you then
			person:fade(0)
		end
		person:place(place, p.yaw, 0, 0.01)
		table.insert(all, {
			person = person,
			at = place,
			yaw = p.yaw,
			face = face,
			family = p.family,
			tag = tag,
			alpha = if p.family == mine then 1 else 0,
			-- the wave comes from their side. You yourself are there when the camera has left your head
			when = if p.id == data.you
				then 1.75
				else 2.9 + math.clamp(if p.family == 1 then p.x / 86 else 1 - p.x / 86, 0, 1) * 1.7,
		})
	end
end

local function plates(data: any): (string, string, string, string)
	local scare = data.clip.scare
	local by, victim = data.people[scare.by], data.people[scare.victim]
	local function name(p: any): string
		return if p.id == data.you then "You" else p.name
	end
	local after = data.after
	local line = ""
	if by.id == data.you then
		if after.record then
			line = "New best!" .. (if after.mark then "   Next " .. after.mark else "")
		else
			line = "Best " .. data.profile.best .. (if after.mark then "   Next " .. after.mark else "")
		end
	elseif data.profile.best > 0 then
		line = "Your best " .. data.profile.best
	end
	return name(by) .. " did this", name(victim) .. " saw this", tostring(scare.strength), line
end

function Moments.over(data: any, again: () -> ())
	clean()
	inside = false
	plank:gone()
	local mine = data.people[data.you].family
	pressed = again
	key.word.Text = "Again"
	key.button.Name = "Again"
	tell(nil)
	key.at = UDim2.new(0.5, 0, 1, -78)
	Hud.show(false)
	Eyes.show(false)
	Eyes.dark(false)
	Sound.play("over")
	Sound.music("end", 3)
	gather(data)
	board.show(false)
	local eye = Walk.eye - World.Origin
	local go = 7.5
	-- where the two seasons meet: you, and the nearest of the others
	local you = data.people[data.you]
	local other, best = you, math.huge
	for _, q in data.people do
		local d = (q.x - you.x) ^ 2 + (q.z - you.z) ^ 2 + (q.y - you.y) ^ 2 * 9
		if q.family ~= you.family and d < best then
			best, other = d, q
		end
	end
	local spot = V((you.x + other.x) / 2, (you.y + other.y) / 2 + 3.4, 5)
	local wide = math.clamp(math.abs(you.x - other.x) * 0.9 + math.abs(you.y - other.y) * 1.6, 0, 60)
	local near = V(spot.X * 0.8 + 43 * 0.2, spot.Y + 3.5, -34 - wide)
	local nearYaw, nearPitch = toward(near, spot)
	local close = SMALL * (INTO * Frame.Scale)
	local mid = at(V(75, 8, 5.5))
	local y1 = toward(at(V(66, 9, -22)), SMALL.Position)
	local y2 = toward(mid, SMALL.Position)
	local keys: { Cam.Key } = {
		{ t = 0.95, at = at(eye), yaw = Walk.yaw, pitch = 0, fov = 72 },
		{
			t = 2,
			at = at(V(eye.X + (43 - eye.X) * 0.15, eye.Y + 0.4, math.min(-6, eye.Z - 8))),
			yaw = pi,
			pitch = -0.02,
			fov = 64,
		},
		{ t = 3, at = at(V(eye.X + (43 - eye.X) * 0.7, 16, -56)), yaw = pi, pitch = -0.035, fov = 48 },
		{ t = 4.2, at = at(HOME.at), yaw = pi, pitch = HOME.pitch, fov = HOME.fov },
		{ t = 4.9, at = at(HOME.at + V(0, -0.2, 2)), yaw = pi, pitch = HOME.pitch, fov = HOME.fov },
		{ t = 6.4, at = at(near), yaw = nearYaw % (2 * pi), pitch = nearPitch, fov = 36 },
		{ t = go, at = at(near + V(0.2, 0, 1.2)), yaw = nearYaw % (2 * pi), pitch = nearPitch, fov = 36 },
	}
	if data.clip then
		table.insert(keys, { t = go + 1.15, at = at(V(66, 9, -22)), yaw = y1, pitch = -0.04, fov = 42 })
		table.insert(keys, { t = go + 1.75, at = mid, yaw = y2, pitch = -0.1, fov = 38 })
		table.insert(keys, { t = go + 2.5, at = close, yaw = pi * 1.5, pitch = 0, fov = 34 })
	end
	Cam.way(keys, 1.4)

	-- lamps in the order in which you would hear them
	local lamps: { any } = {}
	for _, p in world.props do
		if (p.kind == "lamp" or p.kind == "fire") and p.model.Parent then
			table.insert(lamps, p)
		end
	end
	table.sort(lamps, function(a: any, b: any): boolean
		return (a.middle() - Walk.eye).Magnitude < (b.middle() - Walk.eye).Magnitude
	end)
	local events: { { any } } = {}
	for i, p in lamps do
		table.insert(events, {
			0.25 + i * 0.12,
			function()
				p.set(true)
				world:wake(p.id)
				Sound.at("light", p.middle(), 0.6)
			end,
		})
	end
	local function on(t: number, f: () -> ())
		table.insert(events, { t, f })
	end
	on(0.75, function()
		Sound.play("swing")
	end)
	on(2.5, function()
		pour = Drift.pour()
		Sound.play("pour")
	end)
	on(3.3, function()
		local us, them = data.a, data.b
		if mine == 2 then
			us, them = data.b, data.a
		end
		local after = data.after
		local function hue(n: number, family: number): string
			return string.format('<font size="50" color="#%s"><b>%d</b></font>', Ui.side(family):ToHex(), n)
		end
		local more: string = hue(us, mine) .. "  :  " .. hue(them, 3 - mine)
		if after.unlocked then
			more = (NEW :: any)[after.unlocked] or more
		elseif after.up ~= 0 then
			more ..= "      Next: level " .. after.level
		end
		plank:say(
			if data.winner == 0
				then "Nobody won"
				elseif data.winner == mine then "You keep the house"
				else "They keep the house",
			more
		)
	end)
	on(3.9, function()
		key:show()
		Watch.beat("again ready")
	end)
	on(5.3, function() -- they see each other. For a moment you hear nothing
		Sfx.duck(0.92, 1.4)
	end)
	on(6, function()
		Sound.play("look")
	end)
	local ready = false
	if data.clip then
		on(6.9, function()
			data.clip.names = {}
			for i, p in data.people do
				data.clip.names[i] = p.name
			end
			local ok, made = pcall(function(): Stage.Stage
				local s = Stage.new(data.clip)
				s:step(0)
				return s
			end)
			if ok then
				stage = made
				ready = true
				candles = Frame.wall(made.folder, BIG)
				small:words(plates(data))
			else
				warn("[The Other Family] stage: " .. tostring(made))
			end
		end)
		on(go - 0.1, function()
			plank:gone()
		end)
	end
	local pourT = 0
	local waving = 0
	run("over", if data.clip then go + 2.5 else go, {
		events = events,
		update = function(t: number, dt: number)
			front:open(span(t, 0.9, 2.3))
			local w = span(t, 2.6, 5)
			both(mine, w)
			if pour and pourT < 7 then
				pourT += dt
				pour:step(pourT)
			end
			waving = span(t, 6.15, 6.55)
			for i, s in all do
				local alpha = if s.family == mine and i ~= data.you then 1 else span(t, s.when, s.when + 0.6)
				if alpha ~= s.alpha then
					s.alpha = alpha
					s.person:fade(alpha)
				end
				local tag = s.tag
				if tag then
					-- the name hangs over the head
					local v = workspace.CurrentCamera:WorldToViewportPoint(s.at + V(0, 6.9, 0))
					tag.chip.Position = UDim2.fromOffset(v.X / Ui.scale(gui), v.Y / Ui.scale(gui))
					local want = if t > 6 and t < go + 0.1 and v.Z > 0 then 1 else 0
					if tag.pop.goal ~= want then
						tag.pop:to(want, if want > 0 then 0.26 else 0.15, if want > 0 then 0.14 else 0)
					end
				end
				local look = span(t, 4.7 + (i % 3) * 0.12, 5.3 + (i % 3) * 0.12)
				local turn = (s.face - s.yaw + pi) % (2 * pi) - pi
				-- somebody lifts a hand: you, and whoever stands nearest to you
				if i == data.you or data.people[i] == other then
					(s.person :: any).reach = 0.12 + 1.75 * waving + math.sin(t * 7) * 0.12 * waving
				end
				s.person:place(s.at, s.yaw + turn * look, 0, dt)
			end
		end,
		done = function()
			if ready then
				Moments.picture(data)
			end
		end,
	})
end

-- through the glass of the small frame and out of the big one
function Moments.picture(_: any)
	local fast = Cam.want
	Cam.shift(SMALL, BIG, 1 / Frame.Scale)
	small:move(BIG, 1)
	inFrame = true
	Cam.way({ { t = 1.5, at = BIG * rest(), yaw = pi, pitch = 0, fov = 34 } }, 0)
	Cam.rate, Cam.want = fast, fast
	Watch.beat("stage")
	local over = false
	run("picture", 1.5, {
		update = function(t: number)
			small:glass(span(t, 0.05, 0.8))
			if candles then
				candles(t, span(t, 0.1, 1))
			end
		end,
		done = function()
			run("still", math.huge, {
				quick = false,
				update = function(t: number)
					if candles then
						candles(t, 1)
					end
				end,
			})
		end,
	})
	Moments.film = function(dt: number)
		local s = stage
		local m = now
		if s and m and not over and (m.name == "still" or m.t > 0.45) then
			if s:step(dt) then
				over = true
				Watch.beat("stage over")
			end
		end
	end
end
Moments.film = function(_: number) end

-- ---------------------------------------------------------------- away from the end
-- next = the family of the next round. shut() is called when the front has just closed
function Moments.leave(nextFamily: number, shut: () -> ())
	plank:gone()
	key:hide()
	Sound.music("title", 1.5)
	local t0 = 0
	local function away()
		local keys: { Cam.Key } = {}
		if t0 > 0 then
			keys = {
				{
					t = 0.5,
					at = at(V(74, 8.5, 2)),
					yaw = toward(at(V(74, 8.5, 2)), SMALL.Position),
					pitch = -0.08,
					fov = 40,
				},
				{ t = 0.95, at = at(V(60, 13, -34)), yaw = pi + 0.2, pitch = -0.02, fov = 42 },
			}
		end
		local base = if t0 > 0 then 0.95 else 0
		table.insert(keys, { t = base + 0.75, at = at(V(43, 14, -80)), yaw = pi, pitch = 0.04, fov = 40 })
		Cam.way(keys)
		run("leave", base + 0.75, {
			events = {
				{
					base,
					function()
						Sound.play("swing", 0.7)
					end,
				},
				{
					base + 0.66,
					function()
						Sound.play("clap")
					end,
				},
			},
			update = function(t: number, dt: number)
				front:open(1 - span(t, base - 0.1, base + 0.7))
				local w = 1 - span(t, base, base + 0.72)
				both(nextFamily, w)
				for _, s in all do
					s.person:place(s.at, s.face, 0, dt)
				end
			end,
			done = function()
				clean()
				board.show(false)
				stands = "shut"
				shut()
			end,
		})
	end
	if inFrame then
		t0 = 1
		Cam.way({ { t = 0.55, at = BIG * INTO, yaw = pi, pitch = 0, fov = 34 } })
		run("glass", 0.55, {
			update = function(t: number)
				small:glass(1 - span(t, 0.12, 0.5))
				if candles then
					candles(t, 1 - span(t, 0, 0.45))
				end
			end,
			done = function()
				Cam.shift(BIG, SMALL, Frame.Scale)
				small:move(SMALL, Frame.Scale)
				Moments.film = function(_: number) end
				away()
			end,
		})
	else
		away()
	end
end

function Moments.waiting()
	plank:say("Waiting for the others")
end

-- ---------------------------------------------------------------- every frame, after Walk
local FRONT = { enter = true, over = true, picture = true, still = true, glass = true, leave = true, shut = true }
function Moments.step(real: number)
	-- after a hitch the way goes on from where it was; it does not leap to where it would be
	local dt = math.min(real, 0.1) * Watch.slow
	local m = now
	if m then
		local d = dt * Cam.rate
		m.t += d
		while m.events[1] and m.events[1][1] <= m.t do
			local e = table.remove(m.events, 1) :: { any }
			e[2]()
			if now ~= m then
				break
			end
		end
		if now == m then
			if m.update then
				m.update(math.min(m.t, m.long), d)
			end
			if m.t >= m.long then
				now = nil
				if m.done then
					m.done()
				end
			end
		end
	end
	-- whatever interrupts a way: the front of the house always ends up shut
	local name = if now then (now :: Moment).name else ""
	front:lamps(name ~= "" and name ~= "shut" or not inside, dt)
	sky:up(front.glow)
	if front.amount > 0 and not FRONT[name] then
		front:open(math.max(0, front.amount - dt * 1.4))
	end
	if front.doors > 0 and name ~= "out" and name ~= "back" then
		front:door(math.max(0, front.doors - dt * 2.5))
	end
	Moments.film(dt)
	if heap then
		heapT += dt
		if heapT < 5 then
			heap:step(heapT)
		end
	end
	Cam.step(dt)
end
Moments.Cam, Moments.Eyes = Cam, Eyes

return Moments
