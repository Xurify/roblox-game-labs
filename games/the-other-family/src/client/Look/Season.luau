--!strict
--[[ The light of a season. Season.set(1 or 2), Season.merge(from, 0 to 1), Season.fright(0 to 1), Season.dark(on) ]]
local Lighting = game:GetService("Lighting")

local Season = { shock = 0 } -- shock: how frightened you are, 0 to 1

type Mood = {
	ambient: Color3,
	outdoor: Color3,
	clock: number,
	bright: number,
	fogColor: Color3,
	density: number,
	tint: Color3,
	saturation: number,
	exposure: number,
}
local function rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end
local MOODS: { Mood } = {
	{
		ambient = rgb(70, 52, 48),
		outdoor = rgb(112, 76, 62),
		clock = 17.75,
		bright = 1.6,
		fogColor = rgb(222, 140, 84),
		density = 0.36,
		tint = rgb(255, 240, 222),
		saturation = 0.08,
		exposure = 0.05,
	},
	{
		ambient = rgb(44, 58, 86),
		outdoor = rgb(72, 96, 138),
		clock = 18.35,
		bright = 1.3,
		fogColor = rgb(120, 156, 206),
		density = 0.42,
		tint = rgb(224, 238, 255),
		saturation = 0,
		exposure = 0.1,
	},
	{ -- both
		ambient = rgb(96, 86, 100),
		outdoor = rgb(120, 112, 134),
		clock = 18,
		bright = 1.5,
		fogColor = rgb(176, 150, 164),
		density = 0.34,
		tint = rgb(255, 250, 248),
		saturation = 0.12,
		exposure = 0.25,
	},
}

local air = Instance.new("Atmosphere")
air.Haze = 1.4
air.Glare = 0
air.Parent = Lighting
local color = Instance.new("ColorCorrectionEffect")
color.Name = "Season"
color.Parent = Lighting
local shock = Instance.new("ColorCorrectionEffect")
shock.Name = "Fright"
shock.Enabled = false
shock.Parent = Lighting
local bloom = Instance.new("BloomEffect")
bloom.Intensity = 0.35
bloom.Size = 26
bloom.Threshold = 1.4
bloom.Parent = Lighting
local dim = 0 -- your own light is out

local current = 1
local function put(a: Mood, b: Mood, t: number)
	local d = 1 - 0.32 * dim
	local amb = a.ambient:Lerp(b.ambient, t)
	Lighting.Ambient = Color3.new(amb.R * d, amb.G * d, amb.B * d)
	Lighting.OutdoorAmbient = a.outdoor:Lerp(b.outdoor, t)
	Lighting.ClockTime = a.clock + (b.clock - a.clock) * t
	Lighting.Brightness = a.bright + (b.bright - a.bright) * t
	Lighting.ExposureCompensation = a.exposure + (b.exposure - a.exposure) * t
	air.Color = a.fogColor:Lerp(b.fogColor, t)
	air.Decay = a.fogColor:Lerp(b.fogColor, t)
	air.Density = a.density + (b.density - a.density) * t
	color.TintColor = a.tint:Lerp(b.tint, t)
	color.Saturation = a.saturation + (b.saturation - a.saturation) * t
end

function Season.set(season: number)
	current = season
	put(MOODS[season], MOODS[season], 0)
end

function Season.merge(from: number, t: number)
	put(MOODS[from], MOODS[3], t)
end

function Season.dark(on: boolean)
	dim = if on then 1 else 0
	put(MOODS[current], MOODS[current], 0)
end

-- the moment you are frightened: the colour goes out of the world
function Season.fright(a: number)
	Season.shock = math.clamp(a, 0, 1)
	shock.Enabled = a > 0.01
	shock.Saturation = -0.9 * a
	shock.Contrast = 0.5 * a
	shock.Brightness = -0.06 * a
end

return Season
