--!strict
--[[ Shows the places: from the wheel, from the door, and from the ground looking back at the bus.
ONLY: names of the ones to show, empty = all. ]]
local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")
local BusPlan = require(game:GetService("ReplicatedStorage").Shared.BusPlan)
local Heaven = require(script.Parent.Parent.Road.Heaven)
local Craft = require(script.Parent.Kit.Craft)
local Yard = require(script.Parent.Kit.Yard)
local Places = require(script.Parent)

local Demo = {}
local v3 = Vector3.new
local c, cf = Color3.fromRGB, CFrame.new
local ONLY: { string } = string.split((workspace:GetAttribute("FolkShow") :: string?) or "workshop", " ") -- SHOW="kite key" bash scripts/demo.sh Places

-- the light and the sky of the landscape HILL (Road/Hill of WORLDS): what players will see these places in
local GOLD: Heaven.Look = {
	zenith = c(84, 104, 184),
	mid = c(226, 158, 148),
	horizon = c(255, 212, 140),
	ground = c(186, 146, 104),
	stars = 60,
	clouds = 0.52,
	cloudLight = c(255, 226, 184),
	cloudDark = c(206, 118, 130),
	glowAt = v3(-0.95, 0, -0.35),
	glow = c(255, 226, 140),
	seed = 23,
}
local GREY: Heaven.Look = {
	zenith = c(58, 76, 86),
	mid = c(92, 114, 110),
	horizon = c(166, 178, 140),
	ground = c(44, 56, 56),
	stars = 0,
	clouds = 0.9,
	cloudLight = c(148, 168, 150),
	cloudDark = c(52, 68, 78),
	glowAt = v3(0, 0, -1),
	glow = c(200, 196, 130),
	seed = 29,
}
local skies: { [string]: Sky } = {}
local function light(storm: boolean)
	for _, x in Lighting:GetChildren() do
		if not x:IsA("Sky") then
			x:Destroy()
		end
	end
	local key = if storm then "grey" else "gold"
	if not skies[key] then
		skies[key] = Heaven.paint(if storm then GREY else GOLD, 256)
	end
	Heaven.hang(skies[key])
	Lighting.ClockTime, Lighting.GeographicLatitude = if storm then 14.4 else 16.7, 24
	Lighting.Brightness, Lighting.ExposureCompensation = if storm then 0.75 else 2.7, 0.12
	Lighting.Ambient = if storm then c(58, 68, 74) else c(104, 84, 96)
	Lighting.OutdoorAmbient = if storm then c(92, 112, 108) else c(150, 122, 134)
	Lighting.ColorShift_Top = if storm then c(150, 190, 160) else c(255, 196, 120)
	Lighting.EnvironmentDiffuseScale, Lighting.EnvironmentSpecularScale = 0, 0.4
	Lighting.GlobalShadows = true
	local air = Instance.new("Atmosphere")
	air.Density, air.Haze = if storm then 0.33 else 0.27, if storm then 1.6 else 0.9
	air.Glare, air.Offset = 0, 0
	air.Color = if storm then c(70, 92, 88) else c(246, 200, 176)
	air.Decay = if storm then c(54, 74, 76) else c(214, 140, 140)
	air.Parent = Lighting
	local grade = Instance.new("ColorCorrectionEffect")
	grade.Contrast, grade.Saturation = if storm then 0.14 else 0.09, if storm then -0.2 else 0.14
	grade.TintColor = if storm then c(232, 248, 236) else c(255, 250, 242)
	grade.Parent = Lighting
	local bloom = Instance.new("BloomEffect")
	bloom.Intensity, bloom.Size, bloom.Threshold = 0.34, 28, 1.3
	bloom.Parent = Lighting
end

-- a stand-in for the landscape: the cobbled road, and across it a field with a wall and hills far away
local function land(parent: Instance)
	local s = Craft.set()
	s:put("cobble", function(b)
		b:sheet(27, 700, 9, 70, function(x, z)
			return -0.12 - math.abs(x) * 0.006,
				c(158, 120, 112):Lerp(c(126, 92, 98), math.noise(x * 0.1, z * 0.05) + 0.4)
		end, cf(0, BusPlan.GROUND, 0))
	end, nil, { low = 1, high = 1, under = 0, grain = 0.05 })
	s:put("turf", function(b)
		b:sheet(260, 700, 26, 60, function(x, z)
			local far = math.clamp((60 - x) / 190, 0, 1)
			return -0.1 + far * far * 34 * (0.7 + math.noise(z * 0.012, 3) * 1.1),
				c(138, 152, 74):Lerp(c(190, 128, 70), math.clamp(math.noise(x * 0.03, z * 0.03) + 0.35, 0, 1))
		end, cf(-144, BusPlan.GROUND, 0))
	end, nil, { low = 0.9, high = 1.02, under = 0, grain = 0.05 })
	s:put("stone", function(b)
		for i = 0, 170 do
			b:box(
				v3(1.4, 1.5 + math.noise(i * 0.7) * 0.5, 3.2),
				0.3,
				cf(-17, BusPlan.GROUND + 0.7, -280 + i * 3.3),
				Craft.vary(c(170, 150, 142), 0.9 + math.noise(i * 1.7, 2) * 0.3)
			)
		end
	end)
	for i = 0, 11 do
		Yard.tree(s, v3(-26 - (i * 37) % 60, BusPlan.GROUND + (i * 37) % 60 * 0.12, -200 + i * 33), {
			col = if i % 3 == 0 then c(206, 118, 58) else c(168, 150, 66),
			tall = 14 + i % 4 * 2,
			wide = 12,
			seed = i,
		})
	end
	for _, p in s:build("Land").parts do
		p.Parent = parent
	end
end

type Case = { name: string, stop: any, views: { { any } }?, greet: boolean? }
local function home(id: string, place: string, level: string?): any
	return { kind = "home", place = place, home = id, seed = 24, level = level or "dry", seconds = 15, waiting = {} }
end
local CASES: { Case } = {
	{ name = "hares", stop = home("fam_01", "plc_05") },
	{ name = "hedgehogs", stop = home("fam_02", "plc_08") },
	{ name = "ducks", stop = home("fam_09", "plc_08") },
	{ name = "bell", stop = home("fam_03", "plc_06") },
	{ name = "cheese", stop = home("fam_04", "plc_07") },
	{ name = "moon", stop = home("fam_05", "plc_05") },
	{ name = "leaf", stop = home("fam_08", "plc_13") },
	{ name = "daisy", stop = home("fam_17", "plc_08") },
	{ name = "candle", stop = home("fam_06", "plc_07") },
	{ name = "anchor", stop = home("fam_07", "plc_14") },
	{ name = "kite", stop = home("fam_13", "plc_06") },
	{ name = "key", stop = home("fam_14", "plc_13") },
	{ name = "acorn", stop = home("fam_15", "plc_10") },
	{
		name = "lantern",
		stop = { kind = "lantern", place = "plc_03", seed = 25, level = "dry", seconds = 20, waiting = {} },
	},
	{
		name = "school",
		stop = { kind = "school", place = "plc_01", seed = 23, level = "dry", seconds = 30, waiting = {} },
	},
	{
		name = "shelter",
		stop = { kind = "shelter", place = "plc_02", seed = 21, level = "dry", seconds = 25, waiting = {} },
	},
	{
		name = "rescue",
		stop = {
			kind = "rescue",
			place = "plc_08",
			seed = 22,
			level = "dry",
			seconds = 12,
			waiting = {},
			card = "kid_32",
		},
	},
}

local LIGHTS: { string } = { "gold", "storm" }
local VIEWS: { string } = if ONLY[1] == "workshop"
	then { "4stage", "10street", "11front" }
	else { "1wheel", "2door", "3greet", "4wide" }

function Demo.play(kit: any)
	light(false)
	local ground = Instance.new("Folder")
	land(ground)
	ground.Parent = if ONLY[1] == "workshop" then nil else kit.parent
	local now: any = nil
	RunService.Heartbeat:Connect(function(dt)
		if now then
			now:step(dt)
		end
	end)
	local function shot(name: string, view: string, from: Vector3, to: Vector3)
		if #VIEWS > 0 and not table.find(VIEWS, view) then
			return
		end
		kit.look(from, to)
		task.wait(0.35)
		kit.shot(name .. "-" .. view)
	end
	if #ONLY == 0 or table.find(ONLY, "workshop") then
		Demo.workshop(kit, shot, function(p: any)
			now = p
		end)
	end
	for _, q in CASES do
		if #ONLY > 0 and not table.find(ONLY, q.name) then
			continue
		end
		local since = os.clock()
		local place = Places.new(kit, q.stop, nil)
		now = place
		local s = Places.shapes[q.stop.home or q.stop.kind]
		if s then
			print(
				string.format(
					"DEMO %s: %.1f s, %d triangles, %d meshes, %d parts",
					q.name,
					os.clock() - since,
					s.triangles,
					#s.parts,
					#place.model:GetDescendants()
				)
			)
			print("DEMO " .. q.name .. " " .. s.count)
		end
		for _, key in LIGHTS do
			light(key == "storm")
			task.wait(0.3)
			local name = q.name .. "-" .. key
			-- as the road brings it: 70 studs before the stop, seen from the wheel
			place.model:PivotTo(CFrame.new(0, 0, -62))
			shot(name, "1wheel", v3(-5.2, 5.9, -16.6), v3(8, 6.4, -40))
			place.model:PivotTo(CFrame.identity)
			place:arrived()
			shot(name, "2door", v3(9.8, 5, -16), v3(28, 5.2, -16.4))
			place:greet({ "kid_09" })
			if #VIEWS == 0 or table.find(VIEWS, "3greet") then
				task.wait(2)
			end
			shot(name, "3greet", v3(15.5, 3.6, -9.5), v3(28, 5.4, -20))
			shot(name, "4wide", v3(2, 5.4, -50), v3(34, 13, -10))
			shot(name, "5back", v3(26, 4.6, -10), v3(4, 5.4, -17))
			for i, v in q.views or {} do
				shot(name, "6more" .. i, v[1], v[2])
			end
			place:leaving()
		end
		now = nil
		place:destroy()
	end
end

-- the workshop as you see it: from the wheel, from the door, from the bench, from its corners
function Demo.workshop(kit: any, shot: (string, string, Vector3, Vector3) -> (), set: (any) -> ())
	local since = os.clock()
	local Workshop = (require :: any)(script.Parent.Workshop)
	local s = Workshop.load()
	print(string.format("DEMO workshop: %.1f s", os.clock() - since))
	if s then
		local more = 0
		for _, m in s.stock do
			more += #m:GetChildren()
		end
		print(string.format("DEMO workshop %d triangles, %d meshes, %d of stock", s.triangles, #s.parts, more))
		print("DEMO workshop " .. s.count)
	end
	local shop = Places.workshop(kit)
	set(shop)
	shop:behind(1)
	local list = {}
	for id in shop.items do
		table.insert(list, { id = id })
	end
	shop:parts(list)
	shop:aliens(3)
	shop:ready(0.8)
	for _, key in LIGHTS do
		light(key == "storm")
		task.wait(0.8)
		local n = "shop-" .. key
		kit.bus.model.Parent = nil
		shot(n, "0front", v3(-3, 6.4, -14), v3(3, 9.4, -50))
		kit.bus.model.Parent = kit.parent
		shot(n, "1wheel", v3(-5.2, 5.9, -16.6), v3(3, 8, -50))
		shot(n, "2door", v3(9.8, 5, -16), v3(40, 5.4, -15))
		shot(n, "3stove", v3(27, 4.6, 5.5), v3(38, 4.6, 5.8))
		shot(n, "4wide", v3(-26, 13, -46), v3(24, 5, 6))
		shot(n, "4stage", v3(18, 5.4, 22), v3(33, 4.6, 27))
		shop:behind(0)
		shop.model:PivotTo(CFrame.new(0, 0, -112))
		shot(n, "10street", v3(-6, 7, -20), v3(3, 13, -68))
		kit.bus.model.Parent = nil
		shot(n, "11front", v3(-16, 7, 16), v3(2, 15, -68))
		kit.bus.model.Parent = kit.parent
		shop.model:PivotTo(CFrame.identity)
		shop:behind(1)
		shot(n, "5office", v3(24, 6, -36), v3(36, 6.6, -49))
		shot(n, "6walk", v3(17, 4.6, -14), v3(33, 5, 6))
		shot(n, "7parts", v3(24, 5, -11), v3(42, 8.6, -11))
		shot(n, "8back", v3(20, 5, 2), v3(33, 5, 28))
		shot(n, "9left", v3(16, 9, 36), v3(-20, 9, -26))
	end
	-- what moves: twelve pictures each
	if #VIEWS == 0 or table.find(VIEWS, "film") then
		light(true)
		shop.keep = true
		shop:sheet("boat")
		local me = CFrame.lookAt(v3(24, 1, -13), v3(9, 1, -13))
		local from = CFrame.lookAt(v3(29, 1, -13), v3(37, 1, -13))
		shop:outline("horns")
		for i = 0, 11 do
			local t = i / 11
			if i == 0 then
				shop:carry("door", function()
					return from
				end)
				shop:crane("door")
			elseif i == 3 then
				from = me
				shop:outline("door")
			elseif i >= 5 then
				shop:bolt("door", (i - 5) / 6)
			end
			kit.look(v3(29, 6.5, -30), v3(12, 4, -11))
			task.wait(0.4)
			kit.shot(string.format("film-a%02d", i))
			if t == 1 then
				shop:crane(nil)
				shop:outline("lamps")
			end
		end
		shop:behind(0)
		shop:fall()
		for i = 0, 5 do
			kit.look(v3(17, 6, 14), v3(2, 10, 44))
			task.wait(0.05)
			kit.shot(string.format("film-b%02d", i))
		end
		shop:roads(false, true)
		for i = 0, 5 do
			shop:gate(i / 5)
			kit.bus.model.Parent = nil
			kit.look(v3(2, 7, -12), v3(4, 9, -50))
			task.wait(0.15)
			kit.shot(string.format("film-c%02d", i))
		end
	end
	set(nil)
	shop:destroy()
end

return Demo
