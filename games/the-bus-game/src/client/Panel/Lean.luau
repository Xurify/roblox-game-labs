--!strict
--[[ Lean: my head goes down to the control panel and comes back. No screen, no menu: the bus rolls on, everything is heard, and
the road stays visible above the board. The mouse, a finger or a stick presses the real switches.
Only the picture moves (Moments/Rig), and only while nothing else has it: whoever takes the picture ends this at once.

  Lean.start(deps)       { press = fn(switch), may = fn(switch) -> boolean, told = fn(on) }
  Lean.enter(), Lean.leave()
  Lean.on, Lean.chosen   is it leaning, and the switch under the pointer
  Lean.k                 0 to 1, for my paws: they are not in the picture meanwhile
  Lean.step(dt)          once a frame, before the picture
  Lean.above() -> number   the middle of the free strip over the board, as a share of the screen: there the words stand ]]
local ContextActionService = game:GetService("ContextActionService")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local BusPlan = require(ReplicatedStorage.Shared.BusPlan)
local Dash = require(ReplicatedStorage.Shared.Sim.Dash)
local Hands = require(script.Parent.Parent.Hands)
local Rig = require(script.Parent.Parent.Moments.Rig)

local Lean = {}
Lean.on = false
Lean.chosen = nil :: string?
Lean.k = 0

local SECONDS = 0.22
local PICK = "PanelPick"
local THUMB = 42 -- pixels to the right on a small touch screen, clear of the thumbs that steer (tests/dash.spec)
type Deps = { press: (string) -> (), may: (string) -> boolean, told: (boolean) -> () }
local D: Deps = {
	press = function(_) end,
	may = function(_)
		return true
	end,
	told = function(_) end,
}

local gui: ScreenGui? = nil
local view: Dash.View = Dash.view(1920, 1080)
local wasDriving = false
local since, walked = 0, 0
local faced: CFrame? = nil
local pointer = Vector2.zero -- where the mouse was
local pushed = false -- the stick has to come back to the middle before it moves on

local function touch(): boolean
	return UserInputService.PreferredInput == Enum.PreferredInput.Touch
end
local function pad(): boolean
	return UserInputService.PreferredInput == Enum.PreferredInput.Gamepad
end
local function look()
	local cam = workspace.CurrentCamera
	local size = if cam then cam.ViewportSize else Vector2.new(1920, 1080)
	if size.X > 10 and size.Y > 10 then
		view = Dash.view(size.X, size.Y, if touch() and Hands.driving then THUMB else 0)
	end
end
-- the picture while leaning: straight at the board, a little above its middle
local pose = table.create(7, 0)
local function track(_: number): { number }
	local at = BusPlan.PANEL * CFrame.new(view.right, view.up, view.away)
	return Rig.pose(at.Position, at.Position + at.LookVector, 0, view.fov, pose)
end

-- From a pixel of the screen into what is SHOWN. While the head leans the camera itself is somewhere else for most of a frame:
-- Roblox gets my real head back before it looks at the mouse (Rig.before)
local function through(x: number, y: number): Ray
	local half = math.tan(math.rad(Rig.fov) / 2)
	local d = Vector3.new((x - view.wide / 2) / view.high * 2 * half, (view.high / 2 - y) / view.high * 2 * half, -1)
	return Ray.new(Rig.shown.Position, Rig.shown:VectorToWorldSpace(d).Unit)
end
-- which switch lies under a ray into the world
local function under(ray: Ray): string?
	local from = BusPlan.PANEL:PointToObjectSpace(ray.Origin)
	local d = BusPlan.PANEL:VectorToObjectSpace(ray.Direction)
	if math.abs(d.Z) < 1e-4 then
		return nil
	end
	-- the caps stand out a little
	local k = (0.12 - from.Z) / d.Z
	if k <= 0 then
		return nil
	end
	local s = Dash.hit(from.X + d.X * k, from.Y + d.Y * k)
	return if s and s.job then s.id else nil
end
Lean.under = under
local function onBoard(ray: Ray): boolean
	local from = BusPlan.PANEL:PointToObjectSpace(ray.Origin)
	local d = BusPlan.PANEL:VectorToObjectSpace(ray.Direction)
	local k = if math.abs(d.Z) < 1e-4 then -1 else -from.Z / d.Z
	return k > 0
		and math.abs(from.X + d.X * k) < Dash.WIDE / 2 + 0.05
		and math.abs(from.Y + d.Y * k) < Dash.HIGH / 2 + 0.05
end

local function press(id: string?)
	if id and D.may(id) then
		D.press(id)
	end
end
local function tapped(position: Vector3)
	if not Lean.on or since < 0.12 then
		return
	end
	-- the place of a finger is counted from below the bar of Roblox, the picture from the edge of the screen
	local inset = GuiService:GetGuiInset()
	local ray = through(position.X + inset.X, position.Y + inset.Y)
	local id = under(ray)
	if id then
		Lean.chosen = id
		press(id)
	elseif not onBoard(ray) then
		Lean.leave() -- looked away
	end
end

-- a sheet of glass over the whole screen: it frees the mouse and catches the finger. The thumb buttons lie above it
local function glass(): ScreenGui
	local old = gui
	if old then
		return old
	end
	local g = Instance.new("ScreenGui")
	g.Name = "PanelGlass"
	g.ResetOnSpawn = false
	g.IgnoreGuiInset = true
	g.DisplayOrder = 2
	g.Enabled = false
	local b = Instance.new("TextButton")
	b.Name = "Glass"
	b.Text = ""
	b.AutoButtonColor = false
	b.BackgroundTransparency = 1
	b.Size = UDim2.fromScale(1, 1)
	b.Modal = true
	b.Selectable = false
	b.Parent = g
	b.InputBegan:Connect(function(input)
		if
			input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch
		then
			tapped(input.Position)
		end
	end)
	g.Parent = Players.LocalPlayer:WaitForChild("PlayerGui", 10)
	gui = g
	return g
end

local STEPS: { [Enum.KeyCode]: { number } } = {
	[Enum.KeyCode.DPadLeft] = { -1, 0 },
	[Enum.KeyCode.DPadRight] = { 1, 0 },
	[Enum.KeyCode.DPadUp] = { 0, 1 },
	[Enum.KeyCode.DPadDown] = { 0, -1 },
	[Enum.KeyCode.Left] = { -1, 0 },
	[Enum.KeyCode.Right] = { 1, 0 },
	[Enum.KeyCode.Up] = { 0, 1 },
	[Enum.KeyCode.Down] = { 0, -1 },
}
-- the right stick, the cross and the arrow keys walk over the switches, A or Space presses. The left stick still steers
local function pick(_: string, step: Enum.UserInputState, input: InputObject): Enum.ContextActionResult
	if not Lean.on then
		return Enum.ContextActionResult.Pass
	end
	local id = Lean.chosen or "A"
	if input.KeyCode == Enum.KeyCode.Thumbstick2 then
		local x, y = input.Position.X, input.Position.Y
		if math.max(math.abs(x), math.abs(y)) < 0.35 then
			pushed = false
		elseif not pushed and math.max(math.abs(x), math.abs(y)) > 0.6 then
			pushed = true
			Lean.chosen = if math.abs(x) > math.abs(y)
				then Dash.beside(id, math.sign(x), 0)
				else Dash.beside(id, 0, math.sign(y))
		end
	elseif step == Enum.UserInputState.Begin then
		local go = STEPS[input.KeyCode]
		if go then
			Lean.chosen = Dash.beside(id, go[1], go[2])
		else
			press(Lean.chosen)
		end
	end
	return Enum.ContextActionResult.Sink
end

function Lean.start(deps: Deps)
	D = deps
end
function Lean.enter()
	if Lean.on or not Rig.free() or not Hands.isFree() then
		return
	end
	look()
	Lean.on, since, walked, wasDriving, faced = true, 0, 0, Hands.driving, nil
	Lean.chosen = if pad() then "A" else nil
	Hands.leaning, Rig.outside = true, false
	glass().Enabled = true
	UserInputService.MouseIconEnabled = not touch()
	ContextActionService:BindActionAtPriority(
		PICK,
		pick,
		false,
		Enum.ContextActionPriority.High.Value + 50,
		Enum.KeyCode.Thumbstick2,
		Enum.KeyCode.DPadLeft,
		Enum.KeyCode.DPadRight,
		Enum.KeyCode.DPadUp,
		Enum.KeyCode.DPadDown,
		Enum.KeyCode.Left,
		Enum.KeyCode.Right,
		Enum.KeyCode.Up,
		Enum.KeyCode.Down,
		Enum.KeyCode.ButtonA,
		Enum.KeyCode.Space
	)
	Rig.track(track, SECONDS)
	D.told(true)
end
function Lean.leave()
	if not Lean.on then
		return
	end
	Lean.on, Lean.chosen = false, nil
	Hands.leaning = false
	ContextActionService:UnbindAction(PICK)
	if gui then
		gui.Enabled = false
	end
	if Hands.isFree() then
		UserInputService.MouseIconEnabled = false
	end
	-- somebody else may have the picture by now: then it is not ours to give back
	if Rig.owns(track) then
		Rig.track(nil, SECONDS)
	end
	D.told(false)
end

function Lean.above(): number
	return math.clamp(Dash.top(view) / view.high - 0.085, 0.08, 0.5)
end
function Lean.step(dt: number)
	Lean.k += ((if Lean.on then 1 else 0) - Lean.k) * (1 - math.exp(-dt * (if Lean.on then 18 else 9)))
	if not Lean.on then
		return
	end
	since += dt
	look()
	-- another moment took the picture, the seat is gone, a door opened: it is over
	if not Rig.owns(track) or Hands.curled or not Hands.isFree() or Hands.isAway() or Hands.driving ~= wasDriving then
		Lean.leave()
		return
	end
	-- walked away. Whoever drives steers with the same keys and stays
	local c = Players.LocalPlayer.Character
	local h = c and c:FindFirstChildOfClass("Humanoid")
	walked = if not Hands.driving and h and h.MoveDirection.Magnitude > 0.3 then walked + dt else 0
	-- looked away: my real head turns on under the picture
	local head = Rig.head
	faced = faced or (if since > 0.1 then head else nil)
	local turned = faced ~= nil and (faced :: CFrame).LookVector:Dot(head.LookVector) < 0.94
	if walked > 0.12 or turned then
		Lean.leave()
		return
	end
	if UserInputService.PreferredInput == Enum.PreferredInput.KeyboardAndMouse then
		local at = UserInputService:GetMouseLocation()
		-- the arrow keys may have chosen one: the mouse takes over when it moves. (GetMouseDelta says 0 while the mouse is free)
		local id = under(through(at.X, at.Y))
		if at ~= pointer or Lean.chosen == nil then
			Lean.chosen, pointer = id, at
		end
	end
end

return Lean
