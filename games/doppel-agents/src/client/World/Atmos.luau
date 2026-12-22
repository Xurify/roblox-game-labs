--!strict
-- Light, air and sky. Warm lamplight inside, moonlight outside; blackout and gala shift the same knobs.
local Lighting = game:GetService("Lighting")
local TweenService = game:GetService("TweenService")
local Kit = script.Parent.Parent.Kit
local Sky = require(Kit.Sky)

local Atmos = {}
local C = Color3.fromRGB

local function ensure(class: string, name: string): any
	local found = Lighting:FindFirstChild(name)
	if found then
		return found
	end
	local made = Instance.new(class :: any)
	made.Name = name
	made.Parent = Lighting
	return made
end

local grade: ColorCorrectionEffect, bloom: BloomEffect, air: Atmosphere
local mood = ""

function Atmos.install()
	Lighting.ClockTime = 21.2
	Lighting.GeographicLatitude = 30
	Lighting.Brightness = 0.7
	Lighting.EnvironmentDiffuseScale = 0.25
	Lighting.EnvironmentSpecularScale = 0.55
	Lighting.GlobalShadows = true
	Lighting.ExposureCompensation = 0
	Lighting.FogEnd = 4000
	for _, d in Lighting:GetChildren() do
		if d:IsA("PostEffect") or d:IsA("Atmosphere") then
			d:Destroy()
		end
	end
	grade = ensure("ColorCorrectionEffect", "Grade")
	bloom = ensure("BloomEffect", "Bloom")
	bloom.Threshold = 1.25
	bloom.Size = 26
	bloom.Intensity = 0.5
	air = ensure("Atmosphere", "Air")
	air.Density = 0.16
	air.Haze = 0.5
	air.Glare = 0
	air.Offset = 0
	air.Color = C(126, 104, 130)
	air.Decay = C(60, 50, 90)
	Atmos.mood("evening", true)
	task.spawn(function()
		Sky.paint({
			zenith = C(10, 16, 44),
			mid = C(34, 38, 92),
			horizon = C(120, 72, 96),
			ground = C(18, 16, 30),
			sun = Vector3.new(0.35, 0.5, -0.8).Unit,
			sunColor = C(255, 236, 196),
			glow = 0.3,
			disc = 0.6,
			clouds = 0.35,
			cloudLight = C(92, 84, 132),
			cloudDark = C(26, 26, 62),
			stars = 0.7,
			seed = 5,
		})
	end)
end

type Mood = {
	ambient: Color3,
	outdoor: Color3,
	brightness: number,
	tint: Color3,
	contrast: number,
	saturation: number,
	exposure: number,
}
local Moods: { [string]: Mood } = {
	evening = {
		ambient = C(92, 84, 104),
		outdoor = C(98, 90, 112),
		brightness = 0.7,
		tint = C(255, 248, 242),
		contrast = 0.08,
		saturation = -0.08,
		exposure = -0.1,
	},
	night = {
		ambient = C(76, 80, 112),
		outdoor = C(82, 86, 122),
		brightness = 0.7,
		tint = C(240, 242, 255),
		contrast = 0.08,
		saturation = -0.06,
		exposure = 0.05,
	},
	gala = {
		ambient = C(112, 84, 70),
		outdoor = C(116, 88, 78),
		brightness = 0.8,
		tint = C(255, 242, 224),
		contrast = 0.1,
		saturation = 0,
		exposure = 0,
	},
	blackout = {
		ambient = C(40, 48, 84),
		outdoor = C(44, 52, 92),
		brightness = 0.9,
		tint = C(206, 220, 255),
		contrast = 0.16,
		saturation = -0.15,
		exposure = 0.1,
	},
}

function Atmos.mood(name: string, now: boolean?)
	if name == mood or not grade then
		return
	end
	mood = name
	local m = Moods[name] or Moods.evening
	local info = TweenInfo.new(if now then 0 else 0.8, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	TweenService:Create(Lighting, info, {
		Ambient = m.ambient,
		OutdoorAmbient = m.outdoor,
		Brightness = m.brightness,
		ExposureCompensation = m.exposure,
	}):Play()
	TweenService:Create(grade, info, { TintColor = m.tint, Contrast = m.contrast, Saturation = m.saturation }):Play()
end

return Atmos
