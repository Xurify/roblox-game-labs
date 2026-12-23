--!strict
-- Bottom left: the ball in your hand, your three hits, and the dash shoe filling up again.
local Players = game:GetService("Players")

local Client = script.Parent.Parent :: Instance
local Kit = Client:WaitForChild("Kit", 10) :: Folder
local Icons = require(Kit:WaitForChild("Icons", 10) :: ModuleScript) :: any
local Motion = require(Kit:WaitForChild("Motion", 10) :: ModuleScript) :: any
local Screen = require(Kit:WaitForChild("Screen", 10) :: ModuleScript) :: any
local Stage = require(Kit:WaitForChild("Stage", 10) :: ModuleScript) :: any
local BallArt = require(Client:WaitForChild("BallArt", 10) :: ModuleScript) :: any
local Controls = require(Client:WaitForChild("Controls", 10) :: ModuleScript) :: any
local Images = require(Client:WaitForChild("Images", 10) :: ModuleScript) :: any
local Theme = require(Client:WaitForChild("Theme", 10) :: ModuleScript) :: any

local Hand = {}

local NAMES: { [string]: string } = {
	standard = "RUBBER",
	bomb = "BOMB",
	cage = "CAGE",
	gravity = "GRAVITY",
	sniper = "SNIPER",
	boomerang = "BOOMERANG",
	cannonball = "CANNON",
}

local root: Frame
local splat: ImageLabel
local slot: Frame
local view: ViewportFrame?
local name: TextLabel
local pips: { ImageLabel } = {}
local shoe: TextLabel
local shoeFill: Frame
local shoePlate: ImageLabel
local shown = false
local ballKey = "?"
local hp = -1
local dashFull = true
local lastFillH = -1
local splatFlat = false

function Hand.init(layer: ScreenGui)
	root = Theme.make("Frame", {
		Name = "Hand",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, -420, 1, -22),
		Size = UDim2.fromOffset(380, 132),
		Parent = layer,
	})
	Screen.autoScale(root, 0.6)
	local plate =
		Theme.panel(root, Theme.slant(Theme.paper, Theme.ink), UDim2.fromOffset(250, 84), UDim2.fromOffset(86, 40))
	plate.ZIndex = 1
	name = Theme.text(plate, "big", "", 26, Theme.ink, {
		Position = UDim2.fromOffset(52, 6),
		Size = UDim2.fromOffset(190, 32),
		TextXAlignment = Enum.TextXAlignment.Left,
	})
	for i = 1, 3 do
		local pip = Theme.panel(
			plate,
			Theme.slant(Theme.coral, Theme.ink, 40),
			UDim2.fromOffset(46, 27),
			UDim2.fromOffset(48 + (i - 1) * 42, 42)
		)
		pips[i] = pip
	end
	splat = Theme.make("ImageLabel", {
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(66, 68),
		Size = UDim2.fromOffset(150, 150),
		ImageColor3 = Theme.coral,
		ZIndex = 2,
		Parent = root,
	})
	Images.apply(splat, "star")
	slot = Theme.make("Frame", {
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(66, 68),
		Size = UDim2.fromOffset(94, 94),
		ZIndex = 3,
		Parent = root,
	})
	shoePlate =
		Theme.panel(plate, Theme.slant(Theme.ink, Theme.paper, 60), UDim2.fromOffset(68, 50), UDim2.fromOffset(180, 26))
	shoePlate.ZIndex = 4
	shoe = Icons.make(shoePlate, "lightning-bolt", 32, Theme.paper)
	shoe.AnchorPoint = Vector2.new(0.5, 0.5)
	shoe.Position = UDim2.fromScale(0.5, 0.46)
	shoe.ZIndex = 5
	-- the same bolt in gold, revealed from the bottom as the dash comes back
	shoeFill = Theme.make("Frame", {
		BackgroundTransparency = 1,
		ClipsDescendants = true,
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 0.46, 16),
		Size = UDim2.fromOffset(32, 32),
		ZIndex = 6,
		Parent = shoePlate,
	})
	local gold = Icons.make(shoeFill, "lightning-bolt", 32, Theme.gold)
	gold.AnchorPoint = Vector2.new(0, 1)
	gold.Position = UDim2.fromScale(0, 1)
	gold.ZIndex = 6
end

function Hand.show(on: boolean)
	if on == shown then
		return
	end
	shown = on
	Motion.spring(
		root,
		{ Position = UDim2.new(0, if on then 24 else -420, 1, -22) },
		if on then 3.2 else 5,
		if on then 0.62 else 1
	)
end

-- Shakes the empty hand when the player tries to throw nothing.
function Hand.nope()
	Motion.impulse(splat, "Rotation", 260, 5, 0.3)
	Motion.pop(root:FindFirstChild("AutoScale") and slot or slot, 1.4)
	name.Text = "GRAB A BALL"
	name.TextColor3 = Theme.coralDark
	task.delay(1.2, function()
		ballKey = "?"
	end)
end

function Hand.step()
	if not shown then
		return
	end
	local c = Players.LocalPlayer.Character
	if not c then
		return
	end
	local kind = tostring(c:GetAttribute("Holding") or "")
	local mutation = tostring(c:GetAttribute("HoldingMutation") or "")
	local heated = c:GetAttribute("Heated") == true
	local key = kind .. mutation .. tostring(heated)
	if key ~= ballKey then
		ballKey = key
		if view then
			view:Destroy()
			view = nil
		end
		if kind ~= "" then
			local t = BallArt.template(kind, mutation)
			if t then
				view = Stage.show(slot, t, { yaw = 30, pitch = 18, spin = 60, ambient = Color3.fromRGB(190, 180, 200) })
			end
			name.Text = if heated then "ONE-HIT BALL" else NAMES[kind] or kind:upper()
			name.TextColor3 = if heated then Theme.coralDark else Theme.ink
			splat.ImageColor3 = if heated
				then Theme.gold
				else BallArt.color(kind, if mutation ~= "" then mutation else nil)
			splat.ImageTransparency = 0
			Motion.spring(splat, { Size = UDim2.fromOffset(150, 150) }, 5, 0.4)
			Motion.pop(slot, 2)
		else
			name.Text = "GET A BALL"
			name.TextColor3 = Theme.inkSoft
			splat.ImageColor3 = Theme.paperDark
			splat.ImageTransparency = 0.25
			Motion.spring(splat, { Size = UDim2.fromOffset(104, 104) }, 5, 0.7)
		end
	end
	local h = math.clamp(tonumber(c:GetAttribute("Hp")) or 0, 0, 3)
	if h ~= hp then
		for i, pip in pips do
			local on = i <= h
			pip.ImageColor3 = if on then Color3.new(1, 1, 1) else Color3.fromRGB(96, 92, 120)
			pip.ImageTransparency = if on then 0 else 0.45
			if (h < hp and i > h and i <= hp) or (h > hp and i <= h) then
				Motion.pop(pip, 2.4)
			end
		end
		hp = h
	end
	local left = Controls.dashReadyAt - os.clock()
	local k = 1 - math.clamp(left / Controls.dashLength, 0, 1)
	local fillH = math.floor(32 * k + 0.5)
	if fillH ~= lastFillH then
		lastFillH = fillH
		shoeFill.Size = UDim2.fromOffset(32, fillH)
	end
	if (k >= 1) ~= dashFull then
		dashFull = k >= 1
		if dashFull then
			Motion.pop(shoePlate, 1.6)
		end
	end
	if kind == "" then
		if not splatFlat then
			splatFlat = true
			splat.Rotation = 0
		end
	else
		splatFlat = false
		splat.Rotation = os.clock() * (if heated then 90 else 14) % 360
	end
end

return Hand
