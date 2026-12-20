--!strict
-- Combat controls: mobile-first thumb buttons (>= 56 px) plus mouse/keyboard/gamepad bindings.
-- Sends camera look direction so soft lock-on works smoothly on phones and PC.
local ContextActionService = game:GetService("ContextActionService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Ui = require(script.Parent.Ui)

local Controls = {}

local sendFn: (action: string, payload: any?) -> () = function(_action: string, _payload: any?) end
local pad: Frame
local active = false

local function aimDir(): Vector3
	local cam = Workspace.CurrentCamera
	if not cam then
		return Vector3.new(0, 0, -1)
	end
	return cam.CFrame.LookVector
end

local function doAttack()
	if active then
		sendFn("attack", { dir = aimDir() })
	end
end

local function doBow()
	if active then
		sendFn("bow", { dir = aimDir() })
	end
end

local function doMedkit()
	if active then
		sendFn("medkit", {})
	end
end

local function doTrap()
	if active then
		sendFn("trap", {})
	end
end

function Controls.init(send: (action: string, payload: any?) -> ())
	sendFn = send
	local root = Ui.gui()
	pad = Ui.frame(root, UDim2.fromOffset(174, 174), UDim2.new(1, -188, 1, -196), Ui.Palette.bg, 1)
	pad.Visible = false

	-- Thumb cluster (>= 56 px buttons)
	local atk = Ui.button(pad, "AXE", UDim2.fromOffset(82, 82), UDim2.fromOffset(88, 86), Ui.Palette.pink, doAttack, 18)
	Ui.corner(atk, 999)
	Ui.stroke(atk, Color3.new(1, 1, 1), 2, 0.35)

	local bow = Ui.button(pad, "BOW", UDim2.fromOffset(66, 66), UDim2.fromOffset(10, 96), Ui.Palette.gold, doBow, 15)
	bow.TextColor3 = Color3.fromRGB(22, 16, 36)
	Ui.corner(bow, 999)
	Ui.stroke(bow, Color3.new(1, 1, 1), 1.5, 0.4)

	local med =
		Ui.button(pad, "MED", UDim2.fromOffset(60, 60), UDim2.fromOffset(100, 14), Ui.Palette.mint, doMedkit, 13)
	med.TextColor3 = Color3.fromRGB(22, 16, 36)
	Ui.corner(med, 999)

	local trp =
		Ui.button(pad, "TRAP", UDim2.fromOffset(60, 60), UDim2.fromOffset(22, 22), Ui.Palette.orange, doTrap, 13)
	Ui.corner(trp, 999)

	-- Keyboard & mouse bindings
	UserInputService.InputBegan:Connect(function(input, processed)
		if processed or not active then
			return
		end
		if input.UserInputType == Enum.UserInputType.MouseButton1 then
			doAttack()
		elseif input.UserInputType == Enum.UserInputType.MouseButton2 or input.KeyCode == Enum.KeyCode.Q then
			doBow()
		elseif input.KeyCode == Enum.KeyCode.F then
			doMedkit()
		elseif input.KeyCode == Enum.KeyCode.T then
			doTrap()
		elseif input.KeyCode == Enum.KeyCode.One then
			sendFn("craft", { id = "Bow" })
		elseif input.KeyCode == Enum.KeyCode.Two then
			sendFn("craft", { id = "SharpAxe" })
		elseif input.KeyCode == Enum.KeyCode.Three then
			sendFn("craft", { id = "Trap" })
		elseif input.KeyCode == Enum.KeyCode.Four then
			sendFn("craft", { id = "Medkit" })
		end
	end)

	-- Gamepad bindings
	ContextActionService:BindAction("CC_Attack", function(_, state)
		if state == Enum.UserInputState.Begin then
			doAttack()
		end
		return Enum.ContextActionResult.Pass
	end, false, Enum.KeyCode.ButtonR2)
	ContextActionService:BindAction("CC_Bow", function(_, state)
		if state == Enum.UserInputState.Begin then
			doBow()
		end
		return Enum.ContextActionResult.Pass
	end, false, Enum.KeyCode.ButtonL2)
	ContextActionService:BindAction("CC_Med", function(_, state)
		if state == Enum.UserInputState.Begin then
			doMedkit()
		end
		return Enum.ContextActionResult.Pass
	end, false, Enum.KeyCode.ButtonX)
	ContextActionService:BindAction("CC_Trap", function(_, state)
		if state == Enum.UserInputState.Begin then
			doTrap()
		end
		return Enum.ContextActionResult.Pass
	end, false, Enum.KeyCode.ButtonY)
end

function Controls.setActive(on: boolean)
	active = on
	if pad then
		pad.Visible = on
	end
end

return Controls
