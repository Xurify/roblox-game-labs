--!strict
--[[ Jar: candy for kids who have something to complain about (Sim/Calls). A glass jar on the board under the windscreen; what is
given away is missing in it.
  local jar = Jar.build(model)    Jar.set(jar, left, most) ]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local BusPlan = require(ReplicatedStorage.Shared.BusPlan)
local client = script.Parent.Parent.Parent
local Mesh = require(client.Kit.Mesh)
local Art = require(script.Parent.Art)

local Jar = {}
local v2, v3, cf, ang = Vector2.new, Vector3.new, CFrame.new, CFrame.Angles
local C = Art.colour
Jar.AT = BusPlan.CANDY_JAR * ang(0, math.rad(-8), 0)
Jar.MOST = 10
local COLOURS = { C.coral, C.mustard, C.teal, C.rose, C.plum }
export type Jar = { model: Model, sweets: { MeshPart }, homes: { CFrame }, left: number }

function Jar.build(model: Model): Jar
	local group = Instance.new("Model")
	group.Name = "CandyJar"
	group.Parent = model
	-- the foot, the rim and the lid are solid, the belly is glass
	local b = Mesh.new()
	b:lathe({ v2(0.5, 0), v2(0.52, 0.06), v2(0.44, 0.1), v2(0, 0.1) }, 20, Jar.AT, C.brass)
	b:lathe(
		{ v2(0.44, 1.02), v2(0.47, 1.04), v2(0.47, 1.16), v2(0.3, 1.24), v2(0, 1.27) },
		20,
		Jar.AT,
		{ C.brass, C.coral, C.coral, C.coral, C.coral }
	)
	b:blob(Vector3.one * 0.18, 1, Jar.AT * cf(0, 1.34, 0), C.brass)
	b:shade({ low = 0.85, high = 1.06, under = 0.2, grain = 0.05 })
	Art.set(b, group, "JarLid", { smooth = 40 })
	local g = Mesh.new()
	g:lathe(
		{ v2(0.44, 0.08), v2(0.54, 0.2), v2(0.56, 0.6), v2(0.52, 0.9), v2(0.43, 1.04) },
		22,
		Jar.AT,
		Color3.new(1, 1, 1)
	)
	local glass = g:build({ smooth = 70, name = "Jar", material = Enum.Material.Glass })
	if glass then
		glass.Color, glass.Transparency, glass.CastShadow = Color3.fromRGB(226, 244, 240), 0.68, false
		glass.Anchored, glass.CanCollide, glass.CanTouch = true, false, false
		Mesh.place(glass, CFrame.identity, group)
	end
	local jar: Jar = { model = group, sweets = {}, homes = {}, left = Jar.MOST }
	-- One white template cloned 10 times with MeshPart.Color instead of 10 separate EditableMesh bakes
	local s = Mesh.new()
	s:blob(v3(0.24, 0.22, 0.22), 1, nil, Color3.new(1, 1, 1))
	for side = -1, 1, 2 do
		s:lathe(
			{ v2(0.02, 0.09), v2(0.1, 0.2), v2(0, 0.17) },
			7,
			ang(0, 0, side * -math.pi / 2),
			Color3.fromRGB(235, 232, 224)
		)
	end
	local template = s:build({ smooth = 50, name = "Candy" })
	if template then
		template.CastShadow = false
		for i = 1, Jar.MOST do
			local col = COLOURS[(i - 1) % #COLOURS + 1]
			local layer, a = (i - 1) // 4, i * 2.3
			local home = Jar.AT
				* cf(math.cos(a) * 0.24, 0.24 + layer * 0.25, math.sin(a) * 0.24)
				* ang(0.4 * math.sin(i * 3), a, 0.5 * math.cos(i * 5))
			local p = Mesh.place(template, home, group)
			p.Color = col
			p.CastShadow = false
			table.insert(jar.sweets, p)
			table.insert(jar.homes, home)
		end
	end
	return jar
end
function Jar.set(jar: Jar, left: number)
	jar.left = left
	for i, p in jar.sweets do
		p.Transparency = if i <= left then 0 else 1
	end
end
return Jar
