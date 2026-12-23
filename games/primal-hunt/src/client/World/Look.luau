--!strict
-- The one palette of the game, and the light it stands in. "A misty primeval forest at teal dusk."
local Lighting = game:GetService("Lighting")
local TweenService = game:GetService("TweenService")

local Sky = require(script.Parent.Parent.Kit.Sky)

local Look = {}

local hex = Color3.fromHex
Look.Teal = hex("1F5A5E")
Look.Pine = hex("16332E")
Look.Fog = hex("8FB9B0")
Look.Bone = hex("EADFC8")
Look.Blood = hex("E4572E")
Look.Glow = hex("6FF0C0")
Look.Amber = hex("FFB45A")
Look.Bark = hex("4A4038")
Look.Moss = hex("3F7A5C")
Look.Ink = hex("1B1512")
Look.Hide = hex("9C7650")

local air: Atmosphere
local grade: ColorCorrectionEffect
local bloom: BloomEffect
local rays: SunRaysEffect
local depth: DepthOfFieldEffect
local bloodMoon: boolean? = nil
local where = "yard"

local function tween(inst: Instance, time: number, goals: any)
	TweenService:Create(inst, TweenInfo.new(time, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), goals):Play()
end

function Look.sunDirection(): Vector3
	return Lighting:GetSunDirection()
end

-- The hour never changes, but the place does: the yard is warm-edged, the valley open, the hunt thick.
local function settle(time: number)
	local red = bloodMoon == true
	local hunt = where == "hunt"
	tween(air, time, {
		Density = if hunt then 0.42 else 0.36,
		Offset = 0.1,
		Color = if red then hex("B0776C") else hex("7FB0A8"),
		Decay = if red then hex("5A1F22") else hex("1E5157"),
		Glare = if red then 0.35 else 0.25,
		Haze = if hunt then 2.3 else 1.9,
	})
	tween(grade, time, {
		TintColor = if red then hex("FFD9CC") else hex("F2FFFA"),
		Contrast = 0.1,
		Saturation = -0.06,
		Brightness = 0.02,
	})
	tween(Lighting, time, {
		Ambient = if red then hex("7C5A60") else hex("5C808C"),
		OutdoorAmbient = if red then hex("9C666A") else hex("6A98A2"),
		ExposureCompensation = if hunt then (if red then 0.55 else 0.28) else 0.08,
		ColorShift_Top = if red then hex("FF6A4A") else hex("CDE6EA"),
	})
end

function Look.build()
	for _, child in Lighting:GetChildren() do
		if child:IsA("PostEffect") or child:IsA("Atmosphere") or child:IsA("Sky") then
			child:Destroy()
		end
	end
	Lighting.Brightness = 2.7
	Lighting.ShadowSoftness = 0.45
	air = Instance.new("Atmosphere")
	air.Parent = Lighting
	grade = Instance.new("ColorCorrectionEffect")
	grade.Parent = Lighting
	bloom = Instance.new("BloomEffect")
	bloom.Intensity, bloom.Size, bloom.Threshold = 0.45, 30, 1.35
	bloom.Parent = Lighting
	rays = Instance.new("SunRaysEffect")
	rays.Intensity, rays.Spread = 0.09, 0.85
	rays.Parent = Lighting
	depth = Instance.new("DepthOfFieldEffect")
	depth.Enabled = false
	depth.Parent = Lighting
	settle(0)
	Look.setBloodMoon(false)
end

function Look.setPlace(name: string)
	if where ~= name then
		where = name
		settle(1.6)
	end
end

local skies: { [boolean]: Sky } = {}
function Look.setBloodMoon(on: boolean)
	if bloodMoon == on then
		return
	end
	local first = bloodMoon == nil
	bloodMoon = on
	settle(if first then 0 else 2.5)
	local cached = skies[on]
	if cached then
		for _, old in Lighting:GetChildren() do
			if old:IsA("Sky") and old ~= cached then
				old.Parent = nil
			end
		end
		cached.Parent = Lighting
		return
	end
	task.spawn(function()
		local made = Sky.paint({
			zenith = if on then hex("1C0E1C") else hex("0E2F3C"),
			mid = if on then hex("6A2630") else hex("2C6D74"),
			horizon = if on then hex("C9705A") else hex("9CC9BC"),
			ground = if on then hex("3A2024") else hex("2B5552"),
			sun = Lighting:GetSunDirection(),
			sunColor = if on then hex("FF7B55") else hex("F4FFF0"),
			glow = 0.55,
			disc = 0.62,
			clouds = 0.42,
			cloudLight = if on then hex("E08A6C") else hex("BFE0D2"),
			cloudDark = if on then hex("4A1F2A") else hex("245A63"),
			cloudScale = 1.3,
			stars = 0.5,
			seed = 7,
			size = 320,
		})
		if made then
			skies[on] = made
			if bloodMoon ~= on then
				made.Parent = nil
				if skies[bloodMoon == true] then
					skies[bloodMoon == true].Parent = Lighting
				end
			end
		end
	end)
end

function Look.focus(on: boolean, distance: number?)
	depth.Enabled = on
	depth.FocusDistance = distance or 60
	depth.InFocusRadius = 40
	depth.FarIntensity = 0.3
	depth.NearIntensity = 0
end

return Look
