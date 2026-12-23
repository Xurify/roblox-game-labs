--!strict
-- Which one is you: a paper sunburst turning under your own feet, in the colour of the eye, and a tag
-- over your head whenever you have been standing still in the crowd.
local Players = game:GetService("Players")

local P = require(script.Parent.Parent.Palette)
local Cut = require(script.Parent.Cut)

local You = {}
local RAYS = 20

-- Each step returns where your head is on the screen, and the height that is free above it and its tag.
function You.create(gui: Instance): (dt: number, tone: Color3, turn: number, shown: boolean) -> (Vector3?, number)
	local pad = Instance.new("Part")
	pad.Name = "YouPad"
	pad.Anchored = true
	pad.CanCollide, pad.CanQuery, pad.CanTouch, pad.CastShadow = false, false, false, false
	pad.Transparency = 1
	pad.Size = Vector3.new(6.4, 0.05, 6.4)
	pad.Parent = workspace
	local face = Instance.new("SurfaceGui")
	face.Name = "YouRing"
	face.Face = Enum.NormalId.Top
	face.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	face.CanvasSize = Vector2.new(230, 230)
	face.LightInfluence = 0.25
	face.Adornee = pad
	face.ResetOnSpawn = false
	face.Parent = gui.Parent
	local layers: { Cut.Layer } = {}
	for i = 0, RAYS - 1 do
		local a = i / RAYS * math.pi * 2
		local w = math.pi / RAYS * 0.72
		local far = if i % 2 == 0 then 110 else 101
		table.insert(layers, {
			poly = {
				115 + math.cos(a - w) * 82,
				115 + math.sin(a - w) * 82,
				115 + math.cos(a) * far,
				115 + math.sin(a) * far,
				115 + math.cos(a + w) * 82,
				115 + math.sin(a + w) * 82,
			},
			color = Color3.new(1, 1, 1),
			grain = 0.6,
		})
	end
	local ring = Cut.picture(face, "youRing", 230, 230, layers, 1.4)

	local tag = Cut.picture(gui, "youTag", 92, 70, {
		{
			poly = { 5, 6, 86, 3, 88, 44, 57, 46, 46, 64, 36, 47, 4, 48 },
			color = P.ochre,
			shadow = 4,
		},
	}, 1.6)
	tag.AnchorPoint = Vector2.new(0.5, 1)
	tag.Visible = false
	Cut.head(tag, "YOU", 30, P.ink, { y = 6, w = 92, h = 38, align = Enum.TextXAlignment.Center })
	local fit = Instance.new("UIScale")
	fit.Parent = tag

	-- A soft lamp near the lens, for you alone, so you never read as a black shape against a lit room.
	local lamp = Instance.new("Attachment")
	lamp.Name = "YouLamp"
	lamp.Parent = workspace.Terrain
	local fill = Instance.new("PointLight")
	fill.Color = Color3.fromRGB(255, 226, 184)
	fill.Range = 11
	fill.Brightness = 1.1
	fill.Shadows = false
	fill.Enabled = false
	fill.Parent = lamp

	local still, size = 0, 0
	local lastOn: boolean? = nil
	local lastTagVis = false
	local lastTurn = -999
	local lastTone: Color3? = nil
	local lastPadPos: Vector3? = nil
	return function(dt: number, tone: Color3, turn: number, shown: boolean)
		local character = Players.LocalPlayer.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local on = shown and root ~= nil and humanoid ~= nil
		if lastOn ~= on then
			lastOn = on
			face.Enabled = on
			fill.Enabled = on
		end
		if not (on and root and root:IsA("BasePart") and humanoid) then
			if lastTagVis then
				lastTagVis = false
				tag.Visible = false
			end
			return nil, 0
		end
		local pos = root.Position
		if not lastPadPos or (pos - lastPadPos).Magnitude > 0.01 then
			lastPadPos = pos
			pad.CFrame = CFrame.new(pos - Vector3.new(0, 2.82, 0))
		end
		if turn ~= lastTurn then
			lastTurn = turn
			ring.Rotation = turn
		end
		if tone ~= lastTone then
			lastTone = tone
			ring.ImageColor3 = tone
		end
		still = if humanoid.MoveDirection.Magnitude > 0.05 then 0 else still + dt
		size += ((if still > 0.7 then 1 else 0) - size) * (1 - math.exp(-dt * 9))
		local cam = workspace.CurrentCamera
		local at, front = cam:WorldToViewportPoint(pos + Vector3.new(0, 3.1, 0))
		local toCam = cam.CFrame.Position - pos
		local toCamMag = toCam.Magnitude
		if toCamMag < 7 then
			still = 0 -- you fill the picture: nobody has to point at you
		end
		if toCamMag > 0.5 then
			lamp.WorldPosition = pos + (toCam / toCamMag) * math.min(5, toCamMag) + Vector3.new(0, 1.5, 0)
		end
		local showTag = front and size > 0.03
		if showTag ~= lastTagVis then
			lastTagVis = showTag
			tag.Visible = showTag
		end
		local tagScale = 0
		if showTag then
			tag.Position = UDim2.fromOffset(at.X, at.Y + math.sin(os.clock() * 3.4) * 4)
			tagScale = math.max(0.01, size * math.clamp(cam.ViewportSize.Y / 900, 0.6, 1.4))
			fit.Scale = tagScale
		end
		return if front then at else nil, at.Y - 6 - (if showTag then 74 * tagScale else 0)
	end
end

-- The mark you are meant to copy stands in a pool of theatre light.
function You.pool(gui: Instance): (at: Vector3?, dt: number) -> ()
	local pad = Instance.new("Part")
	pad.Name = "MarkPool"
	pad.Anchored = true
	pad.CanCollide, pad.CanQuery, pad.CanTouch, pad.CastShadow = false, false, false, false
	pad.Transparency = 1
	pad.Size = Vector3.new(7, 0.05, 7)
	pad.Parent = workspace
	local face = Instance.new("SurfaceGui")
	face.Name = "MarkPool"
	face.Face = Enum.NormalId.Top
	face.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	face.CanvasSize = Vector2.new(230, 230)
	face.LightInfluence = 0
	face.Adornee = pad
	face.ResetOnSpawn = false
	face.Parent = gui.Parent
	local disc = Cut.picture(face, "markPool", 230, 230, {
		{ oval = { 115, 115, 108, 108 }, color = P.ochre, alpha = 0.55 },
		{ oval = { 115, 115, 84, 84 }, color = P.ivory, alpha = 0.35 },
	}, 1)
	disc.ImageTransparency = 1
	local lamp = Instance.new("Attachment")
	lamp.Name = "MarkLamp"
	lamp.Parent = workspace.Terrain
	local light = Instance.new("SpotLight")
	light.Face = Enum.NormalId.Bottom
	light.Angle = 48
	light.Range = 18
	light.Color = Color3.fromRGB(255, 214, 140)
	light.Brightness = 0
	light.Shadows = false
	light.Parent = lamp
	local power = 0
	local lastOn = false
	local lastAt: Vector3? = nil
	return function(at: Vector3?, dt: number)
		if not at and power <= 0.001 then
			if lastOn then
				lastOn = false
				power = 0
				face.Enabled, light.Enabled = false, false
			end
			return
		end
		power += ((if at then 1 else 0) - power) * (1 - math.exp(-dt * 6))
		local on = power > 0.02
		if on ~= lastOn then
			lastOn = on
			face.Enabled, light.Enabled = on, on
		end
		if at and (not lastAt or (at - lastAt).Magnitude > 0.05) then
			lastAt = at
			pad.CFrame = CFrame.new(at.X, at.Y - 2.84, at.Z)
			lamp.WorldPosition = at + Vector3.new(0, 11, 0)
		end
		if on then
			disc.ImageTransparency = 1 - power * 0.8
			light.Brightness = 5 * power
		end
	end
end

return You
