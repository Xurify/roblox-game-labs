--!strict
-- Look: light, air and colour of a landscape, and the mist that hides the change from one to the next.
local Lighting = game:GetService("Lighting")

local Look = {}

export type Light = {
	clock: number, -- the engine's sun is our moon; the hour decides where its light comes from
	latitude: number,
	moon: number, -- strength of the moonlight
	moonColor: Color3,
	ambient: Color3, -- inside, where no sky is seen
	outdoor: Color3,
	exposure: number,
	density: number,
	haze: number,
	air: Color3,
	decay: Color3,
	mist: Color3, -- the white of the mist between two landscapes
	contrast: number,
	saturation: number,
	tint: Color3?,
	bloom: number?,
	shine: number?, -- how much of the sky smooth things give back (default 0.35)
}

local function get(class: string, name: string): any
	local d = Lighting:FindFirstChild(name)
	if not d then
		d = Instance.new(class :: any);
		(d :: Instance).Name = name;
		(d :: Instance).Parent = Lighting
	end
	return d
end

-- veil: 0 clear, 1 nothing to see but mist
function Look.apply(l: Light, veil: number)
	for _, d in Lighting:GetChildren() do
		if d:IsA("Atmosphere") and d.Name ~= "RoadAir" then
			d.Parent = nil
		end
	end
	local grade = get("ColorCorrectionEffect", "RoadGrade") :: ColorCorrectionEffect
	local bloom = get("BloomEffect", "RoadBloom") :: BloomEffect
	Lighting.ClockTime = l.clock
	Lighting.GeographicLatitude = l.latitude
	Lighting.GlobalShadows = true
	Lighting.Brightness = l.moon * (1 - veil * 0.5)
	Lighting.ColorShift_Top = l.moonColor
	Lighting.Ambient = l.ambient
	Lighting.OutdoorAmbient = l.outdoor
	Lighting.ExposureCompensation = l.exposure
	Lighting.EnvironmentDiffuseScale = 0
	Lighting.EnvironmentSpecularScale = l.shine or 0.35
	bloom.Intensity = l.bloom or 0.32
	bloom.Size = 28
	bloom.Threshold = 1.3
	grade.Contrast = l.contrast
	grade.Saturation = l.saturation
	grade.TintColor = l.tint or Color3.new(1, 1, 1)
	Look.veil(l, veil)
end

function Look.veil(l: Light, veil: number)
	local air = get("Atmosphere", "RoadAir") :: Atmosphere
	air.Density = l.density + (0.93 - l.density) * veil ^ 1.4
	air.Haze = l.haze + (8 - l.haze) * veil
	air.Glare = 0
	air.Offset = 0
	air.Color = l.air:Lerp(l.mist, veil)
	air.Decay = l.decay:Lerp(l.mist, veil)
end

return Look
