--!strict
-- Demo: a row of seats, a door and some light, to look at the passengers without the rest of the game.
-- Set the attribute FolkDemo = true on the player (client side) to start it; see Start.client.luau.
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local BusPlan = require(ReplicatedStorage.Shared.BusPlan)
local Folk = require(script.Parent)
local Surface = require(script.Parent.Parent.Parent.Kit.Surface)

local Demo = {}
Demo.folk = {} :: { any }
local v3, cf = Vector3.new, CFrame.new

local function part(
	parent: Instance,
	size: Vector3,
	at: CFrame,
	color: string,
	material: (Enum.Material | string)?
): Part
	local p = Instance.new("Part")
	p.Anchored, p.CanCollide, p.CanQuery = true, false, false
	p.Size, p.CFrame = size, at
	p.Color = Color3.fromHex(color)
	if typeof(material) == "EnumItem" then
		Surface.raw(p, material)
	else
		Surface.put(p, (material :: string?) or "plain")
	end
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end

-- night outside, a warm room inside; only for this demo
function Demo.night()
	for _, o in Lighting:GetChildren() do
		o:Destroy()
	end
	Lighting.ClockTime = 0
	Lighting.Brightness = 1.2
	Lighting.Ambient = Color3.fromHex("5A5478")
	Lighting.OutdoorAmbient = Color3.fromHex("3C4A86")
	Lighting.EnvironmentDiffuseScale, Lighting.EnvironmentSpecularScale = 0.3, 0.3
	Lighting.ExposureCompensation = 0.1
	local a = Instance.new("Atmosphere")
	a.Density, a.Haze, a.Glare = 0.2, 0.6, 0
	a.Color, a.Decay = Color3.fromHex("27357A"), Color3.fromHex("0E1440")
	a.Parent = Lighting
	local b = Instance.new("BloomEffect")
	b.Intensity, b.Size, b.Threshold = 0.5, 28, 1.25
	b.Parent = Lighting
	local c = Instance.new("ColorCorrectionEffect")
	c.Saturation, c.Contrast = 0.02, 0.08
	c.Parent = Lighting
end

function Demo.bus(parent: Instance): Folder
	local f = Instance.new("Folder")
	f.Name = "FolkDemoBus"
	part(f, v3(BusPlan.WIDTH, 0.4, BusPlan.LENGTH), cf(0, -0.2, 0), "7A4B34", "floorboards")
	part(f, v3(BusPlan.WIDTH, 0.3, BusPlan.LENGTH), cf(0, BusPlan.HEIGHT, 0), "EAD9B4")
	for x = -1, 1, 2 do
		local w = BusPlan.WIDTH / 2
		if x < 0 then
			part(f, v3(0.3, 3.4, BusPlan.LENGTH), cf(x * w, 1.7, 0), "2F6F73")
			part(f, v3(0.3, 2.2, BusPlan.LENGTH), cf(x * w, 9.9, 0), "2F6F73")
		else -- the doorway
			part(f, v3(0.3, 3.4, 37.5), cf(x * w, 1.7, 5.25), "2F6F73")
			part(f, v3(0.3, 2.2, BusPlan.LENGTH), cf(x * w, 9.9, 0), "2F6F73")
		end
		for i = 0, 6 do
			part(f, v3(0.4, 5.6, 0.5), cf(x * w, 6.1, -12.2 + i * 6.5), "2F6F73")
		end
		for row = 1, BusPlan.ROWS do
			local s = BusPlan.seat(row, if x < 0 then "L" else "R")
			part(f, v3(3.4, 0.7, 2.9), s * cf(0, -0.35, -0.05), "F0977A", "cloth")
			part(f, v3(3.4, 2.5, 0.5), s * cf(0, 0.95, 1.5), "F0977A", "cloth")
			part(f, v3(0.4, 1.5, 2.2), s * cf(-1.2, -1.4, 0), "3B3340")
			part(f, v3(0.4, 1.5, 2.2), s * cf(1.2, -1.4, 0), "3B3340")
		end
	end
	local d = BusPlan.DRIVER
	part(f, v3(3, 0.7, 2.6), d * cf(0, -0.35, 0), "3E5A8C")
	part(f, v3(3, 3.4, 0.5), d * cf(0, 1.3, 1.4), "3E5A8C")
	part(f, v3(BusPlan.WIDTH, BusPlan.HEIGHT, 0.4), cf(0, BusPlan.HEIGHT / 2, BusPlan.LENGTH / 2), "2F6F73")
	for i = -1, 2 do
		local lamp = part(f, v3(1.2, 0.25, 1.2), cf(0, BusPlan.HEIGHT - 0.3, -4 + i * 9), "FFE0A0", Enum.Material.Neon)
		local l = Instance.new("PointLight")
		l.Color, l.Range, l.Brightness = Color3.fromHex("FFDCAE"), 19, 1.05
		l.Shadows = i % 2 == 0
		l.Parent = lamp
	end
	part(f, v3(90, 0.4, 150), cf(0, -1.7, 40), "33407A")
	-- a painted night close by: deep blue card, round hills, a moon
	local rng = Random.new(4)
	for x = -1, 1, 2 do
		part(f, v3(0.5, 60, 150), cf(x * 44, 26, 40), "4E63A8")
		for i = 0, 6 do
			local r = rng:NextNumber(18, 34)
			local hill = part(f, Vector3.one * r, cf(x * 42, rng:NextNumber(-8, -2), -24 + i * 20), "28366E")
			hill.Shape = Enum.PartType.Ball
		end
		for _ = 1, 34 do
			part(
				f,
				Vector3.one * rng:NextNumber(0.15, 0.4),
				cf(x * 43, rng:NextNumber(8, 46), rng:NextNumber(-25, 105)),
				"FFF3CF",
				Enum.Material.Neon
			)
		end
	end
	part(f, v3(90, 60, 0.5), cf(0, 26, 114), "4E63A8")
	local moon = part(f, Vector3.one * 7, cf(40, 24, 22), "D8CFA4", Enum.Material.Neon)
	moon.Shape = Enum.PartType.Ball
	for _, p in f:GetChildren() do
		local far = (p :: Part).Position
		if math.abs(far.X) > 20 or math.abs(far.Z) > 40 then
			(p :: Part).CastShadow = false
		end
	end
	f.Parent = parent
	return f
end

local running: RBXScriptConnection? = nil
function Demo.run()
	if running then
		return
	end
	Demo.night()
	for _, name in { "Baseplate", "SpawnLocation" } do -- on this screen only
		local old = workspace:FindFirstChild(name)
		if old then
			old:Destroy()
		end
	end
	Demo.bus(workspace)
	Folk.load()
	running = RunService.RenderStepped:Connect(function(dt)
		for _, f in Demo.folk do
			f:step(dt)
		end
	end)
end

function Demo.new(kind: string, version: number?, seed: number?): any
	local f = Folk.new(workspace, kind, seed or #Demo.folk + 1, version)
	table.insert(Demo.folk, f)
	return f
end

function Demo.wipe()
	for _, f in Demo.folk do
		f:destroy()
	end
	table.clear(Demo.folk)
end

-- all six get on, sit down and ask for things; you stand in the aisle at the front
function Demo.show()
	Demo.run()
	local ground = part(workspace, v3(90, 1, 150), cf(0, -0.52, 0), "7A4B34")
	ground.Transparency, ground.CanCollide = 1, true
	local me = Players.LocalPlayer
	local body = me and me.Character
	if body then
		body:PivotTo(CFrame.lookAt(v3(0, 3.2, -20), v3(0, 3.2, 0)))
		local cam = workspace.CurrentCamera
		if cam then
			cam.CFrame = CFrame.lookAt(v3(0, 6, -23), v3(0, 4.5, 0))
		end
	end
	for i, kind in Folk.ORDER do
		local f = Demo.new(kind)
		f:place(BusPlan.STEP_OUT * cf(4 + i * 3, 0, 0))
		task.delay(i * 1.6, function()
			f:board(5 - (i - 1) // 2, if i % 2 == 0 then "R" else "L", function()
				f:want(({ "cold", "thirst", "dark" })[i % 3 + 1])
			end)
		end)
	end
end

return Demo
