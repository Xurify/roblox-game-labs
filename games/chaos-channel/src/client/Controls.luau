--!strict
-- Fighting controls. Mouse, keys, pad and thumbs all send the same intents; the server decides.
local ContextActionService = game:GetService("ContextActionService")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

local Hud = require(script.Parent.Hud)
local Icons = require(script.Parent.Kit.Icons)
local Motion = require(script.Parent.Kit.Motion)
local P = require(script.Parent.Palette)
local Screen = require(script.Parent.Kit.Screen)
local Sfx = require(script.Parent.Kit.Sfx)
local Ui = require(script.Parent.Ui)

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config)

local Controls = {}
local V3 = Vector3.new
Controls.onSwing = nil :: (() -> ())?

local sendFn: (action: string, payload: any?) -> () = function(_action: string, _payload: any?) end
local active = false
local thumbs: Frame
local dot: Frame
local mallet: TextButton
local bowPad: TextButton
local ready = { Axe = 0, Bow = 0 }
local held = false

local function aimDir(): Vector3
	local cam = Workspace.CurrentCamera
	return if cam then cam.CFrame.LookVector else Vector3.new(0, 0, -1)
end

-- Soft lock: square up to whoever is in mallet range, so a swing lands without lining up the camera.
local function squareUp(): Vector3
	local ch = Players.LocalPlayer.Character
	local root = ch and ch:FindFirstChild("HumanoidRootPart") :: BasePart?
	local stage = Workspace:FindFirstChild("MatchRuntime")
	local look = aimDir()
	if not root or not stage then
		return look
	end
	local flatLook = V3(look.X, 0, look.Z)
	flatLook = if flatLook.Magnitude > 0.05 then flatLook.Unit else V3(0, 0, -1)
	local best, score = nil :: Vector3?, 99
	for _, m in stage:GetChildren() do
		if m:IsA("Model") and m:GetAttribute("ContestantId") and not m.Name:find("^Co%-Star") then
			local other = m:FindFirstChild("HumanoidRootPart")
			if other and other:IsA("BasePart") then
				local d = other.Position - root.Position
				local flat = V3(d.X, 0, d.Z)
				if flat.Magnitude < 10.5 and flat.Magnitude > 0.1 then
					local s = flat.Magnitude - flat.Unit:Dot(flatLook) * 3
					if s < score then
						best, score = flat.Unit, s
					end
				end
			end
		end
	end
	if not best then
		return look
	end
	root.CFrame = CFrame.lookAt(root.Position, root.Position + best)
	return best
end

local function attack()
	if not active or os.clock() < ready.Axe then
		return
	end
	local c = Hud.combat()
	local cd = if c.sharpAxe then Config.Combat.SharpAxe.cooldown else Config.Combat.Axe.cooldown
	ready.Axe = os.clock() + cd
	sendFn("attack", { dir = squareUp() })
	Hud.cooldown("Axe", cd)
	Sfx.play("swing")
	if Controls.onSwing then
		Controls.onSwing()
	end
end
local function shoot()
	if not active or os.clock() < ready.Bow then
		return
	end
	if not Hud.combat().hasBow then
		Sfx.play("deny")
		return
	end
	ready.Bow = os.clock() + Config.Combat.Bow.cooldown
	sendFn("bow", { dir = aimDir() })
	Hud.cooldown("Bow", Config.Combat.Bow.cooldown)
	Motion.kickFov(-2)
	Motion.shake(0.12)
	Motion.pop(dot, 0.8)
end
local function dinner()
	if active then
		sendFn("medkit", {})
	end
end
local function peel()
	if active then
		sendFn("trap", {})
	end
end

local function thumb(name: string, mesh: string, size: number, pos: UDim2, color: Color3, on: () -> ()): TextButton
	local b: TextButton = Ui.new(
		"TextButton",
		thumbs,
		{ Name = name, AnchorPoint = Vector2.new(0.5, 0.5), Position = pos, Size = UDim2.fromOffset(size, size) }
	)
	local lip: Frame = Ui.new("Frame", b, {
		Position = UDim2.fromOffset(0, 5),
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = P.dark(color, 0.5),
		Corner = size / 2,
		Stroke = { P.ChocolateDark, 3 },
	})
	lip.Name = "Lip"
	local face: Frame = Ui.new("Frame", b, {
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = color,
		Corner = size / 2,
		ZIndex = 2,
		Stroke = { P.Cream, 3 },
	})
	Ui.wash(face, 1, 0.84)
	local art: Frame = Ui.new("Frame", b, {
		Size = UDim2.fromScale(0.86, 0.86),
		Position = UDim2.fromScale(0.07, 0.05),
		BackgroundTransparency = 1,
		ZIndex = 3,
	})
	art.Name = "Art"
	art:SetAttribute("Mesh", mesh)
	Motion.button(b, { down = 0.9 })
	b.InputBegan:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseButton1 then
			on()
		end
	end)
	return b
end

local function visible()
	local touch = Ui.input() == "touch"
	thumbs.Visible = active and touch
	-- Phones: the mallet sits above the small jump button, clear of the prop shelf.
	-- Tablets: beside the big one.
	local phone = Screen.compact()
	mallet.Position = if phone then UDim2.new(1, -60, 1, -140) else UDim2.new(1, -236, 1, -146)
	bowPad.Position = if phone then UDim2.new(1, -152, 1, -136) else UDim2.new(1, -196, 1, -248)
	local bow = Hud.combat().hasBow == true
	bowPad.Visible = bow
	dot.Visible = active and bow
	if thumbs.Visible then
		for _, b in thumbs:GetChildren() do
			local art = b:FindFirstChild("Art")
			if art and not art:FindFirstChildOfClass("ViewportFrame") then
				Hud.prop(art, art:GetAttribute("Mesh") :: string, { yaw = 60, pitch = 10, roll = -35, zoom = 1.25 })
			end
		end
	end
end

local CRAFT = {
	[Enum.KeyCode.One] = "SharpAxe",
	[Enum.KeyCode.Two] = "Bow",
	[Enum.KeyCode.Three] = "Trap",
	[Enum.KeyCode.Four] = "Medkit",
} :: { [Enum.KeyCode]: string }

function Controls.init(send: (action: string, payload: any?) -> ())
	sendFn = send
	local gui = Screen.layer("Thumbs", 12)
	thumbs = Ui.new("Frame", gui, {
		Name = "Thumbs",
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.fromScale(1, 1),
		Size = UDim2.fromOffset(300, 220),
		BackgroundTransparency = 1,
		Visible = false,
	})
	mallet = thumb("MalletButton", "Mallet", 92, UDim2.new(1, -148, 1, -66), P.Tomato, attack)
	bowPad = thumb("PlungerButton", "Launcher", 72, UDim2.new(1, -78, 1, -158), P.Teal, shoot)
	dot = Ui.new("Frame", gui, {
		Name = "Aim",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(9, 9),
		BackgroundColor3 = P.Cream,
		Corner = 5,
		Stroke = { P.ChocolateDark, 2 },
		Visible = false,
	})
	Icons.make(dot, "circle", 1, P.Cream).Visible = false

	Hud.use = function(id: string)
		if id == "Axe" then
			attack()
		elseif id == "Bow" then
			shoot()
		elseif id == "Trap" then
			peel()
		elseif id == "Medkit" then
			dinner()
		end
	end
	Hud.onBow = visible

	UserInputService.InputBegan:Connect(function(input, processed)
		if processed or not active then
			return
		end
		local key = input.KeyCode
		if input.UserInputType == Enum.UserInputType.MouseButton1 then
			held = true
			attack()
		elseif input.UserInputType == Enum.UserInputType.MouseButton2 or key == Enum.KeyCode.Q then
			shoot()
		elseif key == Enum.KeyCode.F then
			dinner()
		elseif key == Enum.KeyCode.T then
			peel()
		elseif CRAFT[key] then
			sendFn("craft", { id = CRAFT[key] })
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 then
			held = false
		end
	end)
	RunService.Heartbeat:Connect(function()
		if held and active then
			attack() -- holding keeps swinging
		end
	end)
	local function bind(name: string, key: Enum.KeyCode, fn: () -> ())
		ContextActionService:BindAction(name, function(_, state)
			if state == Enum.UserInputState.Begin then
				fn()
			end
			return Enum.ContextActionResult.Pass
		end, false, key)
	end
	bind("CC_Attack", Enum.KeyCode.ButtonR2, attack)
	bind("CC_Bow", Enum.KeyCode.ButtonL2, shoot)
	bind("CC_Med", Enum.KeyCode.ButtonX, dinner)
	bind("CC_Trap", Enum.KeyCode.ButtonY, peel)
	Ui.InputChanged:Connect(visible)
end

function Controls.setActive(on: boolean)
	active = on
	held = false
	visible()
end

return Controls
