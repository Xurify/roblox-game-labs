--!strict
-- Stage: live 3D pictures inside the UI. Item icons, character portraits, shop previews.
--   Stage.show(slot, swordTemplate, { yaw = 35, pitch = 15, spin = 40 })
-- The subject is cloned, centred and framed for you. Spin only a few at once; still pictures cost nothing.
local RunService = game:GetService("RunService")

local Stage = {}

export type Options = {
	yaw: number?, -- degrees (default 30)
	pitch: number?, -- degrees, positive looks down (default 15)
	roll: number?, -- tilts the picture; 45 suits swords and tools
	zoom: number?, -- 1 = whole subject just fits; 1.3 = closer
	lift: number?, -- aims above the middle, as a share of the height: 0.25 frames a head and shoulders
	spin: number?, -- degrees per second
	light: Color3?,
	ambient: Color3?,
	lightDirection: Vector3?,
	tint: Color3?, -- Color3.new(0, 0, 0) gives a mystery silhouette
}

function Stage.show(parent: Instance, subject: Instance, options: Options?): ViewportFrame
	local o: Options = options or {}
	local view = Instance.new("ViewportFrame")
	view.Name = "Stage"
	view.BackgroundTransparency = 1
	view.Size = UDim2.fromScale(1, 1)
	view.LightColor = o.light or Color3.fromRGB(255, 244, 224)
	view.Ambient = o.ambient or Color3.fromRGB(150, 150, 172)
	view.LightDirection = o.lightDirection or Vector3.new(-0.6, -1, -0.5)
	view.ImageColor3 = o.tint or Color3.new(1, 1, 1)
	local model = Instance.new("Model")
	local copy = subject:Clone()
	copy.Parent = model
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = true
			d.LocalTransparencyModifier = 0
		elseif d:IsA("LuaSourceContainer") then
			d:Destroy()
		end
	end
	local world = Instance.new("WorldModel")
	world.Parent = view
	model.Parent = world
	local box, size = model:GetBoundingBox()
	local camera = Instance.new("Camera")
	camera.FieldOfView = 24
	camera.Parent = view
	view.CurrentCamera = camera
	local far = size.Magnitude / 2 / math.sin(math.rad(12)) / (o.zoom or 1)
	local pitch, roll = math.rad(o.pitch or 15), math.rad(o.roll or 0)
	local function aim(yaw: number)
		camera.CFrame = CFrame.new(box.Position + Vector3.yAxis * size.Y * (o.lift or 0))
			* CFrame.Angles(0, yaw, 0)
			* CFrame.Angles(-pitch, 0, 0)
			* CFrame.new(0, 0, far)
			* CFrame.Angles(0, 0, roll)
	end
	local yaw = math.rad(o.yaw or 30)
	aim(yaw)
	view.Parent = parent
	local rate = o.spin
	if rate then
		local function isShown(node: Instance): boolean
			local current: Instance? = node
			while current do
				if current:IsA("GuiObject") then
					if not current.Visible then
						return false
					end
				elseif current:IsA("LayerCollector") then
					return current.Enabled
				end
				current = current.Parent
			end
			return true
		end
		local link: RBXScriptConnection
		link = RunService.RenderStepped:Connect(function(dt)
			if not view:IsDescendantOf(game) then
				link:Disconnect()
			elseif view.AbsoluteSize.X > 0 and isShown(view) then
				yaw += math.rad(rate) * dt
				aim(yaw)
			end
		end)
	end
	return view
end

return Stage
