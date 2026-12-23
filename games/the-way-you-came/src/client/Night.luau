--!strict
-- Light: deep blue from outside, warm from the lamps, and never so dark that you cannot find the next door.
local Lighting = game:GetService("Lighting")

local Sky = require(script.Parent.Kit.Sky)

local Night = {}
local grade = Instance.new("ColorCorrectionEffect")
grade.Parent = Lighting
local bloom = Instance.new("BloomEffect")
bloom.Intensity = 0.5
bloom.Size = 26
bloom.Threshold = 1.35
bloom.Parent = Lighting
local air = Instance.new("Atmosphere")
air.Density = 0.22
air.Offset = 0
air.Haze = 0
air.Glare = 0
air.Parent = Lighting
local blur = Instance.new("DepthOfFieldEffect")
blur.Enabled = false
blur.FarIntensity = 0.5
blur.NearIntensity = 0
blur.InFocusRadius = 7
blur.Parent = Lighting

Lighting.GeographicLatitude = 32
Lighting.GlobalShadows = true
Lighting.EnvironmentDiffuseScale = 0
Lighting.EnvironmentSpecularScale = 0.25

-- The sky: a deep blue with a hard paper moon where the engine's own moon light comes from.
function Night.load()
	Lighting.ClockTime = 2.6
	Sky.paint({
		zenith = Color3.fromRGB(12, 18, 46),
		mid = Color3.fromRGB(26, 40, 88),
		horizon = Color3.fromRGB(62, 88, 142),
		ground = Color3.fromRGB(14, 20, 40),
		sun = Lighting:GetMoonDirection(),
		sunColor = Color3.fromRGB(206, 220, 255),
		glow = 0.3,
		disc = 0.35,
		clouds = 0.35,
		cloudLight = Color3.fromRGB(80, 104, 160),
		cloudDark = Color3.fromRGB(22, 32, 70),
		stars = 0.8,
		seed = 4,
	})
end

local deep = 0 -- how hard the house holds its breath, 0 to 1
function Night.mood(_m: any, strength: number)
	-- gentle is brighter, strong is darker; both still show the next door
	local k = if strength == 1 then 1.3 elseif strength == 3 then 0.84 else 1
	Lighting.ClockTime = 2.6 -- the moon stands low enough to throw the window bars across the floor
	Lighting.Brightness = 2.6
	Lighting.ColorShift_Top = Color3.fromRGB(90, 130, 230)
	Lighting.Ambient = Color3.new(0.25 * k, 0.28 * k, 0.43 * k)
	Lighting.OutdoorAmbient = Color3.new(0.27 * k, 0.32 * k, 0.52 * k)
	Lighting.ExposureCompensation = 0.55
	air.Color = Color3.fromRGB(34, 44, 84)
	air.Decay = Color3.fromRGB(16, 20, 44)
	air.Density = 0.22
	grade.Contrast = 0.1
	grade.Saturation = 0.08
	grade.TintColor = Color3.new(1, 1, 1)
	blur.Enabled = false
end

function Night.title()
	Lighting.ClockTime = 2.6
	Lighting.Brightness = 2.2
	Lighting.ColorShift_Top = Color3.fromRGB(90, 130, 230)
	Lighting.Ambient = Color3.new(0.12, 0.15, 0.27)
	Lighting.OutdoorAmbient = Color3.new(0.16, 0.2, 0.36)
	Lighting.ExposureCompensation = 0.6
	air.Density = 0.3
	air.Color = Color3.fromRGB(46, 62, 112)
	air.Decay = Color3.fromRGB(20, 26, 56)
	grade.Contrast = 0.12
	grade.Saturation = 0.1
	blur.Enabled = false
end

-- Looking at the model on the landing: everything but the table goes soft.
function Night.table(on: boolean, distance: number?)
	blur.Enabled = on
	blur.FocusDistance = distance or 9
end

-- near: studs to the one behind you. Colours thin out when it is in the room with you.
function Night.step(dt: number, near: number)
	local want = math.clamp((26 - near) / 20, 0, 1)
	if math.abs(want - deep) > 0.002 then
		deep += (want - deep) * math.min(1, dt * 1.2)
		grade.Saturation = 0.08 - 0.42 * deep
		grade.Contrast = 0.1 + 0.08 * deep
	end
end
return Night
