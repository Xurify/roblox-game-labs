--!strict
--[[ Keys, mouse, thumbs and gamepad. Walking is Roblox's own (keys, thumb stick, stick), so it works the way players know.
  Hands.mode(m)            "home" (the clock), "dream" (walk and look), "none"
  Hands.on.use / sleep / turn(steps) / drag(x, y, began) / drop      set once
  Hands.sneaking() -> boolean     Shift or Ctrl held, stick or thumb half way, or the thumb button
  Hands.step(dt)           looks round
  Hands.bind(name, button)        a button on the screen for "use", "sleep" or "sneak" ]]
local Players = game:GetService("Players")
local GuiService = game:GetService("GuiService")
local UserInputService = game:GetService("UserInputService")

local Eye = require(script.Parent.Eye)
local Watch = require(script.Parent.Watch)

local Hands = {}
Hands.on = {
	use = function(_: boolean) end, -- true = a click of the mouse
	sleep = function() end,
	turn = function(_: number) end,
	drag = function(_: number, _: number, _: boolean): boolean
		return false
	end,
	drop = function() end,
}

local mode = "none"
local gui = Players.LocalPlayer:WaitForChild("PlayerGui", 20) :: Instance

local function context(name: string): InputContext
	local c = Instance.new("InputContext")
	c.Name = name
	c.Enabled = false
	c.Parent = gui
	return c
end
local function action(c: InputContext, name: string, keys: { Enum.KeyCode }): InputAction
	local a = Instance.new("InputAction")
	a.Name = name
	a.Type = Enum.InputActionType.Bool
	for _, k in keys do
		local b = Instance.new("InputBinding")
		b.KeyCode = k
		b.Parent = a
	end
	a.Parent = c
	return a
end

local K = Enum.KeyCode
local dream, home = context("DreamKeys"), context("HomeKeys")
local use = action(dream, "Use", { K.E, K.ButtonX })
local click = action(dream, "Click", { K.MouseLeftButton })
local sneak = action(dream, "Sneak", { K.LeftShift, K.LeftControl, K.ButtonL2 })
local sleep = action(home, "Sleep", { K.E, K.Return, K.ButtonA })
local less = action(home, "Less", { K.A, K.Left, K.Down, K.DPadLeft })
local more = action(home, "More", { K.D, K.Right, K.Up, K.DPadRight })
local acts = { use = use, sneak = sneak, sleep = sleep }

function Hands.bind(name: string, button: GuiButton)
	local b = Instance.new("InputBinding")
	b.UIButton = button
	b.Parent = acts[name]
end

use.Pressed:Connect(function()
	if not Watch.testing then
		Hands.on.use(false)
	end
end)
click.Pressed:Connect(function()
	if not Watch.testing then
		Hands.on.use(true)
	end
end)
sleep.Pressed:Connect(function()
	Hands.on.sleep()
end)
less.Pressed:Connect(function()
	Hands.on.turn(-1)
end)
more.Pressed:Connect(function()
	Hands.on.turn(1)
end)

function Hands.mode(m: string)
	mode = m
	dream.Enabled = m == "dream"
	home.Enabled = m == "home"
	GuiService.TouchControlsEnabled = m == "dream"
end

function Hands.sneaking(): boolean
	if sneak:GetState() == true then
		return true
	end
	local c = Players.LocalPlayer.Character
	local h = c and c:FindFirstChildOfClass("Humanoid")
	local d = if h then h.MoveDirection.Magnitude else 0
	return d > 0.05 and d < 0.62
end

function Hands.pad(): boolean
	return UserInputService.PreferredInput == Enum.PreferredInput.Gamepad
end

-- the clock is turned by hand; in the dream a thumb on the free half looks round
local dragging: InputObject? = nil
local thumb: InputObject? = nil
UserInputService.InputBegan:Connect(function(i, taken)
	if i.UserInputType ~= Enum.UserInputType.MouseButton1 and i.UserInputType ~= Enum.UserInputType.Touch then
		return
	end
	if mode == "home" and not taken and Hands.on.drag(i.Position.X, i.Position.Y, true) then
		dragging = i
	elseif mode == "dream" and not taken and i.UserInputType == Enum.UserInputType.Touch then
		thumb = i
	end
end)
UserInputService.InputChanged:Connect(function(i, taken)
	if dragging and (i == dragging or i.UserInputType == Enum.UserInputType.MouseMovement) then
		Hands.on.drag(i.Position.X, i.Position.Y, false)
	elseif thumb and i == thumb then
		Eye.look(i.Delta.X * 1.6, i.Delta.Y * 1.6)
	elseif i.UserInputType == Enum.UserInputType.MouseWheel and not taken then
		if mode == "home" then
			Hands.on.turn(if i.Position.Z > 0 then 1 else -1)
		elseif mode == "dream" then
			Eye.far = math.clamp(Eye.far - i.Position.Z * 1.5, 9, 22)
		end
	end
end)
UserInputService.InputEnded:Connect(function(i)
	if dragging and (i == dragging or i.UserInputType == Enum.UserInputType.MouseButton1) then
		dragging = nil
		Hands.on.drop()
	elseif i == thumb then
		thumb = nil
	end
end)

local stick = Vector2.zero
UserInputService.InputChanged:Connect(function(i)
	if i.KeyCode == K.Thumbstick2 then
		local v = Vector2.new(i.Position.X, i.Position.Y)
		stick = if v.Magnitude < 0.12 then Vector2.zero else v * v.Magnitude
	end
end)

-- the arrow keys come in as number keys on some keyboards
local function held(a: Enum.KeyCode, b: Enum.KeyCode): boolean
	return UserInputService:IsKeyDown(a) or UserInputService:IsKeyDown(b)
end
local turning = 0
function Hands.step(dt: number)
	local locked = mode == "dream" and not Watch.testing
	local want = if locked then Enum.MouseBehavior.LockCenter else Enum.MouseBehavior.Default
	if UserInputService.MouseBehavior ~= want then
		UserInputService.MouseBehavior = want
	end
	if UserInputService.MouseIconEnabled == locked then
		UserInputService.MouseIconEnabled = not locked
	end
	if mode ~= "dream" then
		return
	end
	if locked and UserInputService.MouseBehavior == Enum.MouseBehavior.LockCenter then
		local d = UserInputService:GetMouseDelta()
		if d.Magnitude > 0 then
			Eye.look(d.X, d.Y)
		end
	end
	local left, right = held(K.Left, K.KeypadFour), held(K.Right, K.KeypadSix)
	local key = (if right then 1 else 0) - (if left then 1 else 0)
	turning += (key - turning) * math.min(1, dt * 12)
	if math.abs(turning) > 0.01 or stick.Magnitude > 0 then
		Eye.turn(turning + stick.X, stick.Y, dt)
	end
end

return Hands
