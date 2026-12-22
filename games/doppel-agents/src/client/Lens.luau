--!strict
-- Keeps the play camera on the player's side of walls and columns. The real colliders are invisible on
-- the client, and Roblox's own camera only stops at things it can see.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Lens = {}
local PAD = 0.5
local pulled: number? = nil

-- A column right beside the lens turns to tracing paper instead of filling half the picture.
local function clear(eye: Vector3, dt: number)
	for _, c in CollectionService:GetTagged("Column") do
		if c:IsA("BasePart") then
			local d = eye - c.Position
			local near = Vector2.new(d.X, d.Z).Magnitude
			local want = if math.abs(d.Y) < c.Size.Y / 2 + 2 then math.clamp((7.5 - near) / 3, 0, 1) * 0.85 else 0
			local now = c.LocalTransparencyModifier
			if math.abs(want - now) > 0.01 then
				c.LocalTransparencyModifier = now + (want - now) * (1 - math.exp(-dt * 9))
			end
		end
	end
end

function Lens.install(world: Instance)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { world }
	params.RespectCanCollide = true
	RunService:BindToRenderStep("PlayLens", Enum.RenderPriority.Camera.Value + 1, function(dt)
		local cam = workspace.CurrentCamera
		local character = Players.LocalPlayer.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if not (cam and root and root:IsA("BasePart")) or cam.CameraType ~= Enum.CameraType.Custom then
			pulled = nil
			return
		end
		local focus = root.Position + Vector3.new(0, 1.9, 0)
		local out = cam.CFrame.Position - focus
		local far = out.Magnitude
		if far < 1.5 then
			return
		end
		local hit = workspace:Spherecast(focus, PAD, out, params)
		local want = if hit then math.max(1.5, hit.Distance) else far
		local now = pulled or far
		-- In at once, out gently, so passing a column does not make the view pump.
		now = if want < now then want else now + (want - now) * (1 - math.exp(-dt * 5))
		pulled = now
		if now < far - 0.02 then
			cam.CFrame = cam.CFrame.Rotation + (focus + out.Unit * now)
		end
		clear(cam.CFrame.Position, dt)
	end)
end

return Lens
