--!strict
-- The control room's tape machine: always recording the last seconds of the show, and ready to roll the
-- latest knockout back in slow motion with the camera swinging round it.
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Burst = require(script.Parent.Live.Burst)
local Cast = require(script.Parent.Cast.Cast)
local Fx = require(script.Parent.Fx)
local Hud = require(script.Parent.Hud)
local Icons = require(script.Parent.Kit.Icons)
local Lens = require(script.Parent.Lens)
local Motion = require(script.Parent.Kit.Motion)
local P = require(script.Parent.Palette)
local Screen = require(script.Parent.Kit.Screen)
local Sfx = require(script.Parent.Kit.Sfx)
local Ui = require(script.Parent.Ui)

local Replay = {}
local new, label = Ui.new, Ui.label
local V2, V3, CF, ANG = Vector2.new, Vector3.new, CFrame.new, CFrame.Angles
local off, scale = UDim2.fromOffset, UDim2.fromScale

local KEEP = 2.4 -- seconds of tape
local LEAD = 0.95 -- how long before the hit the clip starts
local TAIL = 0.7 -- how long after it
local JUMP = 60 -- studs; further than this in one clip is a teleport, not a fall

type Mark = { cf: CFrame, speed: number }
type Frames = { { t: number, who: { [Model]: Mark } } }
type Clip = {
	frames: Frames,
	looks: { [Model]: Cast.Look },
	at: number,
	victim: Model,
	killer: Model?,
	name: string,
	by: string,
	stand: CFrame,
	dir: Vector3,
	seen: boolean,
}
local tape: Frames = {}
local looks: { [Model]: Cast.Look } = {}
local last: Clip? = nil
local rolling = false
local gui: ScreenGui

local acc = 0
local function record(dt: number)
	acc += dt
	if acc < 1 / 30 then
		return
	end
	acc = 0
	local now = os.clock()
	local who: { [Model]: Mark } = {}
	Cast.each(function(model, look, cf, speed)
		who[model] = { cf = cf, speed = speed }
		looks[model] = look
	end)
	table.insert(tape, { t = now, who = who })
	while tape[1] and tape[1].t < now - KEEP do
		table.remove(tape, 1)
	end
	local c = last
	if c and now - c.at < TAIL then
		table.insert(c.frames, tape[#tape])
	end
end

-- The server calls every knockout; the pictures come from our own tape.
function Replay.knockout(d: any)
	-- a model that has already left the game arrives as nil
	local victim: Model? = d.model
	if not victim or not looks[victim] then
		return
	end
	-- The loser is sent back to the lot at once, and that can reach us before this call does:
	-- the hit happened where they stood before the jump.
	local stand: CFrame? = nil
	local now = os.clock()
	for i = #tape, 1, -1 do
		if stand and now - tape[i].t > 1 then
			break
		end
		local m = tape[i].who[victim]
		if m then
			if not stand then
				stand = m.cf
			elseif (m.cf.Position - stand.Position).Magnitude > JUMP then
				stand = m.cf
				break
			end
		end
	end
	if not stand then
		return
	end
	local by: Model? = d.by
	local killer: Model? = if by and looks[by] then by else nil
	local dir = stand.LookVector * -1
	local k = killer and tape[#tape] and tape[#tape].who[killer]
	if k then
		local away = (stand.Position - k.cf.Position) * V3(1, 0, 1)
		if away.Magnitude > 0.2 then
			dir = away.Unit
		end
	end
	last = {
		frames = table.clone(tape),
		looks = table.clone(looks),
		at = os.clock(),
		victim = victim,
		killer = killer,
		name = tostring(d.name or "Somebody"),
		by = tostring(d.who or "bad luck"),
		stand = stand,
		dir = dir,
		seen = false,
	}
end

function Replay.ready(): boolean
	local c = last
	return c ~= nil and not c.seen and os.clock() - c.at < 30 and not rolling
end
function Replay.rolling(): boolean
	return rolling
end

local function sample(c: Clip, who: Model, t: number): Mark?
	local a: Mark?, b: Mark?, ta, tb = nil, nil, 0, 0
	for _, f in c.frames do
		local m = f.who[who]
		if m and (m.cf.Position - c.stand.Position).Magnitude < JUMP * 2 then
			if f.t - c.at <= t then
				a, ta = m, f.t - c.at
			else
				b, tb = m, f.t - c.at
				break
			end
		end
	end
	if a and b then
		return { cf = a.cf:Lerp(b.cf, (t - ta) / math.max(tb - ta, 1e-3)), speed = a.speed }
	end
	return a or b
end

-- the sweep with the clearest view of the hit
local function angle(at: Vector3, dir: Vector3): number
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local skip: { Instance } = {}
	local folder = Workspace:FindFirstChild("MatchRuntime")
	if folder then
		table.insert(skip, folder)
	end
	params.FilterDescendantsInstances = skip
	local side = math.atan2(dir.X, dir.Z)
	local best, most = side + 1, -1
	for i = 0, 11 do
		-- side-on is best: the mallet and the flight both cross the frame
		local a0 = side + 1 + i * math.pi / 6
		local clear = 1.3 * math.abs(math.sin(a0 + 0.57 - side))
		for j = 0, 3 do
			local a = a0 + j * 0.36
			local arm = V3(math.sin(a) * 15, 4, math.cos(a) * 15)
			local hit = Workspace:Raycast(at + V3(0, 1, 0), arm, params)
			clear += if hit then hit.Distance / arm.Magnitude * 0.5 else 1
		end
		if clear > most then
			best, most = a0, clear
		end
	end
	return best
end

-- Everybody still in the arena steps out of shot while their earlier selves play.
local function vanish(): () -> ()
	local hidden: { [BasePart]: number } = {}
	local boards: { [any]: boolean } = {}
	local folder = Workspace:FindFirstChild("MatchRuntime")
	for _, d in if folder then folder:GetDescendants() else {} do
		if d:IsA("BasePart") then
			hidden[d] = d.LocalTransparencyModifier
			d.LocalTransparencyModifier = 1
		elseif d:IsA("BillboardGui") or d:IsA("SurfaceGui") then
			boards[d] = d.Enabled
			d.Enabled = false
		end
	end
	return function()
		for d, v in hidden do
			d.LocalTransparencyModifier = v
		end
		for d, v in boards do
			d.Enabled = v
		end
	end
end

local function dressing(c: Clip): (Frame, () -> ())
	local root: Frame = new("Frame", gui, { Name = "Replay", Size = scale(1, 1), BackgroundTransparency = 1 })
	local k = Screen.scale() * (if Screen.compact() then 0.66 else 1)
	local tall = if Screen.compact() then 0.1 else 0.115
	for side = 0, 1 do
		local bar: Frame = new("Frame", root, {
			AnchorPoint = V2(0, side),
			Position = UDim2.new(0, 0, side, if side == 0 then -160 else 160),
			Size = UDim2.fromScale(1, tall),
			BackgroundColor3 = P.Ink,
		})
		Ui.stripes(
			bar,
			Ui.Four,
			{ AnchorPoint = V2(0, side), Position = scale(0, 1 - side), Size = UDim2.new(1, 0, 0, 12 * k) }
		)
		Motion.spring(bar, { Position = scale(0, side) }, 3, 0.9)
	end
	-- the bug: a spinning arrow and a hard cream word
	local bug: Frame = new("Frame", root, {
		Position = UDim2.new(0, 34 * k, tall, 34 * k),
		Size = off(330 * k, 74 * k),
		BackgroundColor3 = P.Tomato,
		Corner = 16 * k,
		Stroke = { P.ChocolateDark, 5 * k },
	})
	Ui.wash(bug, 1, 0.84)
	local disc: Frame = new("Frame", bug, {
		AnchorPoint = V2(0.5, 0.5),
		Position = UDim2.new(0, 38 * k, 0.5, 0),
		Size = off(88 * k, 88 * k),
		BackgroundColor3 = P.Cream,
		Corner = 44 * k,
		Stroke = { P.ChocolateDark, 5 * k },
		ZIndex = 3,
	})
	local arrow = Icons.make(disc, "arrow-rotate-left", 52 * k, P.TomatoDark)
	arrow.Size = scale(1, 1)
	label(bug, "REPLAY", 50 * k, P.Cream, {
		font = Ui.Display,
		pos = off(88 * k, 3 * k),
		size = UDim2.new(1, -96 * k, 1, 0),
		ink = P.ChocolateDark,
		inkWidth = 3 * k,
	})
	Motion.enter(bug, 0.3, 3.6, 0.5)
	-- lower third
	local third: Frame = new("Frame", root, {
		AnchorPoint = V2(0, 1),
		Position = UDim2.new(0, -900 * k, 1 - tall, -34 * k),
		Size = off(620 * k, 118 * k),
		BackgroundTransparency = 1,
	})
	local top: Frame = new("Frame", third, {
		Size = off(560 * k, 72 * k),
		BackgroundColor3 = P.Cream,
		Corner = 12 * k,
		Stroke = { P.ChocolateDark, 4 * k },
	})
	new("Frame", top, { Size = UDim2.new(0, 16 * k, 1, 0), BackgroundColor3 = P.Tomato, Corner = 6 * k })
	label(top, string.upper(c.name), 42 * k, P.ChocolateDark, {
		font = Ui.Display,
		pos = off(34 * k, 3 * k),
		size = UDim2.new(1, -48 * k, 1, 0),
		align = "left",
	})
	local under: Frame = new("Frame", third, {
		Position = off(24 * k, 66 * k),
		Size = off(430 * k, 46 * k),
		BackgroundColor3 = P.Mustard,
		Corner = 10 * k,
		Stroke = { P.ChocolateDark, 4 * k },
		ZIndex = 0,
	})
	label(under, `Bonked by {c.by}`, 25 * k, P.ChocolateDark, {
		font = Ui.Strong,
		pos = off(18 * k, 5 * k),
		size = UDim2.new(1, -30 * k, 1, -5 * k),
		align = "left",
	})
	Motion.spring(third, { Position = UDim2.new(0, 34 * k, 1 - tall, -34 * k) }, 2.6, 0.72)
	local spin = RunService.RenderStepped:Connect(function(dt)
		arrow.Rotation -= dt * 200
	end)
	return root, function()
		spin:Disconnect()
		root:Destroy()
	end
end

-- Plays the last knockout and returns when it is over. Any press skips it.
function Replay.play()
	local c = last
	if not c or rolling then
		return
	end
	c.seen = true
	rolling = true
	Hud.hide("replay", true)
	Fx.hush(true)
	local restore = vanish()
	local folder = Instance.new("Folder")
	folder.Name = "Replay"
	folder.Parent = Workspace
	local actors: { [Model]: Cast.Puppet } = {}
	local builtCount = 0
	for model, look in c.looks do
		local m = sample(c, model, 0)
		if m and (m.cf.Position - c.stand.Position).Magnitude < 60 then
			actors[model] = Cast.puppet(look, m.cf, Cast.idle(0, 0), folder, model ~= c.victim)
			builtCount += 1
			if builtCount % 2 == 0 then
				task.wait()
			end
		end
	end
	local cam = Workspace.CurrentCamera :: Camera
	local a0 = angle(c.stand.Position, c.dir)
	local root, strike = dressing(c)
	local flash: Frame = new("Frame", root, { Size = scale(1, 1), BackgroundColor3 = P.Light, ZIndex = 40 })
	Motion.tween(flash, 0.3, { BackgroundTransparency = 1 })
	Sfx.play("whoosh", { pitch = 0.6 })

	local over, struck = false, false
	local t0 = os.clock()
	local skip = UserInputService.InputBegan:Connect(function(input)
		local kind = input.UserInputType
		if
			os.clock() - t0 > 0.5
			and (
				kind == Enum.UserInputType.MouseButton1
				or kind == Enum.UserInputType.Touch
				or input.KeyCode == Enum.KeyCode.Space
				or input.KeyCode == Enum.KeyCode.ButtonA
			)
		then
			over = true
		end
	end)
	local fly = c.dir * 15 + V3(0, 30, 0)
	local focus = c.stand.Position
	-- keep whoever swung in the picture until the hit
	local other = c.killer and sample(c, c.killer, 0)
	local reach = if other then (other.cf.Position - focus).Magnitude else 0
	local pair = if other and reach < 16 then focus:Lerp(other.cf.Position, 0.45) else focus
	local clearAt = 0
	while not over do
		local r = os.clock() - t0
		-- tape speed: near real time into the hit, a held frame, then a crawl
		local t: number
		if r < 1.15 then
			t = -LEAD + r / 1.15 * LEAD
		elseif r < 1.33 then
			t = 0
		else
			t = (r - 1.33) * 0.27
		end
		if r > 3.7 then
			break
		end
		if r >= 1.15 and not struck then
			struck = true
			Sfx.play("bonk", { pitch = 0.62 })
			Sfx.play("ko", { pitch = 0.8 })
			Motion.shake(0.5)
			Burst.stars(c.stand.Position + V3(0, 1.4, 0), 9, 0.7)
			Burst.dust(c.stand.Position - V3(0, 2.4, 0), 1.3, 8, P.Cream)
			local w = Ui.lettering(root, "BONK!", 150 * Screen.scale(), {
				size = off(800 * Screen.scale(), 190 * Screen.scale()),
				pos = scale(0.7, 0.32),
				anchor = V2(0.5, 0.5),
				z = 12,
			})
			w.root.Rotation = 7
			Motion.enter(w.root, 0.2, 3.4, 0.36)
		end
		for model, p in actors do
			if model == c.victim and t > 0 then
				local at = CF(c.stand.Position + fly * t + V3(0, -36 * t * t, 0))
					* c.stand.Rotation
					* ANG(-5 * t, 2.4 * t, 1.4 * t)
				focus = focus:Lerp(at.Position, 0.2)
				Cast.pose(p, at, Cast.panic(t * 1.5, 16))
			else
				local m = sample(c, model, t)
				if m then
					Cast.pose(p, m.cf, Cast.actor(t + 3, m.speed, if model == c.killer then 0.36 + t / 0.5 else -1))
				end
			end
		end
		local u = math.clamp(r / 3.7, 0, 1)
		local a = a0 + 1.15 * u
		local tight = Motion.ease(math.clamp((r - 1.2) / 0.9, 0, 1))
		local near = 15.5 - 5 * tight
		local aim = pair:Lerp(focus, tight)
		cam.CameraType = Enum.CameraType.Scriptable
		cam.FieldOfView = 46
		cam.CFrame = CFrame.lookAt(aim + V3(math.sin(a) * near, 2.2 + 1.6 * u, math.cos(a) * near), aim + V3(0, 0.6, 0))
		if r > clearAt then
			-- no flat or crate may stand in the shot, in the middle or on either side
			clearAt = r + 0.1
			for _, x in { 0, 3.5, -3.5 } do
				Lens.through(aim + cam.CFrame.RightVector * x, {})
			end
		end
		RunService.RenderStepped:Wait()
	end
	skip:Disconnect()
	strike()
	folder:Destroy()
	restore()
	cam.CameraType = Enum.CameraType.Custom -- whoever is next (results, the crane) takes it from here
	cam.FieldOfView = 70
	Hud.hide("replay", false)
	Fx.hush(false)
	rolling = false
end

function Replay.init()
	gui = Screen.layer("Replay", 23, true)
	local runtime: Instance? = Workspace:FindFirstChild("MatchRuntime")
	Workspace.ChildAdded:Connect(function(child)
		if child.Name == "MatchRuntime" then
			runtime = child
		end
	end)
	Workspace.ChildRemoved:Connect(function(child)
		if child == runtime then
			runtime = nil
		end
	end)
	RunService.Heartbeat:Connect(function(dt)
		if rolling or not runtime then
			return
		end
		record(dt)
	end)
end

return Replay
