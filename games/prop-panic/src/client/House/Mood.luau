--!strict
-- Mood: the light of the house. Moonlit plum everywhere, butter lamps, and a colder, darker cast
-- when the Collector hunts or the lights go out.
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Sky = require(script.Parent.Parent.Kit.Sky)
local Sound = require(script.Parent.Parent.Sound)

local Mood = {}
Mood.name = "hall"

local RGB = Color3.fromRGB

type Look = {
	ambient: Color3,
	brightness: number,
	exposure: number,
	density: number,
	haze: number,
	air: Color3,
	decay: Color3,
	contrast: number,
	saturation: number,
	tint: Color3,
	bloom: number,
}

local LOOKS: { [string]: Look } = {
	hall = {
		ambient = RGB(104, 84, 150),
		brightness = 3.4,
		exposure = 0.04,
		density = 0.22,
		haze = 1.4,
		air = RGB(150, 128, 214),
		decay = RGB(72, 52, 124),
		contrast = 0.12,
		saturation = 0.03,
		tint = RGB(255, 246, 250),
		bloom = 0.5,
	},
	hide = {
		ambient = RGB(100, 82, 146),
		brightness = 0.9,
		exposure = -0.05,
		density = 0.2,
		haze = 0.8,
		air = RGB(150, 128, 214),
		decay = RGB(72, 52, 124),
		contrast = 0.1,
		saturation = 0.03,
		tint = RGB(255, 248, 244),
		bloom = 0.45,
	},
	hunt = {
		ambient = RGB(98, 80, 148),
		brightness = 0.8,
		exposure = -0.12,
		density = 0.26,
		haze = 1.2,
		air = RGB(130, 108, 200),
		decay = RGB(60, 42, 110),
		contrast = 0.16,
		saturation = 0.08,
		tint = RGB(248, 240, 255),
		bloom = 0.5,
	},
	-- the sniff: dimmer, richer, so faces and felt keep their colour
	close = {
		ambient = RGB(92, 74, 146),
		brightness = 0.7,
		exposure = -0.7,
		density = 0.26,
		haze = 1.2,
		air = RGB(130, 108, 200),
		decay = RGB(60, 42, 110),
		contrast = 0.18,
		saturation = 0.16,
		tint = RGB(255, 242, 250),
		bloom = 0.3,
	},
	dark = {
		ambient = RGB(58, 48, 112),
		brightness = 0.7,
		exposure = 0.05,
		density = 0.34,
		haze = 1.8,
		air = RGB(92, 78, 170),
		decay = RGB(34, 24, 74),
		contrast = 0.18,
		saturation = 0,
		tint = RGB(222, 222, 255),
		bloom = 0.7,
	},
	-- the manor is cold moonlight with warm candles in it
	ManorHide = {
		ambient = RGB(78, 92, 160),
		brightness = 0.7,
		exposure = -0.02,
		density = 0.27,
		haze = 1.4,
		air = RGB(110, 130, 220),
		decay = RGB(44, 48, 118),
		contrast = 0.15,
		saturation = 0.06,
		tint = RGB(232, 240, 255),
		bloom = 0.65,
	},
	ManorHunt = {
		ambient = RGB(72, 82, 154),
		brightness = 0.65,
		exposure = -0.08,
		density = 0.32,
		haze = 1.8,
		air = RGB(96, 112, 204),
		decay = RGB(38, 38, 108),
		contrast = 0.19,
		saturation = 0.08,
		tint = RGB(226, 234, 255),
		bloom = 0.7,
	},
	-- the attic is late gold light and dust
	TinyHide = {
		ambient = RGB(122, 108, 134),
		brightness = 0.9,
		exposure = -0.02,
		density = 0.24,
		haze = 1.4,
		air = RGB(246, 214, 190),
		decay = RGB(124, 92, 120),
		contrast = 0.1,
		saturation = 0,
		tint = RGB(255, 249, 240),
		bloom = 0.55,
	},
	TinyHunt = {
		ambient = RGB(108, 90, 130),
		brightness = 0.8,
		exposure = -0.08,
		density = 0.28,
		haze = 1.8,
		air = RGB(226, 176, 168),
		decay = RGB(104, 70, 110),
		contrast = 0.15,
		saturation = 0.03,
		tint = RGB(255, 243, 236),
		bloom = 0.6,
	},
}

local air: Atmosphere
local grade: ColorCorrectionEffect
local bloom: BloomEffect

local function make<T>(class: string, name: string): any
	local old = Lighting:FindFirstChild(name)
	if old then
		old:Destroy()
	end
	local inst = Instance.new(class :: any)
	inst.Name = name
	inst.Parent = Lighting
	return inst
end

local function apply(look: Look, time: number)
	local info = TweenInfo.new(time, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
	local function go(inst: Instance, goals: { [string]: any })
		if time <= 0 then
			for k, v in goals do
				(inst :: any)[k] = v
			end
		else
			TweenService:Create(inst, info, goals):Play()
		end
	end
	go(Lighting, {
		Ambient = look.ambient,
		OutdoorAmbient = look.ambient,
		Brightness = look.brightness,
		ExposureCompensation = look.exposure,
	})
	go(air, { Density = look.density, Haze = look.haze, Color = look.air, Decay = look.decay })
	go(grade, { Contrast = look.contrast, Saturation = look.saturation, TintColor = look.tint })
	go(bloom, { Intensity = look.bloom })
end

Mood.close = false
local shown = "hall"
function Mood.set(name: string, time: number?)
	-- each house has its own light while you hide and hunt
	local rounds = ReplicatedStorage:FindFirstChild("RoundInfo")
	local house = rounds and rounds:GetAttribute("MapId")
	local own = if name == "hide"
		then tostring(house) .. "Hide"
		elseif name == "hunt" then tostring(house) .. "Hunt"
		else name
	local key = if LOOKS[own] then own else name
	local look = LOOKS[key]
	if not look or shown == key then
		return
	end
	shown = key
	if Mood.name ~= name then
		Mood.name = name
		Sound.place(name)
	end
	apply(look, time or 1.4)
end

-- Works out the right mood from the round and where the player stands.
function Mood.update(inHall: boolean)
	local rounds = ReplicatedStorage:FindFirstChild("RoundInfo")
	local phase = rounds and rounds:GetAttribute("Phase")
	local dark = rounds and rounds:GetAttribute("LightsOut") == true
	if inHall then
		Mood.set("hall")
	elseif dark and phase == "Hunt" then
		Mood.set("dark")
	elseif Mood.close then
		Mood.set("close", 0.5)
	elseif phase == "Hunt" then
		Mood.set("hunt", if Mood.name == "close" then 0.5 else nil)
	else
		Mood.set("hide")
	end
end

function Mood.start()
	Lighting.GlobalShadows = true
	Lighting.ColorShift_Top = RGB(60, 40, 130)
	Lighting.ColorShift_Bottom = RGB(40, 20, 70)
	Lighting.EnvironmentDiffuseScale = 0.35
	Lighting.EnvironmentSpecularScale = 0.3
	Lighting.FogEnd = 100000
	-- The engine sun plays the moon. It stands behind the clock so its light falls through the round window.
	Lighting.GeographicLatitude = 74
	Lighting.ClockTime = 13.2
	air = make("Atmosphere", "HouseAir")
	air.Glare = 0
	air.Offset = 0
	grade = make("ColorCorrectionEffect", "HouseGrade")
	bloom = make("BloomEffect", "HouseBloom")
	bloom.Size = 24
	bloom.Threshold = 1.9
	apply(LOOKS.hall, 0)
	task.spawn(function()
		Sky.paint({
			zenith = RGB(30, 20, 66),
			mid = RGB(62, 44, 116),
			horizon = RGB(142, 108, 190),
			ground = RGB(44, 30, 76),
			sun = Vector3.new(-0.42, 0.42, 1).Unit,
			sunColor = RGB(255, 224, 190),
			glow = 0.55,
			clouds = 0.42,
			cloudLight = RGB(176, 146, 222),
			cloudDark = RGB(70, 50, 122),
			stars = 0.8,
			seed = 7,
		})
		local sky = Lighting:FindFirstChildOfClass("Sky")
		if sky then
			sky.CelestialBodiesShown = false
		end
	end)
end

return Mood
