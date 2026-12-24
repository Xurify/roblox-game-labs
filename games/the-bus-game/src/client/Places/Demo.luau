--!strict
--[[ Shows the places: from the wheel, from the door, and from the ground looking back at the bus.
ONLY: names of the ones to show, empty = all. ]]
local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")
local BusPlan = require(game:GetService("ReplicatedStorage").Shared.BusPlan)
local Places = require(script.Parent)

local Demo = {}
local v3 = Vector3.new
local c = Color3.fromRGB
local ONLY: { string } = { "ducks" }

-- the light of the landscape HILL (Road/Hill, light and light.storm): what players will see these places in
local function light(storm: boolean)
	Lighting:ClearAllChildren()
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

type Case = { name: string, stop: any, views: { { any } }?, greet: boolean? }
local function home(id: string, place: string, level: string?): any
	return { kind = "home", place = place, home = id, seed = 24, level = level or "dry", seconds = 15, waiting = {} }
end
local CASES: { Case } = {
	{ name = "hares", stop = home("fam_01", "plc_05") },
	{ name = "hedgehogs", stop = home("fam_02", "plc_08") },
	{ name = "ducks", stop = home("fam_09", "plc_08") },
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

function Demo.play(kit: any)
	light(false)
	print("DEMO sun", Lighting:GetSunDirection())
	local road = Instance.new("Part")
	road.Anchored = true
	road.Size, road.CFrame = v3(27, 1, 600), CFrame.new(0, BusPlan.GROUND - 0.62, 0)
	road.Color, road.Material = Color3.fromRGB(116, 104, 110), Enum.Material.Asphalt
	road.Parent = kit.parent
	local left = road:Clone()
	left.Size, left.CFrame = v3(300, 1, 600), CFrame.new(-164, BusPlan.GROUND - 0.5, 0)
	left.Color, left.Material = Color3.fromRGB(130, 160, 80), Enum.Material.Grass
	left.Parent = kit.parent
	local now: any = nil
	RunService.Heartbeat:Connect(function(dt)
		if now then
			now:step(dt)
		end
	end)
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
		end
		-- as the road brings it: 70 studs before the stop, seen from the wheel
		place.model:PivotTo(CFrame.new(0, 0, -62))
		kit.look(v3(-5.2, 5.9, -16.6), v3(8, 6.4, -40))
		task.wait(0.8)
		kit.shot(q.name .. "-1-wheel")
		place.model:PivotTo(CFrame.identity)
		place:arrived()
		kit.look(v3(9.8, 5, -16), v3(28, 5.2, -16.4))
		task.wait(0.6)
		kit.shot(q.name .. "-2-door")
		place:greet({ "kid_09" })
		task.wait(2.2)
		kit.look(v3(15.5, 3.6, -11), v3(28, 4.4, -18))
		task.wait(0.4)
		kit.shot(q.name .. "-3-greet")
		kit.look(v3(8, 5.4, -40), v3(34, 12, -8))
		task.wait(0.4)
		kit.shot(q.name .. "-4-wide")
		kit.look(v3(27, 4.6, -13), v3(4, 5, -17))
		task.wait(0.4)
		kit.shot(q.name .. "-5-back")
		now = nil
		place:destroy()
	end
end

return Demo
