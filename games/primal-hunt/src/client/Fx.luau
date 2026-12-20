--!strict
-- Client-side game feel: camera hit-kick, tracer beams, floating damage popups,
-- and local jetpack burst impulse.

local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local Fx = {}

local player = Players.LocalPlayer
local kickEnd = 0
local kickPower = 0

function Fx.cameraKick(power: number?, duration: number?)
	local cam = workspace.CurrentCamera
	if cam == nil then
		return
	end
	kickPower = math.max(kickPower, power or 1.8)
	kickEnd = os.clock() + (duration or 0.065)
	cam.FieldOfView = 70 + kickPower
	task.delay(duration or 0.07, function()
		if os.clock() >= kickEnd and workspace.CurrentCamera then
			TweenService:Create(workspace.CurrentCamera, TweenInfo.new(0.12), { FieldOfView = 70 }):Play()
			kickPower = 0
		end
	end)
end

function Fx.jetBurst(power: number)
	local char = player.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	if hrp == nil or not hrp:IsA("BasePart") then
		return
	end
	local vel = hrp.AssemblyLinearVelocity
	local look = workspace.CurrentCamera and workspace.CurrentCamera.CFrame.LookVector or hrp.CFrame.LookVector
	local horiz = Vector3.new(look.X, 0, look.Z)
	if horiz.Magnitude > 0.05 then
		horiz = horiz.Unit
	end
	hrp.AssemblyLinearVelocity =
		Vector3.new(vel.X * 0.4 + horiz.X * 36, math.max(power, 42), vel.Z * 0.4 + horiz.Z * 36)
	Fx.cameraKick(2.2, 0.08)
end

function Fx.spawnTracer(fromPos: Vector3, toPos: Vector3, color: Color3)
	local dist = (toPos - fromPos).Magnitude
	if dist < 0.5 then
		return
	end
	local beam = Instance.new("Part")
	beam.Anchored = true
	beam.CanCollide = false
	beam.Material = Enum.Material.Neon
	beam.Color = color
	beam.Size = Vector3.new(0.28, 0.28, dist)
	beam.CFrame = CFrame.lookAt((fromPos + toPos) / 2, toPos)
	beam.Transparency = 0.15
	beam.Parent = workspace
	TweenService:Create(beam, TweenInfo.new(0.12), { Transparency = 1, Size = Vector3.new(0.08, 0.08, dist) }):Play()
	Debris:AddItem(beam, 0.15)
end

function Fx.popup(worldPos: Vector3, text: string, color: Color3)
	local anchor = Instance.new("Part")
	anchor.Anchored = true
	anchor.CanCollide = false
	anchor.Transparency = 1
	anchor.Size = Vector3.new(0.5, 0.5, 0.5)
	anchor.Position = worldPos + Vector3.new(math.random(-15, 15) / 10, 3.5, math.random(-15, 15) / 10)
	anchor.Parent = workspace

	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.fromOffset(120, 38)
	bb.AlwaysOnTop = true
	bb.Parent = anchor

	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.fromScale(1, 1)
	lbl.BackgroundTransparency = 1
	lbl.Font = Enum.Font.GothamBlack
	lbl.Text = text
	lbl.TextColor3 = color
	lbl.TextStrokeTransparency = 0.25
	lbl.TextScaled = true
	lbl.Parent = bb

	TweenService:Create(anchor, TweenInfo.new(0.65), { Position = anchor.Position + Vector3.new(0, 4.5, 0) }):Play()
	TweenService:Create(lbl, TweenInfo.new(0.65), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
	Debris:AddItem(anchor, 0.7)
end

return Fx
