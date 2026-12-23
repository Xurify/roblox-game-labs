--!strict
--[[ Move: how the pieces come, rest, are touched, are pressed and go. Springs, so everything can be interrupted half way.
  Move.run(fn) -> stop           fn(dt) every frame until stop() or fn returns false. Costs nothing while nothing runs
  Move.spring(x, speed, bounce) -> { x, v, to, step(dt) }
  Move.to(object, seconds, props, style?, dir?) -> Tween
  Move.button(button, { act, hover?, press?, sound?, body? })   the five states of something you press
  Move.calm() -> boolean         no swinging, no shaking
  Move.sound(name)               set by Hud: a small sound for every piece
  Move.fit() -> number           units to pixels: 1 at a height of 900 ]]
local GuiService = game:GetService("GuiService")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Move = {}
Move.still = false -- "calm" in the settings
Move.sound = function(_: string, _: number?) end
Move.fitted = 1

Move.slow = 1 -- above 1 everything runs slower: to take pictures of a movement

local running: { [(number) -> boolean?]: boolean } = {}
local link: RBXScriptConnection? = nil
local function beat(dt: number)
	dt = math.min(dt, 0.1) / Move.slow
	for fn in running do
		if fn(dt) == false then
			running[fn] = nil
		end
	end
	if next(running) == nil and link then
		link:Disconnect()
		link = nil
	end
end
function Move.run(fn: (number) -> boolean?): () -> ()
	running[fn] = true
	if not link then
		link = RunService.PreRender:Connect(beat)
	end
	return function()
		running[fn] = nil
	end
end

export type Spring =
	{ x: number, v: number, to: number, speed: number, bounce: number, step: (Spring, number) -> number }
local function step(s: Spring, dt: number): number
	-- small steps, so that a slow frame does not blow it up
	local n = math.ceil(dt / 0.012)
	local h = dt / n
	for _ = 1, n do
		s.v += ((s.to - s.x) * s.speed * s.speed - s.v * 2 * s.bounce * s.speed) * h
		s.x += s.v * h
	end
	return s.x
end
-- bounce: 1 = none, 0.5 = a lot
function Move.spring(x: number, speed: number, bounce: number?): Spring
	return { x = x, v = 0, to = x, speed = speed, bounce = bounce or 0.6, step = step }
end
function Move.rests(s: Spring): boolean
	return math.abs(s.to - s.x) < 0.001 and math.abs(s.v) < 0.01
end

function Move.to(
	o: Instance,
	seconds: number,
	props: { [string]: any },
	style: Enum.EasingStyle?,
	dir: Enum.EasingDirection?
): Tween
	local t = TweenService:Create(
		o,
		TweenInfo.new(seconds * Move.slow, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out),
		props
	)
	t:Play()
	return t
end

function Move.wait(seconds: number)
	task.wait(seconds * Move.slow)
end
function Move.delay(seconds: number, fn: (...any) -> (), ...: any)
	task.delay(seconds * Move.slow, fn, ...)
end

function Move.calm(): boolean
	return Move.still or GuiService.ReducedMotionEnabled
end

function Move.fit(): number
	local cam = workspace.CurrentCamera
	local v = if cam then cam.ViewportSize else Vector2.new(1600, 900)
	Move.fitted = math.clamp(math.min(v.Y / 900, v.X / 1250), 0.42, 2.4)
	return Move.fitted
end

function Move.scale(o: GuiObject, k: number?): UIScale
	local s = Instance.new("UIScale")
	s.Scale = k or 1
	s.Parent = o
	return s
end

export type Press = {
	act: () -> (),
	hover: number?, -- how big it gets under the mouse
	press: number?, -- how small while it is held
	sound: string?,
	body: GuiObject?, -- what moves, when it is not the button itself
	lean: number?, -- degrees it turns under the mouse
	on: ((touched: boolean, held: boolean) -> ())?,
}
function Move.button(b: GuiButton, o: Press): () -> ()
	local body = o.body or b
	local size = body:FindFirstChildOfClass("UIScale") or Move.scale(body)
	local s = Move.spring(size.Scale, 26, 0.55)
	s.to = 1
	local turn = Move.spring(body.Rotation, 18, 0.5)
	local home = body.Rotation
	local over, down = false, false
	local awake = false
	local function wake()
		s.to = if down then (o.press or 0.93) elseif over then (o.hover or 1.05) else 1
		turn.to = home + (if over and not down then (o.lean or 0) else 0)
		if o.on then
			(o.on :: any)(over, down)
		end
		if awake then
			return
		end
		awake = true
		Move.run(function(dt)
			if not body.Parent then
				return false
			end
			size.Scale = s:step(dt)
			body.Rotation = turn:step(dt)
			if Move.rests(s) and Move.rests(turn) then
				size.Scale, body.Rotation = s.to, turn.to
				awake = false
				return false
			end
			return true
		end)
	end
	local function enter()
		if not over then
			over = true
			Move.sound("ui_touch")
			wake()
		end
	end
	local function leave()
		over, down = false, false
		wake()
	end
	b.AutoButtonColor = false
	b.MouseEnter:Connect(enter)
	b.MouseLeave:Connect(leave)
	b.SelectionGained:Connect(enter)
	b.SelectionLost:Connect(leave)
	local function press()
		down = true
		-- the answer comes in the same frame, the spring only finishes it
		s.x = (o.press or 0.93) + 0.015
		size.Scale = s.x
		Move.sound(o.sound or "ui_press")
		wake()
	end
	b.MouseButton1Down:Connect(press)
	b.MouseButton1Up:Connect(function()
		down = false
		wake()
	end)
	b.Activated:Connect(function()
		down = false
		s.v += 2.4
		wake()
		o.act()
	end)
	return function()
		press()
		task.delay(0.09, function()
			down = false
			wake()
		end)
	end
end

return Move
