--!strict
--!native
--[[ Shapes: everything of the gas station that is carved once and kept. x and z are those of the standing bus, y = 0 is the
ground (BusPlan.GROUND). What you remember: a round roof on thick legs, as if somebody had left a lampshade beside the road,
and a pump that smiles wider the more you fill in. ]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Client = script.Parent.Parent
local BusPlan = require(ReplicatedStorage.Shared.BusPlan)
local Mesh = require(Client.Kit.Mesh)
local Block = require(Client.Places.Kit.Block)
local Craft = require(Client.Places.Kit.Craft)
local House = require(Client.Places.Kit.House)
local Pane = require(Client.Places.Kit.Pane)
local Yard = require(Client.Places.Kit.Yard)
local Carve = require(Client.Road.Kit.Carve)
local Hall = require(Client.Places.Workshop.Hall)

local Shapes = {}
local v3, v2, cf, ang = Vector3.new, Vector2.new, CFrame.new, CFrame.Angles
local pi, sin, cos, noise = math.pi, math.sin, math.cos, math.noise
local c = Color3.fromRGB
local vary, hash = Craft.vary, House.hash
type Set = Craft.Set
type B = Craft.B

local CORAL, CREAM, TEAL = c(206, 92, 70), c(236, 218, 184), c(70, 122, 126)
local IRON, BRASS, DARK = c(62, 62, 76), c(222, 168, 88), c(44, 40, 54)
local WARM, AMBER, ROSE = c(255, 206, 134), c(255, 190, 104), c(255, 132, 104)
Shapes.AMBER, Shapes.ROSE, Shapes.DARK = AMBER, ROSE, DARK
local FLAT: Mesh.Shade = { low = 1, high = 1, under = 0, grain = 0 }

-- ---------------------------------------------------------------- where things stand
local ROOF, R, UNDER = v3(22.4, 0, 6.4), 9.2, 12.4
Shapes.ROOF, Shapes.R, Shapes.UNDER = ROOF, R, UNDER
Shapes.TOP = 0.13 -- the paving lies this much over the pavement of the street
local LEGS = { v3(17.9, 0, -0.6), v3(17.9, 0, 13.4), v3(27.2, 0, -0.2), v3(27.2, 0, 13) }
-- frames that look at the bus: z towards it, x to the right as you stand in front of the thing (that is towards the back)
local function facing(x: number, z: number): CFrame
	return CFrame.fromMatrix(v3(x, 0, z), v3(0, 0, 1), v3(0, 1, 0), v3(-1, 0, 0))
end
Shapes.PUMP = facing(BusPlan.PETROL.X + 1.75, BusPlan.PETROL.Z)
Shapes.LOO = facing(BusPlan.LOO.X + 1.7, BusPlan.LOO.Z)
Shapes.HEAD = 6.5 -- how high the middle of the face of the pump is
Shapes.SIGN = cf(19.6, 0, -28) * ang(0, -0.2, 0) -- looks back along the road, at whoever comes
Shapes.KIOSK = v3(37.6, 0, 7.2)
-- { x, z, long, wide, turn }
Shapes.PUDDLES = {
	{ 16.2, 1.2, 5.6, 3, 1.5 },
	{ 16.6, 13.4, 6.4, 3.4, 1.7 },
	{ 22.6, 1.4, 5, 3.2, 0.3 },
	{ 23.4, -10.6, 6.6, 3.6, 0.5 },
	{ 25.2, 19, 6.4, 3.6, -0.4 },
	{ 23.2, 8.2, 3.4, 2, 0.9 },
	{ 21.4, -21, 5, 2.6, 1.1 },
}

-- ---------------------------------------------------------------- the ground: big worn slabs, wet, with holes where water stands
local X0, X1, Z0, Z1 = 12.9, 47, -34, 33
local function water(x: number, z: number): number
	local best = -9
	for i, q in Shapes.PUDDLES do
		local dx, dz = x - q[1], z - q[2]
		local co, si = cos(q[5]), sin(q[5])
		local u, w = (dx * co + dz * si) / (q[3] / 2), (dz * co - dx * si) / (q[4] / 2)
		local a = math.atan2(w, u)
		local wob = 1 + 0.16 * sin(a * 3 + i) + 0.09 * sin(a * 5 + i * 2)
		best = math.max(best, 1 - math.sqrt(u * u + w * w) / wob)
	end
	return best
end
Shapes.water = water

function Shapes.paving(b: B)
	-- a fine net, cut along the edge of the water
	local step = 0.62
	local top = Shapes.TOP
	local function tone(x: number, z: number, wet: number): Color3
		local d = (v2(x, z) - v2(ROOF.X, ROOF.Z)).Magnitude
		-- slabs of 4 by 4 with a dark joint, every one a bit different
		local gx, gz = x / 4.2, z / 4.2
		local ix, iz = math.floor(gx), math.floor(gz)
		local k = 0.86
			+ hash(ix * 3 + 7, iz) * 0.2
			+ noise(x * 0.24, z * 0.24, 2) * 0.16
			+ noise(x * 1.3, z * 1.3, 7) * 0.06
		local base = c(168, 150, 146):Lerp(c(136, 128, 146), hash(ix, iz * 5 + 1))
		-- a pool of light that the roof throws down, painted
		local pool = math.clamp(1 - d / 17, 0, 1)
		pool = pool * pool * (3 - 2 * pool)
		local out = vary(base, k * (0.6 + 0.5 * pool))
		out = out:Lerp(c(246, 196, 138), 0.3 * pool)
		-- wet round the puddles
		local damp = math.clamp(1 + wet * 1.5, 0, 1)
		return vary(out, 1 - 0.46 * damp * damp)
	end
	local nx, nz = math.ceil((X1 - X0) / step), math.ceil((Z1 - Z0) / step)
	local ids: { [number]: number } = {}
	local wets: { [number]: number } = {}
	local function key(i: number, j: number): number
		return j * 1000 + i
	end
	local function height(x: number, z: number): number
		-- the rim goes down into the grass; towards the street it stays up, or the kerb of the road looks through
		local rim = math.min((X1 - x) / 3, (z - Z0) / 3, (Z1 - z) / 3, 1)
		return top - (1 - rim) ^ 2 * 0.75
	end
	local function vert(x: number, z: number, w: number): number
		return b:vert(v3(x, height(x, z), z), tone(x, z, w))
	end
	for j = 0, nz do
		for i = 0, nx do
			local x, z = math.min(X0 + i * step, X1), math.min(Z0 + j * step, Z1)
			local w = water(x, z)
			wets[key(i, j)] = w
			if w < 0 then
				ids[key(i, j)] = vert(x, z, w)
			end
		end
		Craft.rest()
	end
	for j = 0, nz - 1 do
		for i = 0, nx - 1 do
			local ks = { key(i, j), key(i, j + 1), key(i + 1, j + 1), key(i + 1, j) }
			local dry = 0
			for _, k in ks do
				if ids[k] then
					dry += 1
				end
			end
			if dry == 4 then
				Carve.face(b, ids[ks[1]], ids[ks[2]], ids[ks[3]], ids[ks[4]], Vector3.yAxis)
			elseif dry > 0 then
				-- walk round the cell and cut it where the water begins
				local at = { { i, j }, { i, j + 1 }, { i + 1, j + 1 }, { i + 1, j } }
				local poly: { number } = {}
				for n = 1, 4 do
					local m = n % 4 + 1
					local w0, w1 = wets[ks[n]], wets[ks[m]]
					if w0 < 0 then
						table.insert(poly, ids[ks[n]])
					end
					if (w0 < 0) ~= (w1 < 0) then
						local t = w0 / (w0 - w1)
						local x = X0 + (at[n][1] + (at[m][1] - at[n][1]) * t) * step
						local z = Z0 + (at[n][2] + (at[m][2] - at[n][2]) * t) * step
						table.insert(poly, vert(x, z, -0.001))
					end
				end
				for n = 2, #poly - 1 do
					Carve.tri(b, poly[1], poly[n], poly[n + 1], Vector3.yAxis)
				end
			end
		end
	end
	-- the kerb along the street, low where a bus drives in
	for i = 0, 21 do
		local z = Z0 + 1.5 + i * 3.05
		b:box(v3(0.8, 0.5, 2.95), 0.12, cf(X0 - 0.1, top - 0.2, z), vary(c(196, 178, 164), 0.62 + hash(i, 2) * 0.16))
	end
end
-- the water itself: a dark plate that the holes look down on
function Shapes.plates(): { Vector3 }
	local out = {}
	for i, q in Shapes.PUDDLES do
		out[i] = v3(q[1], math.max(q[3], q[4]) * 1.3, q[2])
	end
	return out
end

-- ---------------------------------------------------------------- the round roof
local function ring(b: B, at: Vector3, r: number, thick: number, col: Color3, n: number?, tilt: CFrame?)
	local m = n or 48
	local pts = {}
	for i = 0, m do
		local a = i / m * 2 * pi
		local p = v3(cos(a) * r, 0, sin(a) * r)
		pts[i + 1] = at + (if tilt then tilt * p else p)
	end
	b:tube(pts, thick, 7, col)
end
Shapes.ring = ring
Shapes.RINGS = { { 3, AMBER }, { 5.5, AMBER }, { 7.8, ROSE } } -- under the roof: { radius, colour }

local function roof(s: Set)
	local at = cf(ROOF)
	s:put("soft", function(b)
		-- the underside: cream, warm beside each tube
		local prof, cols = {}, {}
		for i = 0, 22 do
			local r = i / 22 * 8.4
			local glow = 0
			for _, q in Shapes.RINGS do
				glow = math.max(glow, math.clamp(1 - math.abs(r - q[1] :: number) / 1.3, 0, 1))
			end
			prof[i + 1] = v2(r, UNDER + 0.3 - 0.3 * (r / 8.4) ^ 2)
			cols[i + 1] = c(170, 128, 98):Lerp(c(252, 198, 136), glow ^ 1.4)
		end
		b:lathe(prof, 48, at, cols)
	end, nil, FLAT)
	s:put("plain", function(b)
		b:lathe(
			{
				v2(8.3, UNDER),
				v2(8.8, UNDER - 0.06),
				v2(R, UNDER + 0.24),
				v2(R + 0.06, UNDER + 0.42),
				v2(R + 0.06, UNDER + 1.2),
				v2(R, UNDER + 1.4),
				v2(R - 0.5, UNDER + 1.74),
				v2(R - 1.2, UNDER + 1.8),
				v2(5.2, UNDER + 2.3),
				v2(3, UNDER + 2.6),
				v2(2.9, UNDER + 3.5),
				v2(3.3, UNDER + 3.6),
				v2(3.2, UNDER + 3.9),
				v2(1.6, UNDER + 4.7),
				v2(0.3, UNDER + 5.1),
				v2(0, UNDER + 5.1),
			},
			48,
			at,
			{
				CREAM,
				CREAM,
				CREAM,
				CORAL,
				CORAL,
				CREAM,
				CREAM,
				vary(CREAM, 0.9),
				vary(CREAM, 0.84),
				vary(CREAM, 0.8),
				CREAM,
				CORAL,
				CORAL,
				vary(CORAL, 0.9),
				BRASS,
				BRASS,
			}
		)
		-- little round windows in the drum on top
		for i = 0, 11 do
			local a = i / 12 * 2 * pi
			b:blob(v3(0.5, 0.5, 0.2), 1, at * ang(0, a, 0) * cf(0, UNDER + 3.06, 2.96), WARM)
		end
		b:lathe({ v2(0.3, 0), v2(0.12, 0.3), v2(0.1, 0.9), v2(0, 1) }, 8, at * cf(0, UNDER + 5, 0), BRASS)
	end, nil, { low = 0.92, high = 1.04, under = 0.05, grain = 0.02 })
	s:put("glow", function(b)
		for _, q in Shapes.RINGS do
			ring(
				b,
				ROOF + v3(0, UNDER + 0.3 - 0.3 * (q[1] :: number / 8.4) ^ 2 - 0.2, 0),
				q[1] :: number,
				0.13,
				q[2] :: Color3
			)
		end
		ring(b, ROOF + v3(0, UNDER + 0.8, 0), R + 0.2, 0.12, AMBER, 56)
		-- a drop on the very top
		b:lathe(
			{ v2(0, 0), v2(0.42, 0.24), v2(0.5, 0.56), v2(0.3, 1.02), v2(0, 1.6) },
			12,
			at * cf(0, UNDER + 5.7, 0),
			AMBER
		)
	end, nil, FLAT)
	-- small brackets that hold the tube round the rim
	s:put("metal", function(b)
		for i = 0, 15 do
			local a = i / 16 * 2 * pi
			b:box(v3(0.14, 0.5, 0.34), 0.03, at * ang(0, a, 0) * cf(0, UNDER + 0.8, R + 0.12), BRASS)
		end
		for n, q in Shapes.RINGS do
			for i = 0, 5 do
				local a = (i + n * 0.3) / 6 * 2 * pi
				local r = q[1] :: number
				b:tube({
					ROOF + v3(cos(a) * r, UNDER + 0.4 - 0.3 * (r / 8.4) ^ 2, sin(a) * r),
					ROOF + v3(cos(a) * r, UNDER + 0.02 - 0.3 * (r / 8.4) ^ 2, sin(a) * r),
				}, 0.06, 5, BRASS)
			end
		end
	end)
	-- the legs: fat at the foot, wide again at the top, like the stem of a mushroom
	for _, at0 in LEGS do
		s:put("plain", function(b)
			local cols = {}
			local prof = {
				v2(1.35, 0),
				v2(1.35, 0.5),
				v2(1.18, 0.72),
				v2(1.02, 0.8),
				v2(0.98, 2.9),
				v2(1.08, 2.94),
				v2(1.08, 3.22),
				v2(0.94, 3.28),
				v2(0.8, 6.4),
				v2(0.8, 8.8),
				v2(0.98, 10.4),
				v2(1.5, 11.6),
				v2(2.5, UNDER + 0.12),
			}
			for k in prof do
				cols[k] = if k <= 3 then vary(CORAL, 0.8) elseif k <= 5 then CORAL elseif k <= 7 then BRASS else CREAM
			end
			b:lathe(prof, 20, cf(at0), cols)
			-- upright flutes on the painted foot
			for n = 0, 11 do
				local a = n / 12 * 2 * pi
				b:box(v3(0.16, 1.9, 0.12), 0.03, cf(at0) * ang(0, a, 0) * cf(0, 1.86, 1.02), vary(CORAL, 0.84))
			end
		end, nil, { low = 0.8, high = 1.04, under = 0.05, grain = 0.03 })
		s:lamp(at0 + v3(0, UNDER - 1.4, 0) + (ROOF - at0) * v3(0.3, 0, 0.3), 8, WARM, 0.35)
	end
	s:lamp(ROOF + v3(0, UNDER - 1, 0), 15, WARM, 0.55)
end

-- ---------------------------------------------------------------- the pump: only what does not move
local function pump(s: Set)
	local at = Shapes.PUMP
	local H = Shapes.HEAD
	s:put("plain", function(b)
		b:lathe(
			{
				v2(1.55, 0),
				v2(1.55, 0.36),
				v2(1.3, 0.52),
				v2(1.16, 0.6),
				v2(1.2, 1.4),
				v2(1.32, 2.4),
				v2(1.28, 3.2),
				v2(1.02, 3.95),
				v2(0.72, 4.35),
				v2(0.62, 4.6),
				v2(0.62, H - 1.5),
			},
			26,
			at,
			{
				IRON,
				IRON,
				IRON,
				CREAM,
				CREAM,
				CORAL,
				CORAL,
				CORAL,
				BRASS,
				BRASS,
				BRASS,
			}
		)
		b:lathe({ v2(1.33, 0), v2(1.4, 0.06), v2(1.4, 0.2), v2(1.33, 0.26) }, 26, at * cf(0, 1.75, 0), BRASS)
		-- the head: a round box like an old alarm clock
		local lie = at * cf(0, H, 0) * ang(pi / 2, 0, 0)
		b:lathe({
			v2(0, -0.74),
			v2(1.2, -0.72),
			v2(1.62, -0.5),
			v2(1.76, -0.2),
			v2(1.76, 0.4),
			v2(1.82, 0.46),
			v2(1.82, 0.66),
			v2(1.6, 0.74),
			v2(1.5, 0.56),
			v2(1.46, 0.5),
		}, 34, lie, { CORAL, CORAL, CORAL, CORAL, CORAL, BRASS, BRASS, BRASS, BRASS, DARK })
		-- a drop on its belly
		local drop = {}
		for i = 0, 17 do
			local a = i / 18 * 2 * pi
			local r = 0.36 * (1 - 0.3 * math.max(0, sin(a)) ^ 3)
			drop[i + 1] =
				v2(cos(a) * r * (1 - 0.55 * math.max(0, sin(a)) ^ 2), sin(a) * r + 0.42 * math.max(0, sin(a)) ^ 6)
		end
		b:extrude(drop, 0.16, 0.05, at * cf(0, 2.82, 1.3) * ang(-0.06, pi, 0) * ang(0, pi, 0), CREAM)
		-- the arm the nozzle hangs on, and where the hose comes out
		b:box(v3(0.5, 0.9, 0.7), 0.12, at * cf(1.36, 3.5, 0), IRON)
		b:box(v3(0.7, 0.2, 0.8), 0.06, at * cf(1.7, 3.1, 0), BRASS)
		b:tube(
			Mesh.curve({
				at * v3(-0.9, 4, -0.3),
				at * v3(-1.5, 4.3, -0.3),
				at * v3(-1.8, 3.9, -0.3),
				at * v3(-1.82, 3.5, -0.3),
			}, 4),
			0.22,
			8,
			BRASS
		)
		b:lathe({ v2(0.3, 0), v2(0.3, 0.3), v2(0.2, 0.34) }, 10, at * cf(-1.82, 3.2, -0.3), BRASS)
		-- ears for the bell, so that it stands on something
		b:lathe({ v2(0.4, 0), v2(0.34, 0.2), v2(0.12, 0.3), v2(0.12, 0.5) }, 12, at * cf(0, H + 1.7, 0.1), BRASS)
	end)
	s:lamp((at * cf(0, H, 2.4)).Position, 6, WARM, 0.5)
end

-- the pieces of the pump that move
function Shapes.face(): MeshPart?
	return Craft.piece("Face", "glow", function(b)
		local prof, cols = {}, {}
		for i = 0, 8 do
			local r = i / 8 * 1.5
			prof[i + 1] = v2(1.5 - r, 0.02 + 0.1 * (i / 8))
			cols[i + 1] = c(206, 160, 104):Lerp(c(236, 208, 160), i / 8)
		end
		b:lathe(prof, 32, ang(pi / 2, 0, 0), cols)
	end, FLAT)
end
-- the scale: a smile. t = 0 empty (left) to 1 full (right)
function Shapes.smile(t: number, r: number): Vector3
	local a = pi * (1.16 + 0.68 * t)
	return v3(cos(a) * r, sin(a) * r, 0)
end
function Shapes.scale(): MeshPart?
	return Craft.piece("Scale", "plain", function(b)
		local pts = {}
		for i = 0, 20 do
			pts[i + 1] = Shapes.smile(i / 20, 1.04)
		end
		b:tube(pts, 0.055, 6, c(112, 66, 60))
		for i = 0, 8 do
			local t = i / 8
			b:tube(
				{ Shapes.smile(t, 1.1), Shapes.smile(t, if i % 4 == 0 then 1.34 else 1.25) },
				0.035,
				5,
				c(112, 66, 60)
			)
		end
	end, FLAT)
end
function Shapes.needle(): MeshPart?
	return Craft.piece("Needle", "plain", function(b)
		-- points along +x, the round nose is its hub
		b:tube({ v3(0, 0, 0), v3(0.4, 0, 0), v3(0.98, 0, -0.03) }, function(t)
			return 0.1 - 0.075 * t
		end, 7, c(150, 48, 44))
		b:blob(v3(0.5, 0.46, 0.4), 2, cf(0, 0, 0.06), CORAL)
	end)
end
function Shapes.eye(): MeshPart?
	return Craft.piece("Eye", "plain", function(b)
		b:blob(v3(0.34, 0.48, 0.2), 2, CFrame.identity, c(52, 38, 48))
	end, FLAT)
end
function Shapes.cheek(): MeshPart?
	return Craft.piece("Cheek", "glow", function(b)
		b:lathe({ v2(0.25, 0), v2(0.16, 0.05), v2(0, 0.07) }, 16, ang(pi / 2, 0, 0), {
			c(230, 196, 150),
			c(255, 170, 150),
			c(255, 160, 144),
		})
	end, FLAT)
end
function Shapes.bell(): MeshPart?
	return Craft.piece("Bell", "metal", function(b)
		b:lathe(
			{ v2(0.66, 0), v2(0.7, 0.05), v2(0.66, 0.14), v2(0.52, 0.42), v2(0.24, 0.62), v2(0, 0.66) },
			18,
			nil,
			BRASS
		)
		b:blob(Vector3.one * 0.24, 1, cf(0, 0.7, 0), CORAL)
		b:lathe({ v2(0, 0.02), v2(0.62, 0.02) }, 18, ang(pi, 0, 0), IRON)
	end)
end
function Shapes.nozzle(): MeshPart?
	return Craft.piece("Nozzle", "plain", function(b)
		-- the spout looks along -z, the hose comes in behind and below
		b:tube(
			Mesh.curve({ v3(0, 0.06, -0.3), v3(0, 0.1, -0.8), v3(0, 0, -1.3), v3(0, -0.2, -1.72) }, 4),
			0.12,
			9,
			c(206, 200, 196)
		)
		b:lathe({ v2(0.2, 0), v2(0.24, 0.1), v2(0.2, 0.34) }, 12, cf(0, 0.07, -0.34) * ang(-pi / 2, 0, 0), BRASS)
		b:box(v3(0.4, 0.5, 0.94), 0.12, cf(0, 0.05, 0.08), CORAL)
		b:tube(Mesh.curve({ v3(0, 0, 0.44), v3(0, -0.12, 0.72), v3(0, -0.44, 0.94) }, 4), 0.2, 9, CORAL)
		-- the guard round the lever
		b:tube(
			Mesh.curve({ v3(0, -0.16, -0.32), v3(0, -0.66, -0.24), v3(0, -0.72, 0.3), v3(0, -0.4, 0.78) }, 4),
			0.055,
			6,
			IRON
		)
		b:tube({ v3(0, -0.2, -0.12), v3(0, -0.46, 0.1), v3(0, -0.5, 0.34) }, 0.06, 6, BRASS)
	end)
end
Shapes.TAIL = v3(0, -0.52, 0.98) -- of the nozzle: here the hose begins

-- ---------------------------------------------------------------- the little house for the kid in a hurry
local function loo(s: Set)
	local at = Shapes.LOO
	Block.new(s, at, {
		w = 6,
		h = 7.5,
		d = 5,
		peak = 4.2,
		skin = "clap",
		wall = TEAL,
		trim = CREAM,
		roof = { CORAL, c(190, 82, 66), c(216, 108, 80) },
		round = true,
		over = 1,
		row = 0.95,
		base = 0.7,
		holes = { { -1.62, 1.62, 0, 6.3 } },
		bare = { left = true, right = true },
	})
	s:put("wood", function(b)
		for _, x in { -1.82, 1.82 } do
			b:box(v3(0.44, 6.7, 0.5), 0.08, at * cf(x, 3.3, 0.12), CREAM)
		end
		b:box(v3(4.5, 0.5, 0.6), 0.1, at * cf(0, 6.56, 0.14), CREAM)
		b:box(v3(3.6, 0.24, 1.5), 0.06, at * cf(0, 0.14, 0.7), c(150, 104, 80))
	end)
	-- inside: a lit wall with a little shelf, seen while the door stands open
	s:put("inner", function(b)
		b:box(v3(3.6, 6.4, 0.1), 0.02, at * cf(0, 3.3, -2.6), c(214, 176, 130))
		for _, x in { -1.75, 1.75 } do
			b:box(v3(0.1, 6.4, 2.6), 0.02, at * cf(x, 3.3, -1.3), c(196, 158, 120))
		end
		b:box(v3(3.6, 0.1, 2.6), 0.02, at * cf(0, 0.1, -1.3), c(150, 110, 90))
		b:lathe(
			{ v2(0.5, 0), v2(0.62, 1.2), v2(0.8, 1.5), v2(0.5, 1.6), v2(0, 1.6) },
			14,
			at * cf(0, 0.1, -1.7),
			c(240, 226, 204)
		)
		b:box(v3(0.7, 0.5, 0.4), 0.1, at * cf(1.4, 3, -1.8), c(240, 226, 204))
	end)
	s:lamp((at * cf(0, 5.4, -1.2)).Position, 7, WARM, 0.9)
	-- the arm of the lamp over the door
	s:put("metal", function(b)
		b:tube(
			Mesh.curve({ at * v3(0, 8.2, 0.1), at * v3(0, 8.6, 0.8), at * v3(0, 8.4, 1.4), at * v3(0, 8.05, 1.5) }, 4),
			0.09,
			6,
			BRASS
		)
		b:lathe(
			{ v2(0.95, 0), v2(0.9, 0.08), v2(0.5, 0.42), v2(0.14, 0.56), v2(0, 0.58) },
			18,
			at * cf(0, 7.62, 1.5),
			CORAL
		)
	end)
	s:lamp((at * cf(0, 7, 1.8)).Position, 6, WARM, 0.5)
end
-- its door: hinge on the left, opens towards you. The moon in it is a hole
function Shapes.door(): MeshPart?
	return Craft.piece("LooDoor", "wood", function(b)
		for i = 0, 4 do
			b:box(v3(0.6, 6, 0.24), 0.05, cf(0.36 + i * 0.62, 3.2, 0), vary(CREAM, 0.9 + hash(i, 3) * 0.12))
		end
		for _, y in { 1.1, 5.3 } do
			b:box(v3(2.9, 0.44, 0.2), 0.05, cf(1.6, y, 0.2), CORAL)
		end
		b:blob(Vector3.one * 0.34, 1, cf(2.8, 3, 0.3), BRASS)
	end)
end
function Shapes.moon(): MeshPart?
	return Craft.piece("Moon", "glow", function(b)
		-- a crescent: a round line and a flatter one between the same two tips
		local n = 14
		local a0, a1 = 0.3 * pi, 1.7 * pi
		local p0, p1 = v2(cos(a0), sin(a0)), v2(cos(a1), sin(a1))
		local outer, inner = {}, {}
		for i = 0, n do
			local t = i / n
			local a = a0 + (a1 - a0) * t
			local m = p0:Lerp(p1, t) - v2(sin(t * pi) * 0.86, 0)
			outer[i] = b:vert(v3(cos(a), sin(a), 0) * 0.55, c(255, 214, 140))
			inner[i] = b:vert(v3(m.X, m.Y, 0) * 0.55, c(255, 214, 140))
		end
		for i = 0, n - 1 do
			Carve.face(b, outer[i], outer[i + 1], inner[i + 1], inner[i], Vector3.zAxis)
		end
	end, FLAT)
end
-- the bulb over the door: amber = free, red = busy
function Shapes.bulb(): MeshPart?
	return Craft.piece("Bulb", "glow", function(b)
		b:blob(v3(0.72, 0.8, 0.72), 2, CFrame.identity, Color3.new(1, 1, 1))
	end, FLAT)
end

-- ---------------------------------------------------------------- the shop: a round lit room, somebody is in there
local function kiosk(s: Set)
	local K = Shapes.KIOSK
	local N = 11
	local span = pi * 0.92 -- so far round you can look in
	local function on(a: number, r: number, y: number): CFrame
		-- a = 0 looks at the bus
		return cf(K) * ang(0, -pi / 2 + a, 0) * cf(0, y, r)
	end
	s:put("plain", function(b)
		b:lathe(
			{ v2(6.3, 0), v2(6.3, 0.5), v2(6.05, 0.6), v2(6.05, 2.3), v2(6.35, 2.4), v2(6.35, 2.75), v2(5.6, 2.8) },
			40,
			cf(K),
			{
				c(120, 104, 108),
				c(120, 104, 108),
				TEAL,
				TEAL,
				CREAM,
				CREAM,
				CREAM,
			}
		)
		b:lathe(
			{
				v2(5.6, 6.9),
				v2(6.2, 6.95),
				v2(6.2, 8),
				v2(7.3, 8.05),
				v2(7.5, 8.2),
				v2(7.5, 8.8),
				v2(7.2, 9),
				v2(0, 9.6),
			},
			40,
			cf(K),
			{
				CREAM,
				CREAM,
				CREAM,
				CREAM,
				CORAL,
				CORAL,
				CREAM,
				CREAM,
			}
		)
		for i = 0, N do
			local a = -span / 2 + i / N * span
			b:box(v3(0.26, 4.3, 0.3), 0.05, on(a, 6, 4.85), CREAM)
		end
		-- behind it is a plain wall
		for i = 0, 9 do
			local a = span / 2 + (i + 0.5) / 10 * (2 * pi - span)
			b:box(v3(2.3, 4.4, 0.4), 0.02, on(a, 5.9, 4.85), TEAL)
		end
	end)
	s:put("inner", function(b)
		for i = 0, N - 1 do
			local a = -span / 2 + (i + 0.5) / N * span
			Pane.lit(b, on(a, 5.7, 4.85), 1.62, 4.2, {
				lamp = v2(0, 1.4),
				warm = c(255, 206, 132),
				k = 1.1,
			})
		end
		-- a shelf with jars, in three colours that say nothing
		local jars = { c(214, 96, 70), c(236, 178, 84), c(120, 154, 150), c(230, 200, 150), c(176, 96, 110) }
		for i = 0, 25 do
			local a = -span / 2 + 0.1 + i / 25 * (span - 0.2)
			local k = hash(i, 4)
			if math.abs(a + 0.18) > 0.26 then
				b:lathe({
					v2(0.22, 0),
					v2(0.24, 0.1),
					v2(0.24, 0.5 + k * 0.3),
					v2(0.14, 0.62 + k * 0.3),
					v2(0.16, 0.74 + k * 0.3),
					v2(0, 0.76 + k * 0.3),
				}, 8, on(a, 5.78, 2.86), vary(jars[math.floor(k * 4.99) + 1], 0.9))
			end
		end
		-- the one who works here looks out
		Pane.who(b, on(-0.2, 5.74, 3), "hedgehog", 1.55)
	end)
	s:put("glow", function(b)
		ring(b, K + v3(0, 8.5, 0), 7.62, 0.11, ROSE, 44)
	end, nil, FLAT)
	s:lamp(K + v3(-6, 5, 0), 9, WARM, 0.5)
	s:lamp(K + v3(0, 5.6, 0), 9, WARM, 0.75)
end

-- ---------------------------------------------------------------- a machine full of snacks
local SNACK = facing(30.4, 17.4) * ang(0, -0.34, 0)
Shapes.SNACK = SNACK
local function snacks(s: Set)
	local at = SNACK
	s:put("plain", function(b)
		b:box(v3(3.7, 6.7, 0.5), 0.14, at * cf(0, 3.45, -2), vary(CORAL, 0.8))
		b:box(v3(0.44, 6.7, 2.4), 0.14, at * cf(-1.66, 3.45, -0.9), CORAL)
		b:box(v3(0.95, 6.7, 2.4), 0.14, at * cf(1.4, 3.45, -0.9), CORAL)
		b:box(v3(3.7, 1.5, 2.4), 0.14, at * cf(0, 0.86, -0.9), CORAL)
		b:box(v3(3.7, 0.4, 2.4), 0.14, at * cf(0, 6.6, -0.9), CORAL)
		b:box(v3(1.5, 0.56, 0.2), 0.06, at * cf(-0.35, 1, 0.24), DARK)
		b:box(v3(1.7, 0.12, 0.3), 0.03, at * cf(-0.35, 1.34, 0.32), BRASS)
		for i = 0, 3 do
			b:box(v3(2.2, 0.1, 1.1), 0.03, at * cf(-0.34, 1.8 + i * 1.14, -0.55), BRASS)
		end
		for _, x in { -1.4, 1.4 } do
			b:box(v3(0.4, 0.3, 0.4), 0.05, at * cf(x, 0.1, -0.1), DARK)
			b:box(v3(0.4, 0.3, 0.4), 0.05, at * cf(x, 0.1, -1.6), DARK)
		end
		-- where the coin goes in
		b:box(v3(0.36, 0.5, 0.1), 0.03, at * cf(1.42, 3.4, 0.33), BRASS)
	end)
	s:put("inner", function(b)
		b:box(v3(2.4, 4.6, 0.1), 0.02, at * cf(-0.34, 4.05, -1.6), c(246, 214, 160))
		local cols = { c(226, 126, 62), c(206, 78, 66), c(240, 196, 104), c(150, 112, 78), c(120, 150, 160) }
		for r = 0, 3 do
			for k = 0, 3 do
				local x, y = -1.12 + k * 0.52, 1.86 + r * 1.14
				local col = vary(cols[(r * 2 + k) % 5 + 1], 0.95)
				local p = at * cf(x, y, -0.35)
				if (r + k) % 3 == 0 then
					-- a carrot, standing on its head
					b:lathe({ v2(0.05, 0), v2(0.18, 0.5), v2(0.12, 0.62), v2(0, 0.62) }, 8, p, c(232, 128, 58))
					b:blob(v3(0.24, 0.26, 0.24), 1, p * cf(0, 0.72, 0), c(140, 150, 70))
				elseif (r + k) % 3 == 1 then
					-- an acorn
					b:blob(v3(0.36, 0.5, 0.36), 1, p * cf(0, 0.26, 0), c(206, 146, 86))
					b:blob(v3(0.44, 0.24, 0.44), 1, p * cf(0, 0.5, 0), c(140, 92, 62))
				else
					b:box(v3(0.4, 0.62, 0.3), 0.06, p * cf(0, 0.31, 0) * ang(0, 0.2, 0), col)
				end
			end
		end
	end)
	s:lamp((at * cf(-0.3, 5, 0)).Position, 5, WARM, 1)
	s:put("glow", function(b)
		-- a tube round the glass and three round buttons
		local pts = {}
		for i, q in Carve.rounded(-1.5, 0.84, 1.66, 6.32, 0.4, 4) do
			pts[i] = at * v3(q.X, q.Y, 0.32)
		end
		table.insert(pts, pts[1])
		b:tube(pts, 0.07, 6, ROSE)
		for i = 0, 2 do
			b:blob(v3(0.3, 0.3, 0.16), 1, at * cf(1.42, 4.3 + i * 0.5, 0.33), AMBER)
		end
	end, nil, FLAT)
end

-- ---------------------------------------------------------------- what stands around
local function around(s: Set)
	s:put("plain", function(b)
		-- a stack of tyres, one leans on it
		for i = 0, 2 do
			Hall.tyre(
				b,
				cf(30.6 + hash(i, 1) * 0.3, 0.6 + i * 0.86, -0.4 + hash(i, 2) * 0.3) * ang(0, i, 0),
				1.45,
				0.84
			)
		end
		Hall.tyre(b, cf(28.86, 1.5, 0) * ang(0, 0.2, 0) * ang(0, 0, pi / 2 - 0.24), 1.45, 0.8)
		-- a tub in which somebody planted flowers
		for _, p in { v3(16.6, 0, 22.4), v3(24.6, 0, -15.4) } do
			b:lathe(
				{
					v2(1.1, 0),
					v2(1.3, 0.2),
					v2(1.2, 0.9),
					v2(1.3, 1.6),
					v2(1.34, 1.7),
					v2(1.1, 1.72),
					v2(1, 1.4),
					v2(0, 1.4),
				},
				20,
				cf(p),
				{
					TEAL,
					TEAL,
					CREAM,
					TEAL,
					BRASS,
					BRASS,
					DARK,
					DARK,
				}
			)
		end
	end)
	for i, p in { v3(16.6, 1.5, 22.4), v3(24.6, 1.5, -15.4) } do
		Yard.bush(s, p, 1.25, c(104, 132, 76), c(236, 150, 120), i)
	end
	-- a bench to breathe out on, its back to the shop
	s:put("wood", function(b)
		local at = facing(28.4, 6.4)
		for i = 0, 2 do
			b:box(v3(6.4, 0.22, 0.6), 0.07, at * cf(0, 1.7, 0.9 - i * 0.68), vary(CORAL, 0.92 + i * 0.05))
			b:box(v3(6.4, 0.56, 0.2), 0.07, at * cf(0, 2.4 + i * 0.68, -0.78 - i * 0.1), vary(CORAL, 0.98 + i * 0.04))
		end
	end)
	s:put("metal", function(b)
		local at = facing(28.4, 6.4)
		for _, x in { -2.6, 2.6 } do
			b:tube(
				Mesh.curve({ at * v3(x, 0, 1.1), at * v3(x, 1.5, 1), at * v3(x, 1.54, -0.6), at * v3(x, 4, -1.12) }, 4),
				0.13,
				6,
				IRON
			)
			b:tube({ at * v3(x, 1.5, -0.6), at * v3(x, 0, -1) }, 0.13, 6, IRON)
		end
	end)
	-- a low hedge closes the yard towards the dark
	for i = 0, 9 do
		local a = i / 9
		local z = -20 + a * 46
		local x = 45 - 5 * (2 * a - 1) ^ 2
		Yard.bush(s, v3(x, -0.4, z), 2.3 + hash(i, 6) * 0.8, c(84, 104, 74), nil, i + 7)
	end
	Yard.tree(s, v3(44, -0.5, -14), { col = c(150, 118, 62), tall = 17, wide = 13, seed = 4 })
	Yard.tree(s, v3(45.5, -0.5, 24), { col = c(126, 118, 70), tall = 15, wide = 12, seed = 9 })
end

-- ---------------------------------------------------------------- the sign on its tall post
Shapes.DISC, Shapes.BOARD = 27.6, 20.6 -- how high
local function sign(s: Set)
	local at = Shapes.SIGN
	s:put("metal", function(b)
		b:lathe(
			{
				v2(1.3, 0),
				v2(1.3, 0.5),
				v2(0.8, 0.9),
				v2(0.52, 1.5),
				v2(0.44, 12),
				v2(0.36, 32),
				v2(0.5, 32.2),
				v2(0, 32.8),
			},
			16,
			at * cf(0, 0, -0.7),
			{
				CORAL,
				CORAL,
				CORAL,
				CREAM,
				CREAM,
				CREAM,
				BRASS,
				BRASS,
			}
		)
	end)
	s:put("plain", function(b)
		local lie = at * cf(0, Shapes.DISC, 0) * ang(pi / 2, 0, 0)
		b:lathe(
			{
				v2(0, -0.5),
				v2(4.2, -0.5),
				v2(4.7, -0.3),
				v2(4.8, 0),
				v2(4.7, 0.3),
				v2(4.3, 0.36),
				v2(4.2, 0.2),
				v2(0, 0.2),
			},
			44,
			lie,
			{
				TEAL,
				TEAL,
				CORAL,
				CORAL,
				CORAL,
				CREAM,
				c(58, 84, 96),
				c(74, 106, 112),
			}
		)
		-- the board with the name
		b:extrude(Carve.rounded(-6.3, 6.3, -1.7, 1.7, 1.5, 6), 0.8, 0.14, at * cf(0, Shapes.BOARD, 0), CORAL)
		-- the arrow that bends down to the yard: into the picture on the right
		local bend =
			Mesh.curve({ v3(6.1, 20.4, 0), v3(9.4, 19.6, 0), v3(10.6, 16.6, 0), v3(9, 13.8, 0), v3(6.6, 12.6, 0) }, 5)
		local rings = {}
		for i, p in bend do
			local d = (bend[math.min(i + 1, #bend)] - bend[math.max(i - 1, 1)]).Unit
			local n = v3(-d.Y, d.X, 0)
			rings[i] = {
				at * (p + n * 0.75 + v3(0, 0, 0.3)),
				at * (p - n * 0.75 + v3(0, 0, 0.3)),
				at * (p - n * 0.75 - v3(0, 0, 0.3)),
				at * (p + n * 0.75 - v3(0, 0, 0.3)),
			}
		end
		local e, d = bend[#bend], (bend[#bend] - bend[#bend - 1]).Unit
		local n = v3(-d.Y, d.X, 0)
		b:loft(rings, CREAM)
		b:extrude(
			{ v2(1.9, 0), v2(-0.4, 1.7), v2(-0.4, -1.7) },
			0.6,
			0.1,
			at * CFrame.fromMatrix(e, d, n, d:Cross(n)),
			CREAM
		)
	end)
	s:put("glow", function(b)
		local mid = at * cf(0, Shapes.DISC, 0.42)
		ring(b, mid.Position, 4.42, 0.15, AMBER, 52, mid.Rotation * ang(pi / 2, 0, 0))
		-- the drop, with the face of the pump
		local out = {}
		for i = 0, 27 do
			local a = i / 28 * 2 * pi
			local up = math.max(0, sin(a))
			out[i + 1] = v2(cos(a) * 2.1 * (1 - 0.62 * up ^ 2.4), sin(a) * 2 + 1.35 * up ^ 6 - 0.45)
		end
		b:extrude(out, 0.24, 0.06, at * cf(0, Shapes.DISC, 0.34), c(255, 196, 112))
		-- a tube along the edge of the board
		local pts = {}
		for i, q in Carve.rounded(-6, 6, -1.42, 1.42, 1.25, 6) do
			pts[i] = at * v3(q.X, Shapes.BOARD + q.Y, 0.46)
		end
		table.insert(pts, pts[1])
		b:tube(pts, 0.1, 6, AMBER)
	end, nil, FLAT)
	s:put("soft", function(b)
		local f = at * cf(0, Shapes.DISC - 0.45, 0.5)
		for _, x in { -0.7, 0.7 } do
			b:blob(v3(0.46, 0.66, 0.2), 1, f * cf(x, 0.3, 0), c(84, 48, 48))
		end
		local pts = {}
		for i = 0, 12 do
			pts[i + 1] = f * (Shapes.smile(i / 12, 1.02) + v3(0, 0.15, 0))
		end
		b:tube(pts, 0.11, 6, c(84, 48, 48))
	end, nil, FLAT)
end
-- the bulbs in the arrow, from the board to its tip
function Shapes.bulbs(): { CFrame }
	local out = {}
	local bend =
		Mesh.curve({ v3(6.1, 20.4, 0), v3(9.4, 19.6, 0), v3(10.6, 16.6, 0), v3(9, 13.8, 0), v3(6.6, 12.6, 0) }, 5)
	for i = 3, #bend, 2 do
		table.insert(out, Shapes.SIGN * cf(bend[i] + v3(0, 0, 0.36)))
	end
	return out
end

function Shapes.moth(): MeshPart?
	return Craft.piece("Moth", "soft", function(b)
		for _, e in { -1, 1 } do
			local a, d, f =
				b:vert(v3(0, 0, -0.14), c(250, 226, 188)),
				b:vert(v3(e * 0.36, 0.14, -0.2), c(230, 196, 150)),
				b:vert(v3(e * 0.2, 0.08, 0.2), c(240, 210, 170))
			b:tri(a, d, f)
			b:tri(a, f, d)
		end
	end, FLAT)
end
-- a spot of light on water, soft at its edge. Neon has no edge of its own, so the colour goes down to that of the water
function Shapes.spot(): MeshPart?
	return Craft.piece("Spot", "glow", function(b)
		b:lathe({ v2(1, 0), v2(0.72, 0), v2(0.4, 0), v2(0, 0) }, 20, nil, {
			c(20, 17, 24),
			c(74, 58, 54),
			c(190, 150, 108),
			c(232, 190, 136),
		})
	end, FLAT)
end
-- the roof as the puddles see it from below, flat, 1 stud = 1 stud
function Shapes.under(): MeshPart?
	return Craft.piece("Under", "glow", function(b)
		local prof, cols = {}, {}
		local n = 44
		for i = 0, n do
			local r = 9.6 * (1 - i / n)
			local col = c(20, 17, 24)
			if r < 9.2 then
				col = c(66, 48, 42)
			end
			for _, q in Shapes.RINGS do
				local near = math.clamp(1 - math.abs(r - (q[1] :: number)) / 0.55, 0, 1)
				col = col:Lerp(vary(q[2] :: Color3, 0.92), near ^ 1.3)
			end
			local rim = math.clamp(1 - math.abs(r - 9.25) / 0.36, 0, 1)
			col = col:Lerp(vary(AMBER, 0.9), rim)
			prof[i + 1], cols[i + 1] = v2(r, 0), col
		end
		b:lathe(prof, 40, nil, cols)
	end, FLAT)
end
-- what runs over: all colours of a snail's trail
function Shapes.oil(): MeshPart?
	return Craft.piece("Oil", "soft", function(b)
		local cols = {
			c(96, 82, 128),
			c(120, 98, 150),
			c(196, 122, 150),
			c(232, 172, 104),
			c(150, 160, 150),
			c(104, 138, 172),
			c(150, 108, 158),
			c(214, 140, 140),
			c(236, 190, 130),
		}
		local n = #cols
		local rows = {}
		for j = 1, n do
			local r = 1 - (j - 1) / (n - 1)
			local row = {}
			for i = 1, 36 do
				local a = -i / 36 * 2 * pi
				local w = 1 + 0.12 * sin(a * 3 + 1) + 0.08 * sin(a * 5) + 0.05 * sin(a * 9 + j)
				row[i] = v3(cos(a) * r * w, 0, sin(a) * r * w)
			end
			rows[j] = row
		end
		b:loft(rows, cols, false, false)
	end, FLAT)
end

function Shapes.carve(s: Set)
	roof(s)
	pump(s)
	loo(s)
	kiosk(s)
	snacks(s)
	around(s)
	sign(s)
end

return Shapes
