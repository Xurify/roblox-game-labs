--!strict
-- Which one is you: a paper sunburst turning under your own feet, in the colour of the eye, and a tag
-- over your head whenever you have been standing still in the crowd.
local Players = game:GetService("Players")

local P = require(script.Parent.Parent.Palette)
local Cut = require(script.Parent.Cut)

local You = {}
local RAYS = 20

function You.create(gui: Instance): (dt: number, tone: Color3, turn: number, shown: boolean) -> ()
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

	local still, size = 0, 0
	return function(dt: number, tone: Color3, turn: number, shown: boolean)
		local character = Players.LocalPlayer.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local on = shown and root ~= nil and humanoid ~= nil
		face.Enabled = on
		if not (on and root and root:IsA("BasePart") and humanoid) then
			tag.Visible = false
			return
		end
		pad.CFrame = CFrame.new(root.Position - Vector3.new(0, 2.82, 0))
		ring.Rotation = turn
		ring.ImageColor3 = tone
		still = if humanoid.MoveDirection.Magnitude > 0.05 then 0 else still + dt
		size += ((if still > 0.7 then 1 else 0) - size) * (1 - math.exp(-dt * 9))
		local cam = workspace.CurrentCamera
		local at, front = cam:WorldToViewportPoint(root.Position + Vector3.new(0, 3.1, 0))
		tag.Visible = front and size > 0.03
		tag.Position = UDim2.fromOffset(at.X, at.Y + math.sin(os.clock() * 3.4) * 4)
		fit.Scale = math.max(0.01, size * math.clamp(cam.ViewportSize.Y / 900, 0.6, 1.4))
	end
end

return You
