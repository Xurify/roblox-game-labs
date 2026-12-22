--!strict
-- Small sculpted objects shown inside the menu: relics, merchant goods, gauntlets and boss busts.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config)
local Art = require(script.Parent.Art)
local Mages = require(script.Parent.Mages)
local Mesh = require(script.Parent.Kit.Mesh)
local Shapes = require(script.Parent.Shapes)
local Stage = require(script.Parent.Kit.Stage)

local V2, V3, C = Vector2.new, Vector3.new, Color3.fromRGB
local rad, pi, sin, cos = math.rad, math.pi, math.sin, math.cos
local Trinkets = {}

local T: { [string]: MeshPart } = {}
local loaded = false
local waiting: { () -> () } = {}

local FIRE, FROST, STORM, TOXIC = Art.Element.Fire, Art.Element.Frost, Art.Element.Storm, Art.Element.Toxic
local WIND, STONE = Art.Element.Wind, Art.Element.Stone

local function plinth(b: any, y: number)
	b:lathe(
		{ V2(0, y), V2(1.15, y), V2(1.2, y + 0.16), V2(0.95, y + 0.3), V2(0.95, y + 0.42), V2(0, y + 0.44) },
		28,
		nil,
		Art.Gold
	)
end

local makers: { [string]: (any) -> () } = {
	ember_idol = function(b)
		plinth(b, 0)
		b:lathe(
			{
				V2(0, 0.4),
				V2(0.8, 0.45),
				V2(0.98, 1.1),
				V2(0.72, 1.7),
				V2(0.52, 1.95),
				V2(0.78, 2.3),
				V2(0.82, 2.8),
				V2(0.5, 3.2),
				V2(0, 3.3),
			},
			22,
			nil,
			{
				C(150, 52, 30),
				C(196, 74, 38),
				FIRE,
				C(196, 74, 38),
				Art.Gold,
				FIRE,
				C(255, 150, 84),
				C(255, 176, 96),
				C(255, 176, 96),
			}
		)
		for i = 0, 4 do
			local a = i / 5 * pi * 2 + 0.3
			local tall = 0.7 + (i % 2) * 0.35
			b:tube(
				Mesh.curve({
					V3(cos(a) * 0.4, 3, sin(a) * 0.4),
					V3(cos(a) * 0.62, 3.3 + tall * 0.4, sin(a) * 0.62),
					V3(cos(a) * 0.3, 3.3 + tall, sin(a) * 0.3),
				}, 4),
				function(t: number)
					return 0.22 * (1 - t) + 0.01
				end,
				7,
				C(255, 196, 88)
			)
		end
		for _, s in { -1, 1 } do
			b:blob(V3(0.3, 0.34, 0.2), 1, CFrame.new(s * 0.32, 2.62, -0.72), Art.Ink)
		end
	end,
	frost_lens = function(b)
		plinth(b, 0)
		b:tube({ V3(0, 0.4, 0), V3(0, 1, 0) }, 0.16, 8, Art.Gold)
		local ring = {}
		for i = 0, 28 do
			local a = i / 28 * pi * 2
			table.insert(ring, V3(sin(a) * 1.25, 2.25 - cos(a) * 1.25, 0))
		end
		b:tube(ring, 0.17, 8, Art.Cobalt)
		b:blob(V3(2.4, 2.4, 0.5), 3, CFrame.new(0, 2.25, 0), FROST)
		for i = 0, 5 do
			local a = i / 6 * pi * 2
			local d = V3(sin(a), cos(a), 0)
			b:tube({ V3(0, 2.25, -0.27) + d * 0.15, V3(0, 2.25, -0.2) + d * 0.85 }, 0.05, 5, Art.Porcelain)
			b:blob(V3(0.36, 0.36, 0.36), 1, CFrame.new(V3(0, 2.25, 0) + d * 1.4), Art.Gold)
		end
	end,
	storm_coil = function(b)
		plinth(b, 0)
		b:tube({ V3(0, 0.4, 0), V3(0, 3, 0) }, 0.24, 10, Art.Cobalt)
		local path = {}
		for i = 0, 60 do
			local t = i / 60
			local a = t * pi * 9
			local r = 0.95 - t * 0.4
			table.insert(path, V3(cos(a) * r, 0.6 + t * 2, sin(a) * r))
		end
		b:tube(path, 0.12, 7, C(224, 158, 70))
		b:blob(V3(1.15, 1.15, 1.15), 3, CFrame.new(0, 3.25, 0), STORM)
		for i = 0, 3 do
			local a = i / 4 * pi * 2 + 0.4
			local d = V3(cos(a), 0.4, sin(a))
			local o = V3(0, 3.25, 0)
			b:tube(
				{ o + d * 0.55, o + d * 0.85 + V3(0, 0.16, 0), o + d * 1.05 - V3(0, 0.08, 0), o + d * 1.3 },
				0.05,
				5,
				STORM
			)
		end
	end,
	toxic_censer = function(b)
		b:lathe(
			{
				V2(0, 0),
				V2(0.4, 0.1),
				V2(0.3, 0.4),
				V2(1.1, 0.9),
				V2(1.25, 1.5),
				V2(1.05, 2),
				V2(1.12, 2.1),
				V2(0.7, 2.7),
				V2(0.2, 2.95),
				V2(0.24, 3.2),
				V2(0, 3.35),
			},
			24,
			nil,
			{
				Art.Gold,
				Art.Gold,
				Art.Gold,
				C(74, 118, 44),
				TOXIC,
				C(74, 118, 44),
				Art.Gold,
				Art.Porcelain,
				Art.Gold,
				Art.Gold,
				Art.Gold,
			}
		)
		for i = 0, 5 do
			local a = i / 6 * pi * 2
			b:blob(
				V3(0.36, 0.5, 0.2),
				1,
				CFrame.new(cos(a) * 1.17, 1.5, sin(a) * 1.17) * CFrame.Angles(0, -a + pi / 2, 0),
				C(214, 255, 130)
			)
			if i % 2 == 0 then
				b:tube(
					{ V3(cos(a) * 1.1, 2.05, sin(a) * 1.1), V3(cos(a) * 0.6, 3.4, sin(a) * 0.6), V3(0, 4.1, 0) },
					0.05,
					5,
					Art.Gold
				)
			end
		end
	end,
	gale_feather = function(b)
		plinth(b, 0)
		local spine = Mesh.curve({ V3(0, 0.4, 0), V3(0.12, 1.6, 0), V3(-0.1, 3, 0), V3(0.5, 4.1, 0) }, 6)
		b:tube(spine, 0.08, 6, Art.Gold)
		for i = 3, #spine - 1 do
			local p = spine[i]
			local t = i / #spine
			local w = 1.05 * sin(t * pi) ^ 0.7
			for _, s in { -1, 1 } do
				local tip = p + V3(s * w, 0.62, 0)
				local tint = if t > 0.72 then Art.Sea elseif s > 0 then WIND else Art.Porcelain
				b:blob(
					V3((tip - p).Magnitude * 1.1, 0.34, 0.12),
					1,
					CFrame.new((p + tip) / 2) * CFrame.Angles(0, 0, s * rad(32)),
					tint
				)
			end
		end
	end,
	basalt_heart = function(b)
		plinth(b, 0)
		b:blob(V3(2.7, 2.7, 2.1), 3, CFrame.new(0, 1.85, 0), C(84, 78, 88), Mesh.rough(0.24, 1.5, 7))
		for i = 0, 4 do
			local a = i / 5 * pi * 2 + 0.2
			b:tube(
				Mesh.curve({
					V3(cos(a) * 0.3, 1.9 + sin(a) * 0.3, -1.06),
					V3(cos(a) * 0.75, 1.9 + sin(a) * 0.85, -0.98),
					V3(cos(a + 0.2) * 1.2, 1.85 + sin(a + 0.2) * 1.2, -0.45),
				}, 4),
				0.09,
				6,
				C(255, 176, 74)
			)
		end
		b:blob(V3(0.8, 0.8, 0.5), 2, CFrame.new(0, 1.9, -0.98), STONE)
	end,
	catalyst_core = function(b)
		b:blob(V3(1.5, 1.5, 1.5), 3, CFrame.new(0, 2, 0), Art.Porcelain)
		for k = 0, 2 do
			local ring = {}
			local cf = CFrame.new(0, 2, 0) * CFrame.Angles(rad(68 * k), rad(40 * k), rad(24))
			for i = 0, 32 do
				local a = i / 32 * pi * 2
				table.insert(ring, cf * V3(cos(a) * 1.6, 0, sin(a) * 1.6))
			end
			b:tube(ring, 0.08, 6, Art.Gold)
			local pair = ({ { FIRE, FROST }, { STORM, TOXIC }, { Art.Sea, STONE } })[k + 1]
			for j = 0, 1 do
				b:blob(
					V3(0.6, 0.6, 0.6),
					2,
					CFrame.new(cf * V3(cos(j * pi + k) * 1.6, 0, sin(j * pi + k) * 1.6)),
					pair[j + 1]
				)
			end
		end
	end,
	relic = function(b) -- a sealed urn, tied shut
		Shapes.urn(b, Art.Pink)
		for i = 0, 3 do
			local a = i / 4 * pi
			local ring = {}
			for j = -8, 8 do
				local t = j / 8 * pi * 0.86
				table.insert(ring, V3(sin(t) * cos(a) * 2.14, 2.9 + cos(t) * 2.5, sin(t) * sin(a) * 2.14))
			end
			if i % 2 == 0 then
				b:tube(ring, 0.09, 5, Art.Gold)
			end
		end
	end,
	rush = function(b) -- sandglass
		for _, y in { 0, 3.4 } do
			b:lathe({ V2(0, y), V2(1.2, y), V2(1.26, y + 0.14), V2(1.2, y + 0.3), V2(0, y + 0.3) }, 24, nil, Art.Gold)
		end
		b:lathe(
			{ V2(0, 0.3), V2(0.9, 0.35), V2(0.92, 0.95), V2(0.16, 1.85), V2(0.92, 2.75), V2(0.9, 3.35), V2(0, 3.4) },
			22,
			nil,
			{ FIRE, FIRE, C(255, 170, 96), Art.Porcelain, FROST, FROST, FROST }
		)
		for i = 0, 2 do
			local a = i / 3 * pi * 2 + 0.5
			b:tube(
				{ V3(cos(a) * 1.08, 0.2, sin(a) * 1.08), V3(cos(a) * 1.08, 3.5, sin(a) * 1.08) },
				0.09,
				7,
				Art.Cobalt
			)
		end
	end,
	xp = function(b) -- tonic flask
		b:lathe(
			{
				V2(0, 0),
				V2(0.9, 0.05),
				V2(1.35, 0.7),
				V2(1.3, 1.4),
				V2(0.7, 2.1),
				V2(0.42, 2.4),
				V2(0.42, 3),
				V2(0.6, 3.08),
				V2(0.6, 3.25),
				V2(0.3, 3.3),
				V2(0.34, 3.8),
				V2(0, 3.86),
			},
			26,
			nil,
			{
				Art.Cobalt,
				Art.Cobalt,
				Art.Sea,
				C(116, 224, 214),
				Art.Porcelain,
				Art.Porcelain,
				Art.Porcelain,
				Art.Gold,
				Art.Gold,
				C(150, 104, 66),
				C(172, 124, 82),
				C(172, 124, 82),
			}
		)
	end,
	mutation = function(b) -- crystal cluster
		plinth(b, 0)
		local tints = { C(150, 92, 214), Art.Pink, C(110, 60, 180), C(196, 132, 240) }
		for i = 1, 6 do
			local a = i * 1.05
			local lean = if i == 1 then 0 else rad(20 + i * 3)
			local tall = if i == 1 then 3.1 else 1.2 + (i % 3) * 0.4
			local cf = CFrame.new(cos(a) * (if i == 1 then 0 else 0.42), 0.4, sin(a) * (if i == 1 then 0 else 0.42))
				* CFrame.Angles(0, -a, 0)
				* CFrame.Angles(0, 0, -lean)
			b:lathe({ V2(0.28, 0), V2(0.42, tall * 0.62), V2(0, tall) }, 6, cf, {
				tints[i % 4 + 1]:Lerp(Art.Ink, 0.3),
				tints[i % 4 + 1],
				tints[i % 4 + 1]:Lerp(Color3.new(1, 1, 1), 0.5),
			})
		end
	end,
	ribbon = function(b) -- tinted by the viewer: a curl of spell light
		local path = {}
		for i = 0, 40 do
			local t = i / 40
			local a = t * pi * 3.1
			local r = 0.35 + t * 1.25
			table.insert(path, V3(cos(a) * r, sin(a) * r * 0.92, t * 1.2))
		end
		b:tube(path, function(t: number)
			return 0.05 + 0.34 * sin(t * pi) ^ 0.8
		end, 9, Color3.new(1, 1, 1))
		b:blob(V3(0.85, 0.85, 0.85), 2, CFrame.new(path[#path]), Color3.new(1, 1, 1))
		for i = 1, 5 do
			local p = path[8 + i * 6]
			b:blob(V3(0.2, 0.2, 0.2), 1, CFrame.new(p * 1.26), Color3.new(1, 1, 1))
		end
	end,
}

function Trinkets.load()
	local jobs: { [string]: () -> MeshPart? } = {}
	for name, make in makers do
		jobs[name] = function()
			local b = Mesh.new()
			make(b)
			b:shade({ low = 0.82, high = 1.08, under = 0.4, grain = 0.02, tint = C(40, 60, 120) })
			return b:build({
				smooth = if name == "mutation" then 0 else 48,
				material = Enum.Material.SmoothPlastic,
				reflectance = 0.05,
			})
		end
	end
	for k, v in Mesh.all(jobs) do
		T[k] = v
	end
	loaded = true
	for _, fn in waiting do
		fn()
	end
	table.clear(waiting)
end

local function whenReady(view: GuiObject, fn: () -> ())
	if loaded then
		fn()
	else
		table.insert(waiting, function()
			if view.Parent then
				fn()
			end
		end)
	end
end

export type Look = { spin: number?, zoom: number?, yaw: number?, pitch: number?, tint: Color3?, color: Color3? }

function Trinkets.show(parent: GuiObject, name: string, look: Look?)
	local o: Look = look or {}
	whenReady(parent, function()
		local t = T[name]
		if not t then
			return
		end
		local copy = t:Clone()
		if o.color then
			copy.Color = o.color
		end
		Stage.show(parent, copy, {
			yaw = o.yaw or 24,
			pitch = o.pitch or 14,
			spin = o.spin,
			zoom = o.zoom or 1.12,
			tint = o.tint,
		})
		copy:Destroy()
	end)
end

function Trinkets.gauntlet(parent: GuiObject, element: string, look: Look?)
	local o: Look = look or {}
	local hand, gem = Mages.template("hand1"), Mages.template("gem")
	if not hand or not gem then
		return
	end
	local m = Instance.new("Model")
	local h = hand:Clone()
	h.CFrame = CFrame.new()
	if o.color then
		h.Color = o.color
	end
	h.Parent = m
	local g = gem:Clone()
	g.Size *= 1.25
	g.Color = Art.element(element)
	g.CFrame = CFrame.new(0, 0.62, -0.14)
	g.Parent = m
	Stage.show(parent, m, {
		yaw = o.yaw or 28,
		pitch = o.pitch or 24,
		spin = o.spin,
		zoom = o.zoom or 1.1,
		tint = o.tint,
	})
	m:Destroy()
end

function Trinkets.boss(parent: GuiObject, color: Color3, dark: boolean?)
	local t = Mages.template("giantHead")
	if not t then
		return
	end
	local copy = t:Clone()
	copy.Color = color
	Stage.show(parent, copy, {
		yaw = 24,
		pitch = 6,
		zoom = 1.16,
		tint = if dark then C(70, 84, 118) else nil,
	})
	copy:Destroy()
end

function Trinkets.trailColor(name: string): Color3
	local c = (Config.Trails :: any)[name]
	return if c then Color3.fromRGB(c[1], c[2], c[3]) else Color3.new(1, 1, 1)
end

return Trinkets
