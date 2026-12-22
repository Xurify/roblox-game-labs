--!strict
-- Thumb buttons, only on touch screens: round stickers around the right thumb.
local GuiService = game:GetService("GuiService")
local UserInputService = game:GetService("UserInputService")
local Players = game:GetService("Players")

local Client = script.Parent.Parent :: Instance
local Kit = Client:WaitForChild("Kit", 10) :: Folder
local Icons = require(Kit:WaitForChild("Icons", 10) :: ModuleScript) :: any
local Motion = require(Kit:WaitForChild("Motion", 10) :: ModuleScript) :: any
local Screen = require(Kit:WaitForChild("Screen", 10) :: ModuleScript) :: any
local Cam = require(Client:WaitForChild("Cam", 10) :: ModuleScript) :: any
local Controls = require(Client:WaitForChild("Controls", 10) :: ModuleScript) :: any
local Reticle = require(script.Parent:WaitForChild("Reticle", 10) :: ModuleScript) :: any
local Theme = require(Client:WaitForChild("Theme", 10) :: ModuleScript) :: any

local Touch = { onMenu = function() end }

type Spec = { id: string, icon: string, size: number, x: number, y: number, color: Color3, needs: string }
-- offsets from the bottom right corner to the centre of each button; the jump button keeps the corner
local SPECS: { Spec } = {
	{ id = "throw", icon = "hand-throw-arrow-up", size = 96, x = -158, y = -66, color = Theme.coral, needs = "any" },
	{ id = "catch", icon = "hand-grip", size = 86, x = -66, y = -146, color = Theme.teal, needs = "any" },
	{ id = "dash", icon = "lightning-bolt", size = 66, x = -160, y = -156, color = Theme.gold, needs = "any" },
	{ id = "pass", icon = "two-people", size = 58, x = -246, y = -46, color = Theme.violet, needs = "ball" },
	{
		id = "fake",
		icon = "hand-two-arrows-horizontal",
		size = 58,
		x = -240,
		y = -116,
		color = Theme.violet,
		needs = "ball",
	},
	{ id = "curl", icon = "circle-outline", size = 58, x = -240, y = -116, color = Theme.violet, needs = "empty" },
}
local root: Frame?
local buttons: { [string]: { btn: ImageButton, spec: Spec, scale: any } } = {}

function Touch.init(layer: ScreenGui)
	if not UserInputService.TouchEnabled then
		return
	end
	local r = Theme.make("Frame", {
		Name = "Touch",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.fromScale(1, 1),
		Size = UDim2.fromOffset(10, 10),
		Visible = false,
		Parent = layer,
	})
	local s = Theme.make("UIScale", { Parent = r })
	Screen.onLayout(function()
		s.Scale = if Screen.compact() then 1 else 1.45
	end)
	root = r
	for _, spec in SPECS do
		local btn = Theme.make("ImageButton", {
			Name = "Touch_" .. spec.id,
			AutoButtonColor = false,
			BackgroundColor3 = spec.color,
			BackgroundTransparency = 0.08,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(1, spec.x, 1, spec.y),
			Size = UDim2.fromOffset(spec.size, spec.size),
			Parent = r,
		})
		Theme.make("UICorner", { CornerRadius = UDim.new(0.5, 0), Parent = btn })
		Theme.stroke(btn, Theme.ink, 4)
		local rim = Theme.make("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.new(1, -8, 1, -8),
			BackgroundTransparency = 1,
			Parent = btn,
		})
		Theme.make("UICorner", { CornerRadius = UDim.new(0.5, 0), Parent = rim })
		local rs = Theme.stroke(rim, Theme.paper, 2.5)
		rs.Transparency = 0.25
		local icon = Icons.make(btn, spec.icon, spec.size * 0.5, Theme.paper)
		icon.AnchorPoint = Vector2.new(0.5, 0.5)
		icon.Position = UDim2.fromScale(0.5, 0.5)
		btn.InputBegan:Connect(function(input)
			if
				input.UserInputType == Enum.UserInputType.Touch
				or input.UserInputType == Enum.UserInputType.MouseButton1
			then
				Motion.spring(Motion.scaleOf(btn), { Scale = 0.86 }, 8, 0.7)
				Controls.run(spec.id)
			end
		end)
		btn.InputEnded:Connect(function(input)
			if
				input.UserInputType == Enum.UserInputType.Touch
				or input.UserInputType == Enum.UserInputType.MouseButton1
			then
				Motion.spring(Motion.scaleOf(btn), { Scale = 1 }, 6, 0.4)
				if spec.id == "throw" then
					Controls.release()
				end
			end
		end)
		buttons[spec.id] = { btn = btn, spec = spec, scale = nil }
	end
end

function Touch.step()
	if not root then
		return
	end
	-- Roblox's own thumbstick and jump button only belong on screen while the player drives the character
	local drive = Cam.owner == "play"
	if GuiService.TouchControlsEnabled ~= drive then
		GuiService.TouchControlsEnabled = drive
	end
	root.Visible = Controls.live()
	if not root.Visible then
		return
	end
	local c = Players.LocalPlayer.Character
	local holding = c ~= nil and (c:GetAttribute("Holding") or "") ~= ""
	for id, b in buttons do
		b.btn.Visible = b.spec.needs == "any" or (b.spec.needs == "ball") == holding
		if id == "catch" then
			b.btn.BackgroundColor3 = if Reticle.threat and Reticle.left < 0.3 then Theme.gold else Theme.teal
		elseif id == "throw" then
			b.btn.BackgroundTransparency = if holding then 0.05 else 0.5
		elseif id == "dash" then
			b.btn.BackgroundTransparency = if os.clock() >= Controls.dashReadyAt then 0.05 else 0.6
		end
	end
end

return Touch
