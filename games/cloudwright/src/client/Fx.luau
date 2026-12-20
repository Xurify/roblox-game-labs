--!strict
-- Tactile game feel and visual feedback built from pure engine primitives:
-- Grapple Beam + reel animation, cannon tracers, hit-stop camera punch,
-- Storm Surge sky shift, Storm Wall / Leviathan telegraph rumble.

local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Remotes = ReplicatedStorage:WaitForChild("Remotes", 10) :: Folder
local FxRemote = Remotes:WaitForChild("Fx", 10) :: RemoteEvent

local Fx = {}

local shakeMagnitude = 0
local fovPunch = 0
local surgeActive = false
local baseFov = 70

local fxFolder = Instance.new("Folder")
fxFolder.Name = "ClientFx"
fxFolder.Parent = workspace

local function spawnGrappleBeam(fromPos: Vector3, toPos: Vector3, color: Color3, mutated: boolean)
	local p0 = Instance.new("Part")
	p0.Anchored = true
	p0.CanCollide = false
	p0.CanQuery = false
	p0.Transparency = 1
	p0.Size = Vector3.new(0.5, 0.5, 0.5)
	p0.Position = fromPos
	p0.Parent = fxFolder

	local p1 = Instance.new("Part")
	p1.Anchored = true
	p1.CanCollide = false
	p1.CanQuery = false
	p1.Transparency = 1
	p1.Size = Vector3.new(0.5, 0.5, 0.5)
	p1.Position = toPos
	p1.Parent = fxFolder

	local a0 = Instance.new("Attachment")
	a0.Parent = p0
	local a1 = Instance.new("Attachment")
	a1.Parent = p1

	local beam = Instance.new("Beam")
	beam.Attachment0 = a0
	beam.Attachment1 = a1
	beam.Color = ColorSequence.new(color)
	beam.Width0 = if mutated then 1.2 else 0.55
	beam.Width1 = if mutated then 1.0 else 0.45
	beam.LightEmission = 0.8
	beam.FaceCamera = true
	beam.Parent = p0

	-- Visual crate reeling back into the ship's winch
	local crate = Instance.new("Part")
	crate.Anchored = true
	crate.CanCollide = false
	crate.CanQuery = false
	crate.Size = Vector3.new(3.8, 3.8, 3.8)
	crate.Color = color
	crate.Material = if mutated then Enum.Material.Neon else Enum.Material.WoodPlanks
	crate.Position = toPos
	crate.Parent = fxFolder

	if mutated then
		local emitter = Instance.new("ParticleEmitter")
		emitter.Color = ColorSequence.new(color)
		emitter.Rate = 45
		emitter.Lifetime = NumberRange.new(0.4, 0.9)
		emitter.Speed = NumberRange.new(8, 18)
		emitter.LightEmission = 0.9
		emitter.Parent = crate
		fovPunch = 6
		shakeMagnitude = 0.65
	else
		fovPunch = 2.6
		shakeMagnitude = 0.25
	end

	task.spawn(function()
		local elapsed = 0
		local duration = 0.34
		while elapsed < duration do
			local dt = RunService.RenderStepped:Wait()
			elapsed += dt
			local alpha = math.clamp(elapsed / duration, 0, 1)
			local pos = toPos:Lerp(fromPos, alpha * alpha)
			p1.Position = pos
			crate.CFrame = CFrame.new(pos) * CFrame.Angles(elapsed * 4, elapsed * 5, 0)
		end
		p0:Destroy()
		p1:Destroy()
		crate:Destroy()
	end)
end

local function spawnCannonShot(fromPos: Vector3, toPos: Vector3)
	local ball = Instance.new("Part")
	ball.Shape = Enum.PartType.Ball
	ball.Anchored = true
	ball.CanCollide = false
	ball.CanQuery = false
	ball.Size = Vector3.new(2.2, 2.2, 2.2)
	ball.Color = Color3.fromRGB(255, 160, 60)
	ball.Material = Enum.Material.Neon
	ball.Position = fromPos
	ball.Parent = fxFolder

	local a0 = Instance.new("Attachment")
	a0.Position = Vector3.new(0, 0.6, 0)
	a0.Parent = ball
	local a1 = Instance.new("Attachment")
	a1.Position = Vector3.new(0, -0.6, 0)
	a1.Parent = ball
	local trail = Instance.new("Trail")
	trail.Attachment0 = a0
	trail.Attachment1 = a1
	trail.Color = ColorSequence.new(Color3.fromRGB(255, 190, 90), Color3.fromRGB(255, 80, 30))
	trail.Lifetime = 0.22
	trail.Parent = ball

	task.spawn(function()
		local dist = (toPos - fromPos).Magnitude
		local duration = math.clamp(dist / 260, 0.14, 0.55)
		local elapsed = 0
		while elapsed < duration do
			local dt = RunService.RenderStepped:Wait()
			elapsed += dt
			local alpha = math.clamp(elapsed / duration, 0, 1)
			ball.Position = fromPos:Lerp(toPos, alpha)
		end
		-- Impact flash
		ball.Size = Vector3.new(8, 8, 8)
		ball.Transparency = 0.35
		task.wait(0.08)
		ball:Destroy()
	end)
end

local function spawnBurst(position: Vector3, color: Color3, size: number)
	local orb = Instance.new("Part")
	orb.Shape = Enum.PartType.Ball
	orb.Anchored = true
	orb.CanCollide = false
	orb.CanQuery = false
	orb.Color = color
	orb.Material = Enum.Material.Neon
	orb.Size = Vector3.new(size, size, size)
	orb.Position = position
	orb.Transparency = 0.25
	orb.Parent = fxFolder

	task.spawn(function()
		local elapsed = 0
		while elapsed < 0.25 do
			local dt = RunService.RenderStepped:Wait()
			elapsed += dt
			local alpha = elapsed / 0.25
			orb.Size = Vector3.new(size, size, size) * (1 + alpha * 1.4)
			orb.Transparency = 0.25 + alpha * 0.75
		end
		orb:Destroy()
	end)
end

function Fx.setSurge(active: boolean)
	surgeActive = active
end

function Fx.start()
	FxRemote.OnClientEvent:Connect(function(payload: any)
		if type(payload) ~= "table" then
			return
		end
		local kind = payload.kind
		if kind == "grapple" and typeof(payload.from) == "Vector3" and typeof(payload.to) == "Vector3" then
			local color = if typeof(payload.color) == "Color3" then payload.color else Color3.fromRGB(255, 224, 110)
			spawnGrappleBeam(payload.from, payload.to, color, payload.mutated == true)
		elseif kind == "cannon" and typeof(payload.from) == "Vector3" and typeof(payload.to) == "Vector3" then
			spawnCannonShot(payload.from, payload.to)
			fovPunch = math.max(fovPunch, 2.0)
			shakeMagnitude = math.max(shakeMagnitude, 0.2)
		elseif kind == "shipHit" and typeof(payload.pos) == "Vector3" then
			spawnBurst(payload.pos, Color3.fromRGB(255, 95, 55), 6)
			shakeMagnitude = math.max(shakeMagnitude, 0.45)
		elseif kind == "creatureHit" and typeof(payload.pos) == "Vector3" then
			spawnBurst(payload.pos, Color3.fromRGB(135, 235, 255), 7)
		elseif kind == "bank" and typeof(payload.pos) == "Vector3" then
			spawnBurst(payload.pos + Vector3.new(0, 6, 0), Color3.fromRGB(130, 255, 185), 9)
			fovPunch = math.max(fovPunch, 3.5)
		elseif kind == "stormWarn" or kind == "telegraph" then
			shakeMagnitude = math.max(shakeMagnitude, 0.7)
		elseif kind == "stormShove" and typeof(payload.pos) == "Vector3" then
			spawnBurst(payload.pos, Color3.fromRGB(115, 205, 255), 12)
			shakeMagnitude = math.max(shakeMagnitude, 1.0)
			fovPunch = math.max(fovPunch, 5.0)
		end
	end)

	RunService.RenderStepped:Connect(function(dt: number)
		local camera = workspace.CurrentCamera
		if camera then
			if fovPunch > 0.05 then
				fovPunch = math.max(0, fovPunch - dt * 18)
				camera.FieldOfView = baseFov + fovPunch
			elseif math.abs(camera.FieldOfView - baseFov) > 0.2 then
				camera.FieldOfView = baseFov
			end
			if shakeMagnitude > 0.02 then
				shakeMagnitude = math.max(0, shakeMagnitude - dt * 2.2)
				local rx = (math.random() * 2 - 1) * shakeMagnitude
				local ry = (math.random() * 2 - 1) * shakeMagnitude
				camera.CFrame = camera.CFrame * CFrame.new(rx, ry, 0)
			end
		end

		-- Smoothly transition lighting between calm sunny skies and Storm Surge
		local targetClock = if surgeActive then 18.6 else 15.2
		Lighting.ClockTime += (targetClock - Lighting.ClockTime) * math.min(1, dt * 1.8)
		local atmo = Lighting:FindFirstChildOfClass("Atmosphere")
		if atmo then
			local targetColor = if surgeActive then Color3.fromRGB(98, 128, 188) else Color3.fromRGB(205, 226, 245)
			local targetDensity = if surgeActive then 0.36 else 0.24
			atmo.Color = atmo.Color:Lerp(targetColor, math.min(1, dt * 2))
			atmo.Density += (targetDensity - atmo.Density) * math.min(1, dt * 2)
		end
	end)
end

return Fx
