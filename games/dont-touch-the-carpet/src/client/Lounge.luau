--!strict
-- The first room: a grand lounge, one carpet, a lift at the far end. x right, z towards the viewer, lift at z = -38.
local Lighting = game:GetService("Lighting")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared", 10)
local Config = require(Shared.Config)
local Swell = require(Shared.Sim.Swell)
local Carpet = require(script.Parent.Carpet)
local Weave = require(script.Parent.Weave)
local Props = require(script.Parent.Props)
local Looks = require(script.Parent.Looks)
local Hall = require(script.Parent.Hall)
local Make = require(script.Parent.Make)

local Lounge = {}
local v3, cf, ang = Vector3.new, CFrame.new, CFrame.Angles
local pi = math.pi
Lounge.W, Lounge.D, Lounge.H = 96, 76, 30

local grade = Instance.new("ColorCorrectionEffect")
local bloom = Instance.new("BloomEffect")
local air = Instance.new("Atmosphere")
local focus = Instance.new("DepthOfFieldEffect")
focus.Enabled = false
Lounge.focus = focus
function Lounge.light(look: Looks.Look)
	Lighting.Ambient, Lighting.OutdoorAmbient = look.ambient, look.outdoor
	Lighting.ExposureCompensation = look.exposure
	Lighting.EnvironmentDiffuseScale = 0
	Lighting.EnvironmentSpecularScale = if look.day then 0.6 else 0.35
	Lighting.GeographicLatitude = 30
	Lighting.ClockTime = if look.day then 16.4 else 0
	Lighting.Brightness = if look.day then 3.4 else 0
	Lighting.ColorShift_Top = if look.day then Color3.fromRGB(60, 24, 0) else Color3.new()
	grade.Contrast, grade.Saturation, grade.TintColor = look.contrast, look.saturation, look.tint
	bloom.Intensity, bloom.Size, bloom.Threshold = look.bloom, 28, 1.5
	air.Density, air.Color, air.Decay = look.density, look.haze, look.haze
	air.Haze, air.Glare, air.Offset = 0, 0, 0
	for _, e in { grade, bloom, air, focus } :: { Instance } do
		e.Parent = Lighting
	end
end

export type Room = {
	folder: Folder,
	props: Props.Set,
	look: Looks.Look,
	rug: Carpet.Rug,
	chandelier: Model?,
	put: (name: string, x: number, y: number, z: number, turn: number?, scale: number?) -> Model,
}

type Spot = { number } -- x, z, turn
local SPOTS: { [string]: Spot } = {
	sofa = { -9, 17, 0 },
	table = { 7, 14.5, 0 },
	chair = { 19, 3, 68 },
	low = { -20, 0, 84 },
	trolley = { -27, -15, 24 },
	wardrobe = { 29, -18, 128 },
	plinth = { 11, -18, 0 },
}
-- other: spots that differ in this scene; an empty table leaves the piece out
function Lounge.furnish(room: Room, other: { [string]: Spot }?): { [string]: Model }
	local put, f, look = room.put, room.folder, room.look
	local out: { [string]: Model } = {}
	for name, spot in SPOTS do
		local s = if other and other[name] then other[name] else spot
		if #s >= 2 then
			local x, z, turn = s[1], s[2], s[3] or 0
			out[name] = put(name, x, 0.2, z, turn)
			if name == "table" then
				put("lamp", x, 3.3, z, 0)
				Make.point(f, v3(x, 5.9, z), look.lamp, 1.7 * look.lampPower, 30, true)
			elseif name == "low" then
				put("crown", x, 2.25, z - 1.8, 0)
				put("candle", x, 2.25, z + 1.6, 20)
				Make.point(f, v3(x, 5.6, z + 1.6), look.lamp, 0.8 * look.lampPower, 14)
			elseif name == "trolley" then
				put("cases", x, 1.4, z, turn)
			elseif name == "plinth" and not s[4] then
				put("vase", x, 4, z, 0, 1.15)
			end
		end
	end
	return out
end

function Lounge.build(parent: Instance, look: Looks.Look, titled: boolean?): Room
	Lounge.light(look)
	local skins = table.clone(look.skins)
	if titled then
		table.remove(skins, table.find(skins, look.carpet))
		table.insert(skins, "title0")
		table.insert(skins, "title1")
	end
	Weave.keep(skins)
	Weave.load(skins)
	local folder = Instance.new("Folder")
	folder.Name = "Lounge"
	folder.Parent = parent
	local props = Props.new(look)
	local W, D, H = Lounge.W, Lounge.D, Lounge.H
	local walls = {
		{
			at = cf(0, 0, -D / 2) * ang(0, pi, 0),
			len = W,
			holes = {
				{ x = -28, w = 10, y0 = 8.6, y1 = 23 },
				{ x = 0, w = 10, y0 = 0, y1 = 12.5 },
				{ x = 28, w = 10, y0 = 8.6, y1 = 23 },
			},
			posts = { -40, -15.5, 15.5, 40 },
		},
		{
			at = cf(-W / 2, 0, 0) * ang(0, -pi / 2, 0),
			len = D,
			holes = { { x = -18, w = 10, y0 = 8.6, y1 = 23 }, { x = 10, w = 10, y0 = 8.6, y1 = 23 } },
			posts = { -30, -4, 24 },
		},
		{ at = cf(W / 2, 0, 0) * ang(0, pi / 2, 0), len = D, holes = {} :: { Hall.Hole }, posts = { -26, 0, 26 } },
		{ at = cf(0, 0, D / 2), len = W, holes = {} :: { Hall.Hole }, posts = { -32, 0, 32 } },
	}
	props:load({
		"sofa",
		"table",
		"lamp",
		"chair",
		"low",
		"crown",
		"candle",
		"trolley",
		"cases",
		"wardrobe",
		"plinth",
		"vase",
		"chandelier",
		"sconce",
		"palm",
		"console",
		"clock",
	})
	for _, w in walls do
		local m = props:sculpt("wall", function(p: Props.Drawing)
			Hall.wall(p, w.len, H, w.holes, 8, w.posts)
		end)
		m:PivotTo(w.at)
		m.Parent = folder
		for _, h in w.holes do
			if h.y0 > 0 then
				local at = w.at * cf(h.x, h.y0, 0)
				local win = props:sculpt("window", function(p: Props.Drawing)
					Hall.window(p, h.w, h.y1 - h.y0)
					Hall.curtain(p, h.w, h.y1 - h.y0)
				end)
				win:PivotTo(at)
				win.Parent = folder
				Hall.outside(folder, look, at * cf(0, 9, 9), 44, 34)
			end
		end
		for _, x in w.posts do
			local at = w.at * cf(x, 12.5, -0.85)
			props:put("sconce", at, folder)
			Make.point(folder, (at * cf(0, 1.6, -1.6)).Position, look.lamp, 0.8 * look.lampPower, 20)
		end
	end
	local lift = props:sculpt("lift", function(p: Props.Drawing)
		Hall.lift(p, 1.6)
	end)
	lift:PivotTo(cf(0, 0, -D / 2) * ang(0, pi, 0))
	lift.Parent = folder
	Make.point(folder, v3(0, 10.5, -D / 2 - 5), Color3.fromRGB(255, 210, 140), 0.9, 18, false)
	Make.spot(folder, v3(0, 9.6, -D / 2 - 7), v3(0, 0, 2), Color3.fromRGB(255, 190, 108), 7, 60, 62, true)
	local ceiling = props:sculpt("ceiling", function(p: Props.Drawing)
		Hall.ceiling(p, W, D, H)
	end)
	ceiling.Parent = folder
	local floor = props:sculpt("floor", function(p: Props.Drawing)
		p("floor"):box(v3(W + 4, 1, D + 4), 0.02, cf(0, -0.5, 0))
	end)
	floor.Parent = folder
	-- light from outside: the moon through every window, or the low sun through the left ones
	local beams = if look.day
		then {
			{ v3(-66, 29, -21), v3(-14, 0, -13) },
			{ v3(-66, 29, 7), v3(-14, 0, 15) },
		}
		else {
			{ v3(-60, 27, -26), v3(-9, 0, -4) },
			{ v3(-60, 27, 4), v3(-10, 0, 16) },
			{ v3(-37, 28, -54), v3(-16, 0, -8) },
			{ v3(37, 28, -54), v3(17, 0, -8) },
		}
	for _, l in beams do
		Make.spot(folder, l[1], l[2], look.window, (if look.day then 26 else 3.6) * look.windowPower, 60, 46, true)
		local d = (l[2] - l[1]).Unit
		Hall.shaft(folder, l[1] + d * 13, l[1] + d * 50, 8, 14, look.window, 1)
	end
	local c = props:put("chandelier", cf(0, H - 0.6, -4), folder)
	for _, p in c:GetDescendants() do
		if p:IsA("BasePart") then
			p.CastShadow = false
		end
	end
	local chandelier: Model? = c
	Make.point(folder, v3(0, 20, -4), look.lamp, 0.5 * look.lampPower, 60, true)
	-- a weak, cool light from behind the camera keeps dark backs readable
	Make.point(folder, v3(-6, 16, 34), Color3.fromRGB(130, 150, 220), 0.35, 40)
	for x = -1, 1, 2 do
		props:put("palm", cf(x * 43, 0, -33) * ang(0, x, 0), folder)
		props:put("console", cf(x * 10.6, 0, -36.2) * ang(0, pi, 0), folder)
		props:put("lamp", cf(x * 10.6, 3.2, -36.2), folder, 0.8)
		Make.point(folder, v3(x * 10.6, 5.6, -35.4), look.lamp, 1 * look.lampPower, 16)
	end
	props:put("clock", cf(46.6, 0, -13) * ang(0, pi / 2, 0), folder)
	Hall.picture(folder, props, cf(47.3, 15.5, 13) * ang(0, pi / 2, 0), 11, 9, 1)
	local left, right = Weave.get("title0"), Weave.get("title1")
	local halves = if titled and left and right then { left, right } else nil
	local rug = Carpet.new(folder, cf(), {
		width = Config.Carpet.width,
		depth = Config.Carpet.depth,
		border = Config.Carpet.border,
		cell = Config.Carpet.cell,
		field = Weave.get(look.carpet),
		edge = Weave.get(look.border),
		halves = halves,
	})
	local room: Room = {
		folder = folder,
		props = props,
		look = look,
		rug = rug,
		chandelier = chandelier,
		put = function(name, x, y, z, turn, scale)
			return props:put(name, cf(x, y, z) * ang(0, math.rad(turn or 0), 0), folder, scale)
		end,
	}
	return room
end

function Lounge.sway(room: Room, t: number, power: number, period: number)
	local c = room.chandelier
	if c then
		local a = t / period * 2 * pi
		c:PivotTo(cf(0, Lounge.H - 0.6, -4) * ang(math.sin(a) * power, 0, math.cos(a) * power * 0.8))
	end
end

export type Route = (t: number) -> (behind: number) -> (number, number)
-- Bends the carpet over one swimmer.
-- trail: how much wake to follow, in studs; on a circle it must stay shorter than the way round
function Lounge.swim(room: Room, body: Swell.Body, at: (behind: number) -> (number, number), trail: number?): number
	local path = Swell.path(at, body.length + (trail or 46), 0.7)
	return room.rug:shape(function(x, z)
		return Swell.at(body, path, x, z)
	end, function(x, z, r)
		return Swell.stirs(body, path, x, z, r)
	end)
end

return Lounge
