--!strict
--!native
--[[ Office: Marge's lit glass box, five steps up in the front right corner of the hall. She sees every bus, and everybody who
leaves drives past her window. Town map with a lamp for every bus, switchboard, the lamp cord, and the pigeon that she
pretends to mind.
  Office.carve(s)      Office.pigeon() -> body, head      Office.MARGE = where she stands, Office.CORD, Office.TAP ]]
local Places = script.Parent.Parent
local Client = Places.Parent
local Mesh = require(Client.Kit.Mesh)
local Craft = require(Places.Kit.Craft)
local House = require(Places.Kit.House)
local Pane = require(Places.Kit.Pane)
local Hall = require(script.Parent.Hall)

local Office = {}
local v3, v2, cf, ang = Vector3.new, Vector2.new, CFrame.new, CFrame.Angles
local pi, sin, cos = math.pi, math.sin, math.cos
local c = Color3.fromRGB
local vary, hash = Craft.vary, House.hash
type Set = Craft.Set
type B = Craft.B

local F = -1.5
local X0, X1, Z0, Z1 = 31.4, 41.2, -54.3, -43.4
local Y, SILL, HEAD, TOP = F + 3.75, F + 6.7, F + 11.9, F + 12.9 -- floor, window from, to, roof
Office.FLOOR = Y
Office.BOX = { x0 = X0, x1 = X1, z0 = Z0, z1 = Z1 }
Office.MARGE = CFrame.lookAt(v3(34, Y, -46.2), v3(20, Y, -36)) -- behind the corner window, looks at the bus
Office.CORD = v3(32.3, HEAD - 0.4, -44.4)
Office.TAP = v3(X0, Y + 4.2, -47)
Office.CENTRE = v3(36.4, Y + 6.4, -48.6)
-- the steps: where you walk up
Office.STEPS = { x0 = 37, x1 = 40.8, z0 = -39.6, z1 = Z1, low = F, high = Y }

local K = Hall.COLOURS

-- a place on the town map: x -3.4 to 3.4, y -2.1 to 2.1. The lamps of the buses stand on its streets
Office.MAP = CFrame.fromMatrix(v3(X1 - 0.35, Y + 5, -49.4), Vector3.zAxis, Vector3.yAxis, -Vector3.xAxis)
Office.STOPS =
	{ v2(-2.7, -1.2), v2(-1.5, 0.4), v2(-0.4, -0.6), v2(0.5, 0.9), v2(1.5, -0.2), v2(2.6, 1.1), v2(2.2, -1.3) }

function Office.carve(s: Set)
	local w, d = X1 - X0, Z1 - Z0
	local mx, mz = (X0 + X1) / 2, (Z0 + Z1) / 2
	s:put("wood", function(b)
		-- the foot: teal boards on a stone sill, the floor inside
		b:box(v3(w, 0.4, d), 0.05, cf(mx, Y - 0.2, mz), c(176, 124, 86))
		b:box(v3(0.4, Y - F, d), 0.05, cf(X0 + 0.2, (Y + F) / 2, mz), vary(K.teal, 0.7))
		b:box(v3(w, Y - F, 0.4), 0.05, cf(mx, (Y + F) / 2, Z1 - 0.2), vary(K.teal, 0.7))
		for i = 0, 9 do
			b:box(
				v3(0.2, SILL - F, d / 10 - 0.05),
				0.05,
				cf(X0 - 0.02, (SILL + F) / 2, Z0 + (i + 0.5) * d / 10),
				vary(K.teal, 0.9 + hash(i, 1) * 0.2)
			)
		end
		for i = 0, 8 do
			-- the door is where the steps arrive
			local x = X0 + (i + 0.5) * w / 9
			if x < 37 then
				b:box(
					v3(w / 9 - 0.05, SILL - F, 0.2),
					0.05,
					cf(x, (SILL + F) / 2, Z1 + 0.02),
					vary(K.teal, 0.9 + hash(i, 2) * 0.2)
				)
			end
		end
		-- the door stands open, leaning on the wall outside
		b:box(v3(3.6, 7.8, 0.3), 0.08, cf(X1 - 0.2, Y + 3.9, Z1 + 1.9) * ang(0, pi / 2, 0), K.coral)
		b:box(v3(2.4, 3, 0.34), 0.06, cf(X1 - 0.2, Y + 5.6, Z1 + 1.9) * ang(0, pi / 2, 0), K.cream)
		-- the roof: a slab with a moulding, a rail, and on it things that never found a place
		b:box(v3(w + 1.7, 0.5, d + 1.4), 0.12, cf(mx - 0.3, TOP + 0.9, mz + 0.4), K.cream)
		b:box(v3(w + 1, 0.9, d + 0.9), 0.1, cf(mx - 0.2, TOP + 0.3, mz + 0.2), vary(K.coral, 0.94))
		b:box(v3(w - 0.6, 0.12, d - 0.4), 0.03, cf(mx, HEAD + 0.5, mz), K.pine)
		-- five steps
		for i = 0, 4 do
			local y = F + (i + 1) * 0.75
			local z = Office.STEPS.z0 - 0.38 - i * 0.76
			b:box(v3(3.8, 0.2, 0.95), 0.06, cf(38.9, y - 0.1, z), vary(K.pine, 0.92 + hash(i, 3) * 0.16))
			b:box(v3(3.6, 0.6, 0.12), 0.03, cf(38.9, y - 0.45, z + 0.36), if i % 2 == 0 then K.coral else K.cream)
		end
		for _, x in { 36.9, 40.9 } do
			b:box(v3(0.5, 5.4, 0.5), 0.12, cf(x, F + 2.7, Office.STEPS.z0 + 0.1), K.cream)
			b:blob(Vector3.one * 0.9, 2, cf(x, F + 5.7, Office.STEPS.z0 + 0.1), K.brass)
			b:tube({ v3(x, F + 4.7, Office.STEPS.z0), v3(x, Y + 4.2, Z1) }, 0.16, 6, K.brass)
		end
		-- desk along both windows, a cabinet in the corner, a board for the map
		b:box(v3(2, 0.3, d - 1), 0.08, cf(X0 + 1.4, Y + 2.7, mz - 0.2), c(150, 96, 70))
		b:box(v3(0.3, 2.6, 1.6), 0.05, cf(X0 + 1.4, Y + 1.3, Z0 + 0.8), c(130, 84, 62))
		b:box(v3(7.6, 5, 0.3), 0.1, Office.MAP * cf(0, 0, 0.02), K.rib)
	end)
	s:put("plain", function(b)
		local WHITE = c(226, 214, 200)
		-- sills, posts, bars of the windows
		b:box(v3(0.9, 0.34, d + 0.5), 0.08, cf(X0, SILL, mz), WHITE)
		b:box(v3(37 - X0 + 0.3, 0.34, 0.9), 0.08, cf((X0 + 37) / 2, SILL, Z1), WHITE)
		for _, z in { Z0 + 0.3, Z0 + d / 3, Z0 + d * 2 / 3, Z1 } do
			b:box(v3(0.34, TOP - SILL, 0.34), 0.08, cf(X0, (SILL + TOP) / 2, z), WHITE)
		end
		for _, x in { 34.2, 37, X1 } do
			b:box(v3(0.36, TOP - F, 0.36), 0.08, cf(x, (F + TOP) / 2, Z1), WHITE)
		end
		b:box(v3(0.2, 0.2, d), 0.04, cf(X0, HEAD - 1.3, mz), WHITE)
		b:box(v3(37 - X0, 0.2, 0.2), 0.04, cf((X0 + 37) / 2, HEAD - 1.3, Z1), WHITE)
		for i = 1, 8 do
			b:box(v3(0.16, 1.3, 0.16), 0.04, cf(X0, HEAD - 0.65, Z0 + i * d / 9), WHITE)
		end
	end)
	s:put("glass", function(b)
		b:box(v3(0.06, HEAD - SILL, d), 0.01, cf(X0, (HEAD + SILL) / 2, mz), c(250, 232, 200))
		b:box(v3(37 - X0, HEAD - SILL, 0.06), 0.01, cf((X0 + 37) / 2, (HEAD + SILL) / 2, Z1), c(250, 232, 200))
	end)
	-- wallpaper with stripes on the two walls of the hall
	s:put("plain", function(b)
		for i = 0, 10 do
			local col = if i % 2 == 0 then c(222, 170, 116) else c(208, 150, 102)
			b:box(
				v3(0.1, HEAD + 0.5 - Y, d / 11),
				0.01,
				cf(X1 - 0.1, (HEAD + 0.5 + Y) / 2, Z0 + (i + 0.5) * d / 11),
				col
			)
			b:box(
				v3(w / 11, HEAD + 0.5 - Y, 0.1),
				0.01,
				cf(X0 + (i + 0.5) * w / 11, (HEAD + 0.5 + Y) / 2, Z0 - 0.02),
				col
			)
		end
	end, nil, { low = 0.9, high = 1.02, under = 0, grain = 0.03 })
	-- the map of the town
	s:put("soft", function(b)
		local at = Office.MAP * cf(0, 0, 0.2)
		b:box(v3(7, 4.4, 0.06), 0.02, at, c(236, 214, 164))
		local function flat(x: number, y: number, rx: number, ry: number, col: Color3, i: number)
			Pane.oval(b, x, y, rx, ry, at * cf(0, 0, 0.04 + i * 0.012), col, 0, 18)
		end
		flat(-2.1, 1.1, 1.2, 0.8, c(166, 176, 110), 1)
		flat(1.6, 1.2, 1.5, 0.7, c(150, 166, 102), 1)
		flat(2.3, -1.4, 1, 0.6, c(166, 176, 110), 2)
		flat(-1, -1.4, 1.2, 0.5, c(176, 180, 116), 2)
		-- the river
		b:tube(
			Mesh.curve({
				at * v3(-3.4, -0.3, 0.08),
				at * v3(-1.8, -0.5, 0.08),
				at * v3(-0.4, 0.3, 0.08),
				at * v3(0.6, -1, 0.08),
				at * v3(1.6, -1.1, 0.08),
				at * v3(2.2, -2.1, 0.08),
			}, 6),
			0.13,
			5,
			c(110, 160, 176)
		)
		-- the route: from lamp to lamp
		local path = {}
		for i, p in Office.STOPS do
			path[i] = at * v3(p.X, p.Y, 0.1)
		end
		b:tube(Mesh.curve(path, 5), 0.05, 4, K.coral)
		for i = 0, 11 do
			local x, y = -3 + hash(i, 31) * 6, -1.8 + hash(i, 32) * 3.6
			b:box(v3(0.26, 0.24, 0.1), 0.02, at * cf(x, y, 0.08), K.cream)
			b:extrude({ v2(-0.2, 0), v2(0.2, 0), v2(0, 0.2) }, 0.1, 0.02, at * cf(x, y + 0.12, 0.08), K.coral)
		end
		-- a curtain that she never draws, a cushion on her stool
		for i = 0, 5 do
			b:box(
				v3(0.3, HEAD - SILL - 0.3, 0.32),
				0.12,
				cf(X0 + 0.7 + sin(i * 2) * 0.1, (HEAD + SILL) / 2, Z0 + 0.8 + i * 0.3),
				if i % 2 == 0 then K.coral else vary(K.coral, 0.85)
			)
		end
		b:lathe({ v2(1, -0.2), v2(1.1, 0), v2(0.9, 0.24), v2(0, 0.3) }, 16, cf(36.6, Y + 2.2, -48.4), c(120, 140, 96))
		-- a small rug
		b:lathe(
			{ v2(2.2, 0.02), v2(2.2, 0.07), v2(1.8, 0.08), v2(0, 0.08) },
			22,
			cf(36.4, Y, -48.4),
			{ K.coral, K.coral, K.cream, K.teal }
		)
	end)
	s:put("metal", function(b)
		-- the cabinet: the pigeon lives on it
		b:box(v3(2.2, 5.2, 2.2), 0.12, cf(39.6, Y + 2.6, -53), c(104, 128, 122))
		for i = 0, 2 do
			b:box(v3(1.9, 1.5, 0.14), 0.05, cf(39.6, Y + 0.95 + i * 1.66, -51.9), c(122, 146, 138))
			b:tube({ v3(39.2, Y + 1 + i * 1.66, -51.7), v3(40, Y + 1 + i * 1.66, -51.7) }, 0.08, 5, K.brass)
		end
		-- the stool
		b:tube({ v3(36.6, Y, -48.4), v3(36.6, Y + 2, -48.4) }, 0.16, 6, K.iron)
		b:lathe({ v2(1, 0), v2(0.9, 0.14), v2(0.2, 0.3) }, 14, cf(36.6, Y, -48.4), K.iron)
		-- the microphone: a brass ring on a foot
		local m = cf(X0 + 1.5, Y + 2.85, -46.8) * ang(0, -0.7, 0)
		b:lathe({ v2(0.5, 0), v2(0.46, 0.14), v2(0.12, 0.24), v2(0.09, 0.9) }, 14, m, K.brass)
		local ring = {}
		for i = 0, 16 do
			local a = i / 16 * 2 * pi
			ring[i + 1] = m * v3(cos(a) * 0.44, 1.35 + sin(a) * 0.44, 0)
		end
		b:tube(ring, 0.06, 5, K.brass)
		b:lathe(
			{ v2(0.27, -0.12), v2(0.3, 0), v2(0.27, 0.12), v2(0, 0.14) },
			12,
			m * cf(0, 1.35, 0) * ang(pi / 2, 0, 0),
			K.iron
		)
		-- the switchboard with its cables
		local q = cf(X0 + 1.2, Y + 2.85, -50.6) * ang(0, pi / 2, 0)
		b:box(v3(3.2, 2, 1), 0.1, q * cf(0, 1, 0), c(120, 78, 60))
		for i = 0, 4 do
			for j = 0, 1 do
				b:lathe(
					{ v2(0.13, 0), v2(0.13, 0.08), v2(0, 0.05) },
					8,
					q * cf(-1.2 + i * 0.6, 0.7 + j * 0.6, 0.5) * ang(pi / 2, 0, 0),
					K.brass
				)
			end
		end
		for i, r in { { 0, 2 }, { 1, 4 }, { 3, 1 } } do
			local a, e = q * v3(-1.2 + r[1] * 0.6, 0.7, 0.6), q * v3(-1.2 + r[2] * 0.6, 1.3, 0.6)
			b:tube(
				Mesh.curve({ a, (a + e) / 2 + q.LookVector * -0.7 - v3(0, 0.6, 0), e }, 6),
				0.05,
				5,
				({ K.coral, K.teal, K.gold })[i]
			)
		end
		-- old bus lamps and an aerial on the roof
		b:tube({ v3(33, TOP + 1, -52.4), v3(33, TOP + 7, -52.4) }, 0.09, 5, K.iron)
		for i = 0, 3 do
			b:tube(
				{ v3(32 + i * 0.12, TOP + 4 + i * 0.9, -52.4), v3(34 - i * 0.12, TOP + 4 + i * 0.9, -52.4) },
				0.05,
				4,
				K.iron
			)
		end
		b:lathe(
			{ v2(0, 0), v2(0.6, 0.2), v2(1, 1.2), v2(1.1, 1.3), v2(0.9, 1.3), v2(0, 1) },
			16,
			cf(35, TOP + 2.3, -44.8) * ang(pi / 2, 0, 0),
			{
				K.brass,
				K.brass,
				K.brass,
				K.brass,
				c(250, 226, 176),
				c(250, 226, 176),
			}
		)
	end)
	s:put("plain", function(b)
		-- papers, the chipped mug, a lamp with a coral shade, a fern on the roof
		for i = 0, 6 do
			b:box(
				v3(1, 0.05, 1.3),
				0.01,
				cf(X0 + 1.4 + hash(i, 1) * 0.2, Y + 2.9 + i * 0.05, -53) * ang(0, (hash(i, 2) - 0.5) * 0.5, 0),
				c(240, 226, 196)
			)
		end
		b:lathe(
			{ v2(0.3, 0), v2(0.34, 0.6), v2(0.27, 0.6), v2(0.25, 0.44), v2(0, 0.44) },
			12,
			cf(X0 + 1.8, Y + 2.85, -48.2),
			{
				K.teal,
				K.cream,
				K.cream,
				c(110, 70, 50),
				c(110, 70, 50),
			}
		)
		b:lathe(
			{ v2(0.7, 0), v2(0.86, 1), v2(0.96, 1), v2(0.96, 1.3), v2(0, 1.3) },
			14,
			cf(38.8, TOP + 1.15, -45.4),
			c(200, 112, 76)
		)
		-- a clock
		b:lathe(
			{ v2(0.95, 0), v2(1, 0.16), v2(0.84, 0.2), v2(0, 0.16) },
			22,
			cf(35.4, Y + 6.7, Z0 + 0.1) * ang(pi / 2, 0, 0),
			{ K.rib, K.brass, K.cream, K.cream }
		)
		b:box(v3(0.08, 0.6, 0.05), 0.01, cf(35.4, Y + 6.95, Z0 + 0.34), K.iron)
		b:box(v3(0.42, 0.08, 0.05), 0.01, cf(35.6, Y + 6.7, Z0 + 0.34), K.iron)
	end)
	s:put("leaf", function(b)
		for i = 0, 10 do
			local a = i / 11 * 2 * pi + hash(i, 1)
			local o = v3(cos(a), 0, sin(a))
			local at = v3(38.8, TOP + 2.4, -45.4)
			b:tube(
				Mesh.curve({ at, at + o * 1.1 + v3(0, 1.1, 0), at + o * 2.2 + v3(0, 0.1 + hash(i, 2), 0) }, 4),
				function(t)
					return 0.24 * (1 - t) + 0.04
				end,
				4,
				vary(c(112, 150, 88), 0.86 + hash(i, 3) * 0.3)
			)
		end
	end)
	s:put("glow", function(b)
		-- one lamp under the ceiling, one on the desk
		b:blob(v3(1.5, 1, 1.5), 2, cf(Office.CENTRE + v3(0, 1.3, 0)), c(255, 218, 150))
	end, nil, { low = 1, high = 1, under = 0, grain = 0 })
	s:lamp(Office.CENTRE, 12, Hall.WARM, 0.95)
	s:lamp(v3(X0 - 1, F + 3, -42), 9, Hall.WARM, 0.4) -- what falls through the window on the floor
end

-- the pigeon: body (origin at its feet) and head (origin at the neck). It looks along +z
function Office.pigeon(): (MeshPart?, MeshPart?)
	local grey, pale, dark = c(132, 140, 160), c(176, 180, 194), c(84, 90, 112)
	local body = Craft.piece("Pigeon", "soft", function(b)
		b:blob(v3(1.1, 1, 1.7), 2, cf(0, 0.85, -0.1) * ang(-0.35, 0, 0), grey, function(d)
			return 1 - math.max(0, -d.Z) * 0.18
		end)
		b:blob(v3(0.94, 0.9, 0.8), 2, cf(0, 1, 0.42), pale)
		-- the collar: a little green and violet, as pigeons have it, but dull
		b:lathe(
			{ v2(0.44, -0.2), v2(0.4, 0.05), v2(0.3, 0.24) },
			12,
			cf(0, 1.36, 0.42) * ang(0.2, 0, 0),
			{ c(110, 134, 130), c(130, 110, 140), grey }
		)
		for _, e in { -1, 1 } do
			b:blob(v3(0.24, 0.72, 1.4), 1, cf(e * 0.5, 0.92, -0.2) * ang(-0.3, 0, 0), vary(grey, 0.9))
			for i = 0, 1 do
				b:box(v3(0.08, 0.5, 0.12), 0.02, cf(e * 0.58, 0.9, -0.3 - i * 0.34) * ang(-0.4, 0, 0), dark)
			end
			b:tube({ v3(e * 0.2, 0.4, 0.1), v3(e * 0.22, 0, 0.14) }, 0.05, 4, c(214, 110, 90))
			b:box(v3(0.3, 0.06, 0.4), 0.02, cf(e * 0.22, 0.03, 0.22), c(214, 110, 90))
		end
		b:box(v3(0.6, 0.1, 0.9), 0.04, cf(0, 0.62, -1.1) * ang(-0.2, 0, 0), dark)
	end, { low = 0.9, high = 1.05, under = 0.15, grain = 0.03 })
	local head = Craft.piece("PigeonHead", "soft", function(b)
		b:blob(v3(0.66, 0.7, 0.72), 2, cf(0, 0.36, 0.06), grey)
		b:tube({ v3(0, 0.32, 0.36), v3(0, 0.24, 0.66) }, function(t)
			return 0.1 * (1 - t) + 0.02
		end, 6, c(230, 170, 110))
		b:blob(v3(0.2, 0.12, 0.14), 1, cf(0, 0.4, 0.4), c(240, 226, 210))
		for _, e in { -1, 1 } do
			b:blob(Vector3.one * 0.22, 1, cf(e * 0.28, 0.44, 0.2), c(236, 150, 70))
			b:blob(Vector3.one * 0.14, 1, cf(e * 0.35, 0.45, 0.23), c(40, 34, 44))
			-- a lid that hangs a little: she is as tired as Marge
			b:blob(v3(0.2, 0.12, 0.24), 1, cf(e * 0.31, 0.53, 0.2), vary(grey, 0.84))
		end
	end, { low = 0.95, high = 1.05, under = 0.1, grain = 0.02 })
	return body, head
end
Office.PIGEON = CFrame.new(39.5, Y + 5.2, -52.8) * ang(0, -0.9, 0)

return Office
