--!strict
--!native
-- SkyDecor: the painted comic sky. A giant pale sun, a ringed planet and ink-outlined clouds that sit
-- 3,000 studs out on billboards and follow the camera, over a flat-banded gradient skybox.
local RunService = game:GetService("RunService")
local Lighting = game:GetService("Lighting")
local TweenService = game:GetService("TweenService")

local Paint = require(script.Parent.Parent.Kit.Paint)
local Sky = require(script.Parent.Parent.Kit.Sky)

local SkyDecor = {}
local C = Color3.fromRGB
local INK = C(43, 27, 46)

type Look = {
	zenith: Color3,
	mid: Color3,
	horizon: Color3,
	ground: Color3,
	sun: Color3,
	haze: Color3,
	density: number,
	ambient: Color3,
	outdoor: Color3,
	cloud: Color3,
}
SkyDecor.looks = {
	port = {
		zenith = C(38, 142, 168),
		mid = C(92, 204, 200),
		horizon = C(255, 222, 176),
		ground = C(244, 160, 112),
		sun = C(255, 236, 196),
		haze = C(255, 206, 170),
		density = 0.2,
		ambient = C(150, 96, 132),
		outdoor = C(172, 118, 150),
		cloud = C(255, 255, 255),
	},
	glassreach = {
		zenith = C(64, 70, 150),
		mid = C(232, 128, 156),
		horizon = C(255, 214, 186),
		ground = C(120, 200, 190),
		sun = C(255, 240, 220),
		haze = C(255, 200, 196),
		density = 0.24,
		ambient = C(118, 104, 156),
		outdoor = C(136, 126, 178),
		cloud = C(255, 226, 226),
	},
	deep = {
		zenith = C(44, 26, 74),
		mid = C(150, 48, 92),
		horizon = C(255, 162, 92),
		ground = C(180, 74, 84),
		sun = C(255, 208, 140),
		haze = C(240, 130, 104),
		density = 0.28,
		ambient = C(126, 78, 128),
		outdoor = C(150, 90, 134),
		cloud = C(236, 150, 140),
	},
	storm = {
		zenith = C(122, 52, 88),
		mid = C(214, 98, 88),
		horizon = C(255, 186, 116),
		ground = C(226, 120, 84),
		sun = C(255, 214, 150),
		haze = C(238, 146, 100),
		density = 0.5,
		ambient = C(150, 88, 112),
		outdoor = C(176, 104, 118),
		cloud = C(224, 124, 100),
	},
} :: { [string]: Look }

local function mix(a: number, b: number, t: number): number
	return a + (b - a) * t
end
local function step(e0: number, e1: number, x: number): number
	local t = math.clamp((x - e0) / (e1 - e0), 0, 1)
	return t * t * (3 - 2 * t)
end

local function sunImage(): Content?
	local n = 320
	return Paint.image(n, n, function(x, y)
		local d = math.sqrt((x - n / 2) ^ 2 + (y - n / 2) ^ 2) / (n / 2)
		local disc = 1 - step(0.7, 0.708, d)
		local halo = (1 - step(0.7, 1, d)) * 0.34
		local inner = step(0.6, 0.608, d) * 0.05
		return 1, 0.965 - inner, 0.86 - inner * 2, math.max(disc, halo)
	end)
end

local function planetImage(): Content?
	local w, h = 640, 420
	local cx, cy, r = w / 2, h / 2, 128
	local ca, sa = math.cos(-0.3), math.sin(-0.3)
	return Paint.image(w, h, function(px, py)
		local dx, dy = px - cx, py - cy
		local x, y = dx * ca - dy * sa, dx * sa + dy * ca
		local d = math.sqrt(dx * dx + dy * dy)
		local ring = math.sqrt(x * x + (y * 4.1) ^ 2)
		local cr: number, cg: number, cb: number, a: number = 0, 0, 0, 0
		if d < r + 3 then
			-- flat latitude bands, one hard shadow crescent, ink rim
			local lat = y / r + 0.05 * math.sin(x / 26) + (x / r) ^ 2 * -0.1
			local band = math.floor((lat + 1) * 4.2)
			local pal = if band % 3 == 0
				then C(246, 170, 142)
				elseif band % 3 == 1 then C(255, 214, 170)
				else C(226, 130, 130)
			cr, cg, cb = pal.R, pal.G, pal.B
			local sh = step(0, 3, math.sqrt((dx + 46) ^ 2 + (dy + 34) ^ 2) - r)
			cr = mix(cr, 0.55, sh * 0.62)
			cg = mix(cg, 0.34, sh * 0.62)
			cb = mix(cb, 0.52, sh * 0.62)
			local rim = step(r - 4, r - 2, d)
			cr = mix(cr, INK.R, rim)
			cg = mix(cg, INK.G, rim)
			cb = mix(cb, INK.B, rim)
			a = 1 - step(r, r + 1.5, d)
			-- the ring's shadow on the ball
			local s2 = math.sqrt(x * x + ((y - 12) * 4.1) ^ 2)
			if s2 > 176 and s2 < 236 and y - 12 > -40 and y > 0 then
				cr *= 0.72
				cg *= 0.62
				cb *= 0.72
			end
		end
		if ring > 168 and ring < 306 and (d > r or y > 0) then
			local edge = math.min(ring - 168, 306 - ring)
			local gap = math.abs(ring - 246)
			local e = step(0, 3, edge)
			if gap > 5 or ring < 168 then
				local pal = if ring < 246
					then C(255, 240, 214)
					elseif ring > 286 then C(247, 190, 110)
					else C(255, 214, 150)
				local inkk = math.max(1 - step(5, 8, edge), 1 - step(8, 11, gap))
				cr = mix(pal.R, INK.R, inkk)
				cg = mix(pal.G, INK.G, inkk)
				cb = mix(pal.B, INK.B, inkk)
				a = math.max(a, e)
			end
		end
		return cr, cg, cb, a
	end)
end

local PUFFS = {
	{
		{ 120, 130, 46 },
		{ 190, 96, 66 },
		{ 280, 78, 78 },
		{ 372, 104, 60 },
		{ 450, 132, 44 },
		{ 240, 130, 60 },
		{ 330, 136, 58 },
		{ 60, 152, 26 },
		{ 520, 154, 26 },
	},
	{
		{ 90, 146, 32 },
		{ 160, 120, 50 },
		{ 250, 128, 44 },
		{ 330, 96, 66 },
		{ 430, 112, 56 },
		{ 510, 144, 34 },
		{ 390, 140, 44 },
	},
	{
		{ 60, 160, 20 },
		{ 96, 154, 28 },
		{ 146, 140, 40 },
		{ 200, 148, 34 },
		{ 256, 136, 44 },
		{ 320, 142, 40 },
		{ 376, 150, 32 },
		{ 430, 142, 38 },
		{ 480, 154, 26 },
		{ 520, 160, 20 },
	},
}
local function cloudImage(k: number): Content?
	local w, h, base = 580, 200, 168
	local puffs = PUFFS[k]
	local function sd(x: number, y: number): number
		local m = 1e9
		for _, p in puffs do
			local dx, dy = x - p[1], y - p[2]
			local d = math.sqrt(dx * dx + dy * dy) - p[3]
			if d < m then
				m = d
			end
		end
		local floor = y - base - 5 * math.sin(x / 43)
		return math.max(m, floor)
	end
	return Paint.image(w, h, function(x, y)
		local d = sd(x, y)
		if d > 1 then
			return 0, 0, 0, 0
		end
		local a = 1 - step(-1, 1, d)
		local cr, cg, cb = 1.0, 0.965, 0.89
		local d2 = sd(x + 16, y + 26)
		if d2 > 0 or y > base - 22 + 6 * math.sin(x / 30) then
			cr, cg, cb = 1, 0.8, 0.69
		end
		local wd = 3 + 1.6 * math.sin(x / 37) + 1.2 * math.sin(y / 23 + 2)
		local i = step(-wd - 1.2, -wd, d)
		return mix(cr, INK.R, i), mix(cg, INK.G, i), mix(cb, INK.B, i), a
	end)
end

type Piece = { part: Part, dir: Vector3, drift: number, img: ImageLabel, cloud: boolean }
local pieces: { Piece } = {}
local rig: Model
local tint = C(255, 255, 255)

local function dirOf(az: number, el: number): Vector3
	local a, e = math.rad(az), math.rad(el)
	return Vector3.new(math.cos(a) * math.cos(e), math.sin(e), math.sin(a) * math.cos(e))
end

local function piece(
	img: Content?,
	dir: Vector3,
	dist: number,
	w: number,
	h: number,
	drift: number,
	cloud: boolean,
	bright: number
)
	if not img then
		return
	end
	local part = Instance.new("Part")
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Transparency = 1
	part.Size = Vector3.one
	part.Parent = rig
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromScale(w, h)
	gui.LightInfluence = 0
	gui.Brightness = bright
	gui.MaxDistance = math.huge
	gui.Adornee = part
	gui.Parent = part
	local im = Instance.new("ImageLabel")
	im.BackgroundTransparency = 1
	im.Size = UDim2.fromScale(1, 1)
	im.ImageContent = img
	im.Parent = gui
	table.insert(pieces, { part = part, dir = dir * dist, drift = drift, img = im, cloud = cloud })
end

function SkyDecor.build()
	rig = Instance.new("Model")
	rig.Name = "SkyDecor"
	rig.Parent = workspace
	piece(sunImage(), dirOf(-33, 9), 3900, 1900, 1900, 0, false, 1.7)
	piece(planetImage(), dirOf(21, 24), 3700, 1500, 984, 0, false, 1.35)
	local c1, c2, c3 = cloudImage(1), cloudImage(2), cloudImage(3)
	local set = { c1, c2, c3 }
	for i, s in
		{
			{ -14, 13, 900, 3 },
			{ 40, 8, 1100, 2 },
			{ -58, 17, 1000, 1 },
			{ 8, 34, 900, 3 },
			{ 74, 15, 1000, 1 },
			{ 112, 9, 1200, 2 },
			{ 150, 18, 900, 1 },
			{ 190, 8, 1200, 3 },
			{ -140, 14, 1100, 2 },
			{ -100, 9, 1200, 1 },
			{ -84, 28, 700, 3 },
			{ 60, 30, 760, 3 },
		}
	do
		piece(set[s[4]], dirOf(s[1], s[2]), 3300 + i * 20, s[3], s[3] * 200 / 580, 0.1 + (i % 3) * 0.07, true, 1.45)
	end
	local skyParts: { BasePart } = {}
	local skyFrames: { CFrame } = {}
	for i, p in pieces do
		skyParts[i] = p.part
		skyFrames[i] = CFrame.new(p.dir)
	end
	local t = 0
	RunService:BindToRenderStep("SkyDecor", Enum.RenderPriority.Camera.Value + 5, function(dt: number)
		t += dt
		local cam = workspace.CurrentCamera
		if not cam or #skyParts == 0 then
			return
		end
		local eye = cam.CFrame.Position
		for i, p in pieces do
			local d = if p.drift > 0 then CFrame.Angles(0, -math.rad(t * p.drift), 0) * p.dir else p.dir
			skyFrames[i] = CFrame.new(eye + d)
		end
		workspace:BulkMoveTo(skyParts, skyFrames, Enum.BulkMoveMode.FireCFrameChanged)
	end)
end

local current = ""
local place = "port"
local stormy = false
local cachedSkies: { [string]: Sky } = {}
local buildingSky: { [string]: boolean } = {}
local activeSky: Sky? = nil

local function installSky(sky: Sky)
	if activeSky == sky then
		return
	end
	for _, old in Lighting:GetChildren() do
		if old:IsA("Sky") then
			if old == activeSky then
				old.Parent = nil
			else
				old:Destroy()
			end
		end
	end
	sky.Parent = Lighting
	activeSky = sky
end

function SkyDecor.set(region: string)
	place = if region == "shallows" then "port" else region
	local id = if stormy then "storm" else place
	if id == current then
		return
	end
	current = id
	local l = SkyDecor.looks[id]
	Lighting.Ambient = l.ambient
	Lighting.OutdoorAmbient = l.outdoor
	local a = Lighting:FindFirstChildOfClass("Atmosphere")
	if a then
		TweenService:Create(a, TweenInfo.new(1.6), { Color = l.haze, Decay = l.haze, Density = l.density }):Play()
	end
	tint = l.cloud
	for _, p in pieces do
		if p.cloud then
			p.img.ImageColor3 = tint
		end
	end
	local cached = cachedSkies[id]
	if cached then
		installSky(cached)
		return
	end
	if buildingSky[id] then
		return
	end
	buildingSky[id] = true
	local built = Sky.build({
		zenith = l.zenith,
		mid = l.mid,
		horizon = l.horizon,
		ground = l.horizon:Lerp(l.ground, 0.35),
		sun = dirOf(-33, 9),
		sunColor = l.sun,
		glow = 0.45,
		size = 256,
		seed = 4,
	})
	buildingSky[id] = nil
	if built then
		cachedSkies[id] = built
		if current == id then
			installSky(built)
		end
	end
end

-- the sky bruises when the sand gets up
function SkyDecor.storm(on: boolean)
	if on ~= stormy then
		stormy = on
		task.spawn(SkyDecor.set, place)
	end
end

return SkyDecor
