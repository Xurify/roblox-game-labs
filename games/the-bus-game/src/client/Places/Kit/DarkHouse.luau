--!strict
--!native
--[[ DarkHouse: the house at whose door nobody opened (docs/kyuti-story.md). It stands beside the stop of the kid in the rain, dark, on
every trip. Once Lana has hung her lamp on its door it is never dark again. Small, narrow, shutters closed, the garden gone wild. The
middle of its door is the origin, it looks along +Z like every place.
  DarkHouse.put(set, at)          as a part of a place
  DarkHouse.shape(b)              alone, to drive past (Stories/Things)
  DarkHouse.iron(b)  DarkHouse.flame(b)   what she hangs there. HOOK = where ]]
local Places = script.Parent.Parent
local Mesh = require(Places.Parent.Kit.Mesh)
local Craft = require(script.Parent.Craft)
local House = require(script.Parent.House)

local DarkHouse = {}
local v3, v2, cf, ang = Vector3.new, Vector2.new, CFrame.new, CFrame.Angles
local c = Color3.fromRGB
local vary, hash = Craft.vary, House.hash
type B = Mesh.Builder

DarkHouse.HOOK = v3(2.3, 6.1, 0.75)
local WALL, TRIM, ROOF, SHUT = c(122, 130, 150), c(186, 188, 196), c(74, 76, 98), c(88, 104, 126)
local WOOD = c(104, 86, 84)

function DarkHouse.shape(b: B)
	local wide, eave, top, deep = 5.2, 13, 21, 11
	-- boards, every one a little different
	for i = 0, 12 do
		b:box(v3(wide * 2, 1, 0.5), 0.08, cf(0, 0.6 + i, -0.25), vary(WALL, 0.9 + hash(i, 1) * 0.18))
	end
	for i = 0, 6 do
		local w = wide * (1 - i / 7.4)
		b:box(v3(w * 2, 1.06, 0.5), 0.08, cf(0, eave + 0.5 + i * 1.06, -0.25), vary(WALL, 0.9 + hash(i, 2) * 0.18))
	end
	for _, e in { -1, 1 } do
		b:box(v3(0.5, eave, deep), 0.1, cf(e * (wide - 0.25), eave / 2, -deep / 2), vary(WALL, 0.84))
		b:box(v3(0.6, eave, 0.6), 0.1, cf(e * wide, eave / 2, 0), TRIM)
		-- the roof hangs down a little, one row of shingles over the other
		local from, to = v3(e * (wide + 0.9), eave - 0.7, 0), v3(0, top, 0)
		for i = 0, 7 do
			local p = from:Lerp(to, (i + 0.5) / 8)
			local slope = math.atan2(to.Y - from.Y, math.abs(to.X - from.X))
			b:box(
				v3((to - from).Magnitude / 8 + 0.34, 0.34, deep + 1.6),
				0.1,
				cf(p.X, p.Y + 0.1, -deep / 2 + 0.3) * ang(0, 0, -e * slope) * ang(0, 0, e * 0.05),
				vary(ROOF, 0.86 + hash(i, 3 + e) * 0.3)
			)
		end
	end
	b:box(v3(wide * 2 - 0.4, top - 1, 0.4), 0.1, cf(0, (top - 6) / 2, -deep + 0.2), vary(WALL, 0.7))
	b:box(v3(0.9, 0.5, deep + 1.7), 0.16, cf(0, top + 0.1, -deep / 2 + 0.3), vary(ROOF, 0.8))
	b:box(v3(1.7, 5.4, 1.7), 0.14, cf(2.9, 19.4, -5.6), c(132, 112, 116))
	b:box(v3(2.1, 0.5, 2.1), 0.14, cf(2.9, 22, -5.6), c(108, 92, 100))
	-- shutters closed, one of them hangs from a single hinge. The attic window has none: it is dark behind it
	for i, w in { { -3.2, 9.4, 0 }, { 3.2, 9.4, 0.1 }, { -3.3, 3.9, 0 } } do
		b:box(v3(2.5, 3.3, 0.3), 0.08, cf(w[1], w[2], 0.06), TRIM)
		for _, e in { -1, 1 } do
			local tip = if e > 0 then w[3] else 0
			local at = cf(w[1] + e * 0.54, w[2] - tip * 2, 0.26) * ang(0, 0, -tip)
			b:box(v3(1.02, 2.9, 0.2), 0.05, at, vary(SHUT, 0.94 + i * 0.05))
			for k = -2, 2 do
				b:box(v3(0.78, 0.14, 0.1), 0.03, at * cf(0, k * 0.5, 0.12), vary(SHUT, 0.78))
			end
		end
	end
	b:lathe(
		{ v2(1.3, 0), v2(1.3, 0.34), v2(1, 0.36), v2(1, 0.12), v2(0, 0.1) },
		24,
		cf(0, 16, 0) * ang(math.pi / 2, 0, 0),
		{
			TRIM,
			TRIM,
			TRIM,
			c(38, 42, 62),
			c(38, 42, 62),
		}
	)
	b:box(v3(0.18, 2.1, 0.2), 0.05, cf(0, 16, 0.26), TRIM)
	b:box(v3(2.1, 0.18, 0.2), 0.05, cf(0, 16, 0.26), TRIM)
	-- the door: shut. A flap for letters, and three letters that nobody has taken in
	b:box(v3(4, 7.6, 0.4), 0.1, cf(0, 3.8, 0.06), TRIM)
	b:box(v3(3.2, 7, 0.3), 0.1, cf(0, 3.5, 0.28), c(96, 82, 112))
	for _, y in { 1.8, 5 } do
		b:box(v3(2.3, if y < 3 then 2.2 else 2.6, 0.16), 0.06, cf(0, y, 0.42), c(108, 94, 126))
	end
	b:box(v3(1.1, 0.34, 0.14), 0.04, cf(0, 3.3, 0.46), c(170, 146, 104))
	b:box(v3(0.7, 0.05, 0.5), 0.02, cf(0.05, 3.34, 0.66) * ang(0.2, 0.1, 0), c(240, 232, 214))
	b:blob(v3(0.36, 0.36, 0.36), 2, cf(1.2, 3.6, 0.58), c(170, 146, 104))
	b:box(v3(5, 0.5, 2.2), 0.1, cf(0, 0, 1), c(150, 146, 156))
	for i, q in { { -0.7, 0.3 }, { 0.5, -0.5 } } do
		b:box(v3(0.9, 0.05, 0.6), 0.02, cf(q[1], 0.28, 1.3) * ang(0, q[2], 0), vary(c(240, 232, 214), 0.94 + i * 0.03))
	end
	-- beside the door a hook without a lamp
	local h = DarkHouse.HOOK
	b:tube(
		Mesh.curve(
			{ v3(h.X, h.Y + 0.9, 0), v3(h.X, h.Y + 1.2, 0.4), v3(h.X, h.Y + 0.9, 0.78), v3(h.X, h.Y + 0.62, 0.72) },
			5
		),
		0.09,
		7,
		c(60, 60, 70)
	)
	-- the garden has grown over the path
	for i = 1, 26 do
		local x = (hash(i, 6) - 0.5) * 12
		local z = 0.7 + hash(i, 7) * 1.8
		if math.abs(x) > 2.6 then
			local tall = 1.1 + hash(i, 8) * 1.6
			local lean = (hash(i, 9) - 0.5) * 0.9
			b:tube(
				Mesh.curve({ v3(x, -0.3, z), v3(x + lean * 0.4, tall * 0.6, z), v3(x + lean, tall, z + 0.2) }, 3),
				function(t)
					return 0.13 * (1 - t) + 0.02
				end,
				5,
				c(112, 124, 84):Lerp(c(152, 142, 92), hash(i, 10))
			)
		end
	end
	-- a small bicycle bell of a house: the sign at the gate has fallen over
	b:box(v3(1.7, 1, 0.2), 0.06, cf(-4.4, 0.7, 2.3) * ang(-0.5, 0.3, 0.4), WOOD)
end

function DarkHouse.put(s: Craft.Set, at: CFrame)
	s:put("wood", DarkHouse.shape, at)
end
-- a storm lantern with a ribbon. The pivot is its ring
function DarkHouse.iron(b: B)
	b:tube(
		Mesh.curve({ v3(-0.42, -0.5, 0), v3(-0.3, -0.06, 0), v3(0, 0.06, 0), v3(0.3, -0.06, 0), v3(0.42, -0.5, 0) }, 4),
		0.05,
		6,
		c(206, 92, 74)
	)
	b:lathe({ v2(0, -0.34), v2(0.2, -0.38), v2(0.48, -0.62), v2(0.5, -0.7), v2(0.36, -0.72) }, 16, nil, c(206, 92, 74))
	b:lathe(
		{ v2(0.36, -1.62), v2(0.52, -1.66), v2(0.54, -1.84), v2(0.44, -1.92), v2(0, -1.94) },
		16,
		nil,
		c(206, 92, 74)
	)
	for i = 0, 3 do
		local a = i / 4 * 2 * math.pi + 0.4
		b:tube(
			{ v3(math.cos(a) * 0.4, -0.7, math.sin(a) * 0.4), v3(math.cos(a) * 0.44, -1.66, math.sin(a) * 0.44) },
			0.035,
			5,
			c(170, 76, 62)
		)
	end
	for _, e in { -1, 1 } do
		b:blob(v3(0.36, 0.22, 0.1), 2, cf(e * 0.2, 0.06, 0.1) * ang(0, 0, e * 0.4), c(240, 185, 74))
	end
end
function DarkHouse.flame(b: B)
	b:blob(v3(0.62, 0.82, 0.62), 3, cf(0, -1.18, 0), c(255, 214, 132))
end

return DarkHouse
