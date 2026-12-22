--!strict
-- Light and air. One look for the open-air main stage, one for each soundstage; blends between them.
local Lighting = game:GetService("Lighting")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Client = script.Parent.Parent
local Sky = require(Client:WaitForChild("Kit", 10):WaitForChild("Sky", 10))

local Mood = {}

type Look = {
	clock: number,
	ambient: Color3,
	outdoor: Color3,
	sunColor: Color3,
	brightness: number,
	exposure: number,
	density: number,
	haze: number,
	air: Color3,
	decay: Color3,
	tint: Color3,
	contrast: number,
	saturation: number,
}
local rgb = Color3.fromRGB
local LOOKS: { [string]: Look } = {
	Hub = {
		clock = 14.7,
		ambient = rgb(128, 96, 110),
		outdoor = rgb(156, 122, 136),
		sunColor = rgb(255, 214, 160),
		brightness = 1.85,
		exposure = -0.12,
		density = 0.22,
		haze = 1.1,
		air = rgb(240, 170, 130),
		decay = rgb(150, 74, 88),
		tint = rgb(255, 246, 232),
		contrast = 0.06,
		saturation = -0.04,
	},
	Backlot = {
		clock = 15.2,
		ambient = rgb(120, 88, 92),
		outdoor = rgb(158, 122, 118),
		sunColor = rgb(255, 214, 158),
		brightness = 2.3,
		exposure = 0.02,
		density = 0.16,
		haze = 0.6,
		air = rgb(250, 196, 140),
		decay = rgb(186, 96, 72),
		tint = rgb(255, 246, 230),
		contrast = 0.06,
		saturation = -0.06,
	},
	Marsh = {
		clock = 13.4,
		ambient = rgb(92, 104, 150),
		outdoor = rgb(108, 124, 168),
		sunColor = rgb(150, 190, 240),
		brightness = 1.5,
		exposure = 0.32,
		density = 0.24,
		haze = 1,
		air = rgb(70, 120, 150),
		decay = rgb(50, 50, 110),
		tint = rgb(240, 248, 255),
		contrast = 0.12,
		saturation = 0.08,
	},
}

local current = ""
local atmosphere: Atmosphere
local grade: ColorCorrectionEffect
Mood.Grade = nil :: ColorCorrectionEffect?

local function ensure(class: string, name: string): any
	local found = Lighting:FindFirstChild(name)
	if found then
		return found
	end
	local e = Instance.new(class) :: any
	e.Name = name
	e.Parent = Lighting
	return e
end

function Mood.init()
	for _, c in Lighting:GetChildren() do
		if c:IsA("PostEffect") or c:IsA("Atmosphere") or c:IsA("Sky") then
			c:Destroy()
		end
	end
	atmosphere = ensure("Atmosphere", "ShowAir")
	grade = ensure("ColorCorrectionEffect", "ShowGrade")
	Mood.Grade = grade
	local bloom = ensure("BloomEffect", "ShowBloom") :: BloomEffect
	bloom.Intensity = 0.25
	bloom.Size = 24
	bloom.Threshold = 2.2
	local rays = ensure("SunRaysEffect", "ShowRays") :: SunRaysEffect
	rays.Intensity = 0.04
	rays.Spread = 0.6
	Lighting.GlobalShadows = true
	Lighting.ShadowSoftness = 0.35
	Lighting.EnvironmentDiffuseScale = 0.35
	Lighting.EnvironmentSpecularScale = 0.3
	Lighting.GeographicLatitude = 57
	Mood.set("Hub", 0)
	local clouds = Workspace.Terrain:FindFirstChildOfClass("Clouds")
	if clouds then
		clouds:Destroy()
	end
end

function Mood.paintSky()
	Sky.paint({
		zenith = rgb(24, 84, 104),
		mid = rgb(110, 164, 160),
		horizon = rgb(238, 184, 122),
		ground = rgb(70, 96, 98),
		sun = Vector3.new(0.3, 0.13, -0.94).Unit,
		sunColor = rgb(255, 224, 160),
		glow = 0,
		arcs = {
			rgb(255, 226, 158),
			rgb(246, 188, 84),
			rgb(236, 144, 62),
			rgb(222, 100, 58),
			rgb(168, 92, 74),
		},
		arcWidth = 0.105,
		clouds = 0.4,
		cloudLight = rgb(255, 224, 180),
		cloudDark = rgb(196, 130, 110),
		cloudScale = 1.5,
		stars = 0,
		seed = 7,
	})
end

function Mood.set(id: string, time: number?)
	local l = LOOKS[id] or LOOKS.Hub
	if current == id then
		return
	end
	current = id
	Mood.current = id
	Lighting.ClockTime = l.clock
	local info = TweenInfo.new(time or 0.6, Enum.EasingStyle.Sine)
	local function to(inst: Instance, goal: { [string]: any })
		if (time or 0.6) <= 0 then
			for k, v in goal do
				(inst :: any)[k] = v
			end
		else
			TweenService:Create(inst, info, goal):Play()
		end
	end
	to(Lighting, {
		Ambient = l.ambient,
		OutdoorAmbient = l.outdoor,
		ColorShift_Top = Color3.new(l.sunColor.R * 0.25, l.sunColor.G * 0.2, l.sunColor.B * 0.12),
		Brightness = l.brightness,
		ExposureCompensation = l.exposure,
	})
	to(atmosphere, { Density = l.density, Haze = l.haze, Color = l.air, Decay = l.decay, Offset = 0.1, Glare = 0 })
	to(grade, { TintColor = l.tint, Contrast = l.contrast, Saturation = l.saturation, Brightness = 0 })
end
Mood.current = "" :: string

return Mood
