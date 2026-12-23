--!strict
--[[ What lies about in the bedroom: a chair with yesterday's clothes, books, paper things that turn on threads.
  Attic.prepare()        makes the shapes, once (yields)
  Attic.build(at, parent)      at(x, y, z) -> CFrame, studs from the middle of the floor
  Attic.step(t) ]]
local Look = script.Parent
local Make = require(Look.Make)
local Mesh = require(Look.Parent.Kit.Mesh)

local Attic = {}

type B = Mesh.Builder
local rgb, V, V2, C, A = Color3.fromRGB, Vector3.new, Vector2.new, CFrame.new, CFrame.Angles
local pi, sin, cos = math.pi, math.sin, math.cos
local CREAM, GOLD, RED = rgb(255, 243, 220), rgb(250, 200, 96), rgb(214, 84, 70)
local OAK = rgb(206, 140, 96)

local function star(b: B, r: number, cf: CFrame, c: Color3)
	local out = {}
	for i = 0, 9 do
		local a = pi / 2 + i * pi / 5
		local q = if i % 2 == 0 then r else r * 0.46
		table.insert(out, V2(cos(a) * q, sin(a) * q))
	end
	b:extrude(out, 0.09, 0.03, cf, c)
end

local FRONT = A(-pi / 2, 0, 0) -- rings that run downwards
local HANGS = { "papermoon", "paperstar", "papersheep", "papercloud", "paperstar" }

function Attic.prepare()
	Make.shape("chair", "wood", function(b)
		b:box(V(2.5, 0.24, 2.4), 0.1, C(0, 2.3, 0), OAK)
		for _, x in { -1, 1 } do
			b:tube(Mesh.curve({ V(x * 1.02, 2.2, 0.95), V(x * 1.06, 1.2, 1.0), V(x * 1.12, 0, 1.12) }, 4), function(t)
				return 0.15 - t * 0.05
			end, 10, OAK)
			b:tube(
				Mesh.curve({
					V(x * 1.12, 0, -1.2),
					V(x * 1.06, 1.3, -1.04),
					V(x * 1.05, 2.6, -1.02),
					V(x * 1.02, 4.7, -1.42),
				}, 5),
				0.14,
				10,
				OAK
			)
			b:blob(V(0.36, 0.36, 0.36), 2, C(x * 1.02, 4.8, -1.44), OAK)
			b:tube({ V(x * 1.08, 1.0, -1.08), V(x * 1.08, 0.95, 1.02) }, 0.07, 8, OAK)
		end
		b:tube({ V(-1.08, 0.98, 0), V(1.08, 0.98, 0) }, 0.07, 8, OAK)
		for i, y in { 3.3, 3.95, 4.5 } do
			b:tube(
				Mesh.curve(
					{ V(-1.02, y, -1.12 - i * 0.09), V(0, y, -1.28 - i * 0.09), V(1.02, y, -1.12 - i * 0.09) },
					5
				),
				0.11,
				10,
				OAK
			)
		end
		b:shade({ low = 0.72, high = 1.05, grain = 0.05, tint = rgb(90, 40, 80) })
	end, 60, 3)
	-- a jumper over the back: knitted, sleeves hanging
	Make.shape("jumper", "knit", function(b)
		local wool, band = rgb(255, 206, 120), rgb(255, 244, 224)
		local rings, dyes = {}, {}
		for i = 0, 14 do
			local k = i / 14
			local y = 4.86 - k * 2.5
			local w = 2.3 * (0.86 + 0.14 * sin(math.min(k * 3, 1) * pi / 2)) + sin(k * 7) * 0.04
			local h = 0.2 + 0.5 * sin(math.min(k * 4, 1) * pi / 2) + k * 0.14
			table.insert(rings, Mesh.ring(C(0, y, -1.4 + k * 0.32) * FRONT, w, h, 28, 2.6))
			table.insert(dyes, if i == 5 or i == 7 then band elseif i == 6 then RED elseif i > 12 then band else wool)
		end
		b:loft(rings, dyes)
		for _, x in { -1, 1 } do
			local arm = Mesh.curve({
				V(x * 0.98, 4.7, -1.34),
				V(x * 1.36, 4.35, -1.2),
				V(x * 1.46, 3.4, -1.02),
				V(x * 1.4, 2.35, -0.94 + x * 0.1),
			}, 5)
			local sleeve = {}
			for i = 1, #arm do
				table.insert(sleeve, if i > #arm - 2 then band else wool)
			end
			b:tube(arm, function(t)
				return 0.3 - t * 0.06 + (if t > 0.9 then 0.05 else 0)
			end, 14, sleeve)
		end
		b:shade({ low = 0.74, high = 1.04, grain = 0.03, tint = rgb(150, 60, 60) })
	end, 70, 0.9)
	-- striped trousers thrown over the seat, one leg nearly on the floor
	Make.shape("trousers", "ticking", function(b)
		for q, x in { -0.42, 0.44 } do
			local down = if q == 1 then 0.5 else 1.15
			local path = Mesh.curve({
				V(x * 0.8, 2.56, -0.8),
				V(x, 2.55, 0.3),
				V(x * 1.05, 2.5, 1.12),
				V(x * 1.1, 2.05, 1.36),
				V(x * 1.15, down, 1.42),
			}, 5)
			local rings = {}
			for i, p in path do
				local dir = (path[math.min(i + 1, #path)] - path[math.max(i - 1, 1)]).Unit
				local up = if math.abs(dir.Y) > 0.6 then Vector3.zAxis else Vector3.yAxis
				table.insert(rings, Mesh.ring(CFrame.lookAt(p, p + dir, up), 0.86 + sin(i * 1.3) * 0.05, 0.24, 18, 3))
			end
			b:loft(rings, rgb(255, 250, 240))
		end
	end, 70, 0.8)
	Make.shape("books", "felt", function(b)
		local y = 0
		local list: { { any } } = {
			{ 1.9, 0.42, 1.35, rgb(196, 74, 66), 0.1 },
			{ 1.7, 0.3, 1.25, rgb(74, 122, 142), -0.22 },
			{ 1.55, 0.36, 1.15, rgb(226, 172, 84), 0.3 },
			{ 1.3, 0.24, 1.0, rgb(112, 86, 150), -0.05 },
		}
		for i, q in list do
			local cf = C((i % 2) * 0.08, y + q[2] / 2, 0) * A(0, q[5], 0)
			b:box(V(q[1], 0.06, q[3]), 0.02, cf * C(0, q[2] / 2 - 0.03, 0), q[4])
			b:box(V(q[1], 0.06, q[3]), 0.02, cf * C(0, -q[2] / 2 + 0.03, 0), q[4])
			b:box(V(q[1], q[2], 0.09), 0.04, cf * C(0, 0, q[3] / 2 - 0.03), q[4])
			b:box(V(q[1] - 0.12, q[2] - 0.1, q[3] - 0.12), 0.02, cf * C(0, 0, -0.03), CREAM)
			for _, x in { -0.3, 0.3 } do
				b:box(V(0.07, q[2] * 0.96, 0.03), 0.01, cf * C(x * q[1], 0, q[3] / 2 + 0.02), GOLD)
			end
			y += q[2]
		end
	end, 40, 1.4)
	-- the paper mobile
	Make.shape("mobilebars", "wood", function(b)
		b:tube({ V(-1.9, 0, 0), V(0, 0.12, 0), V(1.9, 0, 0) }, 0.05, 7, OAK)
		b:tube({ V(0, 0, -1.4), V(0, 0.1, 0), V(0, 0, 1.4) }, 0.05, 7, OAK)
		b:blob(V(0.26, 0.26, 0.26), 2, C(0, 0.12, 0), RED)
		b:tube({ V(0, 0.1, 0), V(0, 3, 0) }, 0.018, 4, CREAM)
	end)
	Make.shape("papermoon", "felt", function(b)
		-- two arcs with a face turned to the side
		local rings = {}
		for i = 0, 22 do
			local a = pi * 0.28 + i / 22 * pi * 1.44
			local fat = sin(i / 22 * pi) ^ 0.7 * 0.3 + 0.01
			local mid = V(cos(a) * 0.62, sin(a) * 0.62, 0)
			table.insert(
				rings,
				Mesh.ring(CFrame.lookAt(mid, mid + V(-sin(a), cos(a), 0), V(0, 0, 1)), fat * 2, 0.1, 12, 4)
			)
		end
		b:loft(rings, rgb(255, 226, 150))
	end, 40, 1.2)
	Make.shape("paperstar", "felt", function(b)
		star(b, 0.46, C(), rgb(255, 204, 104))
	end, 30, 1.2)
	local function flat(b: B, bits: { { number } }, c: Color3)
		for _, q in bits do
			b:blob(V(q[3], q[3] * 0.92, 0.12 + q[4] * 0.02), 2, C(q[1], q[2], q[4] * 0.03), c)
		end
	end
	Make.shape("papersheep", "felt", function(b)
		flat(
			b,
			{ { -0.3, 0.05, 0.56, 0 }, { 0, 0.16, 0.62, 1 }, { 0.3, 0.06, 0.56, 0 }, { 0, -0.08, 0.6, 1 } },
			rgb(255, 250, 240)
		)
		b:blob(V(0.34, 0.42, 0.16), 2, C(0.58, 0.12, 0.04), rgb(92, 74, 96))
		for _, x in { -0.28, 0.24 } do
			b:box(V(0.1, 0.36, 0.08), 0.03, C(x, -0.42, 0), rgb(92, 74, 96))
		end
	end, 50, 1.2)
	Make.shape("papercloud", "felt", function(b)
		flat(
			b,
			{ { -0.42, -0.04, 0.5, 0 }, { -0.08, 0.12, 0.7, 1 }, { 0.36, 0, 0.56, 0 }, { 0, -0.1, 0.6, 1 } },
			rgb(176, 206, 236)
		)
	end, 50, 1.2)
	Make.shape("mobilethread", nil, function(b)
		b:tube({ V(0, 0, 0), V(0, -1, 0) }, 0.018, 4, CREAM)
	end)
end

type Hang = { part: MeshPart, thread: MeshPart?, at: Vector3, long: number, seed: number }
local hangs: { Hang } = {}
local bars: MeshPart? = nil
local middle = CFrame.identity
local SPOTS = { V(-1.9, 0, 0), V(1.9, 0, 0), V(0, 0, 1.4), V(0, 0, -1.4), V(0, 0, 0) }

function Attic.build(at: (number, number, number) -> CFrame, parent: Instance)
	local chair = at(10.4, 0, -2.2) * A(0, -0.62, 0)
	for _, k in { "chair", "jumper", "trousers" } do
		local p = Make.copy(k, chair, parent)
		if p and k == "trousers" then
			p.Color = rgb(196, 214, 246)
		end
	end
	Make.copy("books", at(7.2, 0.02, -3.4) * A(0, 0.5, 0), parent)
	middle = at(5.3, 12.2, -2.4)
	bars = Make.copy("mobilebars", middle, parent)
	table.clear(hangs)
	for i, k in HANGS do
		local p = Make.copy(k, middle, parent)
		if p then
			local long = ({ 1.15, 0.8, 1.3, 0.9, 1.75 })[i]
			local thread = Make.copy("mobilethread", middle, parent)
			if thread then
				thread.Size = V(thread.Size.X, long, thread.Size.Z)
				thread.CastShadow = false
			end
			table.insert(hangs, { part = p, thread = thread, at = SPOTS[i], long = long, seed = i * 1.7 })
		end
	end
end

function Attic.step(t: number)
	local b = bars
	if not b or not b.Parent then
		return
	end
	local turn = middle * A(sin(t * 0.7) * 0.03, t * 0.12, cos(t * 0.6) * 0.03)
	b.CFrame = turn * C(b:GetAttribute("Offset") :: Vector3)
	for _, h in hangs do
		local top = (turn * CFrame.new(h.at)).Position
		if h.thread then
			h.thread.CFrame = CFrame.new(top - V(0, h.long / 2, 0))
		end
		h.part.CFrame = CFrame.new(top - V(0, h.long + 0.42, 0)) * A(0, sin(t * 0.5 + h.seed) * 0.7 + h.seed * 0.2, 0)
	end
end

return Attic
