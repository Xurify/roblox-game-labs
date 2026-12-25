--!strict
--!native
--[[ Fittings: what hangs and what is laid. Ten round ceiling lights, curtains, luggage shelves, straps, the runner. ]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local BusPlan = require(ReplicatedStorage.Shared.BusPlan)

local client = script.Parent.Parent.Parent
local Mesh = require(client.Kit.Mesh)
local Carve = require(client.Road.Kit.Carve)
local Art = require(script.Parent.Art)

local Fittings = {}
local v2, v3, cf, ang = Vector2.new, Vector3.new, CFrame.new, CFrame.Angles
local pi, sin, cos = math.pi, math.sin, math.cos
local C = Art.colour
local CEILING = 12.4

-- ---------------------------------------------------------------- lamps
export type Lamp = {
	home: CFrame, -- where it is screwed to the ceiling
	metal: BasePart?,
	metalOff: CFrame,
	glass: BasePart?,
	glassOff: CFrame,
	shine: ImageLabel?,
	want: number,
	k: number,
	swing: number,
	speed: number,
	stutter: number,
}

-- a round frosted light, flat against the ceiling, as in a real school bus: nothing hangs over the aisle.
-- Brightest in the middle and warmer at the rim, because light takes no shadows
local function dome(): Mesh.Builder
	local b = Mesh.new()
	local rows =
		{ { 0.9, -0.12, 0.78 }, { 0.86, -0.27, 0.86 }, { 0.68, -0.4, 0.93 }, { 0.4, -0.48, 0.98 }, { 0, -0.5, 1 } }
	local rings: { { number } } = {}
	local n = 28
	for i, q in rows do
		local ring = {}
		for k = 1, n do
			local a = k / n * 2 * pi
			ring[k] = b:vert(v3(cos(a) * q[1], q[2], sin(a) * q[1]), Color3.new(q[3], q[3] ^ 1.35, q[3] ^ 1.9))
		end
		rings[i] = ring
	end
	for i = 1, #rings - 1 do
		for k = 1, n do
			local m = k % n + 1
			b:quad(rings[i][k], rings[i][m], rings[i + 1][m], rings[i + 1][k])
		end
	end
	return b
end

-- the painted ring that holds it
local function collar(): Mesh.Builder
	local b = Mesh.new()
	b:lathe({ v2(1.2, 0.1), v2(1.2, -0.08), v2(1.12, -0.2), v2(0.98, -0.22), v2(0.88, -0.12) }, 28, nil, C.cream)
	b:shade({ low = 0.9, high = 1.04, under = 0.1, grain = 0.03 })
	return b
end

function Fittings.lamps(model: Model): { Lamp }
	local metal = collar():build({ smooth = 60, name = "LampRing" })
	local glass = dome():build({ smooth = 60, name = "LampGlass", material = Enum.Material.Neon })
	local list: { Lamp } = {}
	for n, p in BusPlan.LAMPS do
		local home = cf(p.X, CEILING - 0.06, p.Z)
		local a = if metal then Mesh.place(metal, home, model) else nil
		local g = if glass then Mesh.place(glass, home, model) else nil
		if g then
			g.Name = "Lamp" .. n
			g.CastShadow = false
			g.Color = C.burn
		end
		list[n] = {
			home = home,
			metal = a,
			metalOff = if metal then cf(metal:GetAttribute("Offset") :: Vector3) else CFrame.identity,
			glass = g,
			glassOff = if glass then cf(glass:GetAttribute("Offset") :: Vector3) else CFrame.identity,
			shine = nil,
			want = 1,
			k = 1,
			swing = 0,
			speed = 0,
			stutter = 0,
		}
	end
	return list
end

-- ---------------------------------------------------------------- curtains
-- A half is a strip of pleats, 2.7 wide when it is drawn. Pushed aside it is the same strip, narrower: that is how pleats work.
export type Curtain =
	{ halves: { { part: BasePart, side: number } }, at: CFrame, k: number, want: number, size: Vector3 }

local function pleats(fine: boolean): Mesh.Builder
	local b = Mesh.new()
	local folds, rows = 40, 7
	local ids: { { number } } = {}
	for j = 0, rows do
		ids[j] = {}
		for i = 0, folds do
			local k, t = i / folds, j / rows
			local wave = sin(k * pi * 11 + sin(t * 3) * 0.3)
			local deep = 0.1 + t * 0.07
			local tone = 0.66 + 0.34 * (0.5 - 0.5 * wave)
			local col = if j == rows then C.mustard elseif fine then C.cream else Color3.new(1, 1, 1)
			ids[j][i] = b:vert(
				v3((k - 0.5) * 2.7, -t * 4.95 + sin(k * 34) * 0.02 * t, wave * deep),
				Color3.new(col.R * tone, col.G * tone, col.B * tone)
			)
			b.u[ids[j][i]] = v2(k * 2, t * 2.4)
		end
	end
	for j = 1, rows do
		for i = 1, folds do
			b:quad(ids[j - 1][i - 1], ids[j - 1][i], ids[j][i], ids[j][i - 1])
		end
	end
	return b
end

function Fittings.curtains(model: Model): ({ Curtain }, (boolean) -> ())
	local plain = pleats(false):build({ smooth = 80, name = "Curtain" })
	Carve.dress(plain, Art.curtain(false))
	local list: { Curtain } = {}
	if not plain then
		return list, function() end
	end
	for n, w in BusPlan.WINDOWS do
		local at = cf(if w.side == "L" then -8.28 else 8.28, 9.2, w.at.Position.Z) * w.at.Rotation
		local halves = {}
		for _, side in { -1, 1 } do
			local part = Mesh.place(plain, at, model)
			part.Name = "Curtain" .. n;
			(part :: any).DoubleSided = true
			table.insert(halves, { part = part :: BasePart, side = side })
		end
		list[n] = { halves = halves, at = at, k = -1, want = 0, size = plain.Size }
	end
	-- the rods and their wooden rings
	local b = Mesh.new()
	for _, c in list do
		b:tube({ c.at * v3(-2.95, 0.02, 0), c.at * v3(2.95, 0.02, 0) }, 0.075, 7, C.brass)
		for s = -1, 1, 2 do
			b:blob(Vector3.one * 0.3, 1, c.at * cf(s * 3, 0.02, 0), C.brass)
			b:tube({ c.at * v3(s * 2.8, 0.02, 0), c.at * v3(s * 2.8, 0.02, 0.4) }, 0.06, 6, C.brass)
		end
	end
	Art.set(b, model, "Rods", { smooth = 60, material = Enum.Material.Metal, reflectance = 0.1 })
	-- the bought ones have the good cloth, and gold at the hem
	local fine = false
	return list,
		function(on: boolean)
			if on == fine then
				return
			end
			fine = on
			task.spawn(function()
				local image = Art.curtain(on)
				for _, c in list do
					for _, h in c.halves do
						Carve.dress(h.part :: MeshPart, image)
					end
				end
			end)
		end
end

function Fittings.stepCurtains(list: { Curtain }, dt: number)
	for _, c in list do
		if c.k == c.want then
			continue
		end
		c.k = if c.k < 0 then c.want else c.k + math.clamp(c.want - c.k, -dt * 2.4, dt * 2.4)
		local t = c.k * c.k * (3 - 2 * c.k)
		local wide = 0.52 + (2.66 - 0.52) * t
		for _, h in c.halves do
			h.part.Size = v3(wide, c.size.Y, c.size.Z * (1.9 - 0.9 * t))
			h.part.CFrame = c.at * cf(h.side * (2.72 - wide / 2), -c.size.Y / 2, 0)
		end
	end
end

-- ---------------------------------------------------------------- rails, shelves, straps
export type Hang = { part: BasePart, home: CFrame, off: CFrame, phase: number, loose: number }

function Fittings.rails(model: Model)
	local b = Mesh.new()
	for s = -1, 1, 2 do
		local x = s * 5.35
		b:tube(
			Mesh.curve({
				v3(x, 12.4, -12),
				v3(x, 10.4, -11.4),
				v3(x, 10, -10),
				v3(x, 10, 17.4),
				v3(x, 10.4, 18.8),
				v3(x, 12.4, 19.4),
			}, 5),
			0.1,
			8,
			C.teal
		)
		for _, z in { -5.75, 0.75, 7.25, 13.75 } do
			b:tube({ v3(x, 10, z), v3(x, 12.4, z) }, 0.07, 6, C.teal)
		end
	end
	-- posts to hold on to: by the door and at the end of the driver's board, twisted like a barber's pole
	for _, p in { v3(5.3, 0, -13), v3(-2.3, 0, -14.7) } do
		b:tube({ p, p + v3(0, CEILING, 0) }, 0.13, 9, C.teal)
		for _, y in { 0, CEILING } do
			local up = if y == 0 then CFrame.identity else ang(pi, 0, 0)
			b:lathe({ v2(0.36, 0), v2(0.3, 0.1), v2(0.14, 0.24) }, 12, cf(p + v3(0, y, 0)) * up, C.teal)
		end
		local wrap = {}
		for i = 0, 40 do
			local t = i / 40
			wrap[i + 1] = p + v3(cos(t * 30) * 0.15, 3 + t * 2.6, sin(t * 30) * 0.15)
		end
		b:tube(wrap, 0.05, 5, C.coral)
	end
	b:shade({ low = 0.86, high = 1.05, under = 0.15, grain = 0.05 })
	Art.set(b, model, "Rails", { smooth = 60 })
end

function Fittings.straps(model: Model): { Hang }
	local list: { Hang } = {}
	local b = Mesh.new()
	local leather = Color3.fromRGB(150, 84, 48)
	b:box(v3(0.2, 1.1, 0.06), 0.02, cf(0, -0.62, 0), leather)
	b:lathe({ v2(0.13, -0.1), v2(0.17, 0), v2(0.13, 0.1) }, 10, ang(0, 0, pi / 2), leather)
	for _, y in { -0.3, -0.95 } do
		Art.screw(b, cf(0, y, -0.03), 0.045)
	end
	local ring = {}
	for i = 0, 15 do
		local t = i / 15 * 2 * pi
		ring[i + 1] = v3(cos(t) * 0.38, -1.5 + sin(t) * 0.36, 0)
	end
	b:tube(ring, 0.07, 7, C.cream)
	local strap = b:build({ smooth = 60, name = "Strap" })
	if strap then
		local off = cf(strap:GetAttribute("Offset") :: Vector3)
		for i, z in { -7.4, -4.1, -0.9, 2.4, 5.6, 8.9, 12.1, 15.4 } do
			for s = -1, 1, 2 do
				if (i % 2 == 0) == (s > 0) then
					local home = cf(s * 5.35, 10, z) * ang(0, pi / 2, 0)
					local part = Mesh.place(strap, home, model)
					table.insert(list, { part = part, home = home, off = off, phase = i * 1.7 + s, loose = 1 })
				end
			end
		end
	end
	return list
end

-- Luggage shelves over the windows, and what was forgotten on them.
function Fittings.shelves(model: Model)
	local b, soft = Mesh.new(), Mesh.new()
	for n, w in BusPlan.WINDOWS do
		if n == 10 then
			continue -- the stairs come here
		end
		local s = if w.side == "L" then -1 else 1
		local z = w.at.Position.Z
		local function at(x: number, y: number, dz: number): Vector3
			return v3(s * x, y, z + dz)
		end
		-- four slats, a lip so that nothing slides out, two brackets
		for i = 0, 3 do
			b:box(v3(0.28, 0.1, 5.3), 0.03, cf(at(7.25 + i * 0.4, 9.88, 0)), C.honey)
		end
		b:tube({ at(7.06, 10.36, -2.6), at(7.06, 10.36, 2.6) }, 0.08, 8, C.teal)
		for _, dz in { -2.5, 2.5 } do
			b:box(v3(1.6, 0.14, 0.18), 0.04, cf(at(7.85, 9.77, dz)), C.oak)
			b:tube({ at(7.06, 9.75, dz), at(7.06, 10.36, dz) }, 0.08, 8, C.teal)
		end
		-- left behind
		local base = cf(at(7.75, 9.95, 0)) * ang(0, s * pi / 2, 0) -- looks into the aisle, for either side
		if n == 1 then
			-- a small brown suitcase with stickers
			soft:box(v3(2.2, 1.05, 0.8), 0.12, base * cf(-0.9, 0.55, 0), C.oak)
			for _, x in { -1.5, -0.3 } do
				soft:box(v3(0.16, 1.08, 0.84), 0.03, base * cf(x, 0.55, 0), C.honey)
			end
			soft:box(v3(0.5, 0.4, 0.04), 0.01, base * cf(-0.95, 0.6, -0.41) * ang(0, 0, 0.2), C.mustard)
			Art.star(soft, base * cf(-0.62, 0.35, -0.41), 0.16, 5, C.coral, 0.03)
			Carve.cushion(soft, v3(1.3, 0.9, 0.9), base * cf(1.3, 0.5, 0), C.teal, 3.4, 18)
		elseif n == 2 then
			-- a teddy that waits for somebody
			local p = base * cf(0.5, 0.1, -0.1)
			local fur = Color3.fromRGB(196, 140, 88)
			soft:blob(v3(0.85, 0.95, 0.7), 2, p * cf(0, 0.5, 0), fur)
			soft:blob(v3(0.7, 0.66, 0.62), 2, p * cf(0, 1.2, -0.05), fur)
			soft:blob(v3(0.34, 0.26, 0.22), 1, p * cf(0, 1.12, -0.34), C.cream)
			soft:blob(v3(0.1, 0.08, 0.08), 1, p * cf(0, 1.18, -0.46), C.iron)
			for x = -1, 1, 2 do
				soft:blob(v3(0.26, 0.26, 0.14), 1, p * cf(x * 0.27, 1.5, 0), fur)
				soft:blob(Vector3.one * 0.08, 1, p * cf(x * 0.15, 1.3, -0.33), C.iron)
				soft:blob(v3(0.24, 0.5, 0.26), 1, p * cf(x * 0.42, 0.6, -0.14) * ang(-0.5, 0, x * 0.5), fur)
				soft:blob(v3(0.3, 0.28, 0.6), 1, p * cf(x * 0.24, 0.18, -0.4) * ang(0, x * 0.3, 0), fur)
			end
			soft:tube(
				{ p * v3(-0.24, 0.94, -0.18), p * v3(0, 0.88, -0.36), p * v3(0.24, 0.94, -0.18) },
				0.07,
				6,
				C.coral
			)
		elseif n == 3 then
			soft:blob(Vector3.one * 1.05, 2, base * cf(-1.2, 0.5, 0), C.cream)
			for i = 0, 2 do
				local ring = {}
				for k = 0, 18 do
					local a = k / 18 * 2 * pi
					ring[k + 1] = (base * cf(-1.2, 0.5, 0) * ang(0.4, i * pi / 3, 0))
						* v3(cos(a) * 0.53, sin(a) * 0.53, 0)
				end
				soft:tube(ring, 0.035, 4, C.coral)
			end
			Carve.cushion(soft, v3(1.8, 0.5, 0.95), base * cf(1.0, 0.28, 0), C.plum, 4, 18)
			Carve.cushion(soft, v3(1.6, 0.42, 0.9), base * cf(0.95, 0.68, 0) * ang(0, 0.08, 0), C.mustard, 4, 18)
		elseif n == 5 then
			-- a rolled map and a paper boat
			soft:lathe(
				{ v2(0.2, -1.3), v2(0.22, -1.28), v2(0.22, 1.28), v2(0.2, 1.3), v2(0, 1.3) },
				10,
				base * cf(-0.6, 0.3, 0) * ang(0, 0, pi / 2),
				C.cream
			)
			soft:lathe({ v2(0.24, -0.14), v2(0.24, 0.14) }, 10, base * cf(-0.6, 0.3, 0) * ang(0, 0, pi / 2), C.coral)
			local p = base * cf(1.4, 0.15, 0)
			soft:extrude(
				{ v2(-0.75, 0.45), v2(-0.42, 0), v2(0.42, 0), v2(0.75, 0.45), v2(0, 0.3) },
				0.34,
				0.02,
				p,
				C.cream
			)
			soft:extrude({ v2(-0.36, 0.3), v2(0, 0.95), v2(0.36, 0.3) }, 0.08, 0.02, p, Color3.fromRGB(230, 214, 178))
		elseif n == 6 then
			-- a rolled blanket with two belts
			local roll = base * cf(0.2, 0.42, 0) * ang(0, 0, pi / 2)
			soft:lathe(
				{ v2(0, -1.5), v2(0.4, -1.5), v2(0.5, -1.4), v2(0.5, 1.4), v2(0.4, 1.5), v2(0, 1.5) },
				14,
				roll,
				C.moss
			)
			for _, y in { -0.8, 0.8 } do
				soft:lathe({ v2(0.52, -0.09), v2(0.53, 0.09) }, 14, roll * cf(0, y, 0), C.oak)
			end
		elseif n == 7 then
			-- a straw hat on a pile of books
			for i, col in { C.petrol, C.coral, C.mustard } do
				local p = base * cf(-0.9, 0.02 + i * 0.24, 0) * ang(0, i * 0.2 - 0.4, 0)
				soft:box(v3(1.25, 0.22, 0.85), 0.03, p, col)
				soft:box(v3(1.2, 0.15, 0.87), 0.01, p * cf(-0.05, 0, 0), C.cream)
			end
			local straw = Color3.fromRGB(236, 200, 122)
			soft:lathe(
				{ v2(0.7, 0), v2(0.72, 0.05), v2(0.36, 0.08), v2(0.34, 0.36), v2(0.2, 0.46), v2(0, 0.47) },
				18,
				base * cf(-0.9, 0.88, 0) * ang(0.1, 0, 0.12),
				straw
			)
			soft:lathe({ v2(0.37, 0.08), v2(0.36, 0.2) }, 18, base * cf(-0.9, 0.88, 0) * ang(0.1, 0, 0.12), C.teal)
			Carve.cushion(soft, v3(1.2, 0.7, 0.9), base * cf(1.35, 0.4, 0), C.rose, 3, 18)
		elseif n == 9 then
			-- a kite that did not fit anywhere else
			local p = base * cf(0.1, 0.35, -0.2) * ang(-0.9, 0.2, 0.1)
			soft:extrude({ v2(0, 0.9), v2(1.5, 0), v2(0, -0.6), v2(-0.9, 0) }, 0.05, 0.01, p, C.coral)
			soft:box(v3(2.4, 0.07, 0.07), 0.02, p * cf(0.3, 0, -0.04), C.honey)
			soft:box(v3(0.07, 1.5, 0.07), 0.02, p * cf(0, 0.15, -0.05), C.honey)
		end
	end
	b:shade({ low = 0.88, high = 1.05, under = 0.2, grain = 0.08 })
	Art.set(b, model, "Shelves", { smooth = 40 })
	soft:shade({ low = 0.8, high = 1.06, under = 0.3, grain = 0.1 })
	Art.set(soft, model, "LeftBehind", { smooth = 50, uv = 1.4, dress = Art.weave() })
end

function Fittings.runner(model: Model)
	local b = Mesh.new()
	-- slightly wavy, fringe at both ends. The shell lays a runner of its own at y 0.05 (4.4 wide, z -13.4 to 21): this one
	-- lies on top of all of it, or the two patterns cut each other to pieces
	local z0, z1 = -13.6, 21.2
	local rows, cols = 46, 8
	local ids: { { number } } = {}
	for j = 0, rows do
		ids[j] = {}
		for i = 0, cols do
			local x, z = (i / cols - 0.5) * 5.2, z0 + (z1 - z0) * j / rows
			local y = 0.09 + math.noise(x * 0.5, z * 0.35, 3) * 0.035
			if i == 0 or i == cols then
				y = 0.058
			end
			x += math.noise(z * 0.16, 7, 1) * 0.16
			ids[j][i] = b:vert(v3(x, y, z), Color3.new(1, 1, 1))
			b.u[ids[j][i]] = v2(i / cols, (z - z0) / 5.2)
		end
	end
	for j = 1, rows do
		for i = 1, cols do
			Carve.face(b, ids[j - 1][i - 1], ids[j - 1][i], ids[j][i], ids[j][i - 1], Vector3.yAxis)
		end
	end
	local part = Art.set(b, model, "Runner", { smooth = 80, dress = Art.runner() })
	if part then
		part.CastShadow = false
	end
	if part then
		part.CastShadow = false
	end
	local f = Mesh.new()
	for _, z in { z0, z1 } do
		local s = if z < 0 then -1 else 1
		for i = 0, 25 do
			local x = (i / 25 - 0.5) * 5.0
			f:box(v3(0.1, 0.03, 0.42), 0.01, cf(x, 0.055, z + s * 0.2) * ang(0, sin(i * 7) * 0.3, 0), C.cream)
		end
	end
	local fringe = Art.set(f, model, "Fringe", { smooth = 20 })
	if fringe then
		fringe.CastShadow = false
	end
end

return Fittings
