--!strict
--[[ Light, fog and sky. Everything runs on two numbers: how high the camera is (your room up there, the dream down here)
and how deep the dream is.
  Mood.glow(at, k)                       a warm light that goes with you on the way down and up
  Mood.step(height, deep, drain, dt)     height 0 dream .. 1 room; deep 0..6 (layers, may be broken); drain 0..1 (alarm) ]]
local Lighting = game:GetService("Lighting")

local Mood = {}

type Look = {
	ambient: Color3,
	outdoor: Color3,
	bright: number,
	fog: Color3,
	decay: Color3,
	density: number,
	haze: number,
	tint: Color3,
	exposure: number,
	saturation: number,
}
local rgb = Color3.fromRGB
local ROOM: Look = {
	ambient = rgb(84, 66, 74),
	outdoor = rgb(84, 66, 74),
	bright = 0,
	fog = rgb(104, 78, 140), -- what you see through the hole in the floor
	decay = rgb(66, 46, 108),
	density = 0.1,
	haze = 2,
	tint = rgb(255, 244, 228),
	exposure = 0.1,
	saturation = 0.08,
}
local BETWEEN: Look = { -- on the way
	ambient = rgb(128, 116, 172),
	outdoor = rgb(134, 122, 182),
	bright = 1.8,
	fog = rgb(110, 92, 168),
	decay = rgb(66, 50, 124),
	density = 0.24,
	haze = 1.6,
	tint = rgb(252, 244, 250),
	exposure = 0.3,
	saturation = 0.08,
}
local LAYERS: { Look } = {
	{
		ambient = rgb(158, 170, 220),
		outdoor = rgb(170, 184, 234),
		bright = 3.4,
		fog = rgb(120, 140, 205),
		decay = rgb(70, 84, 150),
		density = 0.27,
		haze = 1.2,
		tint = rgb(246, 246, 255),
		exposure = 0.35,
		saturation = 0.05,
	},
	{
		ambient = rgb(146, 148, 214),
		outdoor = rgb(158, 160, 226),
		bright = 3.2,
		fog = rgb(116, 118, 196),
		decay = rgb(64, 66, 140),
		density = 0.29,
		haze = 1.3,
		tint = rgb(242, 238, 255),
		exposure = 0.3,
		saturation = 0.07,
	},
	{
		ambient = rgb(142, 126, 204),
		outdoor = rgb(154, 136, 216),
		bright = 3,
		fog = rgb(112, 96, 184),
		decay = rgb(66, 50, 128),
		density = 0.31,
		haze = 1.5,
		tint = rgb(246, 234, 255),
		exposure = 0.26,
		saturation = 0.1,
	},
	{
		ambient = rgb(112, 132, 190),
		outdoor = rgb(122, 146, 206),
		bright = 2.7,
		fog = rgb(74, 102, 162),
		decay = rgb(34, 50, 110),
		density = 0.33,
		haze = 1.7,
		tint = rgb(228, 240, 255),
		exposure = 0.2,
		saturation = 0.1,
	},
	{
		ambient = rgb(88, 124, 160),
		outdoor = rgb(96, 136, 174),
		bright = 2.5,
		fog = rgb(48, 90, 126),
		decay = rgb(18, 44, 80),
		density = 0.35,
		haze = 1.9,
		tint = rgb(216, 240, 246),
		exposure = 0.14,
		saturation = 0.08,
	},
	{
		ambient = rgb(102, 86, 154),
		outdoor = rgb(110, 92, 166),
		bright = 2.3,
		fog = rgb(62, 46, 110),
		decay = rgb(24, 14, 60),
		density = 0.37,
		haze = 2.1,
		tint = rgb(238, 224, 255),
		exposure = 0.1,
		saturation = 0.12,
	},
}

local air = Instance.new("Atmosphere")
air.Parent = Lighting
local grade = Instance.new("ColorCorrectionEffect")
grade.Parent = Lighting
local bloom = Instance.new("BloomEffect")
bloom.Intensity = 0.5
bloom.Size = 26
bloom.Threshold = 1.5
bloom.Parent = Lighting
local sky = Instance.new("Sky")
sky.CelestialBodiesShown = false
sky.StarCount = 5000
sky.Parent = Lighting
Lighting.ClockTime = 0
Lighting.GeographicLatitude = 10

local function mix(a: Look, b: Look, k: number): Look
	local out: any = {}
	for name, v in a :: any do
		local w = (b :: any)[name]
		out[name] = if typeof(v) == "Color3" then (v :: Color3):Lerp(w, k) else v + (w - v) * k
	end
	return out
end

local spot = Instance.new("Part")
spot.Name = "Glow"
spot.Anchored = true
spot.CanCollide, spot.CanQuery, spot.CanTouch = false, false, false
spot.Transparency = 1
spot.Size = Vector3.one
local warm = Instance.new("PointLight")
warm.Color = rgb(255, 206, 150)
warm.Range = 34
warm.Shadows = false
warm.Parent = spot
function Mood.glow(at: Vector3, k: number)
	spot.Parent = if k > 0.01 then workspace else nil
	spot.CFrame = CFrame.new(at + Vector3.new(0, 9, 5))
	warm.Brightness = 1.5 * k
end

local last = ""
function Mood.step(height: number, deep: number, drain: number, _dt: number)
	local key = string.format("%.3f %.2f %.2f", height, deep, drain)
	if key == last then
		return
	end
	last = key
	local i = math.clamp(math.floor(deep), 0, 5)
	local l = mix(LAYERS[i + 1], LAYERS[math.min(i + 2, 6)], math.clamp(deep - i, 0, 1))
	local m = if height < 0.6 then mix(l, BETWEEN, height / 0.6) else mix(BETWEEN, ROOM, (height - 0.6) / 0.4)
	Lighting.Ambient = m.ambient
	Lighting.OutdoorAmbient = m.outdoor
	Lighting.Brightness = m.bright
	Lighting.ExposureCompensation = m.exposure + drain * 0.25
	air.Color = m.fog
	air.Decay = m.decay
	air.Density = m.density
	air.Haze = m.haze
	grade.TintColor = m.tint
	grade.Saturation = m.saturation - drain * 0.85
	grade.Contrast = 0.06 + drain * 0.1
end

return Mood
