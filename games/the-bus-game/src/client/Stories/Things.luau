--!strict
--!native
--[[ Things of the small stories: what is handed over, what is left behind and stays in the bus, and the photographs at Lou's.
  Things.get(name) -> Model?     may wait until it is carved. Its foot (or the point it hangs from) is its pivot
  Things.photo(id, words) -> Model?     a photograph with its caption, 2 wide, its back at the pivot, looks along +Z ]]
local Craft = require(script.Parent.Parent.Places.Kit.Craft)
local Mesh = require(script.Parent.Parent.Kit.Mesh)

local Things = {}
local v3, v2, cf, ang = Vector3.new, Vector2.new, CFrame.new, CFrame.Angles
local c = Color3.fromRGB
local pi, sin, cos = math.pi, math.sin, math.cos
type B = Mesh.Builder

local CREAM, BRASS, INK = c(252, 240, 214), c(222, 172, 84), c(70, 62, 78)
local WOOL, WOOL2 = c(244, 196, 72), c(228, 172, 52)
local CORAL, TEAL, MINT, WOOD = c(220, 98, 78), c(62, 134, 132), c(168, 216, 160), c(178, 122, 78)
local CARD, GREEN = c(201, 155, 99), c(110, 188, 108)

-- a flat knitted band along a path, with ribs across
local function band(b: B, path: { Vector3 }, wide: Vector3, thick: number)
	local line = Mesh.curve(path, 5)
	for i = 1, #line - 1 do
		local a, z = line[i], line[i + 1]
		if (z - a).Magnitude > 1e-3 then
			local look = CFrame.fromMatrix((a + z) / 2, wide.Unit, (a - z).Unit:Cross(wide.Unit), (a - z).Unit)
			b:box(
				v3(wide.Magnitude, thick, (z - a).Magnitude * 1.16),
				thick * 0.42,
				look,
				if i % 4 < 2 then WOOL else WOOL2
			)
		end
	end
end
local function button(b: B, at: CFrame, r: number, col: Color3)
	b:lathe({ v2(0, 0), v2(r, 0), v2(r, 0.08), v2(r * 0.84, 0.12), v2(r * 0.76, 0.08), v2(0, 0.08) }, 18, at, col)
	for i = 0, 1 do
		b:blob(v3(0.07, 0.03, 0.07), 1, at * cf(0, 0.085, (i - 0.5) * 0.16), INK)
	end
end
local function lampLight(at: Vector3, color: Color3, range: number, power: number): (BasePart) -> ()
	return function(p: BasePart)
		local a = Instance.new("Attachment")
		a.Position = at
		a.Parent = p
		local l = Instance.new("PointLight")
		l.Color, l.Range, l.Brightness = color, range, power
		l.Parent = a
	end
end

type Piece = { key: string, make: (B) -> (), light: ((BasePart) -> ())? }
local MAKE: { [string]: { Piece } } = {
	-- a cloth tape, half rolled up, lies on the board
	tape = {
		{
			key = "soft",
			make = function(b)
				b:lathe(
					{ v2(0, 0), v2(0.32, 0), v2(0.34, 0.06), v2(0.34, 0.2), v2(0.3, 0.24), v2(0, 0.22) },
					22,
					nil,
					WOOL
				)
				b:lathe({ v2(0.12, 0.22), v2(0.13, 0.27), v2(0, 0.28) }, 12, nil, CORAL)
				b:box(v3(1, 0.03, 0.2), 0.012, cf(0.7, 0.03, 0.22), WOOL)
				for i = 0, 3 do
					b:box(
						v3(0.03, 0.012, if i % 2 == 0 then 0.14 else 0.08),
						0.004,
						cf(0.42 + i * 0.2, 0.048, 0.2),
						INK
					)
				end
				b:box(v3(0.07, 0.06, 0.24), 0.02, cf(1.2, 0.045, 0.22), BRASS)
			end,
		},
	},
	-- three big wooden buttons in a small tin tray
	buttons = {
		{
			key = "soft",
			make = function(b)
				b:lathe(
					{ v2(0, 0), v2(0.46, 0), v2(0.56, 0.14), v2(0.52, 0.15), v2(0.43, 0.05), v2(0, 0.05) },
					24,
					nil,
					TEAL
				)
				button(b, cf(-0.17, 0.05, 0.08), 0.21, WOOD)
				button(b, cf(0.2, 0.05, 0.12), 0.2, c(202, 148, 98))
				button(b, cf(0.03, 0.14, -0.13) * ang(0.22, 0.6, 0), 0.21, c(156, 102, 66))
			end,
		},
	},
	-- far too wide for an owl, still on its needles
	knitting = {
		{
			key = "soft",
			make = function(b)
				for i = 0, 3 do
					b:box(
						v3(1.7 - i * 0.06, 0.15, 0.85),
						0.07,
						cf((i % 2) * 0.05, 0.08 + i * 0.14, 0) * ang(0, (i % 2) * 0.06 - 0.03, 0),
						if i % 2 == 0 then WOOL else WOOL2
					)
				end
				for i = -1, 1, 2 do
					local at = cf(0, 0.68, i * 0.13) * ang(0, i * 0.16, 0)
					b:tube({ at * v3(-1, 0, 0), at * v3(1, 0, 0) }, 0.04, 7, WOOD)
					b:blob(Vector3.one * 0.15, 1, at * cf(i * 1, 0, 0), CORAL)
				end
				b:blob(v3(0.5, 0.46, 0.5), 2, cf(0.98, 0.23, 0.42), WOOL)
			end,
		},
	},
	-- finished: it lies over a board that is `T` thick and hangs down on both sides. The pivot is the upper edge
	scarf = {
		{
			key = "soft",
			make = function(b)
				local wide = v3(1.25, 0, 0)
				band(
					b,
					{ v3(0, -2.2, 0.44), v3(0, -0.5, 0.42), v3(0, 0.1, 0), v3(0, -0.5, -0.42), v3(0, -1.7, -0.44) },
					wide,
					0.1
				)
				for _, e in { { -2.2, 0.44 }, { -1.7, -0.44 } } do
					for i = -2, 2 do
						local at = v3(i * 0.26, e[1], e[2])
						b:tube({ at, at + v3(0, -0.34, 0) }, 0.045, 6, WOOL2)
					end
				end
			end,
		},
	},
	-- striped, shut, on its tip
	umbrella = {
		{
			key = "soft",
			make = function(b)
				b:tube({ v3(0, 0, 0), v3(0, 0.36, 0) }, 0.05, 8, BRASS)
				local shape =
					{ v2(0.05, 0.3), v2(0.16, 0.6), v2(0.25, 1.5), v2(0.3, 2.35), v2(0.2, 2.5), v2(0.05, 2.52) }
				b:lathe(shape, 24, nil, CREAM)
				b:paint(function(p: Vector3, col: Color3): Color3
					if p.Y < 0.34 then
						return col
					end
					return if math.floor((math.atan2(p.Z, p.X) / pi + 1) * 4 + 0.01) % 2 == 0 then CORAL else CREAM
				end)
				b:lathe({ v2(0.27, 1.62), v2(0.3, 1.66), v2(0.3, 1.76), v2(0.27, 1.8) }, 18, nil, TEAL)
				b:tube(
					Mesh.curve(
						{ v3(0, 2.5, 0), v3(0, 3.2, 0), v3(0.02, 3.46, 0), v3(0.2, 3.6, 0), v3(0.38, 3.44, 0) },
						5
					),
					0.08,
					9,
					WOOD
				)
			end,
		},
	},
	-- cut out of paper. It stands, with a loop of string on top. The pivot is the middle of its foot
	lantern = {
		{
			key = "soft",
			make = function(b)
				b:tube(
					Mesh.curve({ v3(-0.1, 1.12, 0), v3(-0.14, 1.34, 0), v3(0.14, 1.34, 0), v3(0.1, 1.12, 0) }, 5),
					0.025,
					5,
					CREAM
				)
				b:lathe({ v2(0.24, 0.98), v2(0.28, 1.02), v2(0.24, 1.11), v2(0, 1.14) }, 8, nil, CORAL)
				b:lathe({ v2(0, 0), v2(0.24, 0.02), v2(0.28, 0.1), v2(0.24, 0.14) }, 8, nil, CORAL)
				for i = 0, 7 do
					local a = i / 8 * 2 * pi
					local d = v3(cos(a), 0, sin(a))
					b:tube(
						Mesh.curve(
							{ d * 0.26 + v3(0, 1.02, 0), d * 0.46 + v3(0, 0.56, 0), d * 0.26 + v3(0, 0.1, 0) },
							4
						),
						0.03,
						5,
						CREAM
					)
				end
			end,
		},
		{
			key = "glow",
			make = function(b)
				b:blob(v3(0.62, 0.84, 0.62), 2, cf(0, 0.56, 0), c(255, 206, 128))
			end,
			light = lampLight(Vector3.zero, c(255, 206, 140), 9, 0.7),
		},
	},
	-- a cap of cardboard on a hook of its own. The pivot is on the wall, it looks along -Z into the bus
	cap = {
		{
			key = "soft",
			make = function(b)
				b:tube(Mesh.curve({ v3(0, 0, 0), v3(0, -0.06, -0.24), v3(0, 0.1, -0.34) }, 4), 0.05, 7, BRASS)
				b:lathe({ v2(0, 0), v2(0.15, 0), v2(0.13, 0.05), v2(0, 0.06) }, 12, ang(-pi / 2, 0, 0), BRASS)
				local at = cf(0, -0.3, -0.42) * ang(0.35, 0, 0)
				b:lathe(
					{ v2(0.42, -0.2), v2(0.44, 0.06), v2(0.56, 0.2), v2(0.5, 0.3), v2(0, 0.34) },
					22,
					at,
					{ CARD, CARD, CARD, c(214, 172, 116), c(214, 172, 116) }
				)
				b:lathe({ v2(0.45, -0.12), v2(0.47, -0.08), v2(0.47, 0.02), v2(0.45, 0.06) }, 22, at, TEAL)
				b:box(v3(0.7, 0.06, 0.34), 0.028, at * cf(0, -0.18, -0.48) * ang(-0.25, 0, 0), c(168, 122, 69))
				b:box(v3(0.26, 0.17, 0.05), 0.02, at * cf(0, 0, -0.48), WOOL)
			end,
		},
	},
	-- his spare one: tiny, on the board
	pencil = {
		{
			key = "soft",
			make = function(b)
				b:tube({ v3(-0.36, 0.07, 0), v3(0.3, 0.07, 0) }, 0.07, 6, WOOL)
				b:tube({ v3(0.3, 0.07, 0), v3(0.46, 0.07, 0) }, function(k)
					return 0.07 * (1 - k) + 0.012
				end, 6, CREAM)
				b:tube({ v3(-0.46, 0.07, 0), v3(-0.36, 0.07, 0) }, 0.074, 6, CORAL)
			end,
		},
	},
	-- for the fur coat pocket: brass, as long as an arm of Ira. The pivot is its middle, the glass looks along -Z
	torch = {
		{
			key = "metal",
			make = function(b)
				local at = ang(-pi / 2, 0, 0)
				b:lathe({
					v2(0, -0.62),
					v2(0.15, -0.6),
					v2(0.16, 0.2),
					v2(0.27, 0.42),
					v2(0.28, 0.6),
					v2(0.24, 0.6),
					v2(0.22, 0.52),
					v2(0, 0.5),
				}, 20, at, BRASS)
				b:lathe({ v2(0.165, -0.4), v2(0.18, -0.36), v2(0.18, -0.24), v2(0.165, -0.2) }, 20, at, CORAL)
				b:box(v3(0.1, 0.06, 0.2), 0.02, cf(0, 0.17, -0.02), CORAL)
			end,
		},
		{
			key = "glow",
			make = function(b)
				b:blob(v3(0.42, 0.42, 0.12), 2, cf(0, 0, -0.56), c(255, 230, 170))
			end,
		},
	},
	battery = {
		{
			key = "soft",
			make = function(b)
				b:lathe({ v2(0, 0), v2(0.2, 0), v2(0.22, 0.04), v2(0.22, 0.5) }, 18, nil, TEAL)
				b:lathe({ v2(0.22, 0.5), v2(0.22, 0.66), v2(0.19, 0.7), v2(0, 0.7) }, 18, nil, WOOL)
				b:lathe({ v2(0.08, 0.7), v2(0.08, 0.78), v2(0, 0.79) }, 12, nil, BRASS)
			end,
		},
	},
	-- a real card, with a round green face on it and the stamp of the bus office. Its middle is the pivot, it looks along -Z
	card = {
		{
			key = "soft",
			make = function(b)
				b:box(v3(1.5, 1.05, 0.08), 0.035, nil, MINT)
				b:box(v3(1.36, 0.91, 0.04), 0.015, cf(0, 0, -0.035), CREAM)
				b:box(v3(1.36, 0.2, 0.04), 0.015, cf(0, 0.355, -0.045), TEAL)
				b:box(v3(0.5, 0.56, 0.03), 0.012, cf(0.38, -0.08, -0.05), c(196, 222, 226))
				b:blob(v3(0.38, 0.4, 0.08), 2, cf(0.38, -0.1, -0.065), GREEN)
				for i = -1, 1, 2 do
					b:blob(v3(0.08, 0.1, 0.05), 1, cf(0.38 + i * 0.085, -0.07, -0.1), INK)
					b:blob(v3(0.028, 0.028, 0.02), 1, cf(0.365 + i * 0.085, -0.045, -0.125), CREAM)
				end
				for i = 0, 1 do
					b:box(v3(0.52, 0.05, 0.02), 0.008, cf(-0.32, 0.12 - i * 0.14, -0.06), c(150, 140, 130))
				end
				b:lathe(
					{ v2(0.17, 0), v2(0.17, 0.03), v2(0, 0.04) },
					18,
					cf(-0.4, -0.27, -0.055) * ang(-pi / 2, 0, 0),
					BRASS
				)
			end,
		},
	},
	-- the light of the bell tower: a stone foot in the water, a post, a small roof
	tower = {
		{
			key = "stone",
			make = function(b)
				b:lathe({ v2(3.4, -8), v2(2.8, 0), v2(2.2, 1.4), v2(0, 1.5) }, 12, nil, c(168, 160, 170))
			end,
		},
		{
			key = "soft",
			make = function(b)
				b:tube({ v3(0, 1, 0), v3(0, 13, 0) }, 0.42, 10, WOOD)
				b:lathe({ v2(0, 12.8), v2(1.5, 12.9), v2(1.5, 13.2), v2(0, 13.3) }, 12, nil, TEAL)
				b:lathe({ v2(1.9, 16), v2(1.7, 16.3), v2(0.3, 17.8), v2(0, 17.9) }, 12, nil, CORAL)
				for i = 0, 3 do
					local a = i / 4 * 2 * pi + 0.4
					b:tube({ v3(cos(a) * 1.3, 13, sin(a) * 1.3), v3(cos(a) * 1.3, 16.2, sin(a) * 1.3) }, 0.1, 6, BRASS)
				end
			end,
		},
		{
			key = "glow",
			make = function(b)
				b:blob(v3(2, 2.5, 2), 2, cf(0, 14.6, 0), c(255, 214, 130))
			end,
			light = lampLight(Vector3.zero, c(255, 214, 140), 40, 2),
		},
	},
}
-- the two levers of trip 20 hang from the ceiling. The pivot is the grip, `UP` studs of rod go up from there
Things.UP = 4.75
local function lever(knob: Color3, sign: (B) -> ()): { Piece }
	return {
		{
			key = "soft",
			make = function(b)
				b:tube({ v3(0, 0.2, 0), v3(0, Things.UP, 0) }, 0.11, 9, BRASS)
				b:lathe(
					{ v2(0, Things.UP - 0.16), v2(0.5, Things.UP - 0.12), v2(0.5, Things.UP), v2(0, Things.UP) },
					18,
					nil,
					INK
				)
				b:tube({ v3(-0.55, 0, 0), v3(0.55, 0, 0) }, 0.17, 10, knob)
				for i = -1, 1, 2 do
					b:blob(Vector3.one * 0.42, 2, cf(i * 0.58, 0, 0), knob)
				end
				-- a small plate on the rod says what it does
				b:box(v3(1.5, 1, 0.12), 0.05, cf(0, 1.15, 0.14), CREAM)
				sign(b)
			end,
		},
	}
end
-- a small yellow bus on a plate, `at` its middle, looks to +Z
local function bus(b: B, at: CFrame, k: number)
	b:box(v3(0.8, 0.4, 0.08) * k, 0.03 * k, at, WOOL)
	b:box(v3(0.8, 0.1, 0.1) * k, 0.02 * k, at * cf(0, -0.12 * k, 0), GREEN)
	for i = -1, 1 do
		b:box(v3(0.16, 0.13, 0.1) * k, 0.02 * k, at * cf(i * 0.23 * k, 0.06 * k, 0), c(120, 170, 190))
	end
end
MAKE.lever1 = lever(c(112, 172, 206), function(b)
	bus(b, cf(0, 1.1, 0.24), 0.9)
	for i = -1, 1, 2 do
		b:blob(v3(0.5, 0.2, 0.08), 2, cf(i * 0.44, 1.38, 0.24) * ang(0, 0, i * 0.5), MINT)
	end
end)
MAKE.lever2 = lever(GREEN, function(b)
	b:box(v3(1, 0.66, 0.06), 0.025, cf(0, 1.15, 0.22), TEAL)
	b:box(v3(0.9, 0.56, 0.06), 0.02, cf(0, 1.15, 0.235), c(255, 248, 230))
	b:blob(v3(0.34, 0.36, 0.08), 2, cf(-0.2, 1.13, 0.27), GREEN)
	b:lathe({ v2(0.12, 0), v2(0.12, 0.03), v2(0, 0.04) }, 14, cf(0.24, 1.12, 0.26) * ang(pi / 2, 0, 0), BRASS)
end)

-- ---------------------------------------------------------------- photographs: a white border, a simple scene, 2 x 1.5
local SCENE: { [string]: { any } } = {
	-- sky, ground, what stands there. Everything is raised a little out of the paper
	cap_run_07 = {
		c(150, 184, 190),
		c(196, 156, 106),
		function(b: B)
			b:blob(v3(0.56, 0.72, 0.12), 2, cf(-0.3, -0.14, 0.08), WOOL)
			b:blob(v3(0.42, 0.4, 0.14), 2, cf(-0.3, 0.26, 0.09), GREEN)
			b:box(v3(0.44, 0.12, 0.12), 0.04, cf(-0.3, 0.46, 0.1), CARD)
			b:blob(v3(0.36, 0.44, 0.12), 2, cf(0.42, -0.28, 0.08), c(250, 214, 96))
			b:box(v3(0.26, 0.18, 0.08), 0.02, cf(0.12, -0.08, 0.14) * ang(0, 0, 0.2), CREAM)
		end,
	},
	cap_run_08 = {
		c(104, 124, 150),
		c(84, 100, 124),
		function(b: B)
			b:blob(v3(0.44, 0.44, 0.12), 2, cf(0.1, -0.08, 0.08), c(246, 244, 248))
			for i = -1, 1, 2 do
				b:blob(v3(0.15, 0.24, 0.1), 1, cf(0.1 + i * 0.14, 0.17, 0.08) * ang(0, 0, -i * 0.3), c(246, 244, 248))
			end
			b:blob(v3(0.42, 0.3, 0.06), 2, cf(-0.5, 0.14, 0.07), c(255, 226, 150))
			b:tube({ v3(-0.06, -0.12, 0.13), v3(-0.3, 0.02, 0.13) }, 0.05, 7, BRASS)
			for i = -1, 1, 2 do
				b:blob(v3(0.1, 0.42, 0.08), 1, cf(0.66 + i * 0.08, -0.2, 0.07) * ang(0, 0, -i * 0.12), c(186, 150, 118))
			end
		end,
	},
	cap_run_09 = {
		c(136, 156, 176),
		c(108, 124, 110),
		function(b: B)
			b:blob(v3(0.44, 0.62, 0.12), 2, cf(0.4, -0.08, 0.08), c(166, 124, 92))
			b:box(v3(0.34, 0.12, 0.12), 0.05, cf(0.4, -0.02, 0.12), CORAL)
			b:box(v3(0.5, 0.5, 0.1), 0.05, cf(-0.64, -0.1, 0.07), WOOL)
			b:tube({ v3(-0.24, -0.46, 0.1), v3(-0.32, 0.16, 0.1) }, 0.07, 7, CORAL)
			for i = 0, 6 do
				local x = -0.8 + i * 0.27
				b:tube({ v3(x, 0.5, 0.06), v3(x - 0.07, 0.28 + sin(i * 2) * 0.08, 0.06) }, 0.015, 4, CREAM)
			end
		end,
	},
	cap_run_11 = {
		c(150, 190, 224),
		c(236, 240, 246),
		function(b: B)
			bus(b, cf(0.05, 0.08, 0.08) * ang(0, 0, 0.16), 1)
			for i = -1, 1, 2 do
				b:blob(v3(0.44, 0.17, 0.08), 2, cf(0.05 + i * 0.36, 0.36 + i * 0.06, 0.08) * ang(0, 0, i * 0.5), MINT)
			end
		end,
	},
	cap_run_12 = {
		c(244, 208, 150),
		c(150, 112, 84),
		function(b: B)
			for i = -1, 1 do
				b:blob(v3(0.42, 0.52, 0.12), 2, cf(i * 0.52, -0.12, 0.08), if i == 0 then MINT else GREEN)
				for k = -1, 1, 2 do
					b:blob(v3(0.07, 0.09, 0.06), 1, cf(i * 0.52 + k * 0.09, 0, 0.14), INK)
				end
				b:box(v3(0.26, 0.17, 0.06), 0.015, cf(i * 0.52, -0.3, 0.15), CREAM)
			end
		end,
	},
}

-- ----------------------------------------------------------------
local made: { [string]: { MeshPart } } = {}
local busy: { [string]: boolean } = {}
local function carve(name: string, pieces: { Piece }): { MeshPart }
	while busy[name] do
		task.wait()
	end
	local have = made[name]
	if have then
		return have
	end
	busy[name] = true
	local list = {}
	local ok, why = pcall(function()
		for i, q in pieces do
			local p = Craft.piece("Story_" .. name .. i, q.key, q.make)
			if p then
				if q.light then
					q.light(p)
				end
				table.insert(list, p)
			end
		end
	end)
	busy[name] = nil
	if not ok then
		warn("[Stories] " .. name .. ": " .. tostring(why))
	end
	if #list == #pieces then
		made[name] = list -- a shape can fail when the memory for meshes is full: then it is tried again next time
	end
	return list
end
local function assemble(name: string, list: { MeshPart }): Model?
	if #list == 0 then
		return nil
	end
	local m = Instance.new("Model")
	m.Name = name
	for _, t in list do
		local p = Mesh.place(t, CFrame.identity, m)
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
	end
	m.WorldPivot = CFrame.identity
	return m
end
function Things.get(name: string): Model?
	local pieces = MAKE[name]
	return if pieces then assemble(name, carve(name, pieces)) else nil
end
-- the pieces of one thing where it belongs, for the pictures outside Studio
function Things.build(name: string, at: CFrame, parent: Instance)
	for _, t in carve(name, MAKE[name] or {}) do
		Mesh.place(t, at, parent)
	end
end
function Things.photo(id: string, words: string): Model?
	local scene = SCENE[id]
	if not scene then
		return nil
	end
	local m = assemble(
		id,
		carve(id, {
			{
				key = "soft",
				make = function(b)
					b:box(v3(2, 1.86, 0.06), 0.02, cf(0, -0.12, 0), c(255, 250, 238))
					b:box(v3(1.8, 1.3, 0.04), 0.012, cf(0, 0.06, 0.03), scene[1])
					b:box(v3(1.8, 0.42, 0.04), 0.012, cf(0, -0.38, 0.045), scene[2])
					scene[3](b)
					b:blob(Vector3.one * 0.18, 1, cf(0, 0.78, 0.06), CORAL)
				end,
			},
		})
	)
	if m then
		local p = Instance.new("Part")
		p.Name = "Caption"
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
		p.Size, p.Transparency = v3(1.86, 0.32, 0.02), 1
		p.CFrame = cf(0, -0.86, 0.045)
		p.Parent = m
		local g = Instance.new("SurfaceGui")
		g.Face = Enum.NormalId.Back -- +Z
		g.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
		g.CanvasSize = Vector2.new(372, 64)
		g.LightInfluence = 1
		g.Parent = p
		local l = Instance.new("TextLabel")
		l.BackgroundTransparency = 1
		l.Size = UDim2.fromScale(1, 1)
		l.Text, l.TextScaled = words, true
		l.FontFace = Font.new("rbxasset://fonts/families/PatrickHand.json")
		l.TextColor3 = INK
		l.Parent = g
	end
	return m
end

return Things
