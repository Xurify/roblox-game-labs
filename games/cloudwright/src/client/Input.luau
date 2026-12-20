--!strict
-- Unified Keyboard, Mouse, Gamepad & Mobile Touch controls.
-- Every mobile button is >= 56px thumb-sized. Starts in Helm mode so players
-- fly within seconds of spawning; tapping Walk/Helm (E) lets you walk & jump
-- freely across your moving, banking deck while the ship holds cruise!

local ContextActionService = game:GetService("ContextActionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Remotes = ReplicatedStorage:WaitForChild("Remotes", 10) :: Folder
local IntentRemote = Remotes:WaitForChild("Intent", 10) :: RemoteEvent

local ShipCarry = require(script.Parent.ShipCarry)

local Input = {}

local localPlayer = Players.LocalPlayer

-- Keyboard + touch helm inputs
local keyThrottle = 0
local keySteer = 0
local keyLift = 0
local touchThrottle = 0
local touchSteer = 0
local touchLift = 0
local cruiseThrottle = 0

local lastSent = { throttle = 0, steer = 0, lift = 0 }
local sendAccumulator = 0

-- Callbacks wired by Main.client.luau
Input.onToggleHangar = function() end
Input.onToggleBazaar = function() end

-- Dynamic mobile button references updated by latest server state
local helmPadFrame: Frame? = nil
local modeButton: TextButton? = nil
local bankButton: TextButton? = nil
local patchButton: TextButton? = nil
local recallButton: TextButton? = nil
local grappleButton: TextButton? = nil
local fireButton: TextButton? = nil

local function makeThumbButton(
	parent: Instance,
	name: string,
	text: string,
	size: UDim2,
	pos: UDim2,
	anchor: Vector2,
	bgColor: Color3
): TextButton
	local btn = Instance.new("TextButton")
	btn.Name = name
	btn.Size = size
	btn.Position = pos
	btn.AnchorPoint = anchor
	btn.BackgroundColor3 = bgColor
	btn.BackgroundTransparency = 0.14
	btn.TextColor3 = Color3.fromRGB(255, 255, 255)
	btn.Font = Enum.Font.GothamBold
	btn.TextSize = 15
	btn.TextWrapped = true
	btn.Text = text
	btn.AutoButtonColor = true
	btn.Parent = parent

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 12)
	corner.Parent = btn

	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.fromRGB(255, 255, 255)
	stroke.Transparency = 0.65
	stroke.Thickness = 1.5
	stroke.Parent = btn

	return btn
end

local function bindHoldButton(btn: TextButton, onChange: (boolean) -> ())
	btn.InputBegan:Connect(function(input: InputObject)
		if
			input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch
		then
			onChange(true)
		end
	end)
	btn.InputEnded:Connect(function(input: InputObject)
		if
			input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch
		then
			onChange(false)
		end
	end)
end

local function refreshModeVisuals()
	local piloting = ShipCarry.isPiloting()
	if modeButton then
		modeButton.Text = if piloting then "Walk Deck\n(E)" else "Take Helm\n(E)"
		modeButton.BackgroundColor3 = if piloting then Color3.fromRGB(54, 124, 186) else Color3.fromRGB(196, 128, 44)
	end
	if helmPadFrame then
		-- Show touch helm pad when piloting on touch screens (or compactly on desktop too so anyone can click)
		helmPadFrame.Visible = piloting
	end
end

function Input.togglePiloting()
	local nowPiloting = not ShipCarry.isPiloting()
	if not nowPiloting then
		-- Preserve forward cruise speed when stepping off the helm so player can walk a moving deck!
		local currentT = math.clamp(keyThrottle + touchThrottle, -1, 1)
		cruiseThrottle = if currentT > 0.1 then currentT else cruiseThrottle
	else
		cruiseThrottle = 0
	end
	ShipCarry.setPiloting(nowPiloting)
	refreshModeVisuals()
end

function Input.updateState(state: { [string]: any })
	if bankButton then
		local canDock = state.canDock == true
		bankButton.Visible = canDock or (tonumber(state.holdCount) or 0) > 0
		bankButton.BackgroundColor3 = if canDock then Color3.fromRGB(46, 178, 108) else Color3.fromRGB(68, 86, 102)
		bankButton.Text = if canDock
			then string.format("BANK (%d)\n[B]", tonumber(state.holdCount) or 0)
			else string.format("Dock %dm", tonumber(state.dockDist) or 0)
	end
	if patchButton then
		local breaches = tonumber(state.breaches) or 0
		patchButton.Visible = breaches > 0
		patchButton.Text = string.format("Patch (%d)\n[P]", breaches)
	end
	if fireButton then
		local mounts = tonumber(state.mounts) or 0
		fireButton.Text = if mounts > 0 then "Fire\n[X]" else "No Guns\n[H]"
		fireButton.BackgroundColor3 = if mounts > 0 then Color3.fromRGB(204, 78, 56) else Color3.fromRGB(92, 92, 102)
	end
	if grappleButton then
		grappleButton.Text =
			string.format("Grapple\n[F] %d/%d", tonumber(state.holdCount) or 0, tonumber(state.cargoMax) or 8)
	end
	if recallButton then
		recallButton.Visible = ShipCarry.getAttachedShipId() == nil
	end
end

local function readKeyboardHelm()
	if UserInputService:GetFocusedTextBox() then
		keyThrottle, keySteer, keyLift = 0, 0, 0
		return
	end
	local fwd = if UserInputService:IsKeyDown(Enum.KeyCode.W) or UserInputService:IsKeyDown(Enum.KeyCode.Up)
		then 1
		else 0
	local rev = if UserInputService:IsKeyDown(Enum.KeyCode.S) or UserInputService:IsKeyDown(Enum.KeyCode.Down)
		then 1
		else 0
	local left = if UserInputService:IsKeyDown(Enum.KeyCode.A) or UserInputService:IsKeyDown(Enum.KeyCode.Left)
		then 1
		else 0
	local right = if UserInputService:IsKeyDown(Enum.KeyCode.D) or UserInputService:IsKeyDown(Enum.KeyCode.Right)
		then 1
		else 0
	local up = if UserInputService:IsKeyDown(Enum.KeyCode.Q) or UserInputService:IsKeyDown(Enum.KeyCode.Space)
		then 1
		else 0
	local down = if UserInputService:IsKeyDown(Enum.KeyCode.Z)
			or UserInputService:IsKeyDown(Enum.KeyCode.LeftShift)
		then 1
		else 0

	keyThrottle = fwd - rev
	keySteer = left - right
	keyLift = up - down
end

function Input.start()
	local playerGui = localPlayer:WaitForChild("PlayerGui", 10)
	if not playerGui then
		return
	end

	local gui = Instance.new("ScreenGui")
	gui.Name = "CloudwrightControls"
	gui.ResetOnSpawn = false
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Parent = playerGui

	-- === BOTTOM-LEFT: THUMB-FRIENDLY HELM PAD (>= 56px buttons) ===
	local pad = Instance.new("Frame")
	pad.Name = "HelmPad"
	pad.Size = UDim2.fromOffset(204, 190)
	pad.Position = UDim2.new(0, 14, 1, -16)
	pad.AnchorPoint = Vector2.new(0, 1)
	pad.BackgroundTransparency = 1
	pad.Parent = gui
	helmPadFrame = pad

	local btnFwd = makeThumbButton(
		pad,
		"Fwd",
		"FWD\nW",
		UDim2.fromOffset(60, 58),
		UDim2.fromOffset(64, 0),
		Vector2.new(0, 0),
		Color3.fromRGB(48, 134, 198)
	)
	local btnRev = makeThumbButton(
		pad,
		"Rev",
		"REV\nS",
		UDim2.fromOffset(60, 58),
		UDim2.fromOffset(64, 126),
		Vector2.new(0, 0),
		Color3.fromRGB(72, 92, 114)
	)
	local btnLeft = makeThumbButton(
		pad,
		"Left",
		"LEFT\nA",
		UDim2.fromOffset(60, 58),
		UDim2.fromOffset(0, 63),
		Vector2.new(0, 0),
		Color3.fromRGB(58, 118, 172)
	)
	local btnRight = makeThumbButton(
		pad,
		"Right",
		"RIGHT\nD",
		UDim2.fromOffset(60, 58),
		UDim2.fromOffset(128, 63),
		Vector2.new(0, 0),
		Color3.fromRGB(58, 118, 172)
	)
	local btnUp = makeThumbButton(
		pad,
		"Up",
		"CLIMB\nQ",
		UDim2.fromOffset(58, 56),
		UDim2.fromOffset(146, 0),
		Vector2.new(0, 0),
		Color3.fromRGB(64, 148, 128)
	)
	local btnDown = makeThumbButton(
		pad,
		"Down",
		"DIVE\nZ",
		UDim2.fromOffset(58, 56),
		UDim2.fromOffset(146, 128),
		Vector2.new(0, 0),
		Color3.fromRGB(88, 108, 128)
	)

	local holdState = { fwd = false, rev = false, left = false, right = false, up = false, down = false }
	local function syncTouch()
		touchThrottle = (if holdState.fwd then 1 else 0) - (if holdState.rev then 1 else 0)
		touchSteer = (if holdState.left then 1 else 0) - (if holdState.right then 1 else 0)
		touchLift = (if holdState.up then 1 else 0) - (if holdState.down then 1 else 0)
	end
	bindHoldButton(btnFwd, function(down)
		holdState.fwd = down
		syncTouch()
	end)
	bindHoldButton(btnRev, function(down)
		holdState.rev = down
		syncTouch()
	end)
	bindHoldButton(btnLeft, function(down)
		holdState.left = down
		syncTouch()
	end)
	bindHoldButton(btnRight, function(down)
		holdState.right = down
		syncTouch()
	end)
	bindHoldButton(btnUp, function(down)
		holdState.up = down
		syncTouch()
	end)
	bindHoldButton(btnDown, function(down)
		holdState.down = down
		syncTouch()
	end)

	-- === BOTTOM-RIGHT: ACTION THUMB CLUSTER (>= 56px buttons) ===
	local actions = Instance.new("Frame")
	actions.Name = "ActionCluster"
	actions.Size = UDim2.fromOffset(230, 198)
	actions.Position = UDim2.new(1, -14, 1, -16)
	actions.AnchorPoint = Vector2.new(1, 1)
	actions.BackgroundTransparency = 1
	actions.Parent = gui

	local btnGrapple = makeThumbButton(
		actions,
		"Grapple",
		"Grapple\n[F]",
		UDim2.fromOffset(82, 74),
		UDim2.fromScale(1, 1),
		Vector2.new(1, 1),
		Color3.fromRGB(224, 162, 42)
	)
	btnGrapple.Activated:Connect(function()
		IntentRemote:FireServer("grapple", {})
	end)
	grappleButton = btnGrapple

	local btnFire = makeThumbButton(
		actions,
		"Fire",
		"Fire\n[X]",
		UDim2.fromOffset(68, 66),
		UDim2.new(1, -90, 1, 0),
		Vector2.new(1, 1),
		Color3.fromRGB(204, 78, 56)
	)
	btnFire.Activated:Connect(function()
		IntentRemote:FireServer("fire", {})
	end)
	fireButton = btnFire

	local btnMode = makeThumbButton(
		actions,
		"Mode",
		"Walk Deck\n(E)",
		UDim2.fromOffset(82, 58),
		UDim2.new(1, 0, 1, -82),
		Vector2.new(1, 1),
		Color3.fromRGB(54, 124, 186)
	)
	btnMode.Activated:Connect(Input.togglePiloting)
	modeButton = btnMode

	local btnBank = makeThumbButton(
		actions,
		"Bank",
		"BANK\n[B]",
		UDim2.fromOffset(118, 58),
		UDim2.new(1, -90, 1, -82),
		Vector2.new(1, 1),
		Color3.fromRGB(46, 178, 108)
	)
	btnBank.Activated:Connect(function()
		IntentRemote:FireServer("bank", {})
	end)
	bankButton = btnBank

	local btnHangar = makeThumbButton(
		actions,
		"Hangar",
		"Hangar\n[H]",
		UDim2.fromOffset(74, 56),
		UDim2.new(1, 0, 1, -146),
		Vector2.new(1, 1),
		Color3.fromRGB(84, 96, 168)
	)
	btnHangar.Activated:Connect(function()
		Input.onToggleHangar()
	end)

	local btnBazaar = makeThumbButton(
		actions,
		"Bazaar",
		"Bazaar\n[M]",
		UDim2.fromOffset(74, 56),
		UDim2.new(1, -82, 1, -146),
		Vector2.new(1, 1),
		Color3.fromRGB(154, 92, 174)
	)
	btnBazaar.Activated:Connect(function()
		Input.onToggleBazaar()
	end)

	local btnPatch = makeThumbButton(
		actions,
		"Patch",
		"Patch\n[P]",
		UDim2.fromOffset(68, 56),
		UDim2.new(1, -162, 1, -146),
		Vector2.new(1, 1),
		Color3.fromRGB(224, 72, 58)
	)
	btnPatch.Visible = false
	btnPatch.Activated:Connect(function()
		IntentRemote:FireServer("patchBreach", {})
	end)
	patchButton = btnPatch

	local btnRecall = makeThumbButton(
		gui,
		"Recall",
		"Board Ship\n[R]",
		UDim2.fromOffset(114, 56),
		UDim2.new(0.5, 0, 1, -18),
		Vector2.new(0.5, 1),
		Color3.fromRGB(54, 146, 198)
	)
	btnRecall.Visible = false
	btnRecall.Activated:Connect(function()
		IntentRemote:FireServer("recallToDeck", {})
	end)
	recallButton = btnRecall

	-- Keyboard & Gamepad shortcuts
	UserInputService.InputBegan:Connect(function(input: InputObject, gameProcessed: boolean)
		if gameProcessed or UserInputService:GetFocusedTextBox() then
			return
		end
		local code = input.KeyCode
		if code == Enum.KeyCode.F or code == Enum.KeyCode.ButtonX then
			IntentRemote:FireServer("grapple", {})
		elseif code == Enum.KeyCode.X or code == Enum.KeyCode.ButtonR2 then
			IntentRemote:FireServer("fire", {})
		elseif code == Enum.KeyCode.E or code == Enum.KeyCode.ButtonY then
			Input.togglePiloting()
		elseif code == Enum.KeyCode.B then
			IntentRemote:FireServer("bank", {})
		elseif code == Enum.KeyCode.H then
			Input.onToggleHangar()
		elseif code == Enum.KeyCode.M then
			Input.onToggleBazaar()
		elseif code == Enum.KeyCode.P then
			IntentRemote:FireServer("patchBreach", {})
		elseif code == Enum.KeyCode.R then
			IntentRemote:FireServer("recallToDeck", {})
		end
	end)

	-- Sink Space jump while actively piloting the helm so Space climbs without jumping off the wheel
	ContextActionService:BindActionAtPriority(
		"CloudwrightHelmSink",
		function(_name: string, _state: Enum.UserInputState)
			if ShipCarry.isPiloting() then
				return Enum.ContextActionResult.Sink
			end
			return Enum.ContextActionResult.Pass
		end,
		false,
		Enum.ContextActionPriority.High.Value,
		Enum.KeyCode.Space
	)

	refreshModeVisuals()

	-- Transmit helm controls at up to 20 Hz (or immediately on change)
	RunService.Heartbeat:Connect(function(dt: number)
		readKeyboardHelm()
		local throttle = if ShipCarry.isPiloting()
			then math.clamp(keyThrottle + touchThrottle, -1, 1)
			else cruiseThrottle
		local steer = if ShipCarry.isPiloting() then math.clamp(keySteer + touchSteer, -1, 1) else 0
		local lift = if ShipCarry.isPiloting() then math.clamp(keyLift + touchLift, -1, 1) else 0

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

		if recallButton then
			recallButton.Visible = ShipCarry.getAttachedShipId() == nil
		end
	end)
end

return Input
