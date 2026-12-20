--!strict
-- Mobile-first controls: thumb-sized touch buttons (>= 56 px) plus keyboard, mouse and gamepad.
-- Sends intents over Remotes.Action; server validates everything.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared", 10) :: Folder
local Config = require(Shared:WaitForChild("Config", 10) :: ModuleScript) :: any
local Remotes = ReplicatedStorage:WaitForChild("Remotes", 10) :: Folder
local Action = Remotes:WaitForChild("Action", 10) :: RemoteEvent

local Ui = require(script.Parent.Ui)
local Fx = require(script.Parent.Fx)

local Controls = {}

local player = Players.LocalPlayer
local styles = { "straight", "curveL", "curveR", "lob" }
local styleLabels = { straight = "STRAIGHT", curveL = "CURVE L", curveR = "CURVE R", lob = "LOB" }
local styleIdx = 1
local lastDash = -100
local lastCatch = -100
local buttonsFrame: Frame? = nil
local styleBtn: TextButton? = nil
local catchBtn: TextButton? = nil
local throwBtn: TextButton? = nil

local function aimDir(): Vector3
	local cam = workspace.CurrentCamera
	if cam then
		local v = Vector3.new(cam.CFrame.LookVector.X, 0, cam.CFrame.LookVector.Z)
		if v.Magnitude > 0.01 then
			return v.Unit
		end
	end
	return Vector3.new(0, 0, -1)
end

function Controls.throw()
	Action:FireServer("throw", {
		dir = aimDir(),
		targetId = Fx.targetId,
		style = styles[styleIdx],
		charge = 0.85,
	})
end

function Controls.pass()
	Action:FireServer("throw", {
		pass = true,
		dir = aimDir(),
	})
end

function Controls.catch()
	local now = workspace:GetServerTimeNow()
	if now - lastCatch < 0.18 then
		return
	end
	lastCatch = now
	Fx.predictCatch()
	Action:FireServer("catch", { at = now })
end

function Controls.fake()
	Action:FireServer("fake", { targetId = Fx.targetId })
end

function Controls.curl()
	Action:FireServer("curl", {})
end

function Controls.cycleStyle()
	styleIdx = (styleIdx % #styles) + 1
	if styleBtn then
		styleBtn.Text = styleLabels[styles[styleIdx]]
	end
end

function Controls.dash()
	local now = os.clock()
	if now - lastDash < Config.Fighter.DashCooldown * 0.65 then
		return
	end
	local char = player.Character
	if not char then
		return
	end
	local root = char:FindFirstChild("HumanoidRootPart")
	local hum = char:FindFirstChild("Humanoid")
	if not (root and root:IsA("BasePart") and hum and hum:IsA("Humanoid")) then
		return
	end
	if char:GetAttribute("KO") == true or char:GetAttribute("Carried") == true then
		return
	end
	lastDash = now
	local move = hum.MoveDirection
	local dir = if move.Magnitude > 0.1 then Vector3.new(move.X, 0, move.Z).Unit else aimDir()
	root.AssemblyLinearVelocity = dir * (Config.Fighter.DashDistance / Config.Fighter.DashSeconds)
		+ Vector3.new(0, 8, 0)
	Action:FireServer("dash", { dir = dir })
end

local function makeThumb(
	parent: Instance,
	text: string,
	size: UDim2,
	pos: UDim2,
	color: Color3,
	cb: () -> ()
): TextButton
	local b = Ui.button({
		Text = text,
		Size = size,
		Position = pos,
		AnchorPoint = Vector2.new(1, 1),
		BackgroundColor3 = color,
		BackgroundTransparency = 0.12,
		TextSize = 13,
		Parent = parent,
	})
	Ui.corner(b, 16)
	Ui.stroke(b, Color3.new(1, 1, 1), 1.5)
	b.Activated:Connect(function()
		cb()
	end)
	return b
end

function Controls.init(playerGui: PlayerGui)
	local sg = Ui.screen(playerGui, "ControlsGui", 10)
	local pad = Ui.frame({
		Name = "ActionPad",
		Size = UDim2.fromOffset(270, 220),
		Position = UDim2.new(1, -14, 1, -14),
		AnchorPoint = Vector2.new(1, 1),
		BackgroundTransparency = 1,
		Parent = sg,
	})
	buttonsFrame = pad

	-- Primary buttons: 76 px and 70 px (well above the 56 px mobile floor).
	throwBtn =
		makeThumb(pad, "THROW", UDim2.fromOffset(82, 82), UDim2.fromScale(1, 1), Ui.Palette.accent, Controls.throw)
	catchBtn =
		makeThumb(pad, "CATCH", UDim2.fromOffset(78, 78), UDim2.new(1, -94, 1, -10), Ui.Palette.blue, Controls.catch)
	makeThumb(pad, "DASH", UDim2.fromOffset(66, 62), UDim2.new(1, -8, 1, -92), Ui.Palette.green, Controls.dash)
	makeThumb(pad, "BALL\nUP", UDim2.fromOffset(64, 62), UDim2.new(1, -82, 1, -96), Ui.Palette.purple, Controls.curl)
	styleBtn = makeThumb(
		pad,
		"STRAIGHT",
		UDim2.fromOffset(78, 56),
		UDim2.new(1, -180, 1, -16),
		Ui.Palette.card,
		Controls.cycleStyle
	)
	makeThumb(pad, "FAKE", UDim2.fromOffset(64, 56), UDim2.new(1, -154, 1, -96), Ui.Palette.gold, Controls.fake)
	makeThumb(
		pad,
		"PASS",
		UDim2.fromOffset(64, 56),
		UDim2.new(1, -188, 1, -160),
		Color3.fromRGB(70, 190, 210),
		Controls.pass
	)

	UserInputService.InputBegan:Connect(function(input, processed)
		if processed then
			return
		end
		if
			input.UserInputType == Enum.UserInputType.MouseButton1
			or input.KeyCode == Enum.KeyCode.E
			or input.KeyCode == Enum.KeyCode.ButtonR2
		then
			Controls.throw()
		elseif
			input.UserInputType == Enum.UserInputType.MouseButton2
			or input.KeyCode == Enum.KeyCode.F
			or input.KeyCode == Enum.KeyCode.ButtonL2
		then
			Controls.catch()
		elseif input.KeyCode == Enum.KeyCode.LeftShift or input.KeyCode == Enum.KeyCode.ButtonB then
			Controls.dash()
		elseif input.KeyCode == Enum.KeyCode.Q or input.KeyCode == Enum.KeyCode.ButtonL1 then
			Controls.cycleStyle()
		elseif input.KeyCode == Enum.KeyCode.C or input.KeyCode == Enum.KeyCode.ButtonY then
			Controls.curl()
		elseif input.KeyCode == Enum.KeyCode.R or input.KeyCode == Enum.KeyCode.ButtonX then
			Controls.fake()
		elseif input.KeyCode == Enum.KeyCode.G or input.KeyCode == Enum.KeyCode.ButtonR1 then
			Controls.pass()
		end
	end)
end

function Controls.step()
	local char = player.Character
	local active = char ~= nil and char:GetAttribute("InMatch") == true
	if buttonsFrame then
		buttonsFrame.Visible = active
	end
	if active and char then
		local holding = tostring(char:GetAttribute("Holding") or "") ~= ""
		if throwBtn then
			throwBtn.BackgroundTransparency = if holding then 0.05 else 0.45
		end
		if catchBtn then
			local incoming = Fx.incomingId ~= nil
			catchBtn.BackgroundColor3 = if incoming then Ui.Palette.gold else Ui.Palette.blue
		end
	end
end

return Controls
