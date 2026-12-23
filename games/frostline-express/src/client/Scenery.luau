--!strict
-- Scenery: builds the whole world behind the title, then drives motion, weather and light every frame.
local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Kit = script.Parent.Kit
local Mesh = require(Kit.Mesh)
local Sky = require(Kit.Sky)
local Dress = require(Kit.Dress)
local P = require(script.Parent.Art.Palette)
local Sculpt = require(script.Parent.Art.Sculpt)
local SculptOut = require(script.Parent.Art.SculptOut)
local SculptCrew = require(script.Parent.Art.SculptCrew)
local Crew = require(script.Parent.World.Crew)
local Train = require(script.Parent.World.Train)
local Land = require(script.Parent.World.Land)
local Station = require(script.Parent.World.Station)

local Scenery = {
	speed = 0,
	ready = false,
	progress = 0,
	templates = {} :: { [string]: MeshPart },
	train = Train,
	land = Land,
	crew = Crew,
	dark = 0, -- extra darkness asked for by scares, 0-1
	inside = true,
}

local TOP = 60 -- studs per second at full steam
local snap: any = nil
local departAt = -1
local departOffset = 0
local wasPlatform = true
local OUTSIDE = Color3.fromRGB(62, 62, 86)
local INSIDE = Color3.fromRGB(64, 56, 80)
local indoors = 0
local blizzard = 0
local FOG = Color3.fromRGB(74, 104, 168)
local grade: ColorCorrectionEffect
local bloom: BloomEffect

local function lighting()
	for _, c in Lighting:GetChildren() do
		if c:IsA("PostEffect") or c:IsA("Atmosphere") or c:IsA("Sky") then
			c:Destroy()
		end
	end
	Lighting.ClockTime = 14.6 -- a painted sky dims with the sun, so the "moon" is a cold, weak noon light
	Lighting.GeographicLatitude = 28
	Lighting.Brightness = 0.85
	Lighting.Ambient = Color3.fromRGB(70, 66, 84)
	Lighting.OutdoorAmbient = Color3.fromRGB(74, 98, 160)
	Lighting.ColorShift_Top = Color3.fromRGB(150, 190, 255)
	Lighting.EnvironmentDiffuseScale = 0.35
	Lighting.EnvironmentSpecularScale = 0.5
	Lighting.ExposureCompensation = 0.1
	Lighting.GlobalShadows = true
	Lighting.FogColor = FOG
	Lighting.FogStart = 40
	Lighting.FogEnd = 1150
	grade = Instance.new("ColorCorrectionEffect")
	grade.Contrast = 0.06
	grade.Saturation = -0.08
	grade.TintColor = Color3.fromRGB(255, 249, 240)
	grade.Parent = Lighting
	bloom = Instance.new("BloomEffect")
	bloom.Intensity = 0.45
	bloom.Size = 26
	bloom.Threshold = 1.5
	bloom.Parent = Lighting
end

function Scenery.build()
	lighting()
	task.spawn(function()
		Sky.paint({
			zenith = Color3.fromRGB(10, 20, 58),
			mid = Color3.fromRGB(28, 56, 122),
			horizon = Color3.fromRGB(98, 130, 196),
			ground = Color3.fromRGB(40, 60, 110),
			sun = Vector3.new(-0.35, 0.42, 0.7),
			sunColor = Color3.fromRGB(226, 238, 255),
			glow = 0.35,
			disc = 0.02,
			clouds = 0.28,
			cloudLight = Color3.fromRGB(110, 142, 200),
			cloudDark = Color3.fromRGB(26, 42, 88),
			cloudScale = 1.4,
			stars = 0.9,
			aurora = { P.Mint, Color3.fromRGB(118, 120, 255) },
			seed = 7,
			size = 256,
		} :: any)
	end)
	local list: { [string]: () -> MeshPart? } = {}
	local total, done = 0, 0
	for _, set in { Sculpt.jobs, SculptOut.jobs, SculptCrew.jobs } do
		for name, fn in set do
			total += 1
			list[name] = function(): MeshPart?
				local part = fn()
				done += 1
				Scenery.progress = done / total * 0.8
				return part
			end
		end
	end
	local t = Mesh.all(list)
	Scenery.templates = t
	if t.bayWood and t.locoBoiler then
		Dress.on("Hull", function(inst)
			Dress.hide(inst :: BasePart)
		end)
		Train.build(t)
		Scenery.progress = 0.9
		Land.build(t)
		Station.build(t)
		Crew.setTemplates(t)
		Crew.start()
		Station.name(tostring(Workspace:GetAttribute("Station") or "Frostline Depot"))
	else
		warn("[Frostline Express] sculpted meshes unavailable, showing the plain train")
	end
	Scenery.progress = 1
	Scenery.ready = true
end

function Scenery.applySnapshot(s: any)
	snap = s
end

local function targetSpeed(): number
	local s = snap
	if not s then
		return 0
	end
	if s.phase == "Travel" then
		return if s.engineBroken then 16 else math.clamp(TOP * (s.speed or 1), 14, TOP * 1.4)
	elseif s.phase == "Hearing" then
		return if Workspace:GetAttribute("Platform") then 0 else TOP * 0.6
	end
	return 0
end

local clock = 0
local lastFogEnd = -1
local lastFogStart = -1
local lastBrightness = -1
local lastAmbient: Color3? = nil
local lastOutdoor: Color3? = nil

local function approach(current: number, target: number, rate: number): number
	if math.abs(target - current) < 1e-4 then
		return target
	end
	return current + (target - current) * rate
end

function Scenery.step(dt: number)
	if not Scenery.ready then
		return
	end
	clock += dt
	local platform = Workspace:GetAttribute("Platform") == true
	if platform and not wasPlatform then
		Station.name(tostring(Workspace:GetAttribute("Station") or ""))
		departAt = -1
		if Land.tunnelNear() then
			Land.home()
		end
	elseif wasPlatform and not platform then
		departAt = clock
		departOffset = 0
	end
	wasPlatform = platform
	local want = targetSpeed()
	local rate = if want > Scenery.speed then 10 else 14
	Scenery.speed += math.clamp(want - Scenery.speed, -rate * dt, rate * dt)
	if platform then
		Scenery.speed = 0
		Station.set(true, Workspace:GetAttribute("Depot") == true, 0)
	elseif departAt >= 0 then
		departOffset += Scenery.speed * dt
		if departOffset > 420 then
			departAt = -1
			Station.set(false, false, 0)
		else
			Station.set(true, Workspace:GetAttribute("Depot") == true, departOffset)
		end
	end
	blizzard = approach(blizzard, if snap and snap.blizzard then 1 else 0, math.min(1, dt))
	Land.step(dt, Scenery.speed, blizzard)
	local tunnel = if Land.inTunnel then 1 else 0
	Train.lightsOut = math.clamp(approach(Train.lightsOut, Scenery.dark, math.min(1, dt * 14)), 0, 1)
	Train.tunnel = approach(Train.tunnel, tunnel, math.min(1, dt * 6))
	Train.step(dt, Scenery.speed)
	Crew.dark = Train.lightsOut
	Crew.step(dt)
	local fogEnd = 1150 - 860 * blizzard
	if math.abs(fogEnd - lastFogEnd) > 0.05 then
		lastFogEnd = fogEnd
		Lighting.FogEnd = fogEnd
	end
	local fogStart = 40 - 30 * blizzard
	if math.abs(fogStart - lastFogStart) > 0.05 then
		lastFogStart = fogStart
		Lighting.FogStart = fogStart
	end
	local k = 1 - 0.75 * math.max(tunnel, 0) * (0.3 + 0.7 * Scenery.dark)
	local dim = k * (1 - 0.8 * Scenery.dark)
	-- indoors the lamps do the work: ambient falls away so corners go dark and pools read
	local cam = Workspace.CurrentCamera
	local eye = if cam then cam.CFrame.Position else Vector3.zero
	local inside = eye.X > -70 and eye.X < 72 and math.abs(eye.Z) < 8.6 and eye.Y < 14
	indoors = approach(indoors, if inside then 1 else 0, math.min(1, dt * 5))
	local ambient = OUTSIDE:Lerp(INSIDE, indoors):Lerp(Color3.new(), 1 - dim)
	if
		not lastAmbient
		or math.abs(ambient.R - lastAmbient.R) > 0.002
		or math.abs(ambient.G - lastAmbient.G) > 0.002
		or math.abs(ambient.B - lastAmbient.B) > 0.002
	then
		lastAmbient = ambient
		Lighting.Ambient = ambient
	end
	local brightness = (0.72 - 0.2 * indoors) * (1 - 0.85 * tunnel)
	if math.abs(brightness - lastBrightness) > 0.002 then
		lastBrightness = brightness
		Lighting.Brightness = brightness
	end
	local outdoor = Color3.fromRGB(math.floor(74 * k), math.floor(98 * k), math.floor(160 * k))
	if outdoor ~= lastOutdoor then
		lastOutdoor = outdoor
		Lighting.OutdoorAmbient = outdoor
	end
end

function Scenery.init()
	task.spawn(Scenery.build)
	RunService.Heartbeat:Connect(function(dt)
		Scenery.step(math.min(dt, 0.1))
	end)
end

return Scenery
