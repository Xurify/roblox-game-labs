--!strict
-- Keys, mouse, touch and gamepad, all through Roblox's Input Action System.
--   Controls.start(gui)      Controls.move(): Vector2 (x right, y forward)      Controls.look(dt): turn in radians
--   Controls.jumped, used, putted = functions; Controls.held() / Controls.using(): is the key still down
--   Controls.play(on)        mouse belongs to the view (on) or to the buttons (off)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Controls = {
	jumped = function() end,
	used = function() end,
	putted = function() end,
	chose = function(_: number) end,
	sense = 1,
}
local playing = false
local actions: { [string]: InputAction } = {}
local touchMove = Vector2.zero
local dragged = Vector2.zero
Controls.stick = nil :: Frame?

local context = Instance.new("InputContext")
context.Name = "Play"
context.Priority = 2000

local function action(name: string, kind: Enum.InputActionType): InputAction
	local a = Instance.new("InputAction")
	a.Name = name
	a.Type = kind
	a.Parent = context
	actions[name] = a
	return a
end
local function key(a: InputAction, code: Enum.KeyCode)
	local b = Instance.new("InputBinding")
	b.KeyCode = code
	b.Parent = a
end
local function four(a: InputAction, up: Enum.KeyCode, down: Enum.KeyCode, left: Enum.KeyCode, right: Enum.KeyCode)
	local b = Instance.new("InputBinding")
	b.Up, b.Down, b.Left, b.Right = up, down, left, right
	b.Parent = a
end
local K = Enum.KeyCode
local move = action("Move", Enum.InputActionType.Direction2D)
four(move, K.W, K.S, K.A, K.D)
key(move, K.Thumbstick1)
local turn = action("Turn", Enum.InputActionType.Direction2D)
four(turn, K.Up, K.Down, K.Left, K.Right)
four(turn, K.KeypadEight, K.KeypadTwo, K.KeypadFour, K.KeypadSix)
key(turn, K.Thumbstick2)
local jump = action("Jump", Enum.InputActionType.Bool)
key(jump, K.Space)
key(jump, K.ButtonA)
local use = action("Use", Enum.InputActionType.Bool)
key(use, K.E)
key(use, K.ButtonX)
key(use, K.Return)
key(use, K.MouseLeftButton)
local put = action("Put", Enum.InputActionType.Bool)
key(put, K.Q)
key(put, K.ButtonB)
for i, codes in
	{ { K.One, K.DPadLeft }, { K.Two, K.DPadUp }, { K.Three, K.DPadRight }, { K.Four, K.DPadDown }, { K.Five } } :: { { Enum.KeyCode } }
do
	local a = action("Choose" .. i, Enum.InputActionType.Bool)
	for _, c in codes do
		key(a, c)
	end
	a.Pressed:Connect(function()
		Controls.chose(i)
	end)
end
jump.Pressed:Connect(function()
	Controls.jumped()
end)
use.Pressed:Connect(function()
	Controls.used()
end)
put.Pressed:Connect(function()
	Controls.putted()
end)
context.Parent = ReplicatedStorage

function Controls.button(name: string, b: GuiButton)
	local bind = Instance.new("InputBinding")
	bind.UIButton = b
	bind.Parent = actions[name]
end

function Controls.held(): boolean
	return jump:GetState() == true
end
function Controls.using(): boolean
	return use:GetState() == true
end

function Controls.move(): Vector2
	local v: Vector2 = move:GetState()
	if touchMove.Magnitude > 0.05 then
		v = touchMove
	end
	return if v.Magnitude > 1 then v.Unit elseif v.Magnitude < 0.14 then Vector2.zero else v
end

-- radians to turn right and down in this frame
function Controls.look(dt: number): (number, number)
	local s = Controls.sense
	local x, y = 0, 0
	local k: Vector2 = turn:GetState()
	if k.Magnitude > 0.12 then
		x += k.X * 2.4 * dt
		y -= k.Y * 1.5 * dt
	end
	local d = UserInputService:GetMouseDelta()
	x += d.X * 0.0042 * s
	y += d.Y * 0.0036 * s
	x += dragged.X * 0.006 * s
	y += dragged.Y * 0.005 * s
	dragged = Vector2.zero
	return x, y
end

function Controls.play(on: boolean)
	playing = on
end
-- every frame: Studio and menus like to take the mouse back
function Controls.mouse()
	local want = if playing and UserInputService.PreferredInput == Enum.PreferredInput.KeyboardAndMouse
		then Enum.MouseBehavior.LockCenter
		elseif
			UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton2)
		then Enum.MouseBehavior.LockCurrentPosition
		else Enum.MouseBehavior.Default
	if UserInputService.MouseBehavior ~= want then
		UserInputService.MouseBehavior = want
	end
	local icon = not (playing and want == Enum.MouseBehavior.LockCenter)
	if UserInputService.MouseIconEnabled ~= icon then
		UserInputService.MouseIconEnabled = icon
	end
end

-- touch: the left part of the screen walks, the right part looks
local walk: InputObject? = nil
local start = Vector2.zero
UserInputService.InputBegan:Connect(function(i, taken)
	if i.UserInputType == Enum.UserInputType.Touch and not taken and not walk then
		local cam = workspace.CurrentCamera
		if i.Position.X < cam.ViewportSize.X * 0.42 then
			walk = i
			start = Vector2.new(i.Position.X, i.Position.Y)
			local s = Controls.stick
			if s then
				s.Position = UDim2.fromOffset(start.X, start.Y)
				s.Visible = true
			end
		end
	end
end)
UserInputService.InputChanged:Connect(function(i, taken)
	if i.UserInputType ~= Enum.UserInputType.Touch then
		return
	end
	if i == walk then
		local d = (Vector2.new(i.Position.X, i.Position.Y) - start) / 56
		d = if d.Magnitude > 1 then d.Unit else d
		touchMove = Vector2.new(d.X, -d.Y)
		local s = Controls.stick
		local knob = s and s:FindFirstChild("Knob")
		if knob and knob:IsA("Frame") then
			knob.Position = UDim2.new(0.5, d.X * 40, 0.5, d.Y * 40)
		end
	elseif not taken then
		dragged += Vector2.new(i.Delta.X, i.Delta.Y)
	end
end)
UserInputService.InputEnded:Connect(function(i)
	if i == walk then
		walk, touchMove = nil, Vector2.zero
		if Controls.stick then
			Controls.stick.Visible = false
		end
	end
end)

return Controls
