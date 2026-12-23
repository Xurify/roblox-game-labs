--!strict
--[[ Every thing, as a small figure: the same one lies in the dream, is in your hands, stands in your room and is on the row
of pictures. All of them are toys somebody made by hand: wool, felt, cloth, painted wood.
  Things.prepare(step?)            makes the shapes once (yields); before that, build gives an empty figure
  Things.life(model, id, t, k) -> CFrame     moves its parts; the answer is how the whole of it moves
  Things.build(id) -> Model        about 2 to 7 studs, its middle at the root, front towards -z
  Things.size[id]                  studs from the middle to the floor
]]
local Make = require(script.Parent.Make)
local Mesh = require(script.Parent.Parent.Kit.Mesh)

local Things = {}
Things.size = {} :: { [string]: number }

type B = Mesh.Builder
local rgb, V, V2, C, A = Color3.fromRGB, Vector3.new, Vector2.new, CFrame.new, CFrame.Angles
local pi, sin, cos = math.pi, math.sin, math.cos
local shape, sew = Make.shape, Make.sew

local CREAM, INK, THREAD = rgb(255, 243, 220), rgb(58, 46, 62), rgb(255, 214, 120)
local RED, GOLD = rgb(214, 74, 70), rgb(250, 200, 96)

-- { size to the floor, shapes, figure }
local all: { [string]: { any } } = {}

local function arc(r: number, from: number, to: number, n: number, cf: CFrame): { Vector3 }
	local out = {}
	for i = 0, n do
		local a = from + (to - from) * i / n
		table.insert(out, cf * V(cos(a) * r, sin(a) * r, 0))
	end
	return out
end
-- an eye that is shut, looking towards -z
local function asleep(b: B, at: CFrame, r: number, c: Color3, thick: number)
	b:tube(arc(r, pi * 1.12, pi * 1.88, 8, at), thick, 6, c)
	for i = 0, 2 do
		local a = pi * (1.25 + i * 0.25)
		b:tube(
			{ at * V(cos(a) * r, sin(a) * r, 0), at * V(cos(a) * r * 1.5, sin(a) * r * 1.5, -0.02) },
			thick * 0.8,
			5,
			c
		)
	end
end
local function starry(r1: number, r2: number): { Vector2 }
	local out = {}
	for i = 0, 9 do
		local a = pi / 2 + i * pi / 5
		local r = if i % 2 == 0 then r1 else r2
		table.insert(out, V2(cos(a) * r, sin(a) * r))
	end
	return out
end
local function lumps(n: number, high: number, wide: number, seed: number): (Vector3) -> number
	local dirs = {}
	for i = 0, n - 1 do
		local y = 1 - 2 * (i + 0.5) / n
		local r = math.sqrt(1 - y * y)
		local a = i * 2.39996 + seed
		table.insert(dirs, V(cos(a) * r, y, sin(a) * r))
	end
	return function(d)
		local best = 0
		for _, q in dirs do
			best = math.max(best, 1 - (d - q).Magnitude / wide)
		end
		return 1 + high * math.sqrt(best)
	end
end

all.sock = {
	1.1,
	function()
		shape("sock", "knit", function(b)
			local path = Mesh.curve({
				V(0.9, 0.35, 3.9),
				V(0.1, -0.1, 2.7),
				V(-0.55, -0.25, 1.3),
				V(0.2, -0.3, -0.1),
				V(0.75, -0.2, -1.3),
				V(0.2, -0.15, -2.4),
				V(-1.0, -0.3, -2.95),
				V(-2.0, -0.4, -2.8),
			}, 9)
			local cols = {}
			for i = 1, #path do
				local k = (i - 1) / (#path - 1)
				table.insert(
					cols,
					if k < 0.1
							or k > 0.9
							or (k > 0.68 and k < 0.77)
						then rgb(255, 206, 110)
						elseif math.floor(k * 21) % 2 == 0 then RED
						else CREAM
				)
			end
			b:tube(path, function(t)
				local heel = math.exp(-((t - 0.72) / 0.07) ^ 2) * 0.24
				local cuff = if t < 0.09 then 0.16 else 0
				local toe = math.clamp((1 - t) / 0.08, 0.35, 1)
				return (0.78 + heel + cuff + sin(t * 30) * 0.02) * toe ^ 0.6
			end, 16, cols)
			b:tube({ V(0.98, 0.4, 4.02), V(0.9, 0.35, 3.85) }, 0.72, 16, rgb(120, 40, 50))
			b:shade({ low = 0.72, high = 1.1, grain = 0.03 })
		end, 70, 1.5)
	end,
	function(m: Model)
		sew(m, "sock")
	end,
}
all.button = {
	1.7,
	function()
		shape("button", "paint", function(b)
			local teal, light = rgb(58, 158, 168), rgb(112, 206, 206)
			local flat = A(pi / 2, 0, 0)
			b:lathe({
				V2(0, -0.2),
				V2(1.3, -0.24),
				V2(1.62, -0.12),
				V2(1.72, 0.06),
				V2(1.66, 0.22),
				V2(1.46, 0.27),
				V2(1.28, 0.16),
				V2(1.1, 0.06),
				V2(0, 0.02),
			}, 40, flat, { teal, teal, teal, light, light, light, teal, teal, teal })
			b:lathe({
				V2(0, 0.24),
				V2(1.3, 0.24),
				V2(1.62, 0.12),
			}, 40, flat * A(pi, 0, 0), teal)
			for i = 0, 3 do
				local a = pi / 4 + i * pi / 2
				local at = C(cos(a) * 0.5, sin(a) * 0.5, 0)
				b:lathe({ V2(0, 0.045), V2(0.25, 0.045), V2(0.32, 0.03) }, 14, at * flat, rgb(22, 44, 62))
				b:lathe(
					{ V2(0, 0.045), V2(0.25, 0.045), V2(0.32, 0.03) },
					14,
					at * A(-pi / 2, 0, 0) * C(0, 0.2, 0),
					rgb(22, 44, 62)
				)
			end
			for _, z in { 0.1, -0.3 } do
				for _, s in { -1, 1 } do
					b:tube({
						V(-0.5, -0.5 * s, z * 0.6),
						V(-0.25, -0.25 * s, z * 1.3),
						V(0, 0, z * 1.5 + s * 0.03),
						V(0.25, 0.25 * s, z * 1.3),
						V(0.5, 0.5 * s, z * 0.6),
					}, 0.1, 7, THREAD)
				end
			end
		end, 45, 5)
	end,
	function(m: Model)
		sew(m, "button")
	end,
}
all.sheep = {
	1.5,
	function()
		shape("sheepwool", "felt", function(b)
			b:blob(V(2.9, 2.6, 3.7), 3, C(0, 0.35, 0.3), rgb(255, 248, 234), lumps(26, 0.2, 0.55, 0))
			b:blob(V(1.25, 0.8, 1), 2, C(0, 1.5, -1.45), rgb(255, 248, 234), lumps(9, 0.2, 0.9, 1))
			b:blob(V(0.8, 0.8, 0.8), 2, C(0, 0.8, 2.2), rgb(255, 248, 234), lumps(8, 0.2, 0.9, 2))
			b:shade({ low = 0.68, high = 1.04, grain = 0.02, tint = rgb(150, 130, 190) })
		end, 80, 2)
		shape("sheepface", "felt", function(b)
			local dark = rgb(92, 78, 96)
			b:blob(V(1.05, 1.3, 1.25), 3, C(0, 0.85, -1.75) * A(0.25, 0, 0), dark, function(d)
				return 1 - math.max(0, -d.Y) * 0.16
			end)
			for _, s in { -1, 1 } do
				b:blob(V(0.85, 0.26, 0.42), 2, C(s * 0.72, 0.98, -1.5) * A(0, s * 0.2, s * -0.5), dark)
				asleep(b, C(s * 0.27, 0.98, -2.32) * A(-0.1, s * -0.3, 0), 0.13, CREAM, 0.03)
				b:blob(V(0.26, 0.16, 0.1), 1, C(s * 0.36, 0.66, -2.24) * A(0, s * -0.4, 0), rgb(240, 150, 150))
				for _, z in { -0.75, 1.1 } do
					b:lathe(
						{ V2(0, -0.45), V2(0.2, -0.45), V2(0.23, -0.2), V2(0.17, 0), V2(0.15, 0.7) },
						10,
						C(s * 0.62, -1.02, z),
						dark
					)
				end
			end
			b:tube(arc(0.1, pi, 2 * pi, 6, C(-0.09, 0.62, -2.36)), 0.025, 5, CREAM)
			b:tube(arc(0.1, pi, 2 * pi, 6, C(0.09, 0.62, -2.36)), 0.025, 5, CREAM)
		end, 60, 2)
		shape("sheepbell", "paint", function(b)
			b:tube(arc(0.62, pi * 1.1, pi * 1.9, 12, C(0, 0.75, -1.2) * A(0.5, 0, 0)), 0.09, 7, RED)
			b:lathe(
				{ V2(0, 0.34), V2(0.12, 0.32), V2(0.18, 0.12), V2(0.28, 0), V2(0.2, -0.02), V2(0, 0) },
				14,
				C(0, -0.05, -1.6),
				GOLD
			)
		end)
	end,
	function(m: Model)
		sew(m, "sheepwool")
		sew(m, "sheepface")
		sew(m, "sheepbell")
	end,
}
all.sea = {
	1.4,
	function()
		shape("jarglass", nil, function(b)
			b:lathe({
				V2(0, -1.38),
				V2(1.05, -1.38),
				V2(1.25, -1.2),
				V2(1.28, 0.7),
				V2(1.1, 1.0),
				V2(0.92, 1.12),
				V2(0.95, 1.4),
			}, 32, nil, rgb(214, 240, 250))
		end, 60)
		shape("jarsea", "silk", function(b)
			local rings = {}
			for r = 0, 9 do
				local ring = {}
				for i = 1, 28 do
					local a = -i / 28 * 2 * pi
					local rad = if r <= 4 then 1.18 else 1.18 * (1 - (r - 4) / 5.02)
					local x, z = cos(a) * rad, sin(a) * rad
					local y = if r == 0 then -1.28 elseif r <= 4 then -1.28 + r / 4 * 1.2 else -0.08
					if r >= 4 then
						y += sin(x * 3.4 + z * 1.2) * 0.13 + sin(z * 5 - x) * 0.05
					end
					table.insert(ring, V(x, y, z))
				end
				table.insert(rings, ring)
			end
			b:loft(rings, {
				rgb(18, 62, 128),
				rgb(24, 84, 156),
				rgb(36, 116, 184),
				rgb(56, 150, 206),
				rgb(214, 250, 250),
				rgb(120, 214, 232),
				rgb(90, 196, 226),
				rgb(82, 190, 224),
				rgb(82, 190, 224),
				rgb(82, 190, 224),
			})
		end, 60, 2)
		shape("jarboat", "paint", function(b)
			local hull = {}
			for i = 0, 5 do
				local k = i / 5
				local w = sin((0.16 + k * 0.84) * pi) ^ 0.6 * 0.26
				table.insert(hull, Mesh.ring(C(0, 0.16 + (k - 0.5) ^ 2 * 0.3, 0.5 - k), w * 2, 0.3, 10, 2))
			end
			b:loft(hull, RED)
			b:tube({ V(0, 0.2, 0), V(0, 1.02, 0) }, 0.03, 6, rgb(140, 96, 66))
			local c = CREAM
			local sail = { V(0, 0.95, 0), V(0, 0.36, 0.42), V(0.1, 0.36, 0.03) }
			local ids = {}
			for i, p in sail do
				ids[i] = b:vert(p, c)
			end
			b:tri(ids[1], ids[2], ids[3])
			b:tri(ids[1], ids[3], ids[2])
			local jib =
				{ b:vert(V(0, 0.8, -0.04), GOLD), b:vert(V(0, 0.36, -0.42), GOLD), b:vert(V(0.06, 0.36, -0.06), GOLD) }
			b:tri(jib[1], jib[2], jib[3])
			b:tri(jib[1], jib[3], jib[2])
		end)
		shape("jarcork", "wood", function(b)
			b:lathe(
				{ V2(0, 1.12), V2(0.86, 1.12), V2(0.98, 1.72), V2(0.92, 1.8), V2(0, 1.8) },
				24,
				nil,
				rgb(214, 160, 108)
			)
			b:tube(arc(1.02, 0, 2 * pi, 26, C(0, 1.16, 0) * A(pi / 2, 0, 0)), 0.07, 6, CREAM)
			b:tube({ V(0.6, 1.16, -0.85), V(0.75, 0.9, -1.12), V(0.68, 0.55, -1.22) }, 0.05, 6, CREAM)
			b:box(V(0.62, 0.42, 0.05), 0.03, C(0.66, 0.34, -1.24) * A(0, -0.5, 0.12), CREAM)
		end, 50, 2)
	end,
	function(m: Model)
		sew(m, "jarsea")
		sew(m, "jarboat", C(0.1, -0.12, 0) * A(0.1, 0.6, 0.1))
		sew(m, "jarcork")
		local g = sew(m, "jarglass")
		if g then
			g.Material = Enum.Material.Glass
			g.Transparency = 0.74
			g.Reflectance = 0.06
			g.CastShadow = false
		end
		Make.light(m.PrimaryPart :: BasePart, rgb(110, 210, 255), 0.5, 7)
	end,
}
all.cloud = {
	1.6,
	function()
		shape("cloud", "felt", function(b)
			local w = rgb(252, 252, 255)
			for _, q in
				{
					{ 0, 0.1, 0, 3.1 },
					{ -1.5, -0.25, 0.1, 2.3 },
					{ 1.5, -0.2, 0, 2.5 },
					{ 0.75, 0.75, 0.25, 2.1 },
					{ -0.7, 0.7, -0.25, 1.9 },
					{ 2.6, -0.55, 0.1, 1.5 },
					{ -2.5, -0.55, 0, 1.4 },
					{ 0.4, -0.2, -0.9, 1.7 },
					{ -0.6, -0.3, 0.9, 1.6 },
				}
			do
				b:blob(
					V(q[4], q[4] * 0.86, q[4] * 0.94),
					2,
					C(q[1], q[2], q[3]) * A(q[1], q[4], 0),
					w,
					lumps(12, 0.12, 0.8, q[4])
				)
			end
			b:shade({ low = 0.7, high = 1.06, grain = 0.02, tint = rgb(140, 160, 230) })
			for _, s in { -1, 1 } do
				asleep(b, C(s * 0.36, -0.1, -1.76) * A(0, s * -0.18, 0), 0.15, rgb(92, 104, 160), 0.035)
				b:blob(V(0.34, 0.2, 0.12), 1, C(s * 0.62, -0.36, -1.68) * A(0, s * -0.35, 0), rgb(255, 178, 178))
			end
		end, 80, 3)
	end,
	function(m: Model)
		sew(m, "cloud")
	end,
}
all.teapot = {
	1.5,
	function()
		shape("teapot", "paint", function(b)
			local c, d, gold = rgb(116, 92, 188), rgb(82, 62, 150), GOLD
			b:lathe({
				V2(0, -1.42),
				V2(0.9, -1.42),
				V2(0.95, -1.26),
				V2(1.32, -0.9),
				V2(1.56, -0.3),
				V2(1.5, 0.3),
				V2(1.16, 0.76),
				V2(0.86, 0.95),
				V2(0.84, 1.03),
				V2(0.92, 1.06),
				V2(0.7, 1.26),
				V2(0.22, 1.42),
				V2(0.12, 1.5),
				V2(0.26, 1.64),
				V2(0.2, 1.84),
				V2(0, 1.9),
			}, 32, nil, { gold, gold, d, d, c, c, c, c, gold, gold, c, c, gold, gold, gold, gold })
			b:tube(
				Mesh.curve({ V(1.2, -0.65, 0), V(1.85, -0.35, 0), V(2.1, 0.35, 0), V(2.55, 0.85, 0) }, 6),
				function(t)
					return 0.44 - t * 0.24
				end,
				12,
				c
			)
			b:tube(arc(0.27, 0, 2 * pi, 12, C(2.56, 0.86, 0) * A(0, pi / 2, 0) * A(-0.75, 0, 0)), 0.06, 6, gold)
			b:tube(
				Mesh.curve(
					{ V(-1.2, 0.62, 0), V(-2.0, 0.85, 0), V(-2.35, 0.2, 0), V(-2.0, -0.45, 0), V(-1.35, -0.6, 0) },
					6
				),
				0.15,
				9,
				gold
			)
			-- painted stars, all round
			for i = 0, 9 do
				local a = i * 2.4
				local y = -0.75 + (i * 0.618 % 1) * 1.3
				local r = 1.59 - ((y + 0.15) * 0.85) ^ 2 * 0.42
				local at = C(0, y, 0) * A(0, a, 0) * C(0, 0, -r) * A((y + 0.2) * -0.55, 0, i)
				local s = 0.15 + (i % 3) * 0.05
				b:extrude(starry(s, s * 0.45), 0.05, 0.015, at, rgb(255, 232, 160))
			end
		end, 45, 5)
	end,
	function(m: Model)
		sew(m, "teapot")
	end,
}
all.moon = {
	2.2,
	function()
		shape("moon", "glow", function(b)
			local pits = {}
			for i = 1, 11 do
				local y = 1 - 2 * (i * 0.618 % 1)
				local r = math.sqrt(1 - y * y)
				table.insert(pits, { V(cos(i * 2.1) * r, y, sin(i * 2.1) * r), 0.16 + (i * 0.37 % 1) * 0.24 })
			end
			b:blob(V(3.7, 3.7, 3.7), 4, nil, rgb(255, 236, 190), function(d)
				local k = 1
				for _, p in pits do
					local q = (d - p[1]).Magnitude / p[2]
					if q < 1.25 then
						k += if q < 1 then -0.045 * (1 - q * q) else 0.02 * (1.25 - q) * 4
					end
				end
				return k
			end)
			b:paint(function(p, c)
				local r = p.Magnitude / 1.85
				return if r < 0.998 then c:Lerp(rgb(226, 178, 122), math.min(1, (0.998 - r) * 18)) else c
			end)
			-- it is sewn out of two halves
			Make.dashes(b, arc(1.87, 0, 2 * pi, 60, A(0.3, 0, 0.35)), rgb(226, 150, 80), 0.035, 0.26, 0.2)
		end, 80, 3)
		shape("moonstring", nil, function(b)
			b:tube(
				Mesh.curve({ V(0, -1.8, 0), V(0.12, -2.6, 0.05), V(-0.1, -3.4, 0), V(0.1, -4.2, 0.05) }, 5),
				0.05,
				6,
				RED
			)
			for _, s in { -1, 1 } do
				b:tube(arc(0.26, 0, 2 * pi, 10, C(s * 0.25, -1.95, 0) * A(0, 0, s * 0.4)), 0.05, 5, RED)
			end
		end)
	end,
	function(m: Model)
		local b = sew(m, "moon")
		sew(m, "moonstring")
		if b then
			b.CastShadow = false
			Make.light(b, rgb(255, 232, 186), 1.6, 26)
		end
	end,
}
all.door = {
	3.6,
	function()
		shape("doorframe", "wood", function(b)
			local c = rgb(255, 238, 208)
			b:box(V(0.6, 6.4, 0.9), 0.1, C(-1.95, -0.4, 0), c)
			b:box(V(0.6, 6.4, 0.9), 0.1, C(1.95, -0.4, 0), c)
			b:box(V(4.9, 0.4, 1.1), 0.1, C(0, -3.45, 0), c)
			-- a round top
			local rings = {}
			for i = 0, 14 do
				local a = pi * i / 14
				local at = C(cos(a) * 1.95, 2.75 + sin(a) * 0.95, 0) * A(0, 0, a)
				local ring = {}
				for _, q in { { -0.3, -0.45 }, { 0.3, -0.45 }, { 0.3, 0.45 }, { -0.3, 0.45 } } do
					table.insert(ring, at * V(q[1], 0, q[2]))
				end
				table.insert(rings, 1, ring)
			end
			b:loft(rings, c)
			b:extrude(starry(0.42, 0.2), 0.2, 0.05, C(0, 3.72, -0.42), GOLD)
			b:shade({ low = 0.75, high = 1.05 })
		end, 40, 3)
		shape("doorleaf", "wood", function(b)
			local c, d = rgb(70, 150, 178), rgb(48, 116, 148)
			b:box(V(3.3, 6.1, 0.24), 0.05, C(1.65, 0, 0), c)
			for _, q in
				{ { 0.9, 1.5, 1.05, 2.3 }, { 2.4, 1.5, 1.05, 2.3 }, { 0.9, -1.5, 1.05, 2.3 }, { 2.4, -1.5, 1.05, 2.3 } }
			do
				b:box(V(q[3] + 0.2, q[4] + 0.2, 0.3), 0.06, C(q[1], q[2], 0), d)
				b:box(V(q[3], q[4], 0.38), 0.12, C(q[1], q[2], 0), c)
			end
			b:lathe(
				{ V2(0, 0), V2(0.12, 0.02), V2(0.09, 0.2), V2(0.22, 0.32), V2(0.2, 0.5), V2(0, 0.56) },
				14,
				C(3.02, 0, -0.1) * A(-pi / 2, 0, 0),
				GOLD
			)
		end, 30, 3)
		shape("doornight", nil, function(b)
			local n = 12
			for y = 0, n do
				for x = 0, 6 do
					local px, py = (x / 6 - 0.5) * 3.4, -3.25 + y / n * 6.8
					if py > 2.75 then
						px *= math.sqrt(math.max(0, 1 - ((py - 2.75) / 0.95) ^ 2))
					end
					local k = y / n
					b:vert(
						V(px, py, 0.1),
						rgb(255, 170, 130)
							:Lerp(rgb(120, 80, 190), math.min(1, k * 2.2))
							:Lerp(rgb(24, 26, 96), math.max(0, k * 1.6 - 0.6))
					)
				end
			end
			for y = 0, n - 1 do
				for x = 0, 5 do
					local a = y * 7 + x + 1
					b:quad(a, a + 7, a + 8, a + 1)
					b:quad(a, a + 1, a + 8, a + 7)
				end
			end
		end)
		shape("doorstars", nil, function(b)
			for i = 0, 13 do
				local s = 0.06 + (i % 4) * 0.035
				b:extrude(
					starry(s, s * 0.45),
					0.04,
					0.01,
					C(sin(i * 2.7) * 1.4, 0.2 + cos(i * 1.9) * 2.7, 0.02) * A(0, 0, i),
					rgb(255, 244, 200)
				)
			end
		end)
	end,
	function(m: Model)
		sew(m, "doorframe")
		sew(m, "doorleaf", C(-1.65, -0.2, -0.45) * A(0, 0.95, 0))
		for _, k in { "doornight", "doorstars" } do
			local p = sew(m, k)
			if p then
				p.Material = Enum.Material.Neon
				p.CastShadow = false
			end
		end
	end,
}
all.whale = {
	1.2,
	function()
		shape("whale", "felt", function(b)
			local blue, dark, belly = rgb(104, 150, 214), rgb(74, 112, 184), rgb(255, 244, 226)
			-- nose at -z, the tail bends up a little
			local rings, cols = {}, {}
			for i = 0, 22 do
				local k = i / 22
				local z = -2.0 + k * 4.4
				local w = if k < 0.42 then math.sqrt(1 - ((0.42 - k) / 0.42) ^ 2.4) else (1 - (k - 0.42) / 0.62) ^ 1.05
				w = math.max(w, 0.05)
				local at = C(0, (k ^ 3) * 0.85, z) * A(k * 0.35, 0, 0)
				local ring = {}
				for j = 1, 20 do
					local a = j / 20 * 2 * pi
					local x, y = cos(a) * 1.28 * w, sin(a) * 1.08 * w
					if y < 0 then
						y *= 0.86
					end
					table.insert(ring, at * V(x, y, 0))
				end
				table.insert(rings, 1, ring)
				table.insert(cols, 1, blue)
			end
			b:loft(rings, cols)
			b:paint(function(p, c)
				if p.Z < 1.2 and p.Y < -0.22 + (p.Z + 1.6) * 0.03 then
					return belly:Lerp(rgb(226, 200, 200), if (math.abs(p.X) * 4.5) % 1 < 0.3 then 0.5 else 0)
				end
				return c:Lerp(dark, math.clamp(p.Y * 0.7, 0, 0.8))
			end)
			for _, s in { -1, 1 } do
				b:blob(V(1.75, 0.24, 0.95), 2, C(s * 0.68, 1.05, 2.75) * A(-0.25, s * -0.6, s * 0.12), dark)
				b:blob(V(1.35, 0.22, 0.75), 2, C(s * 1.45, -0.5, -0.3) * A(0, s * 0.55, s * -0.5), blue)
				asleep(b, C(s * 1.12, 0.0, -1.0) * A(0, s * -1.15, 0), 0.2, INK, 0.045)
				b:blob(V(0.4, 0.24, 0.14), 1, C(s * 1.02, -0.26, -1.32) * A(0, s * -1.0, 0), rgb(255, 160, 160))
			end
			b:shade({ low = 0.8, high = 1.06, grain = 0.02, tint = rgb(70, 60, 130) })
			-- mended once
			b:box(V(0.7, 0.06, 0.66), 0.02, C(0.42, 0.93, -0.35) * A(0.05, 0.4, -0.42), rgb(255, 206, 110))
			Make.dashes(b, {
				C(0.42, 0.98, -0.35) * A(0.05, 0.4, -0.42) * V(-0.28, 0, -0.26),
				C(0.42, 0.98, -0.35) * A(0.05, 0.4, -0.42) * V(0.28, 0, -0.26),
				C(0.42, 0.98, -0.35) * A(0.05, 0.4, -0.42) * V(0.28, 0, 0.26),
				C(0.42, 0.98, -0.35) * A(0.05, 0.4, -0.42) * V(-0.28, 0, 0.26),
				C(0.42, 0.98, -0.35) * A(0.05, 0.4, -0.42) * V(-0.28, 0, -0.26),
			}, RED, 0.03, 0.1, 0.08)
		end, 75, 2.5)
	end,
	function(m: Model)
		sew(m, "whale")
	end,
}
all.train = {
	1.1,
	function()
		shape("train", "paint", function(b)
			local red, blue, dark = rgb(216, 72, 66), rgb(74, 134, 172), rgb(70, 60, 76)
			local fwd = A(-pi / 2, 0, 0)
			b:lathe(
				{ V2(0, 0), V2(0.62, 0), V2(0.7, 0.1), V2(0.7, 1.7), V2(0.62, 1.84), V2(0.3, 1.92), V2(0, 1.92) },
				20,
				C(0, 0.14, -0.35) * fwd,
				{ red, red, red, red, GOLD, GOLD, GOLD }
			)
			b:lathe({ V2(0.73, 0), V2(0.75, 0.05), V2(0.73, 0.1) }, 20, C(0, 0.14, -1.2) * fwd, GOLD)
			b:box(V(1.5, 0.22, 3.3), 0.07, C(0, -0.42, -0.75), dark)
			b:box(V(1.44, 1.7, 1.15), 0.08, C(0, 0.55, 0.25), red)
			b:box(V(0.5, 0.52, 1.2), 0.04, C(0.5, 0.86, 0.25), rgb(255, 226, 150))
			b:box(V(0.5, 0.52, 1.2), 0.04, C(-0.5, 0.86, 0.25), rgb(255, 226, 150))
			b:box(V(1.5, 0.52, 0.42), 0.04, C(0, 0.86, 0.25), rgb(255, 226, 150))
			b:box(V(1.8, 0.18, 1.55), 0.08, C(0, 1.48, 0.25), GOLD)
			b:lathe(
				{ V2(0.2, 0), V2(0.18, 0.5), V2(0.36, 0.8), V2(0.36, 0.92), V2(0, 0.92) },
				14,
				C(0, 0.75, -1.7),
				{ dark, dark, GOLD, GOLD, dark }
			)
			b:lathe({ V2(0.24, 0), V2(0.24, 0.12), V2(0.12, 0.26), V2(0, 0.28) }, 12, C(0, 0.8, -0.95), GOLD)
			b:extrude(
				{ V2(0.8, 0), V2(0, 0.45), V2(-0.8, 0), V2(-0.7, -0.3), V2(0.7, -0.3) },
				0.22,
				0.05,
				C(0, -0.62, -2.42) * A(-0.5, 0, 0),
				GOLD
			)
			-- the wagon with three blocks
			b:box(V(1.4, 0.2, 1.8), 0.06, C(0, -0.42, 2), dark)
			for _, s in { -1, 1 } do
				b:box(V(0.14, 0.66, 1.8), 0.04, C(s * 0.66, -0.02, 2), blue)
				b:box(V(1.4, 0.66, 0.14), 0.04, C(0, -0.02, 2 + s * 0.84), blue)
			end
			b:box(V(0.62, 0.62, 0.62), 0.07, C(-0.26, 0.28, 1.72) * A(0, 0.3, 0), GOLD)
			b:box(V(0.62, 0.62, 0.62), 0.07, C(0.24, 0.28, 2.3) * A(0, -0.2, 0), rgb(116, 178, 120))
			b:box(V(0.56, 0.56, 0.56), 0.07, C(0, 0.82, 2) * A(0, 0.7, 0), CREAM)
			b:tube({ V(0, -0.42, 0.8), V(0, -0.5, 0.98), V(0, -0.42, 1.2) }, 0.06, 6, dark)
			for _, z in { -2, -1.05, 0.3, 1.45, 2.55 } do
				local r = if z == 0.3 then 0.5 else 0.38
				for _, s in { -1, 1 } do
					local at = C(s * 0.74, -1.08 + r, z) * A(0, 0, s * -pi / 2)
					b:lathe({
						V2(0, -0.1),
						V2(r, -0.1),
						V2(r, 0.06),
						V2(r * 0.8, 0.1),
						V2(r * 0.72, 0.05),
						V2(0.12, 0.05),
						V2(0.1, 0.14),
						V2(0, 0.14),
					}, 18, at, { GOLD, GOLD, GOLD, GOLD, CREAM, CREAM, red, red })
				end
			end
		end, 35, 5)
		shape("trainlamp", nil, function(b)
			b:blob(V(0.44, 0.44, 0.3), 2, C(0, 0.3, -2.3), rgb(255, 236, 170))
		end)
	end,
	function(m: Model)
		sew(m, "train")
		local p = sew(m, "trainlamp")
		if p then
			p.Material = Enum.Material.Neon
		end
	end,
}
all.sun = {
	2.6,
	function()
		shape("sun", "glow", function(b)
			b:blob(V(4.1, 4.1, 3.9), 3, C(0, -0.4, 0), rgb(255, 178, 66))
			for i = 0, 13 do
				local a = i / 14 * 2 * pi
				local long = if i % 2 == 0 then 1.15 else 0.75
				b:lathe(
					{ V2(0, 0), V2(0.36, 0), V2(0.3, long * 0.5), V2(0.08, long), V2(0, long) },
					9,
					C(0, -0.4, 0) * A(0, 0, -a) * C(0, 1.85, 0),
					rgb(255, 206, 104)
				)
			end
			for _, s in { -1, 1 } do
				b:blob(V(0.7, 0.45, 0.2), 2, C(s * 1.1, -0.75, -1.62) * A(0, s * -0.55, 0), rgb(255, 118, 74))
				asleep(b, C(s * 0.66, -0.12, -1.88) * A(0, s * -0.32, 0), 0.32, rgb(150, 66, 26), 0.07)
			end
			b:tube(arc(0.34, pi * 1.15, pi * 1.85, 8, C(0, -0.66, -1.98)), 0.06, 6, rgb(150, 66, 26))
		end, 60, 3)
		shape("suncap", "knit", function(b)
			local p, q = rgb(140, 104, 204), rgb(196, 168, 236)
			local path = Mesh.curve(
				{ V(0, 0.75, 0), V(0.05, 1.5, 0.05), V(0.4, 2.5, 0.15), V(1.3, 3.0, 0.2), V(2.2, 2.4, 0.25) },
				6
			)
			local cols = {}
			for i = 1, #path do
				table.insert(cols, if i % 4 < 2 then p else q)
			end
			b:tube(path, function(t)
				return 1.72 * (1 - t) ^ 0.85 + 0.12
			end, 20, cols)
			b:tube(arc(1.72, 0, 2 * pi, 28, C(0, 0.82, 0) * A(pi / 2, 0, 0)), 0.28, 9, CREAM)
			b:blob(V(0.85, 0.85, 0.85), 2, C(2.32, 2.1, 0.25), CREAM, lumps(14, 0.16, 0.7, 3))
		end, 70, 1.6)
	end,
	function(m: Model)
		local b = sew(m, "sun")
		sew(m, "suncap")
		if b then
			b.CastShadow = false
			Make.light(b, rgb(255, 190, 110), 1.8, 30)
		end
	end,
}
all.tree = {
	3.4,
	function()
		shape("tree", "felt", function(b)
			local leaf = rgb(108, 180, 126)
			for _, q in
				{
					{ 0, -1.6, 0, 3.7 },
					{ 1.35, -0.9, 0.4, 2.5 },
					{ -1.3, -1.0, -0.4, 2.6 },
					{ 0.3, -1.1, -1.3, 2.3 },
					{ -0.3, -1.2, 1.3, 2.3 },
					{ 0.5, -2.7, 0.3, 1.7 },
				}
			do
				b:blob(
					V(q[4], q[4] * 0.8, q[4]),
					2,
					C(q[1], q[2], q[3]) * A(q[1], q[3], 0),
					leaf:Lerp(rgb(70, 146, 124), (q[1] + 1.3) / 3),
					lumps(14, 0.16, 0.7, q[4])
				)
			end
			b:shade({ low = 0.62, high = 1.1, grain = 0.04, tint = rgb(40, 80, 120) })
			for i = 0, 7 do
				local a = i * 2.4
				b:blob(V(0.42, 0.42, 0.42), 1, C(cos(a) * 1.75, -1.4 + sin(i * 1.7) * 0.7, sin(a) * 1.75), RED)
			end
		end, 80, 2.5)
		shape("treewood", "wood", function(b)
			local bark = rgb(176, 122, 88)
			b:tube(Mesh.curve({ V(0, -0.8, 0), V(0.12, 0.6, 0.05), V(-0.08, 1.8, 0), V(0, 2.7, 0) }, 6), function(t)
				return 0.36 + t * 0.12
			end, 12, bark)
			for i = 0, 6 do
				local a = i / 7 * 2 * pi
				local x, z = cos(a), sin(a)
				b:tube(
					Mesh.curve({
						V(x * 0.1, 2.4, z * 0.1),
						V(x * 0.7, 2.95, z * 0.7),
						V(x * 1.15, 3.1 + (i % 3) * 0.25, z * 1.15),
						V(x * 1.4, 3.7 + (i % 2) * 0.35, z * 1.5),
					}, 4),
					function(t)
						return 0.24 * (1 - t) + 0.04
					end,
					7,
					bark
				)
			end
			b:shade({ low = 0.8, high = 1.05 })
		end, 60, 2)
	end,
	function(m: Model)
		sew(m, "tree")
		sew(m, "treewood")
	end,
}
local BOW = {
	rgb(232, 84, 84),
	rgb(248, 156, 78),
	rgb(255, 220, 104),
	rgb(116, 202, 128),
	rgb(88, 156, 232),
	rgb(164, 116, 216),
}
all.rainbow = {
	1.5,
	function()
		shape("rainbow", "knit", function(b)
			-- a runner, rolled up; the end lies on the ground
			local line = {}
			for i = 0, 74 do
				local k = i / 74
				if k < 0.16 then
					table.insert(line, V2(0, 0) + V2(-3.1 + k / 0.16 * 3.1, -1.42 + sin(k / 0.16 * pi) * 0.05))
				else
					local q = (k - 0.16) / 0.84
					local a = -pi / 2 + q * 3.1 * 2 * pi
					local r = 1.42 * (1 - q * 0.82)
					table.insert(line, V2(cos(a) * r, sin(a) * r))
				end
			end
			for n, c in BOW do
				local x0 = -2.4 + (n - 1) * 0.8
				local rings = {}
				for i, p in line do
					local d = line[math.min(i + 1, #line)] - line[math.max(i - 1, 1)]
					local side = V2(-d.Y, d.X).Unit * 0.075
					table.insert(rings, {
						V(x0, p.Y + side.Y, p.X + side.X),
						V(x0 + 0.8, p.Y + side.Y, p.X + side.X),
						V(x0 + 0.8, p.Y - side.Y, p.X - side.X),
						V(x0, p.Y - side.Y, p.X - side.X),
					})
				end
				b:loft(rings, c)
			end
			for _, x in { -2.42, 2.42 } do
				for z = 0, 4 do
					b:tube({ V(x, -1.42, -3.0 + z * 0.6), V(x * 1.07, -1.45, -3.0 + z * 0.6) }, 0.05, 5, CREAM)
				end
			end
			b:shade({ low = 0.8, high = 1.1, grain = 0.02 })
		end, 40, 1.4)
		shape("ribbon", nil, function(b)
			for _, s in { -1, 1 } do
				b:tube(arc(0.45, 0, 2 * pi, 14, C(s * 0.42, 1.62, 0) * A(0, 0, s * 0.5)), 0.08, 6, GOLD)
			end
			b:tube(arc(1.52, 0, 2 * pi, 34, A(0, pi / 2, 0)), 0.09, 7, GOLD)
		end)
	end,
	function(m: Model)
		sew(m, "rainbow")
		sew(m, "ribbon")
	end,
}
all.clock = {
	3.6,
	function()
		shape("clockcase", "wood", function(b)
			local w, l = rgb(196, 122, 84), rgb(222, 150, 104)
			b:box(V(2.9, 0.6, 2), 0.1, C(0, -3.3, 0), w)
			b:box(V(2.5, 1.3, 1.7), 0.08, C(0, -2.5, 0), l)
			b:box(V(1.8, 3.6, 1.4), 0.08, C(0, -0.3, 0), w)
			b:box(V(2.5, 2.2, 1.7), 0.1, C(0, 2.1, 0), l)
			local top = {}
			for i = 0, 12 do
				local a = pi * i / 12
				table.insert(top, V2(cos(a) * 1.45, sin(a) * 0.75))
			end
			b:extrude(top, 1.95, 0.1, C(0, 3.2, 0), w)
			b:lathe({ V2(0, 0), V2(0.14, 0.05), V2(0.22, 0.28), V2(0, 0.5) }, 12, C(0, 3.88, 0), GOLD)
			b:lathe(
				{ V2(0, 0), V2(1.0, 0), V2(1.04, 0.08), V2(0.92, 0.12), V2(0, 0.08) },
				32,
				C(0, 2.1, -0.84) * A(-pi / 2, 0, 0),
				{ GOLD, GOLD, GOLD, CREAM, CREAM }
			)
			for i = 0, 11 do
				local a = i / 12 * 2 * pi
				b:box(
					V(0.07, if i % 3 == 0 then 0.24 else 0.13, 0.04),
					0.01,
					C(sin(a) * 0.76, 2.1 + cos(a) * 0.76, -0.95) * A(0, 0, -a),
					INK
				)
			end
			b:box(V(1.2, 2.7, 0.1), 0.03, C(0, -0.3, -0.68), rgb(66, 40, 48))
			b:shade({ low = 0.8, high = 1.05 })
		end, 35, 3)
		shape("pendulum", "paint", function(b)
			b:tube({ V(0, 0, 0), V(0, -2.1, 0) }, 0.045, 6, GOLD)
			b:lathe(
				{ V2(0, 0), V2(0.42, 0), V2(0.46, 0.06), V2(0.2, 0.13), V2(0, 0.14) },
				20,
				C(0, -2.2, 0) * A(-pi / 2, 0, 0),
				GOLD
			)
		end)
		shape("clockhand", nil, function(b)
			b:extrude({ V2(0.05, 0), V2(0.1, 0.45), V2(0, 0.72), V2(-0.1, 0.45), V2(-0.05, 0) }, 0.05, 0.01, nil, INK)
		end)
	end,
	function(m: Model)
		sew(m, "clockcase")
		sew(m, "pendulum", C(0, 0.95, -0.78))
		local h = sew(m, "clockhand", C(0, 2.1, -0.98))
		if h then
			h.Name = "Hand"
		end
		sew(m, "clockhand", C(0, 2.1, -0.96) * A(0, 0, 2) * C(0, 0, 0), V(1, 0.7, 1))
	end,
}
all.light = {
	1.1,
	function()
		shape("nightcap", "glow", function(b)
			b:lathe(
				{ V2(0, 0.02), V2(0.8, 0.02), V2(1.24, 0.1), V2(1.26, 0.32), V2(1.0, 0.8), V2(0.5, 1.14), V2(0, 1.22) },
				28,
				nil,
				{
					rgb(255, 214, 160),
					rgb(255, 214, 160),
					rgb(255, 150, 90),
					rgb(255, 126, 78),
					rgb(255, 120, 78),
					rgb(255, 120, 78),
					rgb(255, 120, 78),
				}
			)
			for i = 0, 7 do
				local a, y = i * 2.4, 0.35 + (i * 0.38 % 0.7)
				local r = 1.28 * math.sqrt(math.max(0.05, 1 - (y / 1.26) ^ 2.2))
				b:blob(V(0.4, 0.3, 0.4), 1, C(cos(a) * r * 0.95, y, sin(a) * r * 0.95), rgb(255, 244, 214))
			end
		end, 70, 2)
		shape("nightstem", "felt", function(b)
			b:lathe(
				{ V2(0, -1.08), V2(0.72, -1.08), V2(0.76, -0.9), V2(0.5, -0.5), V2(0.44, 0.04), V2(0, 0.04) },
				20,
				nil,
				CREAM
			)
			for _, s in { -1, 1 } do
				asleep(b, C(s * 0.18, -0.5, -0.52) * A(-0.2, s * -0.3, 0), 0.09, INK, 0.025)
			end
		end, 60, 2)
	end,
	function(m: Model)
		sew(m, "nightstem")
		local b = sew(m, "nightcap")
		if b then
			b.CastShadow = false
			Make.light(b, rgb(255, 170, 110), 1.2, 14)
		end
	end,
}
for id, b in all do
	Things.size[id] = b[1]
end

function Things.prepare(step: (() -> ())?)
	for _, b in all do
		b[2]()
		if step then
			step()
		end
	end
end

function Things.build(id: string): Model
	local m = Make.figure(id)
	all[id][3](m)
	return m
end

local STILL = CFrame.new()

-- each of them is alive: parts that swing, nod or rock, and the way the whole thing moves. `k` 1 in your hands, 0.5 at rest
local swings: { [string]: { [string]: (number) -> CFrame } } = {
	sheep = {
		sheepface = function(t)
			return C(0, sin(t * 2.6) * 0.05, 0) * A(sin(t * 1.3) * 0.12, sin(t * 0.7) * 0.22, 0)
		end,
		sheepbell = function(t)
			return A(sin(t * 5) * 0.1, 0, sin(t * 4.1) * 0.1)
		end,
	},
	sea = {
		jarsea = function(t)
			return A(sin(t * 1.7) * 0.07, 0, cos(t * 1.3) * 0.07)
		end,
		jarboat = function(t)
			return C(0, sin(t * 1.9) * 0.06, 0) * A(sin(t * 1.7 + 0.6) * 0.17, sin(t * 0.4) * 0.5, cos(t * 1.3) * 0.2)
		end,
	},
	door = {
		doorleaf = function(t)
			return A(0, sin(t * 0.8) * 0.16, 0)
		end,
	},
	clock = {
		pendulum = function(t)
			return A(0, 0, sin(t * pi) * 0.22)
		end,
	},
	sun = {
		suncap = function(t)
			return A(sin(t * 1.4) * 0.05, 0, sin(t * 1.1) * 0.06)
		end,
	},
	moon = {
		moonstring = function(t)
			return A(sin(t * 1.6) * 0.16, 0, cos(t * 1.2) * 0.16)
		end,
	},
	tree = {
		tree = function(t)
			return A(sin(t * 1.1) * 0.03, 0, cos(t * 0.9) * 0.03)
		end,
	},
}
local bodies: { [string]: (number) -> CFrame } = {
	sock = function(t) -- creeps like a caterpillar
		return A(0, sin(t * 2.4) * 0.12, sin(t * 4.8) * 0.06)
	end,
	sheep = function(t)
		return C(0, math.abs(sin(t * 3)) * 0.1, 0) * A(sin(t * 3) * 0.05, 0, 0)
	end,
	whale = function(t)
		return C(0, sin(t * 1.6) * 0.14, 0) * A(sin(t * 1.6 + 1) * 0.12, sin(t * 2.3) * 0.13, sin(t * 0.9) * 0.06)
	end,
	cloud = function(t)
		return C(0, sin(t * 1.1) * 0.12, 0) * A(0, 0, sin(t * 0.8) * 0.05)
	end,
	teapot = function(t) -- the lid rattles, it wants to pour
		return A(0, 0, sin(t * 1.4) * 0.09 + (if t % 4 < 0.5 then sin(t * 44) * 0.03 else 0))
	end,
	train = function(t)
		return C(0, math.abs(sin(t * 9)) * 0.035, 0) * A(0, sin(t * 1.2) * 0.07, 0)
	end,
	sun = function(t)
		return A(sin(t * 1.2) * 0.05, 0, sin(t * 0.8) * 0.07)
	end,
}
local calm = function(t: number): CFrame
	return A(sin(t * 1.1) * 0.035, 0, sin(t * 1.4) * 0.045)
end
type Joint = { weld: Weld, base: CFrame, fn: (number) -> CFrame }
local joints: { [Model]: { Joint } } = setmetatable({}, { __mode = "k" }) :: any
function Things.life(m: Model, id: string, t: number, k: number): CFrame
	local list = swings[id]
	if list then
		local mine = joints[m]
		if not mine then
			mine = {}
			for _, w in m:GetDescendants() do
				local p = if w:IsA("Weld") then w.Part1 else nil
				local fn = p and list[p.Name]
				if fn then
					table.insert(mine, { weld = w :: Weld, base = (w :: Weld).C0, fn = fn })
				end
			end
			joints[m] = mine
		end
		for _, j in mine do
			-- its place in the mesh is its middle; it turns about the middle of the whole thing
			j.weld.C0 = STILL:Lerp(j.fn(t), k) * j.base
		end
	end
	return STILL:Lerp((bodies[id] or calm)(t), k)
end

return Things
