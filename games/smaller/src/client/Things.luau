--!strict
-- The things that can be brought to the town, the tools, and what else can be held. Every model stands on its origin.
-- Sizes are studs beside a person of 50; Model:ScaleTo makes them smaller together with whoever holds them.
local Look = require(script.Parent.Look)

local Things = {}
local M = Enum.Material
local rgb, v3, cf, ang = Color3.fromRGB, Vector3.new, CFrame.new, CFrame.Angles

type Piece = { any } -- shape, size, place, colour, material?, clear?, light?
local GOLD, WARM, DARK = rgb(222, 172, 84), rgb(255, 206, 122), rgb(84, 56, 42)
local pieces: { [string]: { Piece } } = {
	lamp = {
		{ "tube", v3(6, 1, 6), cf(0, 0.5, 0), GOLD, M.Metal },
		{ "tube", v3(1, 9, 1), cf(0, 5, 0), GOLD, M.Metal },
		{ "tube", v3(8, 5, 8), cf(0, 11.5, 0), rgb(255, 224, 160), M.Neon, 0.1, WARM },
		{ "tube", v3(8.6, 0.5, 8.6), cf(0, 9, 0), rgb(196, 80, 66), M.Fabric },
		{ "tube", v3(8.6, 0.5, 8.6), cf(0, 14, 0), rgb(196, 80, 66), M.Fabric },
	},
	cake = {
		{ "tube", v3(12, 0.6, 12), cf(0, 0.3, 0), rgb(236, 236, 240), M.SmoothPlastic },
		{ "tube", v3(10, 3.4, 10), cf(0, 2.3, 0), rgb(150, 92, 60), M.Sand },
		{ "tube", v3(10.3, 1.2, 10.3), cf(0, 4.4, 0), rgb(255, 214, 220), M.SmoothPlastic },
		{ "tube", v3(7, 3, 7), cf(0, 6.4, 0), rgb(150, 92, 60), M.Sand },
		{ "tube", v3(7.3, 1.2, 7.3), cf(0, 8.4, 0), rgb(255, 244, 236), M.SmoothPlastic },
		{ "ball", v3(2, 2, 2), cf(0, 10, 0), rgb(206, 40, 52), M.SmoothPlastic },
		{ "ball", v3(1.4, 1.4, 1.4), cf(4, 5.6, 0), rgb(206, 40, 52) },
		{ "ball", v3(1.4, 1.4, 1.4), cf(-4, 5.6, 1), rgb(206, 40, 52) },
		{ "ball", v3(1.4, 1.4, 1.4), cf(0, 5.6, 4.2), rgb(206, 40, 52) },
		{ "ball", v3(1.4, 1.4, 1.4), cf(1, 5.6, -4.2), rgb(206, 40, 52) },
	},
	globe = {
		{ "tube", v3(9, 2.4, 9), cf(0, 1.2, 0), rgb(120, 70, 48), M.Wood },
		{ "ball", v3(11, 11, 11), cf(0, 7.4, 0), rgb(196, 226, 250), M.Glass, 0.6, rgb(180, 214, 255) },
		{ "egg", v3(9, 3, 9), cf(0, 3.6, 0), rgb(244, 248, 255), M.Sand },
		{ "wedge", v3(3, 4.4, 2.4), cf(1, 6.4, 0) * ang(0, 0.5, 0), rgb(150, 164, 188), M.Slate },
		{ "wedge", v3(2.4, 5.8, 2.6), cf(-1, 7, 0.6) * ang(0, 3.4, 0), rgb(176, 188, 210), M.Slate },
		{ "ball", v3(1.8, 1.8, 1.8), cf(-1, 9.6, 0), rgb(255, 255, 255) },
	},
	music = {
		{ "box", v3(11, 5, 8), cf(0, 2.5, 0), rgb(148, 58, 66), M.Wood },
		{ "box", v3(11.4, 0.7, 8.4), cf(0, 5.2, 0), GOLD, M.Metal },
		{ "box", v3(11, 7, 0.8), cf(0, 8.6, 4) * ang(0.25, 0, 0), rgb(148, 58, 66), M.Wood },
		{ "tube", v3(1, 3, 1), cf(0, 7, 0), rgb(255, 230, 230) },
		{ "egg", v3(3.4, 1.2, 3.4), cf(0, 7.4, 0), rgb(255, 196, 210) },
		{ "ball", v3(1.5, 1.5, 1.5), cf(0, 9.2, 0), rgb(250, 214, 190) },
		{ "tube", v3(0.7, 2, 0.7), cf(6.2, 2.6, 0) * ang(0, 0, math.pi / 2), GOLD, M.Metal },
	},
	teacup = {
		{ "tube", v3(12, 0.7, 12), cf(0, 0.35, 0), rgb(240, 240, 250), M.SmoothPlastic },
		{ "tube", v3(5, 1, 5), cf(0, 1.2, 0), rgb(240, 240, 250) },
		{ "tube", v3(9, 6, 9), cf(0, 4.6, 0), rgb(120, 170, 210), M.SmoothPlastic },
		{ "tube", v3(8, 0.3, 8), cf(0, 7.55, 0), rgb(150, 210, 230), M.Glass, 0.2 },
		{ "tube", v3(9.4, 0.6, 9.4), cf(0, 7.2, 0), rgb(250, 250, 255) },
		{ "box", v3(3, 0.9, 0.9), cf(5.4, 6, 0), rgb(120, 170, 210) },
		{ "box", v3(0.9, 3, 0.9), cf(6.8, 4.8, 0), rgb(120, 170, 210) },
		{ "box", v3(3, 0.9, 0.9), cf(5.4, 3.4, 0), rgb(120, 170, 210) },
	},
	candle = {
		{ "tube", v3(8, 0.8, 8), cf(0, 0.4, 0), GOLD, M.Metal },
		{ "tube", v3(3.4, 10, 3.4), cf(0, 5.6, 0), rgb(250, 238, 214), M.SmoothPlastic },
		{ "egg", v3(1.4, 3, 1.4), cf(0, 12.4, 0), rgb(255, 190, 90), M.Neon, 0, rgb(255, 180, 90) },
	},
	clock = {
		{ "box", v3(9, 14, 6), cf(0, 7, 0), rgb(120, 74, 48), M.Wood },
		{ "wedge", v3(6, 4, 4.6), cf(-2.3, 16, 0) * ang(0, math.pi / 2, 0), rgb(150, 60, 52), M.Wood },
		{ "wedge", v3(6, 4, 4.6), cf(2.3, 16, 0) * ang(0, -math.pi / 2, 0), rgb(150, 60, 52), M.Wood },
		{
			"tube",
			v3(6.6, 0.6, 6.6),
			cf(0, 9.4, -3) * ang(math.pi / 2, 0, 0),
			rgb(252, 240, 210),
			M.SmoothPlastic,
			0,
			WARM,
		},
		{ "box", v3(0.5, 2.6, 0.4), cf(0, 10.4, -3.4), DARK },
		{ "box", v3(2, 0.5, 0.4), cf(0.8, 9.4, -3.4), DARK },
		{ "ball", v3(2, 2, 2), cf(0, 3, -3), GOLD, M.Metal },
	},
	boat = {
		{ "egg", v3(12, 5, 6), cf(0, 2.5, 0), rgb(196, 66, 56), M.Wood },
		{ "box", v3(9, 0.7, 4), cf(0, 4.2, 0), rgb(206, 160, 106), M.Wood },
		{ "tube", v3(0.6, 11, 0.6), cf(0, 9, 0), rgb(140, 96, 62), M.Wood },
		{ "wedge", v3(0.4, 8, 4.4), cf(2.4, 10, 0) * ang(0, -math.pi / 2, 0), rgb(248, 244, 232), M.Fabric },
		{ "wedge", v3(0.4, 6, 3), cf(-1.8, 9, 0) * ang(0, math.pi / 2, 0), rgb(120, 168, 200), M.Fabric },
	},
	plant = {
		{ "tube", v3(7, 5, 7), cf(0, 2.5, 0), rgb(196, 104, 66), M.Slate },
		{ "tube", v3(8, 1, 8), cf(0, 5, 0), rgb(206, 116, 76), M.Slate },
		{ "egg", v3(2, 9, 4), cf(0, 10, 0), rgb(76, 146, 80), M.SmoothPlastic },
		{ "egg", v3(2, 8, 3.6), cf(2.4, 9, 0) * ang(0, 0, -0.6), rgb(92, 164, 92) },
		{ "egg", v3(2, 8, 3.6), cf(-2.4, 9, 0) * ang(0, 0, 0.6), rgb(66, 132, 74) },
		{ "ball", v3(2.6, 2.6, 2.6), cf(0, 15, 0), rgb(248, 206, 90) },
	},
	drum = {
		{ "tube", v3(11, 7, 11), cf(0, 3.5, 0), rgb(56, 104, 168), M.SmoothPlastic },
		{ "tube", v3(11.6, 1, 11.6), cf(0, 0.6, 0), GOLD, M.Metal },
		{ "tube", v3(11.6, 1, 11.6), cf(0, 6.8, 0), GOLD, M.Metal },
		{ "tube", v3(10.6, 0.4, 10.6), cf(0, 7.4, 0), rgb(248, 238, 216) },
		{ "tube", v3(0.8, 11, 0.8), cf(1, 8.6, 0) * ang(0, 0, 1.2), rgb(196, 142, 92), M.Wood },
		{ "tube", v3(0.8, 11, 0.8), cf(-1, 8.6, 1) * ang(0, 0.6, -1.2), rgb(196, 142, 92), M.Wood },
	},
	-- tools
	ruler = {
		{ "box", v3(3.4, 0.4, 22), cf(0, 0.2, 0), rgb(232, 190, 108), M.Wood },
		{ "box", v3(0.5, 0.44, 22), cf(1.4, 0.2, 0), rgb(150, 100, 50), M.Wood },
	},
	wagon = {
		{ "box", v3(3.8, 0.6, 7.6), cf(0, 1.3, 0), rgb(222, 164, 82), M.Wood },
		{ "box", v3(3.8, 1.6, 0.5), cf(0, 2.2, 3.7), rgb(196, 74, 62), M.Wood },
		{ "box", v3(3.8, 1.6, 0.5), cf(0, 2.2, -3.7), rgb(196, 74, 62), M.Wood },
		{ "tube", v3(1.4, 0.5, 1.4), cf(1.9, 0.7, 2.4) * ang(0, 0, math.pi / 2), DARK, M.Wood },
		{ "tube", v3(1.4, 0.5, 1.4), cf(-1.9, 0.7, 2.4) * ang(0, 0, math.pi / 2), DARK, M.Wood },
		{ "tube", v3(1.4, 0.5, 1.4), cf(1.9, 0.7, -2.4) * ang(0, 0, math.pi / 2), DARK, M.Wood },
		{ "tube", v3(1.4, 0.5, 1.4), cf(-1.9, 0.7, -2.4) * ang(0, 0, math.pi / 2), DARK, M.Wood },
	},
	biscuit = {
		{ "tube", v3(7, 1.1, 7), cf(0, 0.55, 0), rgb(214, 156, 88), M.Sand },
		{ "ball", v3(1, 1, 1), cf(1.6, 1, 1), rgb(92, 56, 40) },
		{ "ball", v3(1, 1, 1), cf(-1.8, 1, 0.4), rgb(92, 56, 40) },
		{ "ball", v3(1, 1, 1), cf(0.2, 1, -1.8), rgb(92, 56, 40) },
	},
	cup = {
		{ "tube", v3(3.6, 3.4, 3.6), cf(0, 1.7, 0), rgb(236, 224, 250), M.SmoothPlastic },
		{ "tube", v3(3, 0.2, 3), cf(0, 3.35, 0), rgb(190, 120, 240), M.Neon, 0, rgb(200, 140, 255) },
		{ "box", v3(1.4, 1.6, 0.5), cf(2.2, 1.8, 0), rgb(236, 224, 250) },
	},
	bulb = {
		{ "ball", v3(1.1, 1.1, 1.1), cf(0, 0.55, 0), rgb(255, 214, 120), M.Neon, 0, rgb(255, 200, 110) },
		{ "tube", v3(0.6, 0.5, 0.6), cf(0, 1.2, 0), GOLD, M.Metal },
	},
}
Things.tall = {
	lamp = 14,
	cake = 11,
	globe = 13,
	music = 12,
	teacup = 8,
	candle = 14,
	clock = 18,
	boat = 14.5,
	plant = 16,
	drum = 12,
} :: { [string]: number }

function Things.make(what: string, parent: Instance?): Model
	local m = Look.model(nil, what)
	local root = Look.part(m, "box", v3(0.2, 0.2, 0.2), cf(), Color3.new(), nil, 1)
	root.Name = "Root"
	m.PrimaryPart = root
	for _, p in pieces[what] or {} do
		local q = Look.part(m, p[1], p[2], p[3], p[4], p[5], p[6])
		if p[7] then
			Look.light(q, p[7], 1.1, if what == "bulb" then 9 else 26).Name = "Glow"
		end
	end
	root.PivotOffset = CFrame.new()
	m.Parent = parent
	return m
end

-- keeps a model at a scale without asking the engine for every tiny change
local scales: { [Model]: number } = setmetatable({}, { __mode = "k" }) :: any
function Things.scale(m: Model, s: number)
	local was = scales[m] or 1
	if math.abs(s / was - 1) > 0.006 then
		scales[m] = s
		m:ScaleTo(s)
		for _, d in m:GetDescendants() do
			if d:IsA("PointLight") and d.Name == "Glow" then
				d.Range = math.clamp(26 * s, 7, 30)
			end
		end
	end
end

return Things
