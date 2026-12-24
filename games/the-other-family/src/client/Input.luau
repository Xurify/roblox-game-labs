--!strict
--[[ Keys, gamepad and touch through Roblox's Input Action System. One place for all buttons.

  Input.use / Input.light / Input.start    call .Event:Connect
  Input.move() -> Vector2 (x right, y forward)   Input.look(dt) -> Vector2 radians this frame
  Input.play(on)     on = walking: the mouse looks around; off = menus: the mouse is free
  Input.touch(gui)   the two touch buttons, made by the Hud
  Input.key(action) -> what to print on the key cap ]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Input = { speed = 1 }

local MOUSE = 0.0032
local THUMB = 0.0075

local context = Instance.new("InputContext")
context.Name = "Play"
context.Priority = 2000
context.Sink = false
context.Parent = ReplicatedStorage

local function action(name: string, kind: Enum.InputActionType): InputAction
	local a = Instance.new("InputAction")
	a.Name = name
	a.Type = kind
	a.Parent = context
	return a
end
local function bind(a: InputAction, name: string, keys: { [string]: Enum.KeyCode }): InputBinding
	local b = Instance.new("InputBinding")
	b.Name = name
	for k, v in keys do
		(b :: any)[k] = v
	end
	b.Parent = a
	return b
end

local K = Enum.KeyCode
local move = action("Move", Enum.InputActionType.Direction2D)
bind(move, "Keys", { Up = K.W, Down = K.S, Left = K.A, Right = K.D })
bind(move, "Stick", { KeyCode = K.Thumbstick1 })
local turn = action("Turn", Enum.InputActionType.Direction2D)
bind(turn, "Keys", { Up = K.Up, Down = K.Down, Left = K.Left, Right = K.Right })
bind(turn, "Pad keys", { Up = K.KeypadEight, Down = K.KeypadTwo, Left = K.KeypadFour, Right = K.KeypadSix })
bind(turn, "Stick", { KeyCode = K.Thumbstick2 })
local use = action("Use", Enum.InputActionType.Bool)
bind(use, "Key", { KeyCode = K.E })
bind(use, "Mouse", { KeyCode = K.MouseLeftButton })
bind(use, "Pad", { KeyCode = K.ButtonX })
bind(use, "Pad2", { KeyCode = K.ButtonR2 })
local light = action("Light", Enum.InputActionType.Bool)
bind(light, "Key", { KeyCode = K.Q })
bind(light, "Key2", { KeyCode = K.F })
bind(light, "Pad", { KeyCode = K.ButtonY })
local start = action("Start", Enum.InputActionType.Bool)
bind(start, "Key", { KeyCode = K.Return })
bind(start, "Key2", { KeyCode = K.Space })
bind(start, "Pad", { KeyCode = K.ButtonA })

Input.use = Instance.new("BindableEvent")
Input.light = Instance.new("BindableEvent")
Input.start = Instance.new("BindableEvent")
local playing = false
use.Pressed:Connect(function()
	if playing then
		Input.use:Fire()
	end
end)
light.Pressed:Connect(function()
	if playing then
		Input.light:Fire()
	end
end)
start.Pressed:Connect(function()
	if not playing then
		Input.start:Fire()
	end
end)

-- touch: the left side walks, the right side looks
local thumb: InputObject? = nil
local thumbFrom = Vector2.zero
local thumbNow = Vector2.zero
local eye: InputObject? = nil
local dragged = Vector2.zero
Input.stick = nil :: ((Vector2?, Vector2?) -> ())? -- the Hud draws it
UserInputService.TouchStarted:Connect(function(touch, taken)
	if taken or not playing then
		return
	end
	local p = Vector2.new(touch.Position.X, touch.Position.Y)
	if p.X < workspace.CurrentCamera.ViewportSize.X * 0.42 then
		if not thumb then
			thumb, thumbFrom, thumbNow = touch, p, p
			if Input.stick then
				Input.stick(p, p)
			end
		end
	elseif not eye then
		eye = touch
	end
end)
UserInputService.TouchMoved:Connect(function(touch)
	if touch == thumb then
		thumbNow = Vector2.new(touch.Position.X, touch.Position.Y)
		if Input.stick then
			Input.stick(thumbFrom, thumbNow)
		end
	elseif touch == eye then
		dragged += Vector2.new(touch.Delta.X, touch.Delta.Y)
	end
end)
UserInputService.TouchEnded:Connect(function(touch)
	if touch == thumb then
		thumb = nil
		if Input.stick then
			Input.stick(nil, nil)
		end
	elseif touch == eye then
		eye = nil
	end
end)

function Input.touch(useButton: GuiButton, lightButton: GuiButton)
	local a = bind(use, "Touch", {})
	a.UIButton = useButton
	local b = bind(light, "Touch", {})
	b.UIButton = lightButton
end

function Input.move(): Vector2
	local v = move:GetState() :: any
	local out = if typeof(v) == "Vector2" then v else Vector2.zero
	if thumb then
		local d = (thumbNow - thumbFrom) / 60
		if d.Magnitude > 0.18 then
			out = Vector2.new(d.X, -d.Y)
		end
	end
	return if out.Magnitude > 1 then out.Unit else out
end

function Input.look(dt: number): Vector2
	local v = turn:GetState() :: any
	local out = Vector2.zero
	if typeof(v) == "Vector2" then
		out += Vector2.new(v.X, -v.Y * 0.6) * 2.6 * dt
	end
	if playing and UserInputService.MouseBehavior == Enum.MouseBehavior.LockCenter then
		out += UserInputService:GetMouseDelta() * MOUSE
	end
	out += dragged * THUMB
	dragged = Vector2.zero
	return out * Input.speed
end

function Input.play(on: boolean)
	playing = on
	UserInputService.MouseBehavior = if on then Enum.MouseBehavior.LockCenter else Enum.MouseBehavior.Default
	UserInputService.MouseIconEnabled = not on
	if not on then
		thumb, eye = nil, nil
		if Input.stick then
			Input.stick(nil, nil)
		end
	end
end

function Input.isTouch(): boolean
	return UserInputService.PreferredInput == Enum.PreferredInput.Touch
end

function Input.key(what: string): string
	if UserInputService.PreferredInput == Enum.PreferredInput.Gamepad then
		return if what == "use" then "X" else "Y"
	end
	return if what == "use" then "E" else "Q"
end

return Input
