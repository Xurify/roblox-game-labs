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

-- Inside the depot its own light counts, whatever landscape waits outside. hall: 1 inside, 0 on the road.
local HALL: { [string]: any } = {
	clock = 9.6,
	latitude = -28,
	mist = Color3.fromRGB(136, 142, 188),
	moon = 1.35,
	moonColor = Color3.fromRGB(142, 160, 236),
	ambient = Color3.fromRGB(62, 58, 86),
	outdoor = Color3.fromRGB(84, 88, 142),
	exposure = 0.16,
	density = 0.26,
	haze = 1.2,
	air = Color3.fromRGB(112, 122, 178),
	decay = Color3.fromRGB(64, 72, 140),
	contrast = 0.1,
	saturation = 0.12,
	tint = Color3.new(1, 1, 1),
	bloom = 0.32,
	shine = 0.35,
}
Look.HALL = HALL
local hall = 0
local last: Light? = nil
local lastVeil = 0
-- a new landscape does not switch its light on: it comes out of the light of the one before
local was: { [string]: any }? = nil
local cross, crossFor = 1, 1
local CROSS = {
	"ambient",
	"outdoor",
	"air",
	"decay",
	"mist",
	"moonColor",
	"moon",
	"exposure",
	"haze",
	"density",
	"contrast",
	"saturation",
}
local function crossed(l: Light): Light
	local from = was
	if not from then
		return l
	end
	local k = cross * cross * (3 - 2 * cross)
	local out = table.clone(l :: any)
	for _, name in CROSS do
		local here, there = from[name], (l :: any)[name]
		if here ~= nil and there ~= nil then
			out[name] = if typeof(there) == "Color3" then here:Lerp(there, k) else here + (there - here) * k
		end
	end
	return out
end
local function mixed(l: Light): Light
	l = crossed(l)
	if hall <= 0 then
		return l
	end
	local from = l :: any
	local out = table.clone(from)
	for name, there in HALL do
		if name == "clock" or name == "latitude" or name == "mist" then
			continue -- where the moon stands belongs to the landscape
		end
		local here = from[name]
		if here == nil then
			here = if name == "tint" then Color3.new(1, 1, 1) elseif name == "bloom" then 0.32 else 0.35
		end
		out[name] = if typeof(there) == "Color3" then here:Lerp(there, hall) else here + (there - here) * hall
	end
	return out :: any
end
function Look.hall(k: number)
	k = math.clamp(k, 0, 1)
	if math.abs(k - hall) < 0.003 and (k ~= 0 or hall == 0) and (k ~= 1 or hall == 1) then
		return
	end
	hall = k
	if last then
		Look.apply(last, lastVeil)
	end
end

-- the next Look.apply takes over from here, in so many seconds
function Look.cross(seconds: number)
	if last then
		was = table.clone(crossed(last)) :: any
		cross, crossFor = 0, seconds
	end
end
function Look.step(dt: number)
	if was and last then
		cross = math.min(1, cross + dt / crossFor)
		if cross >= 1 then
			was = nil
		end
		Look.apply(last, lastVeil)
	end
end

-- veil: 0 clear, 1 nothing to see but mist
function Look.apply(l: Light, veil: number)
	last, lastVeil = l, veil
	l = mixed(l)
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
	Look.veil(last :: Light, veil)
end

function Look.veil(l: Light, veil: number)
	lastVeil = veil
	l = mixed(l)
	local air = get("Atmosphere", "RoadAir") :: Atmosphere
	air.Density = l.density + (0.93 - l.density) * veil ^ 1.4
	air.Haze = l.haze + (8 - l.haze) * veil
	air.Glare = 0
	air.Offset = 0
	air.Color = l.air:Lerp(l.mist, veil)
	air.Decay = l.decay:Lerp(l.mist, veil)
end

return Look
