--!strict
-- Finds you in a crowd: a cool rim on your own smith and a ring of cold light on the floor beneath him.
-- The ring stays on the ground while you fly, so you always see where you will land.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local UI = require(script.Parent.UI)

local Hero = {}
local lp = Players.LocalPlayer
local COOL = Color3.fromRGB(150, 236, 255)

function Hero.start()
	local rim = Instance.new("Highlight")
	rim.Name = "HeroRim"
	rim.FillColor = Color3.fromRGB(226, 248, 255)
	rim.FillTransparency = 0.72
	rim.OutlineColor = COOL
	rim.OutlineTransparency = 0.05
	rim.DepthMode = Enum.HighlightDepthMode.Occluded

	local disc = Instance.new("Part")
	disc.Name = "HeroRing"
	disc.Anchored = true
	disc.CanCollide = false
	disc.CanQuery = false
	disc.CanTouch = false
	disc.CastShadow = false
	disc.Transparency = 1
	disc.Size = Vector3.new(8, 0.05, 8)
	disc.Parent = Workspace
	local gui = Instance.new("SurfaceGui")
	gui.Name = "HeroRing"
	gui.Face = Enum.NormalId.Top
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 32
	gui.LightInfluence = 0
	gui.Brightness = 1.6
	gui.ResetOnSpawn = false
	gui.Adornee = disc
	gui.Parent = UI.playerGui()
	local function circle(size: number, thick: number, fade: number)
		local f = Instance.new("Frame")
		f.AnchorPoint = Vector2.new(0.5, 0.5)
		f.Position = UDim2.fromScale(0.5, 0.5)
		f.Size = UDim2.fromScale(size, size)
		f.BackgroundTransparency = 1
		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(1, 0)
		c.Parent = f
		local s = Instance.new("UIStroke")
		s.Color = COOL
		s.Thickness = thick
		s.Transparency = fade
		s.Parent = f
		f.Parent = gui
	end
	circle(0.72, 8, 0.1)
	circle(0.9, 3, 0.55)

	local params = RaycastParams.new()
	params.RespectCanCollide = true
	local lastChar: Model? = nil
	local cachedRoot: BasePart? = nil
	local cachedHum: Humanoid? = nil
	local lastPos: Vector3? = nil
	local rimOn = false
	local guiOn = false
	RunService.RenderStepped:Connect(function()
		local char = lp.Character
		if char ~= lastChar then
			lastChar = char
			local r = char and char:FindFirstChild("HumanoidRootPart")
			cachedRoot = if r and r:IsA("BasePart") then r else nil
			cachedHum = if char then char:FindFirstChildOfClass("Humanoid") else nil
			lastPos = nil
		elseif char then
			if not (cachedRoot and cachedRoot.Parent == char) then
				local r = char:FindFirstChild("HumanoidRootPart")
				cachedRoot = if r and r:IsA("BasePart") then r else nil
				lastPos = nil
			end
			if not (cachedHum and cachedHum.Parent == char) then
				cachedHum = char:FindFirstChildOfClass("Humanoid")
			end
		end
		local root, hum = cachedRoot, cachedHum
		if not (char and root and hum and hum.Health > 0) then
			if guiOn then
				guiOn = false
				gui.Enabled = false
			end
			if rimOn then
				rimOn = false
				rim.Enabled = false
			end
			lastPos = nil
			return
		end
		if rim.Adornee ~= char then
			rim.Adornee = char
			rim.Parent = Workspace
			params.FilterDescendantsInstances = { char }
			lastPos = nil
		end
		if not rimOn then
			rimOn = true
			rim.Enabled = true
		end
		local pos = root.Position
		if not lastPos or (pos - lastPos).Magnitude > 0.02 then
			lastPos = pos
			local hit = Workspace:Raycast(pos, Vector3.new(0, -60, 0), params)
			local wantGui = hit ~= nil
			if wantGui ~= guiOn then
				guiOn = wantGui
				gui.Enabled = wantGui
			end
			if hit then
				disc.CFrame = CFrame.new(hit.Position + Vector3.new(0, 0.12, 0))
			end
		end
	end)
end

return Hero
