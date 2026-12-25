-- The camera rig of the trailer. It replaces Main: no server, no input, only the game's own drawing (World) and a clock that
-- moves 1/60 s for every picture that has been filmed. build.py makes all of the game's client read this clock.
local Players, RunService, Lighting =
	game:GetService("Players"), game:GetService("RunService"), game:GetService("Lighting")
local StarterGui, UIS = game:GetService("StarterGui"), game:GetService("UserInputService")
local RS = game:GetService("ReplicatedStorage")
local Rig = { t = 0, film = false, hold = 2, slow = 8, cues = {} }
local v3, cf, ang = Vector3.new, CFrame.new, CFrame.Angles

-- ---------------------------------------------------------------- the clock
local later = {}
_G.clock = function()
	return if Rig.film then Rig.t else os.clock()
end
_G.delay = function(s, f, ...)
	if Rig.film then
		table.insert(later, { Rig.t + s, f, ... })
	else
		task.delay(s, f, ...)
	end
end
_G.tween = function(s, ...)
	return TweenInfo.new((s or 1) * (if Rig.film then Rig.slow else 1), ...)
end
_G.wait = function(s)
	if not Rig.film or not s then
		return task.wait(s)
	end
	local t = Rig.t + s
	while Rig.t < t do
		task.wait()
	end
	return s
end

local client = script.Parent
local World = require(client.World)
local Light = require(client.Night)
local Figure, Person, Behind, Dance =
	require(client.Figure), require(client.Person), require(client.Behind), require(client.Dance)
local Night, Lies, Tricks = require(RS.Shared.Sim.Night), require(RS.Shared.Sim.Lies), require(RS.Shared.Sim.Tricks)
Rig.World, Rig.Figure, Rig.Person, Rig.Behind, Rig.Dance, Rig.Tricks = World, Figure, Person, Behind, Dance, Tricks

local me = Players.LocalPlayer
Rig.id = me.UserId
local cam = workspace.CurrentCamera
Rig.cam = cam

-- ---------------------------------------------------------------- one picture
local Capture = game:GetService("CaptureService")
local function picture() -- takes it, and says its number once it is taken
	local id
	Capture:CaptureScreenshot(function(c)
		id = c
	end)
	local t = os.clock()
	while not id and os.clock() - t < 10 do
		RunService.PreRender:Wait()
	end
	return id, tonumber((tostring(id):match("(%d+)$")))
end

-- the strip above the picture, with its number
local gui = Instance.new("ScreenGui")
gui.IgnoreGuiInset, gui.DisplayOrder, gui.ResetOnSpawn = true, 1e6, false
local bar = Instance.new("Frame")
bar.Size, bar.BackgroundColor3, bar.BorderSizePixel = UDim2.new(1, 0, 0, 58), Color3.new(), 0
bar.Parent = gui
local cells = {}
for i = 0, 15 do
	local c = Instance.new("Frame")
	c.Size, c.Position, c.BorderSizePixel = UDim2.fromOffset(24, 58), UDim2.new(1, -24 * 16 + 24 * i, 0, 0), 0
	c.BackgroundColor3 = Color3.new()
	c.Parent, cells[i] = bar, c
end
gui.Parent = me:WaitForChild("PlayerGui", 20)
local function mark(k)
	local n = k * 16 + bit32.band(bit32.bxor(k, bit32.rshift(k, 4), bit32.rshift(k, 8), 5), 15)
	for i = 0, 15 do
		cells[i].BackgroundColor3 = if bit32.extract(n, 15 - i) == 1 then Color3.new(1, 1, 1) else Color3.new()
	end
end

-- ---------------------------------------------------------------- the stage
local function flow(d)
	if d:IsA("ParticleEmitter") or d:IsA("Fire") or d:IsA("Smoke") then
		d.TimeScale = if Rig.film then 1 / Rig.slow else 1
	end
end
workspace.DescendantAdded:Connect(flow)
local root
function Rig.ready()
	for _ = 1, 20 do
		if pcall(StarterGui.SetCore, StarterGui, "TopbarEnabled", false) then
			break
		end
		task.wait(0.2)
	end
	pcall(StarterGui.SetCoreGuiEnabled, StarterGui, Enum.CoreGuiType.All, false)
	UIS.MouseIconEnabled = false
	local c = me.Character or me.CharacterAdded:Wait()
	root = c:WaitForChild("HumanoidRootPart", 20)
	if not me:HasAppearanceLoaded() then
		me.CharacterAppearanceLoaded:Wait()
	end
	root.Anchored = true
	Light.load()
	Light.title()
	World.load()
	while not World.loaded do
		task.wait()
	end
	-- copies are made of it, so it stays as it is, but nobody sees it
	RunService:BindToRenderStep("NoBody", Enum.RenderPriority.Last.Value, function()
		for _, p in c:GetDescendants() do
			if p:IsA("BasePart") or p:IsA("Decal") then
				(p :: any).LocalTransparencyModifier = 1
			end
			if p:IsA("BasePart") then
				p.CastShadow = false
			end
		end
	end)
end
function Rig.night(n, o)
	Rig.film = false
	if Rig.w then
		Rig.w:destroy()
		Rig.w = nil
		task.wait(0.3)
	end
	for _, f in Rig.actors or {} do
		f:destroy()
	end
	Rig.actors, later = {}, {}
	local plan = Lies.arrange((Night.make(n, nil, function()
		task.wait()
	end)))
	Rig.plan, Rig.origin = plan, v3(-plan.start.x, 0, 0)
	local opts =
		{ me = me.UserId, saved = {}, jar = 0, coat = "pine", gifts = {}, strength = 2, reduced = false, block = false }
	for k, x in o or {} do
		opts[k] = x
	end
	Rig.at(plan.start.x, -40, 0)
	local w = World.build(plan, Rig.origin, opts)
	Rig.w = w
	w.warp = function() end
	Light.mood(w.built.mood, 2, plan.dark)
	w.on = function(what, pos, k)
		if Rig.rolling then
			print(
				"CUE",
				Rig.name,
				Rig.frame,
				what,
				pos and math.floor((pos - cam.CFrame.Position).Magnitude) or 0,
				k or 0
			)
		end
	end
	w:hear("pause", { on = false })
	cam.CameraType = Enum.CameraType.Scriptable
	return w, plan
end
-- where "you" are for the game: prints, hands and mirrors follow this
function Rig.at(x, z, yaw)
	if root then
		root.CFrame = cf((Rig.origin or Vector3.zero) + v3(x, 3, z)) * ang(0, yaw or 0, 0)
	end
end
function Rig.look(eye, at, fov, roll)
	cam.FieldOfView = fov or 55
	cam.CFrame = CFrame.lookAt(Rig.origin + eye, Rig.origin + at) * ang(0, 0, roll or 0)
end
function Rig.eyes(x, z, yaw, pitch, phase, fov) -- first person, as the game has it
	Rig.at(x, z, yaw)
	cam.FieldOfView = fov or 66
	local b = if phase then math.abs(math.sin(phase)) * 0.13 else 0
	cam.CFrame = cf(Rig.origin + v3(x, 4.55 + b, z))
		* ang(0, yaw, 0)
		* ang(pitch or 0, 0, if phase then math.sin(phase) * 0.006 else 0)
end
function Rig.actor(owner, wooden, scale)
	local f = Figure.new(workspace, owner or me.UserId, wooden == true, scale)
	assert(f, "no actor")
	table.insert(Rig.actors, f)
	for _, d in f.model:GetDescendants() do
		if d:IsA("BasePart") then
			d.LocalTransparencyModifier = 0
			d.CastShadow = true
		end
	end
	return f
end
-- a walk: points { x, z }, studs a second -> rows { t, x, z, yaw } every 0.05 s, corners rounded
function Rig.walk(points, speed)
	local rows, t, want = {}, 0, nil
	local x, z = points[1][1], points[1][2]
	for i = 2, #points do
		local px, pz = points[i][1], points[i][2]
		for _ = 1, 4000 do
			local dx, dz = px - x, pz - z
			local d = math.sqrt(dx * dx + dz * dz)
			if d < (if i < #points then 2.2 else 0.3) then
				break
			end
			local yaw = math.atan2(-dx, -dz)
			want = want or yaw
			want += ((yaw - want + math.pi) % (2 * math.pi) - math.pi) * 0.16
			table.insert(rows, { t, x, z, want })
			x += -math.sin(want) * speed * 0.05
			z += -math.cos(want) * speed * 0.05
			t += 0.05
		end
	end
	return rows
end
function Rig.on(rows, t) -- x, z, yaw, phase, go
	local i = math.clamp(t / 0.05 + 1, 1, #rows)
	local a, b, k = rows[math.floor(i)], rows[math.min(#rows, math.floor(i) + 1)], i % 1
	local x, z = a[2] + (b[2] - a[2]) * k, a[3] + (b[3] - a[3]) * k
	local speed = if #rows > 1
		then math.sqrt((rows[2][2] - rows[1][2]) ^ 2 + (rows[2][3] - rows[1][3]) ^ 2) / 0.05
		else 0
	return x, z, a[4] + (b[4] - a[4]) * k, (i - 1) * 0.05 * speed / 3.4 * math.pi, if i > 1 and i < #rows then 1 else 0
end
-- another row of dolls on that walk, `since` seconds after it began; not one of the game's own
function Rig.line(rows, since, owner)
	local l = Behind.line(owner or me.UserId, workspace, Rig.origin)
	l:go(Rig.t - since)
	l:feed(rows)
	Rig.lines = Rig.lines or {}
	table.insert(Rig.lines, l)
	return l
end
function Rig.ease(k)
	k = math.clamp(k, 0, 1)
	return k * k * (3 - 2 * k)
end

-- ---------------------------------------------------------------- filming
local function advance(shot, i)
	Rig.t += 1 / 60
	Rig.frame = i
	local due = {}
	for k = #later, 1, -1 do
		if later[k][1] <= Rig.t then
			table.insert(due, table.remove(later, k))
		end
	end
	for _, d in due do
		task.spawn(d[2], table.unpack(d, 3))
	end
	local t = i / 60
	shot.pose(t)
	for _, l in Rig.lines or {} do
		l:step(Rig.t, 1 / 60, nil)
	end
	Rig.w:step(Rig.t, 1 / 60)
	Light.step(1 / 60, shot.near or 99)
	if shot.after then
		shot.after(t)
	end
end
local function rolling(on)
	Rig.film = on
	for _, d in workspace:GetDescendants() do
		flow(d)
	end
end
-- shot = { name, frames, before?, setup?, pose(t), after?(t) }: before = seconds of the scene that nobody films
function Rig.shoot(shot, stills)
	Rig.t, Rig.name = os.clock(), shot.name
	rolling(true)
	if shot.setup then
		shot.setup()
	end
	Rig.rolling = false
	for i = -math.floor((shot.before or 0.6) * 60), 0 do
		advance(shot, i)
		if i % 6 == 0 then
			RunService.PreRender:Wait()
		end
	end
	Rig.rolling = true
	if stills then
		local at = {}
		for k = 0, stills - 1 do
			at[math.max(1, math.floor(shot.frames * (k + 0.15) / (stills - 0.7)))] = k
		end
		for i = 1, shot.frames do
			advance(shot, i)
			if at[i] then
				for _ = 1, 12 do
					RunService.PreRender:Wait()
				end
				print("LAB_CMD shot " .. shot.name .. "_" .. at[i] .. " " .. picture())
			elseif i % 8 == 0 then
				RunService.PreRender:Wait()
			end
		end
	else
		for _ = 1, 10 do
			RunService.PreRender:Wait()
		end -- light settles
		local t0, out = os.clock(), 0
		local asked = {} -- a picture that never comes back must not stop the film
		print("LAB_CMD reel " .. shot.name .. " " .. shot.frames)
		local next = 0 -- asked for faster than this, every third picture is lost
		for i = 1, shot.frames do
			while os.clock() < next do
				RunService.PreRender:Wait()
			end
			next = os.clock() + 0.2
			advance(shot, i)
			mark(i)
			RunService.PreRender:Wait()
			out += 1
			asked[i] = os.clock()
			Capture:CaptureScreenshot(function()
				if asked[i] then
					asked[i] = nil
					out -= 1
				end
			end)
			for n, at in asked do
				if os.clock() - at > 6 then
					asked[n] = nil
					out -= 1
				end
			end
			for _ = 1, Rig.hold do
				RunService.PreRender:Wait()
			end
			while out > 14 and os.clock() - (asked[i] or 0) < 6 do
				RunService.PreRender:Wait()
			end
			Rig.slow = math.clamp((os.clock() - t0) / i * 60, 2, 20)
		end
		local e = os.clock()
		while out > 0 and os.clock() - e < 15 do
			task.wait()
		end
		print("SAY speed", shot.name, string.format("%.1f a second", shot.frames / (os.clock() - t0)))
		task.wait(3)
	end
	Rig.rolling = false
	if shot.done then
		shot.done()
	end
	for _, l in Rig.lines or {} do
		l:destroy()
	end
	Rig.lines = nil
	for _, f in Rig.actors do
		f:destroy()
	end
	Rig.actors = {}
	rolling(false)
end
return Rig
