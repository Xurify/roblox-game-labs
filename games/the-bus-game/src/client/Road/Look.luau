--!strict
-- Look: light, air and colour of a landscape, and the mist that hides the change from one to the next.
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Ink = require(ReplicatedStorage.Shared.Sim.Ink)
local SoftLight = require(ReplicatedStorage.Shared.Sim.SoftLight)
local Surface = require(script.Parent.Parent.Kit.Surface)

local Look = {}

export type Light = {
	sun: Vector3?, -- where the light comes from on the map (then clock and latitude do not count): it turns with the bends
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
	storm: { [string]: any }?, -- the same fields as they are when the storm is right behind the bus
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
local gloom, flash = 0, 0
Look.late = 0 -- 1 on the hill when you come out of the low streets: every lamp is on
-- Under water every landscape has the same light: it comes from above, and blue eats the distance. In trips 11 and on
local DEEP: { [string]: any } = {
	sun = Vector3.new(0.22, 1, -0.24).Unit,
	moon = 1.25,
	moonColor = Color3.fromRGB(122, 186, 206),
	ambient = Color3.fromRGB(98, 110, 120),
	outdoor = Color3.fromRGB(70, 112, 134),
	exposure = 0.2,
	density = 0.56,
	haze = 2.4,
	air = Color3.fromRGB(74, 172, 184),
	decay = Color3.fromRGB(70, 164, 180),
	mist = Color3.fromRGB(74, 172, 184),
	contrast = 0.08,
	saturation = -0.06,
	tint = Color3.fromRGB(240, 250, 252),
	bloom = 0.42,
	shine = 0.3,
}
-- a dark stretch with fog in it (Later/Cockpit). One sees the next lamp post, never nothing
local MURK: { [string]: any } = {
	moon = 0.42,
	ambient = Color3.fromRGB(46, 48, 70),
	outdoor = Color3.fromRGB(50, 56, 84),
	density = 0.62,
	haze = 2.8,
	air = Color3.fromRGB(96, 104, 132),
	decay = Color3.fromRGB(70, 76, 108),
	mist = Color3.fromRGB(104, 112, 140),
	saturation = -0.08,
}
local murk = 0
Look.wet = 0 -- read it: how far the camera is under water
-- The engine colours far fog with the painted sky, and works a new sky in side by side over many frames. So right after the
-- dive the fog is still as pink as the evening. For that moment everything is seen through sea water. Counted in frames
local PLUNGE = { hold = 40, frames = 80, tint = Color3.fromRGB(166, 222, 228) }
local plunge = 0
Look.black = 0 -- read it: how dark the water is
Look.surge = 0 -- a wave of the big storm goes through the street under water: 0 to 1 (Water/Deep)
local yaw = 0 -- how far the bus has turned, degrees
Look.gloom = 0 -- read it: 0 golden evening, 1 the storm has eaten all colour
local function soften(l: Light): Light
	if Surface.light ~= "soft" then
		return l
	end
	local k = SoftLight.calm({ gloom = gloom, wet = Look.wet, murk = murk, hall = hall })
	if k <= 0 then
		return l
	end
	local out = table.clone(l)
	local a = l.ambient
	out.ambient = Color3.fromRGB(SoftLight.shadow(a.R * 255, a.G * 255, a.B * 255, k))
	out.exposure = l.exposure + SoftLight.EXPOSURE * k
	local m, o = l.moonColor, l.outdoor
	local power, r, g, b = SoftLight.sun(l.moon, m.R * 255, m.G * 255, m.B * 255, k)
	out.moon, out.moonColor = power, Color3.fromRGB(r, g, b)
	out.outdoor = Color3.fromRGB(SoftLight.sky(o.R * 255, o.G * 255, o.B * 255, k))
	out.saturation = SoftLight.colour(l.saturation, k)
	out.contrast = SoftLight.contrast(l.contrast, k)
	out.bloom = SoftLight.bloom(l.bloom or 0.32, k)
	local gale = gloom * (1 - Look.wet) * (1 - murk) * (1 - hall)
	if gale > 0 then
		local s, i = out.outdoor, out.ambient
		local sky, shadow = SoftLight.gale(
			{ s.R * 255, s.G * 255, s.B * 255 },
			{ i.R * 255, i.G * 255, i.B * 255 },
			gale
		)
		out.outdoor = Color3.fromRGB(sky[1], sky[2], sky[3])
		out.ambient = Color3.fromRGB(shadow[1], shadow[2], shadow[3])
		out.contrast += (SoftLight.STORM.contrast - out.contrast) * gale
		out.moon *= 1 + (SoftLight.STORM.sun - 1) * gale
	end
	return out
end
-- the water while the Lantern Fish is near (Sim/Ink says why the air stays as it is)
local function inked(out: any, k: number)
	local function rgb(x: Color3): { number }
		return { x.R * 255, x.G * 255, x.B * 255 }
	end
	local dark = Ink.mix({
		exposure = out.exposure,
		contrast = out.contrast,
		tint = rgb(out.tint),
		ambient = rgb(out.ambient),
		outdoor = rgb(out.outdoor),
	}, k) :: any
	for name, x in dark do
		out[name] = if type(x) == "table" then Color3.fromRGB(x[1], x[2], x[3]) else x
	end
end
local function blended(l: Light): Light
	l = crossed(l)
	local storm = l.storm
	if storm and gloom > 0 then
		local from = l :: any
		local out = table.clone(from)
		for name, there in storm do
			local here = from[name]
			if here ~= nil then
				out[name] = if typeof(there) == "Color3" then here:Lerp(there, gloom) else here + (there - here) * gloom
			end
		end
		l = out :: any
	end
	if Look.wet > 0 then
		local out = table.clone(l :: any)
		local k = Look.wet
		for name, there in DEEP do
			local here = out[name]
			if here == nil then
				here = if name == "tint" then Color3.new(1, 1, 1) elseif name == "bloom" then 0.32 else 0.35
			end
			out[name] = if name == "sun"
				then (if k > 0.5 then there else out.sun)
				elseif typeof(there) == "Color3" then here:Lerp(there, math.min(1, k * 20)) -- the mist is never pink
				else here + (there - here) * k
		end
		if Look.black > 0 then
			inked(out, Look.black * k)
		end
		-- the storm is still up there
		out.moon *= 1 - 0.5 * gloom * Look.wet
		l = out
	end
	if murk > 0 then
		local out = table.clone(l :: any)
		for name, there in MURK do
			local here = out[name]
			out[name] = if typeof(there) == "Color3" then here:Lerp(there, murk) else here + (there - here) * murk
		end
		l = out
	end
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
local function mixed(l: Light): Light
	return soften(blended(l))
end
-- under a bridge: 0 to 1, how much of the light of the sky is gone. Lamps stay as they are
local shade = 0
local room = 0 -- drawn curtains
local function light(l: Light)
	local left = 1 - shade
	Lighting.Brightness = l.moon * (1 - lastVeil * 0.5) * left
	Lighting.ExposureCompensation = l.exposure - room * 0.85
	Lighting.Ambient = l.ambient:Lerp(Color3.new(), 1 - (1 - shade * 0.9) * (1 - room * 0.72))
	Lighting.OutdoorAmbient = l.outdoor:Lerp(Color3.new(), 1 - (1 - shade * 0.93) * (1 - room * 0.6))
end
function Look.room(k: number)
	if math.abs(k - room) > 0.004 or (k == 0 and room ~= 0) then
		room = k
		if last then
			light(mixed(last))
		end
	end
end
function Look.dark(k: number)
	k = math.clamp(k, 0, 1)
	if k ~= shade then
		shade = k
		if last then
			light(mixed(last))
		end
	end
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

-- how much of the evening the storm has eaten (Road.setLight, Storm)
function Look.storm(k: number)
	k = math.clamp(k, 0, 1)
	if math.abs(k - gloom) < 0.002 and (k == gloom or (k ~= 0 and k ~= 1)) then
		return
	end
	gloom = k
	Look.gloom = k
	if last then
		Look.apply(last, lastVeil)
	end
end
-- under water: k = 0 to 1, black = 0 to 1 (Water, Dangers/LanternFish)
function Look.under(k: number, black: number?)
	k = math.clamp(k, 0, 1)
	local b = math.clamp(black or Look.black, 0, 1)
	if math.abs(k - Look.wet) < 0.002 and math.abs(b - Look.black) < 0.002 and (k == Look.wet or k > 0 and k < 1) then
		return
	end
	if k > 0.2 and Look.wet <= 0.2 then
		plunge = PLUNGE.frames
	elseif k <= 0.2 then
		plunge = 0
	end
	Look.wet, Look.black = k, b
	if last then
		Look.apply(last, lastVeil)
	end
end
-- how dark and foggy it is: 0 to 1
function Look.murk(k: number)
	k = math.clamp(k, 0, 1)
	if k ~= murk then
		murk = k
		if last then
			Look.apply(last, lastVeil)
		end
	end
end
-- lightning: 0 to 1, for one moment brighter and colder than everything
function Look.flash(k: number)
	if k == flash then
		return
	end
	flash = k
	local l = last
	if l then
		l = mixed(l)
		Lighting.Brightness = l.moon * (1 - lastVeil * 0.5) + k * 2.2
		Lighting.OutdoorAmbient = l.outdoor:Lerp(Color3.fromRGB(196, 226, 214), k * 0.8)
	end
end

-- The engine wants the hour and the latitude for its sun; we know where it stands.
-- Measured: z = sin(latitude - 23.5), and round that axis it goes once a day.
local function sun(dir: Vector3)
	local d = (CFrame.Angles(0, math.rad(yaw), 0) * dir).Unit
	d = Vector3.new(d.X, math.max(d.Y, 0.05), d.Z).Unit
	Lighting.ClockTime = 12 + math.deg(math.atan2(-d.X, d.Y)) / 15
	Lighting.GeographicLatitude = math.deg(math.asin(d.Z)) + 23.5
end
function Look.turn(degrees: number)
	yaw = degrees
	local l = last
	if l then
		l = mixed(l)
		if l.sun then
			sun(l.sun)
		end
	end
end

-- the next Look.apply takes over from here, in so many seconds
function Look.cross(seconds: number)
	if last then
		was = table.clone(crossed(last)) :: any
		cross, crossFor = 0, seconds
	end
end
local function tint(l: Light)
	local k = math.clamp(plunge / (PLUNGE.frames - PLUNGE.hold), 0, 1)
	local grade = get("ColorCorrectionEffect", "RoadGrade") :: ColorCorrectionEffect
	grade.TintColor = (l.tint or Color3.new(1, 1, 1)):Lerp(PLUNGE.tint, k * k * (3 - 2 * k))
end
function Look.step(dt: number)
	if plunge > 0 and last then
		plunge -= 1
		tint(mixed(last))
	end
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
	if l.sun then
		sun(l.sun)
	else
		Lighting.ClockTime = l.clock
		Lighting.GeographicLatitude = l.latitude
	end
	Lighting.GlobalShadows = true
	light(l)
	Lighting.ColorShift_Top = l.moonColor
	Lighting.EnvironmentDiffuseScale = 0
	-- in D everything is smooth plastic: what it gives back of the sky would be a shine on all of it
	Lighting.EnvironmentSpecularScale = if Surface.version == "D" then 0 else l.shine or 0.35
	bloom.Intensity = l.bloom or 0.32
	bloom.Size = 28
	bloom.Threshold = 1.3
	grade.Contrast = l.contrast
	grade.Saturation = l.saturation
	tint(l)
	Look.veil(last :: Light, veil)
end

-- The air never covers the painted sky, however thick it is. So while the mist is closed a sheet of mist hangs behind everything
-- you can still see. It goes along with the camera, and the engine's own air colours it like the hills in front of it.
local BEHIND = 820
local sheet: Part? = nil
local cloth: Frame? = nil
function Look.sheet(parent: Instance)
	local k = math.clamp((lastVeil - 0.12) / 0.5, 0, 1)
	k = k * k * (3 - 2 * k)
	local s = sheet
	if k <= 0 then
		if s and s.Parent then
			s.Parent = nil
		end
		return
	end
	if not s then
		local p = Instance.new("Part")
		p.Name = "MistSheet"
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
		p.Transparency = 1
		p.Size = Vector3.one
		local gui = Instance.new("BillboardGui")
		gui.Size = UDim2.fromScale(6000, 6000)
		gui.LightInfluence = 0
		gui.MaxDistance = math.huge
		gui.ResetOnSpawn = false
		gui.Adornee = p
		gui.Parent = p
		local f = Instance.new("Frame")
		f.BorderSizePixel = 0
		f.Size = UDim2.fromScale(1, 1)
		f.Parent = gui
		sheet, cloth, s = p, f, p
	end
	local camera = workspace.CurrentCamera
	if s and cloth and camera then
		if s.Parent ~= parent then
			s.Parent = parent
		end
		s.CFrame = CFrame.new(camera.CFrame.Position + camera.CFrame.LookVector * BEHIND)
		cloth.BackgroundTransparency = 1 - k
		cloth.BackgroundColor3 = (get("Atmosphere", "RoadAir") :: Atmosphere).Color
	end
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

Surface.onChange(function()
	if last then
		Look.apply(last, lastVeil)
	end
end)

return Look
