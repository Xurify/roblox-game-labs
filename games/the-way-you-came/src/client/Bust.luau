--!strict
-- A small still picture of somebody's doll for the beads at the top of the screen: a wooden head with their own hair,
-- and their own shirt as a collar.
--   Bust.of(character): ViewportFrame?     clone the result as often as you like; nothing in it moves, so it is drawn once
-- The picture is 2.05 studs wide and 2.4 high, and the head is in its upper half.
local Bust = {}
Bust.high = 2.4 / 2.05 -- height by width

local function still(p: BasePart, into: Instance): BasePart
	local c = p:Clone()
	for _, d in c:GetChildren() do
		if not d:IsA("SpecialMesh") and not d:IsA("SurfaceAppearance") then
			d:Destroy()
		end
	end
	c.Anchored = true
	c.Transparency = 0
	c.LocalTransparencyModifier = 0
	c.CFrame = p.CFrame
	c.Parent = into
	return c
end

function Bust.of(character: Model): ViewportFrame?
	local head, chest = character:FindFirstChild("Head"), character:FindFirstChild("UpperTorso")
	chest = chest or character:FindFirstChild("Torso")
	if not head or not chest or not head:IsA("BasePart") or not chest:IsA("BasePart") then
		return nil
	end
	local at = head.CFrame
	local s = head.Size.Y / 1.2
	local view = Instance.new("ViewportFrame")
	view.Name = "Bust"
	view.BackgroundTransparency = 1
	view.Ambient = Color3.fromRGB(150, 146, 156)
	view.LightColor = Color3.fromRGB(255, 244, 224)
	view.LightDirection = at:VectorToWorldSpace(Vector3.new(0.5, -0.7, 1))
	-- carved meshes are not drawn in here, so the head is a plain egg; the face is painted over it
	local egg = Instance.new("Part")
	egg.Anchored = true
	egg.Size = Vector3.new(1.14, 1.32, 1.12) * s
	egg.Color = Color3.fromRGB(222, 172, 116)
	egg.Material = Enum.Material.SmoothPlastic
	egg.CFrame = at
	local round = Instance.new("SpecialMesh")
	round.MeshType = Enum.MeshType.Sphere
	round.Parent = egg
	egg.Parent = view
	for _, a in character:GetChildren() do
		local h = a:IsA("Accessory") and a:FindFirstChild("Handle")
		if h and h:IsA("BasePart") and (h.Position - at.Position).Magnitude < 2.4 then
			still(h, view)
		end
	end
	-- a shirt is only drawn on a body with a Humanoid
	local body = Instance.new("Model")
	local human = Instance.new("Humanoid")
	human.RigType = if character:FindFirstChild("UpperTorso") then Enum.HumanoidRigType.R15 else Enum.HumanoidRigType.R6
	human.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	human.Parent = body
	for _, d in character:GetChildren() do
		if d:IsA("Shirt") or d:IsA("BodyColors") then
			d:Clone().Parent = body
		end
	end
	local collar = still(chest, body)
	-- as narrow as the carved one
	collar.Size *= Vector3.new(0.72, 1, 0.8)
	collar.CFrame = at * CFrame.new(0, -0.62 * s - collar.Size.Y / 2, 0)
	body.Parent = view
	local cam = Instance.new("Camera")
	local spot = at * CFrame.new(0, 0.1 * s, 0)
	-- from far away, so that a head of 32 pixels is not all nose
	cam.FieldOfView = 8
	local far = 1.2 * s / math.tan(math.rad(4))
	cam.CFrame = CFrame.lookAt((spot * CFrame.new(0, 0, -far)).Position, spot.Position, spot.UpVector)
	cam.Parent = view
	view.CurrentCamera = cam
	return view
end

return Bust
