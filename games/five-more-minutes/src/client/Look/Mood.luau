--!strict
--[[ Light, fog and sky. Everything runs on two numbers: how high the camera is (your room up there, the dream down here)
and how deep the dream is.
  Mood.prepare(way)                      paints the night sky (yields); way = where the light of the dream comes from
  Mood.glow(at, k)                       a warm light that goes with you on the way down and up
  Mood.step(height, deep, drain, dt)     height 0 dream .. 1 room; deep 0..6 (layers, may be broken); drain 0..1 (alarm) ]]
local Lighting = game:GetService("Lighting")

local Canopy = require(script.Parent.Canopy)
local Cloth = require(script.Parent.Cloth)
local Ground = require(script.Parent.Ground)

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
	contrast: number,
	top: Color3, -- added to what the light falls on
	blur: number, -- far away
	env: number, -- how much of the sky's own colours falls on everything
}
local rgb = Color3.fromRGB
local ROOM: Look = {
	ambient = rgb(92, 66, 78),
	outdoor = rgb(92, 66, 78),
	bright = 0,
	top = rgb(0, 0, 0),
	fog = rgb(60, 60, 130), -- what you see through the hole in the floor
	decay = rgb(50, 44, 110),
	density = 0.1,
	haze = 1,
	tint = rgb(255, 246, 234),
	exposure = 0.12,
	saturation = 0.1,
	contrast = 0.08,
	blur = 0.1,
	env = 0,
}
local BETWEEN: Look = { -- on the way
	ambient = rgb(120, 116, 178),
	outdoor = rgb(128, 124, 190),
	bright = 2.4,
	top = rgb(60, 38, 12),
	fog = rgb(92, 96, 180),
	decay = rgb(58, 52, 130),
	density = 0.17,
	haze = 1,
	tint = rgb(252, 246, 250),
	exposure = 0.2,
	saturation = 0.12,
	contrast = 0.08,
	blur = 0.05,
	env = 0.5,
}
-- every layer has its own hour of the night
local LAYERS: { Look } = {
	{ -- early: cream and blue
		ambient = rgb(40, 38, 74),
		outdoor = rgb(46, 46, 88),
		bright = 2.5,
		top = rgb(40, 24, 10),
		fog = rgb(112, 92, 176),
		decay = rgb(92, 70, 140),
		density = 0.2,
		haze = 0,
		tint = rgb(255, 248, 246),
		exposure = 0.05,
		saturation = 0.08,
		contrast = 0.08,
		blur = 0.06,
		env = 0.9,
	},
	{ -- lilac
		ambient = rgb(118, 112, 196),
		outdoor = rgb(126, 120, 208),
		bright = 3.3,
		top = rgb(74, 40, 22),
		fog = rgb(134, 118, 206),
		decay = rgb(96, 70, 160),
		density = 0.255,
		haze = 1.1,
		tint = rgb(250, 242, 255),
		exposure = 0.1,
		saturation = 0.16,
		contrast = 0.11,
		blur = 0.12,
		env = 0.9,
	},
	{ -- rose and plum
		ambient = rgb(122, 92, 172),
		outdoor = rgb(132, 98, 184),
		bright = 3.1,
		top = rgb(92, 36, 26),
		fog = rgb(150, 98, 180),
		decay = rgb(98, 52, 140),
		density = 0.275,
		haze = 1.2,
		tint = rgb(255, 238, 248),
		exposure = 0.06,
		saturation = 0.18,
		contrast = 0.12,
		blur = 0.13,
		env = 0.9,
	},
	{ -- under water
		ambient = rgb(66, 110, 150),
		outdoor = rgb(72, 120, 162),
		bright = 2.7,
		top = rgb(20, 50, 40),
		fog = rgb(50, 112, 150),
		decay = rgb(22, 60, 110),
		density = 0.3,
		haze = 1.4,
		tint = rgb(232, 252, 252),
		exposure = 0.04,
		saturation = 0.18,
		contrast = 0.14,
		blur = 0.14,
		env = 0.9,
	},
	{ -- ink, the thread glows
		ambient = rgb(56, 70, 128),
		outdoor = rgb(62, 78, 140),
		bright = 2.1,
		top = rgb(30, 30, 40),
		fog = rgb(34, 50, 108),
		decay = rgb(14, 22, 70),
		density = 0.33,
		haze = 1.6,
		tint = rgb(236, 244, 255),
		exposure = 0,
		saturation = 0.2,
		contrast = 0.16,
		blur = 0.15,
		env = 0.9,
	},
	{ -- almost nothing but the thread
		ambient = rgb(60, 44, 108),
		outdoor = rgb(66, 48, 118),
		bright = 1.7,
		top = rgb(50, 20, 40),
		fog = rgb(46, 26, 84),
		decay = rgb(20, 8, 48),
		density = 0.36,
		haze = 1.8,
		tint = rgb(248, 236, 255),
		exposure = -0.04,
		saturation = 0.22,
		contrast = 0.18,
		blur = 0.16,
		env = 0.9,
	},
}
-- the dye of the land and how much its thread glows, for each layer
local DYE = {
	rgb(255, 255, 255),
	rgb(244, 236, 255),
	rgb(255, 226, 240),
	rgb(196, 236, 240),
	rgb(150, 170, 224),
	rgb(140, 116, 190),
}
local THREAD = { 0, 0.1, 0.25, 0.6, 1.4, 2.4 }
local GLOW = {
	rgb(255, 236, 200),
	rgb(255, 226, 190),
	rgb(255, 196, 160),
	rgb(160, 255, 236),
	rgb(255, 214, 120),
	rgb(255, 176, 90),
}

local KEY = math.rad(36) -- how high the light stands

local air = Instance.new("Atmosphere")
air.Parent = Lighting
local grade = Instance.new("ColorCorrectionEffect")
grade.Parent = Lighting
local bloom = Instance.new("BloomEffect")
bloom.Intensity = 0.55
bloom.Size = 30
bloom.Threshold = 1.35
bloom.Parent = Lighting
local lens = Instance.new("DepthOfFieldEffect") -- far things are soft: everything looks like a small model
lens.FocusDistance = 24
lens.InFocusRadius = 70
lens.NearIntensity = 0
lens.FarIntensity = 0.1
lens.Parent = Lighting
local sky = Instance.new("Sky")
sky.CelestialBodiesShown = false
sky.StarCount = 3000
sky.Parent = Lighting
Lighting.ClockTime = 0
Lighting.GeographicLatitude = 10

-- painted once; the light comes from the lamp's side of the bed, but higher and more across, so that it draws every fold
function Mood.prepare(way: Vector3)
	local flat = Vector3.new(math.sign(way.X) * 0.97, 0, 0.24).Unit
	local key = (flat * math.cos(KEY) + Vector3.yAxis * math.sin(KEY)).Unit
	local best, clock, north = -2, 12, 10
	for c = 6, 18, 0.2 do
		Lighting.ClockTime = c
		for lat = -80, 80, 4 do
			Lighting.GeographicLatitude = lat
			local d = Lighting:GetSunDirection():Dot(key)
			if d > best then
				best, clock, north = d, c, lat
			end
		end
	end
	Lighting.ClockTime, Lighting.GeographicLatitude = clock, north
	Canopy.paint(way)
end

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
	Lighting.EnvironmentDiffuseScale = m.env
	Lighting.ExposureCompensation = m.exposure + drain * 0.25
	air.Color = m.fog
	air.Decay = m.decay
	air.Density = m.density
	air.Haze = m.haze
	grade.TintColor = m.tint
	grade.Saturation = m.saturation - drain * 0.8
	grade.Contrast = m.contrast + drain * 0.08
	Lighting.ColorShift_Top = m.top
	lens.FarIntensity = m.blur
	local j = math.min(i + 2, 6)
	local f = math.clamp(deep - i, 0, 1)
	Ground.tint(DYE[i + 1]:Lerp(DYE[j], f))
	Cloth.stitch(THREAD[i + 1] + (THREAD[j] - THREAD[i + 1]) * f, GLOW[i + 1]:Lerp(GLOW[j], f))
end

return Mood
