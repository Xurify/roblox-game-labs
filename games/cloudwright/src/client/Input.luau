--!strict
-- Keyboard, mouse, gamepad and touch controls. Desktop shows no buttons at all: keys are taught by the tags
-- in the world. Touch screens get a brass helm wheel of buttons and only the actions that work right now.
local ContextActionService = game:GetService("ContextActionService")
local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Remotes = ReplicatedStorage:WaitForChild("Remotes", 10) :: Folder
local IntentRemote = Remotes:WaitForChild("Intent", 10) :: RemoteEvent

local ShipMotion = require(ReplicatedStorage:WaitForChild("Shared", 10).Sim.ShipMotion)

local Art = require(script.Parent.Art)
local Icons = require(script.Parent.Kit.Icons)
local Motion = require(script.Parent.Kit.Motion)
local Paint = require(script.Parent.Kit.Paint)
local Screen = require(script.Parent.Kit.Screen)
local Sfx = require(script.Parent.Kit.Sfx)
local ShipCarry = require(script.Parent.ShipCarry)
local Look = require(script.Parent.ui.Look)

local Input = {
	-- True while the title, a menu or a swing owns the keys.
	blocked = false,
	onToggleHangar = function() end,
	onToggleBazaar = function() end,
	onClose = function() end,
	onSwing = function() end,
	-- Which crate the rope corners are closed on, so the winch takes the one the captain sees.
	aim = function(): string?
		return nil
	end,
	-- Enter or A on an open page. Returns true when the page took it.
	onConfirm = nil :: (() -> boolean)?,
	-- The wheel is holding a course by itself (a page cast the ship off).
	onCourseHeld = function(_arrived: boolean) end,
	-- In the air every action key means "let go now".
	swinging = false,
}

local keyThrottle, keySteer, keyLift = 0, 0, 0
local stickThrottle, stickSteer, padLift = 0, 0, 0
local touch = { fwd = false, rev = false, left = false, right = false, up = false, down = false }
local cruiseThrottle = 0
local course: { to: Vector3, until_: number }? = nil
local lastSent = { throttle = 0, steer = 0, lift = 0 }
local sendAccumulator = 0

local touchRoot: Frame? = nil
local helmPad: Frame? = nil
type Round = { button: ImageButton, icon: TextLabel, label: TextLabel }
local actions: { [string]: Round } = {}

local function round(
	parent: Instance,
	name: string,
	icon: string,
	size: number,
	x: number,
	y: number,
	word: string?
): Round
	local b = Instance.new("ImageButton")
	b.Name = name
	b.AutoButtonColor = false
	b.AnchorPoint = Vector2.new(0.5, 0.5)
	b.Position = UDim2.fromOffset(x, y)
	b.Size = UDim2.fromOffset(size + 10, size + 10)
	Paint.apply(b, Look.plate("leather"), size / 130)
	b.Parent = parent
	local i = Icons.make(b, icon, math.floor(size * 0.46), Art.Cream)
	i.AnchorPoint = Vector2.new(0.5, 0.5)
	i.Position = UDim2.fromScale(0.5, if word then 0.4 else 0.49)
	local l = Look.text(b, word or "", 14, Art.Cream, true)
	l.AnchorPoint = Vector2.new(0.5, 0.5)
	l.Position = UDim2.fromScale(0.5, 0.72)
	l.Size = UDim2.fromScale(1, 0.2)
	Look.centre(l)
	return { button = b, icon = i, label = l }
end

local function hold(r: Round, id: string)
	r.button.InputBegan:Connect(function(input)
		if
			input.UserInputType == Enum.UserInputType.Touch
			or input.UserInputType == Enum.UserInputType.MouseButton1
		then
			(touch :: any)[id] = true
			Motion.spring(Motion.scaleOf(r.button), { Scale = 0.88 }, 9, 0.7)
		end
	end)
	r.button.InputEnded:Connect(function(input)
		if
			input.UserInputType == Enum.UserInputType.Touch
			or input.UserInputType == Enum.UserInputType.MouseButton1
		then
			(touch :: any)[id] = false
			Motion.spring(Motion.scaleOf(r.button), { Scale = 1 }, 6, 0.45)
		end
	end)
end

local function press(r: Round, fn: () -> ())
	Motion.button(r.button, { hover = 1.04, down = 0.88 })
	r.button.Activated:Connect(function()
		Sfx.play("tap")
		fn()
	end)
end

local function refresh()
	local piloting = ShipCarry.isPiloting()
	if helmPad then
		helmPad.Visible = piloting
		-- The built-in walking thumbstick would sit under the helm pad.
		GuiService.TouchControlsEnabled = not piloting
	end
	local helm = actions.Mode
	if helm then
		Icons.set(helm.icon, if piloting then "person-standing" else "compass")
		helm.label.Text = if piloting then "Walk" else "Helm"
	end
end

function Input.togglePiloting()
	local now = not ShipCarry.isPiloting()
	if not now then
		-- The ship keeps its way on when you step off the wheel.
		local t = math.clamp(keyThrottle + stickThrottle + (if touch.fwd then 1 else 0), -1, 1)
		cruiseThrottle = if t > 0.1 then t else 0.35
	else
		cruiseThrottle = 0
	end
	ShipCarry.setPiloting(now)
	refresh()
end

function Input.updateState(state: { [string]: any })
	if not touchRoot then
		return
	end
	local held = tonumber(state.holdCount) or 0
	actions.Bank.button.Visible = state.canDock == true and held > 0
	actions.Patch.button.Visible = (tonumber(state.breaches) or 0) > 0
	actions.Fire.button.Visible = (tonumber(state.mounts) or 0) > 0
	local aboard = ShipCarry.getAttachedShipId() ~= nil
	actions.Recall.button.Visible = not aboard
	local l = state.lantern
	if type(l) == "table" then
		-- Offered where it does something: out in the open while you carry it, or alongside while it burns.
		actions.Lantern.button.Visible = aboard
			and not actions.Bank.button.Visible
			and not actions.Patch.button.Visible
			and (l.near == true or (l.lit ~= true and l.clear == true))
		actions.Lantern.label.Text = if l.near then "Take in" else "Lantern"
	end
end

-- Swing.luau tells us when the strongbox is in reach.
function Input.canSwing(on: boolean)
	if actions.Swing then
		actions.Swing.button.Visible = on
	end
end

function Input.showTouch(on: boolean)
	if touchRoot then
		touchRoot.Visible = on
	end
end

-- Holds a course for a few seconds, so a chosen voyage starts by itself. Any touch of the wheel ends it.
function Input.sailTo(to: Vector3, seconds: number)
	if not ShipCarry.isPiloting() then
		Input.togglePiloting()
	end
	course = { to = to, until_ = os.clock() + seconds }
end

function Input.holdingCourse(): boolean
	return course ~= nil
end

local function down(...: Enum.KeyCode): number
	for _, code in { ... } do
		if UserInputService:IsKeyDown(code) then
			return 1
		end
	end
	return 0
end

local function readKeys()
	if Input.blocked or UserInputService:GetFocusedTextBox() then
		keyThrottle, keySteer, keyLift = 0, 0, 0
		return
	end
	local K = Enum.KeyCode
	keyThrottle = down(K.W, K.Up) - down(K.S, K.Down)
	keySteer = down(K.A, K.Left) - down(K.D, K.Right)
	keyLift = down(K.Q, K.Space) - down(K.Z, K.LeftShift)
end

local function intent(name: string)
	return function()
		if not Input.blocked then
			IntentRemote:FireServer(name, {})
		end
	end
end

local function buildTouch()
	local gui = Screen.layer("CloudwrightControls", 12)
	local rootFrame = Look.box(gui, 0, 0)
	rootFrame.Size = UDim2.fromScale(1, 1)
	rootFrame.Name = "Touch"
	touchRoot = rootFrame
	local pad = Look.box(rootFrame, 300, 200, UDim2.new(0, 16, 1, -14), Vector2.new(0, 1))
	pad.Name = "HelmPad"
	helmPad = pad
	hold(round(pad, "Left", "arrow-large-left", 72, 40, 130), "left")
	hold(round(pad, "Right", "arrow-large-right", 72, 196, 130), "right")
	hold(round(pad, "Fwd", "arrow-large-up", 72, 118, 84), "fwd")
	hold(round(pad, "Rev", "arrow-large-down", 60, 118, 164), "rev")
	hold(round(pad, "Up", "cloud", 58, 266, 66, "Climb"), "up")
	hold(round(pad, "Down", "cloud", 58, 266, 164, "Dive"), "down")
	local right = Look.box(rootFrame, 300, 200, UDim2.new(1, -16, 1, -14), Vector2.new(1, 1))
	right.Name = "ActionCluster"
	actions.Grapple = round(right, "Grapple", "flag", 88, 250, 150, "Grapple")
	actions.Mode = round(right, "Mode", "person-standing", 64, 158, 168, "Walk")
	actions.Fire = round(right, "Fire", "flame", 64, 168, 88, "Fire")
	actions.Swing = round(right, "Swing", "lightning-bolt", 72, 254, 54, "Swing")
	actions.Bank = round(right, "Bank", "bell", 80, 84, 110, "Bell")
	actions.Patch = round(right, "Patch", "hammer-code", 60, 92, 64, "Patch")
	actions.Recall = round(right, "Recall", "arrow-large-up", 72, 40, 72, "Board")
	actions.Lantern = round(right, "Lantern", "flame", 62, 100, 96, "Lantern")
	press(actions.Grapple, function()
		if not Input.blocked then
			IntentRemote:FireServer("grapple", { crateId = Input.aim() })
		end
	end)
	press(actions.Mode, Input.togglePiloting)
	press(actions.Fire, intent("fire"))
	press(actions.Bank, intent("bank"))
	press(actions.Patch, intent("patchBreach"))
	press(actions.Recall, intent("recallToDeck"))
	press(actions.Lantern, intent("lantern"))
	press(actions.Swing, function()
		Input.onSwing()
	end)
	for _, id in { "Fire", "Swing", "Bank", "Patch", "Recall", "Lantern" } do
		actions[id].button.Visible = false
	end
	rootFrame.Visible = false
	refresh()
end

function Input.start()
	if UserInputService.TouchEnabled then
		buildTouch()
	end

	UserInputService.InputBegan:Connect(function(input: InputObject, processed: boolean)
		local K = Enum.KeyCode
		local code = input.KeyCode
		if UserInputService:GetFocusedTextBox() then
			return
		end
		if code == K.H or code == K.DPadDown or code == K.Tab then
			Input.onToggleHangar()
			return
		elseif code == K.M then
			Input.onToggleBazaar()
			return
		elseif code == K.Backspace or (code == K.ButtonB and Input.blocked) then
			Input.onClose()
			return
		end
		if (code == K.Return or code == K.KeypadEnter or code == K.ButtonA) and not Input.swinging then
			local confirm = Input.onConfirm
			if confirm and confirm() then
				return
			end
		end
		if code == K.G or code == K.ButtonR1 then
			Input.onSwing()
			return
		end
		if
			Input.swinging
			and (
				code == K.F
				or code == K.Space
				or code == K.ButtonA
				or code == K.ButtonX
				or input.UserInputType == Enum.UserInputType.MouseButton1
				or (input.UserInputType == Enum.UserInputType.Touch and not processed)
			)
		then
			Input.onSwing()
			return
		end
		if processed or Input.blocked then
			return
		end
		if code == K.F or code == K.ButtonX or input.UserInputType == Enum.UserInputType.MouseButton1 then
			IntentRemote:FireServer("grapple", { crateId = Input.aim() })
		elseif code == K.X or code == K.ButtonR2 then
			IntentRemote:FireServer("fire", {})
		elseif code == K.E or code == K.ButtonY then
			Input.togglePiloting()
		elseif code == K.B or code == K.DPadUp then
			IntentRemote:FireServer("bank", {})
		elseif code == K.P or code == K.DPadLeft then
			IntentRemote:FireServer("patchBreach", {})
		elseif code == K.R or code == K.DPadRight then
			IntentRemote:FireServer("recallToDeck", {})
		elseif code == K.L or code == K.ButtonL1 then
			IntentRemote:FireServer("lantern", {})
		elseif code == K.ButtonA then
			padLift = 1
		elseif code == K.ButtonB then
			padLift = -1
		end
	end)
	UserInputService.InputEnded:Connect(function(input: InputObject)
		if input.KeyCode == Enum.KeyCode.ButtonA or input.KeyCode == Enum.KeyCode.ButtonB then
			padLift = 0
		end
	end)
	UserInputService.InputChanged:Connect(function(input: InputObject)
		if input.KeyCode == Enum.KeyCode.Thumbstick1 then
			local p = input.Position
			stickThrottle = if math.abs(p.Y) > 0.18 then p.Y else 0
			stickSteer = if math.abs(p.X) > 0.18 then -p.X else 0
		end
	end)

	-- At the wheel, Space climbs instead of jumping overboard.
	ContextActionService:BindActionAtPriority("CloudwrightHelmSink", function()
		if ShipCarry.isPiloting() then
			return Enum.ContextActionResult.Sink
		end
		return Enum.ContextActionResult.Pass
	end, false, Enum.ContextActionPriority.High.Value, Enum.KeyCode.Space)

	-- Helm orders go out on change and at least every 0.15 s.
	RunService.Heartbeat:Connect(function(dt: number)
		readKeys()
		local piloting = ShipCarry.isPiloting()
		local throttle, steer, lift = cruiseThrottle, 0, 0
		if piloting then
			local t, b = touch, Input.blocked
			throttle = if b
				then 0
				else math.clamp(
					keyThrottle + stickThrottle + (if t.fwd then 1 else 0) - (if t.rev then 1 else 0),
					-1,
					1
				)
			steer = if b
				then 0
				else math.clamp(
					keySteer + stickSteer + (if t.left then 1 else 0) - (if t.right then 1 else 0),
					-1,
					1
				)
			lift = if b
				then 0
				else math.clamp(keyLift + padLift + (if t.up then 1 else 0) - (if t.down then 1 else 0), -1, 1)
		end
		if course then
			local _, stats, s = ShipCarry.read()
			local took = math.abs(throttle) + math.abs(steer) + math.abs(lift) > 0.1
			if took or not piloting or Input.blocked or not s or not stats then
				course = nil
			else
				local to = course.to
				local left = (to - Vector3.new(s.x, s.y, s.z)).Magnitude
				if left < 95 or os.clock() > course.until_ then
					course = nil
					Input.onCourseHeld(left < 95)
				else
					local c = ShipMotion.steerToward(s, to.X, to.Y, to.Z, stats, 80)
					throttle, steer, lift = c.throttle, c.steer, c.lift
				end
			end
		end
		ShipCarry.setLocalControls({ throttle = throttle, steer = steer, lift = lift })
		sendAccumulator += dt
		local changed = math.abs(throttle - lastSent.throttle) > 0.05
			or math.abs(steer - lastSent.steer) > 0.05
			or math.abs(lift - lastSent.lift) > 0.05
		if changed or sendAccumulator >= 0.15 then
			sendAccumulator = 0
			lastSent = { throttle = throttle, steer = steer, lift = lift }
			IntentRemote:FireServer("helm", lastSent)
		end
	end)
end

return Input
