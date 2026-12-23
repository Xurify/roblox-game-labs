--!strict
-- Motion: springs, press and hover feedback, count-ups, staggered entrances, camera shake and FOV kicks.
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local GuiService = game:GetService("GuiService")
local UserInputService = game:GetService("UserInputService")

local Motion = {}

local function reduced(): boolean
	return GuiService.ReducedMotionEnabled
end

-- Springs -------------------------------------------------------------------
-- Works on number, Vector2, Vector3, UDim2, UDim and Color3 properties. Retargeting mid-flight keeps velocity.
type Axis = { x: number, v: number, t: number }
type Track =
	{ obj: Instance, prop: string, kind: string, axes: { Axis }, freq: number, damp: number, done: (() -> ())? }
local tracks: { [Instance]: { [string]: Track } } = {}

local function pack(v: any): (string, { number })
	local k = typeof(v)
	if k == "number" then
		return k, { v }
	elseif k == "Vector2" then
		return k, { v.X, v.Y }
	elseif k == "Vector3" then
		return k, { v.X, v.Y, v.Z }
	elseif k == "UDim" then
		return k, { v.Scale, v.Offset }
	elseif k == "UDim2" then
		return k, { v.X.Scale, v.X.Offset, v.Y.Scale, v.Y.Offset }
	elseif k == "Color3" then
		return k, { v.R, v.G, v.B }
	end
	error("Motion.spring cannot animate " .. k)
end

local function unpackAxes(kind: string, a: { Axis }): any
	if kind == "number" then
		return a[1].x
	elseif kind == "Vector2" then
		return Vector2.new(a[1].x, a[2].x)
	elseif kind == "Vector3" then
		return Vector3.new(a[1].x, a[2].x, a[3].x)
	elseif kind == "UDim" then
		return UDim.new(a[1].x, a[2].x)
	elseif kind == "UDim2" then
		return UDim2.new(a[1].x, a[2].x, a[3].x, a[4].x)
	end
	return Color3.new(math.clamp(a[1].x, 0, 1), math.clamp(a[2].x, 0, 1), math.clamp(a[3].x, 0, 1))
end

RunService.RenderStepped:Connect(function(dtRaw)
	if next(tracks) == nil then
		return
	end
	local dt = math.min(dtRaw, 1 / 20)
	for obj, props in tracks do
		for prop, tr in props do
			local still = true
			local w = tr.freq * 2 * math.pi
			for _, a in tr.axes do
				-- Semi-implicit steps at a fixed small size stay stable for stiff springs at low fps.
				local n = math.max(1, math.ceil(dt / (1 / 240)))
				local h = dt / n
				for _ = 1, n do
					a.v += (-(a.x - a.t) * w * w - 2 * tr.damp * w * a.v) * h
					a.x += a.v * h
				end
				if math.abs(a.x - a.t) > 0.001 or math.abs(a.v) > 0.01 then
					still = false
				end
			end
			if still then
				for _, a in tr.axes do
					a.x = a.t
				end
			end
			local ok = pcall(function()
				(tr.obj :: any)[prop] = unpackAxes(tr.kind, tr.axes)
			end)
			if still or not ok then
				props[prop] = nil
				if tr.done and ok then
					task.spawn(tr.done)
				end
			end
		end
		if next(props) == nil then
			tracks[obj] = nil
		end
	end
end)

-- freq = speed in Hz (3 lazy, 5 normal, 8 snappy). damp = 1 no overshoot, 0.5 bouncy.
function Motion.spring(obj: Instance, goals: { [string]: any }, freq: number?, damp: number?, done: (() -> ())?)
	if reduced() then
		for prop, goal in goals do
			(obj :: any)[prop] = goal
		end
		if done then
			task.spawn(done)
		end
		return
	end
	local props = tracks[obj]
	if not props then
		props = {}
		tracks[obj] = props
	end
	for prop, goal in goals do
		local kind, to = pack(goal)
		local tr = props[prop]
		if not tr then
			local _, from = pack((obj :: any)[prop])
			local axes = {}
			for i, x in from do
				axes[i] = { x = x, v = 0, t = to[i] }
			end
			tr = { obj = obj, prop = prop, kind = kind, axes = axes, freq = 5, damp = 0.8, done = nil } :: Track
			props[prop] = tr
		end
		for i, a in tr.axes do
			a.t = to[i]
		end
		tr.freq = freq or 5
		tr.damp = damp or 0.8
		tr.done = done
		done = nil
	end
end

-- Adds velocity to a spring without moving its target: a punch that settles back.
function Motion.impulse(obj: Instance, prop: string, velocity: any, freq: number?, damp: number?)
	if reduced() then
		return
	end
	local existing = tracks[obj] and tracks[obj][prop]
	if not existing then
		Motion.spring(obj, { [prop] = (obj :: any)[prop] }, freq or 5, damp or 0.45)
		existing = tracks[obj][prop]
	end
	local _, v = pack(velocity)
	for i, a in existing.axes do
		a.v += v[i]
	end
end

function Motion.stop(obj: Instance)
	tracks[obj] = nil
end

function Motion.tween(
	obj: Instance,
	time: number,
	goals: { [string]: any },
	style: Enum.EasingStyle?,
	dir: Enum.EasingDirection?
): Tween
	local t = TweenService:Create(
		obj,
		TweenInfo.new(if reduced() then 0 else time, style or Enum.EasingStyle.Quint, dir or Enum.EasingDirection.Out),
		goals
	)
	t:Play()
	return t
end

-- UI ------------------------------------------------------------------------
function Motion.scaleOf(obj: GuiObject): UIScale
	local s = obj:FindFirstChild("MotionScale")
	if s and s:IsA("UIScale") then
		return s
	end
	local n = Instance.new("UIScale")
	n.Name = "MotionScale"
	n.Parent = obj
	return n
end

-- One quick bump: use when a number changes or a reward lands. strength 1 is about +14%.
function Motion.pop(obj: GuiObject, strength: number?)
	Motion.impulse(Motion.scaleOf(obj), "Scale", 7 * (strength or 1), 4.5, 0.45)
end

-- Grows in from slightly small. Pair it with a fade for panels.
function Motion.enter(obj: GuiObject, from: number?, freq: number?, damp: number?)
	local s = Motion.scaleOf(obj)
	s.Scale = from or 0.86
	Motion.spring(s, { Scale = 1 }, freq or 5, damp or 0.62)
end

-- Runs fn(item, index) with a small gap so a group arrives as a wave.
function Motion.stagger(items: { any }, gap: number, fn: (any, number) -> ())
	for i, item in items do
		task.delay(if reduced() then 0 else (i - 1) * gap, fn, item, i)
	end
end

export type Feel = { down: number?, hover: number?, onDown: (() -> ())?, onHover: (() -> ())? }
-- Press and hover feedback for any button: squash on press, spring back, small lift on mouse hover.
function Motion.button(b: GuiButton, feel: Feel?)
	local f: Feel = feel or {}
	local s = Motion.scaleOf(b)
	local over, held = false, false
	local function go()
		local goal = if held then (f.down or 0.93) elseif over then (f.hover or 1.03) else 1
		Motion.spring(s, { Scale = goal }, if held then 11 else 6, if held then 1 else 0.5)
	end
	b.MouseEnter:Connect(function()
		if UserInputService:GetLastInputType() == Enum.UserInputType.Touch then
			return
		end
		over = true
		if f.onHover then
			f.onHover()
		end
		go()
	end)
	b.MouseLeave:Connect(function()
		over, held = false, false
		go()
	end)
	b.InputBegan:Connect(function(io)
		if
			io.UserInputType == Enum.UserInputType.MouseButton1
			or io.UserInputType == Enum.UserInputType.Touch
			or io.KeyCode == Enum.KeyCode.ButtonA
		then
			held = true
			if f.onDown then
				f.onDown()
			end
			go()
		end
	end)
	b.InputEnded:Connect(function(io)
		if
			io.UserInputType == Enum.UserInputType.MouseButton1
			or io.UserInputType == Enum.UserInputType.Touch
			or io.KeyCode == Enum.KeyCode.ButtonA
		then
			held = false
			if io.UserInputType == Enum.UserInputType.Touch then
				over = false
			end
			go()
		end
	end)
	b.SelectionGained:Connect(function()
		over = true
		go()
	end)
	b.SelectionLost:Connect(function()
		over = false
		go()
	end)
end

local counters: { [Instance]: number } = {}
-- Rolls a label's number up or down. fmt turns the value into text.
function Motion.count(label: TextLabel | TextButton, from: number, to: number, time: number, fmt: ((number) -> string)?)
	local id = (counters[label] or 0) + 1
	counters[label] = id
	local show = fmt or function(n: number): string
		return tostring(math.round(n))
	end
	if reduced() or time <= 0 or from == to then
		label.Text = show(to)
		return
	end
	task.spawn(function()
		local t0 = os.clock()
		while counters[label] == id and label.Parent do
			local k = math.min(1, (os.clock() - t0) / time)
			label.Text = show(from + (to - from) * (1 - (1 - k) ^ 3))
			if k >= 1 then
				break
			end
			RunService.RenderStepped:Wait()
		end
		if counters[label] == id then
			counters[label] = nil
		end
	end)
end

-- Camera --------------------------------------------------------------------
-- Trauma-based shake: call Motion.shake(0.2) for a tap, 0.5 for a heavy hit, 0.9 for an explosion.
local trauma = 0
local fovKick = 0
local baseFov: number? = nil
local seed = math.random() * 1000
local rush, tremble = 0, 0
Motion.shakeScale = 1 -- settings hook: 0 turns shake off

function Motion.shake(amount: number)
	trauma = math.clamp(trauma + amount, 0, 1)
end

-- Punches the field of view and lets it ease back. Positive widens, negative zooms in.
function Motion.kickFov(degrees: number)
	fovKick += degrees
end

-- A steady widening on top of the resting view, for speed. `shake` holds a low tremble for as long as it is set.
function Motion.setRush(degrees: number, shake: number?)
	rush, tremble = degrees, shake or 0
end

-- Set the resting field of view here instead of on the camera, so kicks and base never fight.
function Motion.setFov(fov: number, time: number?)
	local cam = workspace.CurrentCamera
	if not cam then
		return
	end
	local from = baseFov or cam.FieldOfView
	if not time or time <= 0 then
		baseFov = fov
		return
	end
	task.spawn(function()
		local t0 = os.clock()
		repeat
			local k = math.min(1, (os.clock() - t0) / time)
			baseFov = from + (fov - from) * (1 - (1 - k) ^ 3)
			RunService.RenderStepped:Wait()
		until k >= 1
	end)
end

RunService:BindToRenderStep("KitCamera", Enum.RenderPriority.Camera.Value + 5, function(dt)
	local cam = workspace.CurrentCamera
	if not cam then
		return
	end
	trauma = math.max(trauma, tremble)
	if trauma > 0 then
		local s = trauma * trauma * Motion.shakeScale * (if reduced() then 0.15 else 1)
		local t = os.clock() * 22
		cam.CFrame *= CFrame.new(math.noise(seed, t) * s * 0.9, math.noise(seed + 50, t) * s * 0.9, 0) * CFrame.Angles(
			math.noise(seed + 100, t) * s * 0.05,
			math.noise(seed + 150, t) * s * 0.05,
			math.noise(seed + 200, t) * s * 0.09
		)
		trauma = math.max(0, trauma - dt * 1.7)
	end
	if baseFov or math.abs(fovKick) > 0.05 then
		local base = baseFov or cam.FieldOfView
		if not baseFov then
			baseFov = base
		end
		local wantFov = math.clamp(base + fovKick + (if reduced() then 0 else rush), 20, 110)
		if math.abs(wantFov - cam.FieldOfView) > 0.005 then
			cam.FieldOfView = wantFov
		end
		if math.abs(fovKick) > 1e-4 then
			fovKick *= math.exp(-dt * 9)
		else
			fovKick = 0
		end
	end
end)

return Motion
