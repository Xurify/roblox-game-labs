--!strict
-- Client visual effects: cannonballs, explosions, hit-stop, screen shake, boarding zip flight
-- (coyote boarding snaps to the moving deck), leg stride animation, storm atmosphere, emotes.
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Fx = {}

local localPlayer = Players.LocalPlayer
local fxFolder = Instance.new("Folder")
fxFolder.Name = "ClientFx"
fxFolder.Parent = workspace

local shakeAmount = 0
local stormActive = false
local rainActive = false
local strideClock = 0

local function boom(pos: Vector3, size: number, rgb: { number }?)
	local color = if rgb then Color3.fromRGB(rgb[1], rgb[2], rgb[3]) else Color3.fromRGB(255, 175, 70)
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.Shape = Enum.PartType.Ball
	p.Material = Enum.Material.Neon
	p.Color = color
	p.Size = Vector3.new(1, 1, 1) * (size * 0.4)
	p.Position = pos
	p.Transparency = 0.1
	p.Parent = fxFolder
	local tween = TweenService:Create(
		p,
		TweenInfo.new(0.32, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
		{ Size = Vector3.new(1, 1, 1) * (size * 1.4), Transparency = 1 }
	)
	tween:Play()
	task.delay(0.36, function()
		if p.Parent then
			p:Destroy()
		end
	end)
end

local function cannonball(from: Vector3, to: Vector3, duration: number, enemy: boolean)
	local ball = Instance.new("Part")
	ball.Anchored = true
	ball.CanCollide = false
	ball.CanQuery = false
	ball.Shape = Enum.PartType.Ball
	ball.Size = Vector3.new(1.8, 1.8, 1.8)
	ball.Material = Enum.Material.Neon
	ball.Color = if enemy then Color3.fromRGB(255, 95, 75) else Color3.fromRGB(255, 218, 110)
	ball.Position = from
	ball.Parent = fxFolder
	boom(from, 3.2, { 255, 200, 120 })
	local start = os.clock()
	local conn: RBXScriptConnection? = nil
	conn = RunService.RenderStepped:Connect(function()
		local t = math.min(1, (os.clock() - start) / math.max(0.08, duration))
		local arc = math.sin(t * math.pi) * math.min(28, (to - from).Magnitude * 0.12)
		ball.Position = from:Lerp(to, t) + Vector3.new(0, arc, 0)
		if t >= 1 then
			if conn then
				conn:Disconnect()
			end
			ball:Destroy()
		end
	end)
end

local function beamLine(from: Vector3, to: Vector3, duration: number, color: Color3)
	local dist = (to - from).Magnitude
	if dist < 0.5 then
		return
	end
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.Material = Enum.Material.Neon
	p.Color = color
	p.Transparency = 0.25
	p.Size = Vector3.new(0.6, 0.6, dist)
	p.CFrame = CFrame.lookAt((from + to) / 2, to)
	p.Parent = fxFolder
	task.delay(duration, function()
		if p.Parent then
			p:Destroy()
		end
	end)
end

local function findShipById(shipId: number): Model?
	local ships = workspace:FindFirstChild("Ships")
	if not ships then
		return nil
	end
	for _, m in ships:GetChildren() do
		if m:IsA("Model") and m:GetAttribute("ShipId") == shipId then
			return m
		end
	end
	return nil
end

-- Client-side Zip boarding flight: snaps smoothly to the live moving deck (coyote boarding).
function Fx.zipToShip(payload: any)
	if typeof(payload) ~= "table" or typeof(payload.shipId) ~= "number" then
		return
	end
	local char = localPlayer.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	if not hrp or not hrp:IsA("BasePart") then
		return
	end
	local shipModel = findShipById(payload.shipId)
	local deck = shipModel and shipModel:FindFirstChild("Deck")
	if not deck or not deck:IsA("BasePart") then
		return
	end
	local fromPos = hrp.Position
	local duration = payload.duration or 0.45
	local start = os.clock()
	hrp.Anchored = true
	local conn: RBXScriptConnection? = nil
	conn = RunService.RenderStepped:Connect(function()
		local t = math.min(1, (os.clock() - start) / math.max(0.1, duration))
		if not deck.Parent or not hrp.Parent then
			hrp.Anchored = false
			if conn then
				conn:Disconnect()
			end
			return
		end
		local dest = (deck.CFrame * CFrame.new(0, 4.5, 0)).Position
		local arc = math.sin(t * math.pi) * 18
		hrp.CFrame = CFrame.new(fromPos:Lerp(dest, t) + Vector3.new(0, arc, 0))
		if t >= 1 then
			hrp.Anchored = false
			hrp.AssemblyLinearVelocity = Vector3.zero
			if conn then
				conn:Disconnect()
			end
		end
	end)
end

local function updateAtmosphere()
	local atmo = Lighting:FindFirstChild("Haze")
	if not atmo or not atmo:IsA("Atmosphere") then
		return
	end
	local density = if stormActive then 0.62 elseif rainActive then 0.42 else 0.32
	local color = if stormActive
		then Color3.fromRGB(185, 118, 72)
		elseif rainActive then Color3.fromRGB(165, 225, 255)
		else Color3.fromRGB(240, 205, 160)
	TweenService:Create(atmo, TweenInfo.new(1.5), { Density = density, Color = color }):Play()
end

function Fx.handle(kind: string, data: any)
	if kind == "boom" and typeof(data) == "table" and typeof(data.pos) == "Vector3" then
		boom(data.pos, data.size or 6, data.color)
	elseif kind == "cannon" and typeof(data) == "table" then
		if typeof(data.from) == "Vector3" and typeof(data.to) == "Vector3" then
			cannonball(data.from, data.to, data.duration or 0.5, data.enemy == true)
		end
	elseif kind == "telegraph" and typeof(data) == "table" then
		if typeof(data.from) == "Vector3" and typeof(data.to) == "Vector3" then
			beamLine(data.from, data.to, data.duration or 1.5, Color3.fromRGB(255, 55, 45))
			shakeAmount = math.max(shakeAmount, 0.25)
		end
	elseif kind == "zip" and typeof(data) == "table" then
		if typeof(data.from) == "Vector3" and typeof(data.to) == "Vector3" then
			beamLine(
				data.from,
				data.to,
				0.5,
				if data.kind == "breach" then Color3.fromRGB(255, 195, 70) else Color3.fromRGB(130, 220, 255)
			)
		end
	elseif kind == "shake" and typeof(data) == "table" then
		shakeAmount = math.max(shakeAmount, tonumber(data.amount) or 0.3)
	elseif kind == "hit" and typeof(data) == "table" then
		shakeAmount = math.max(shakeAmount, 0.45)
		if typeof(data.pos) == "Vector3" then
			boom(data.pos, 4.5, { 255, 255, 255 })
		end
		if data.hitStop then
			local cam = workspace.CurrentCamera
			if cam then
				local baseFov = cam.FieldOfView
				cam.FieldOfView = baseFov - 2.5
				task.delay(0.06, function()
					cam.FieldOfView = baseFov
				end)
			end
		end
	elseif kind == "hurt" then
		shakeAmount = math.max(shakeAmount, 0.55)
	elseif kind == "event" and typeof(data) == "table" then
		if data.kind == "sandstorm" then
			stormActive = data.active == true
			updateAtmosphere()
		elseif data.kind == "glassrain" then
			rainActive = data.active == true
			updateAtmosphere()
		end
	elseif kind == "emote" and typeof(data) == "table" then
		local p = Players:GetPlayerByUserId(tonumber(data.userId) or 0)
		local hrp = p and p.Character and p.Character:FindFirstChild("HumanoidRootPart")
		if hrp and hrp:IsA("BasePart") then
			boom(hrp.Position + Vector3.new(0, 5, 0), 5, { 255, 215, 90 })
		end
	end
end

-- Drive camera shake and sand-walker leg stride animation every frame.
function Fx.start()
	RunService.RenderStepped:Connect(function(dt: number)
		strideClock += dt
		-- Camera shake decay
		local cam = workspace.CurrentCamera
		if cam and shakeAmount > 0.005 then
			local off = Vector3.new((math.random() - 0.5) * 2 * shakeAmount, (math.random() - 0.5) * 2 * shakeAmount, 0)
			cam.CFrame = cam.CFrame * CFrame.new(off)
			shakeAmount = math.max(0, shakeAmount - dt * 2.4)
		end
		-- Swing Motor6D legs based on ship Speed attribute
		local ships = workspace:FindFirstChild("Ships")
		if ships then
			for _, model in ships:GetChildren() do
				if model:IsA("Model") then
					local spd = tonumber(model:GetAttribute("Speed")) or 0
					local look = model:FindFirstChild("Look")
					if look then
						for _, child in look:GetChildren() do
							if child.Name == "Leg" then
								local m6 = child:FindFirstChild("Stride")
								if m6 and m6:IsA("Motor6D") then
									local phase = tonumber(m6:GetAttribute("Phase")) or 0
									local swing = math.sin(strideClock * (1.2 + spd * 0.14) + phase)
										* math.clamp(spd / 32, 0.02, 0.45)
									local baseAng = if m6.C0.X < 0 then -0.32 else 0.32
									m6.C0 = CFrame.new(m6.C0.Position) * CFrame.Angles(swing, 0, baseAng)
								end
							end
						end
					end
				end
			end
		end
	end)
end

return Fx
