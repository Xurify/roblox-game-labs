--!strict
--[[ The light of a season. Season.set(1 or 2), Season.merge(from, 0 to 1), Season.fright(0 to 1), Season.dark(on) ]]
local Lighting = game:GetService("Lighting")

local Season = { shock = 0 } -- shock: how frightened you are, 0 to 1

type Mood = {
	ambient: Color3,
	outdoor: Color3,
	clock: number, -- the sun stands in front of the house, on its right side in the afternoon, on its left in the morning
	bright: number,
	shift: Color3, -- the colour of the light from outside
	fogColor: Color3,
	density: number,
	tint: Color3,
	saturation: number,
	contrast: number,
	exposure: number,
}
local function rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end
local MOODS: { Mood } = {
	{
		ambient = rgb(26, 19, 29),
		outdoor = rgb(96, 66, 66),
		clock = 16.3,
		bright = 2.7,
		shift = rgb(70, 26, 0),
		fogColor = rgb(222, 140, 84),
		density = 0.2,
		tint = rgb(255, 250, 244),
		saturation = 0.06,
		contrast = 0.18,
		exposure = -0.1,
	},
	{
		ambient = rgb(17, 23, 42),
		outdoor = rgb(64, 84, 130),
		clock = 7.8,
		bright = 1.9,
		shift = rgb(0, 24, 130),
		fogColor = rgb(120, 156, 206),
		density = 0.22,
		tint = rgb(236, 244, 255),
		saturation = 0.04,
		contrast = 0.18,
		exposure = 0,
	},
	{ -- both
		ambient = rgb(34, 28, 42),
		outdoor = rgb(56, 52, 80),
		clock = 16.9,
		bright = 0.55,
		shift = rgb(40, 20, 30),
		fogColor = rgb(176, 150, 164),
		density = 0.16,
		tint = rgb(255, 250, 248),
		saturation = 0.08,
		contrast = 0.2,
		exposure = 0.05,
	},
}
Lighting.GeographicLatitude = -16
Lighting.EnvironmentSpecularScale = 1
Lighting.EnvironmentDiffuseScale = 0.25

local air = Instance.new("Atmosphere")
air.Haze = 0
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
bloom.Intensity = 0.5
bloom.Size = 30
bloom.Threshold = 1.7
bloom.Parent = Lighting
-- from the garden the house looks like the small thing it is: only a narrow depth is sharp
local lens = Instance.new("DepthOfFieldEffect")
lens.Enabled = false
lens.FarIntensity = 0.45
lens.NearIntensity = 0.55
lens.InFocusRadius = 26
lens.Parent = Lighting
function Season.eye(eye: Vector3) -- house studs
	local far = -eye.Z
	local on = far > 34 and math.abs(eye.X - 43) < 120 and eye.Y < 90
	if lens.Enabled ~= on then
		lens.Enabled = on
	end
	if on then
		lens.FocusDistance = far + 6
	end
end
local dim = 0 -- your own light is out

local current = 1
local function put(a: Mood, b: Mood, t: number)
	local d = 1 - 0.32 * dim
	local amb = a.ambient:Lerp(b.ambient, t)
	Lighting.Ambient = Color3.new(amb.R * d, amb.G * d, amb.B * d)
	Lighting.OutdoorAmbient = a.outdoor:Lerp(b.outdoor, t)
	Lighting.ClockTime = a.clock + (b.clock - a.clock) * t
	Lighting.Brightness = a.bright + (b.bright - a.bright) * t
	Lighting.ColorShift_Top = a.shift:Lerp(b.shift, t)
	color.Contrast = a.contrast + (b.contrast - a.contrast) * t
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
