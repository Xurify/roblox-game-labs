--!strict
-- SculptOut: the locomotive, the station and the frozen country outside, built from code.
local Mesh = require(script.Parent.Parent.Kit.Mesh)
local P = require(script.Parent.Palette)
local face = require(script.Parent.Sculpt).face

local V = Vector3.new
local V2 = Vector2.new
local CF = CFrame.new
local ANG = CFrame.Angles
local rad = math.rad

local PLASTIC = Enum.Material.SmoothPlastic
local METAL = Enum.Material.Metal
local WOOD = Enum.Material.Wood

local function sheet(
	b: Mesh.Builder,
	w: number,
	d: number,
	nx: number,
	nz: number,
	height: (number, number) -> number,
	tint: (Vector3) -> Color3
)
	b:sheet(w, d, nx, nz, function(x: number, z: number): (number, Color3?)
		local y = height(x, z)
		return y, tint(V(x, y, z))
	end)
end

local jobs: { [string]: () -> MeshPart? } = {}
local SculptOut = { jobs = jobs }

local AXIS = CF(0, 9.6, 0) * ANG(0, 0, rad(90)) -- lathe height runs towards the nose

-- Locomotive. Local origin: rail level, centre of the boiler. The nose points along -x.
function jobs.locoBoiler()
	local b = Mesh.new()
	local g, d = P.Lacquer, P.LacquerDark
	b:lathe({ V2(5.9, -19), V2(5.9, -9), V2(5.5, -7.6), V2(5.4, 8.4) }, 40, AXIS, g)
	-- running boards and valances
	for _, s in { -1, 1 } do
		b:box(V(37, 0.4, 2.4), 0.12, CF(0.5, 6.4, s * 6.9), d)
		b:box(V(37, 1.5, 0.3), 0.08, CF(0.5, 5.8, s * 7.9), g)
		b:box(V(6, 3.4, 2), 0.2, CF(11, 8.2, s * 6.6), g)
	end
	b:lathe({ V2(1.9, 0), V2(1.8, 1), V2(1.7, 2.4), V2(1.2, 3.2), V2(0, 3.5) }, 24, CF(-2.5, 14.4, 0), g)
	b:shade({ low = 0.6, high = 1.12, under = 0.25 })
	return b:build({ material = PLASTIC, smooth = 45, name = "LocoBoiler", reflectance = 0.1 })
end
function jobs.locoIron()
	local b = Mesh.new()
	local i, l = P.Iron, P.IronLight
	b:lathe(
		{ V2(5.55, 8.2), V2(5.55, 16.4), V2(5.2, 16.9), V2(4.6, 17), V2(4.4, 17.5), V2(2.6, 18.1), V2(0, 18.4) },
		40,
		AXIS,
		i
	)
	for k = 0, 23 do
		local a = k / 24 * 2 * math.pi
		b:blob(V(0.2, 0.2, 0.2), 1, CF(-17, 9.6 + math.sin(a) * 4.95, math.cos(a) * 4.95), l)
	end
	-- funnel with a flared rim
	b:lathe(
		{ V2(2.3, 0), V2(1.6, 0.9), V2(1.45, 3.2), V2(1.9, 5.2), V2(2.4, 5.7), V2(2.35, 6.2), V2(1.6, 6.1), V2(1.4, 4) },
		26,
		CF(-12.5, 14.6, 0),
		i
	)
	-- frame, cylinders, buffer beam
	b:box(V(38, 2, 6), 0.2, CF(1, 4, 0), i)
	for _, s in { -1, 1 } do
		b:lathe(
			{ V2(0, 0), V2(1.7, 0), V2(1.9, 0.4), V2(1.9, 6.2), V2(1.7, 6.6), V2(0, 6.6) },
			22,
			CF(-9, 3.6, s * 6.4) * ANG(0, 0, rad(90)),
			i
		)
		b:tube(Mesh.curve({ V(-13, 13, s * 4), V(-13, 10, s * 6.2), V(-12, 5.5, s * 6.5) }, 5), 0.6, 8, i)
		b:lathe(
			{ V2(0.4, 0), V2(0.4, 1.6), V2(1.25, 1.7), V2(1.3, 2), V2(0, 2.15) },
			18,
			CF(-18.6, 5, s * 5) * ANG(0, 0, rad(90)),
			l
		)
		for k = 0, 2 do
			b:box(V(1.8, 0.2, 1.2), 0.06, CF(-17.2, 1.6 + k * 1.7, s * 7.3), l)
		end
	end
	-- cow-catcher
	for k = -5, 5 do
		local z = k * 1.25
		local reach = 26.5 - math.abs(z) * 0.75
		b:tube({ V(-18.4, 3.6, z * 0.96), V(-reach, 0.9, z) }, 0.3, 6, l)
	end
	b:tube({ V(-21.8, 0.9, -6.4), V(-26.5, 0.9, 0), V(-21.8, 0.9, 6.4) }, 0.36, 7, l)
	b:shade({ low = 0.75, high = 1.35 })
	return b:build({ material = METAL, smooth = 40, name = "LocoIron", reflectance = 0.05 })
end
function jobs.locoBrass()
	local b = Mesh.new()
	local c, l = P.Brass, P.BrassLight
	for _, h in { -14, -8.4, -2, 4, 8.3 } do
		local r = if h < -8 then 6 else 5.6
		b:lathe({ V2(r - 0.1, h - 0.2), V2(r, h - 0.16), V2(r, h + 0.16), V2(r - 0.1, h + 0.2) }, 40, AXIS, c)
	end
	-- dome caps, chimney ring, sand dome
	b:lathe({ V2(2.1, 0), V2(1.85, 0.35), V2(1.8, 2.2), V2(1.4, 3.1), V2(0, 3.6) }, 26, CF(5.5, 14.6, 0), l)
	b:lathe({ V2(2.38, 0), V2(2.55, 0.12), V2(2.55, 0.5), V2(2.38, 0.6) }, 26, CF(-12.5, 20.2, 0), l)
	b:lathe({ V2(1.95, 0), V2(1.98, 0.3), V2(1.8, 0.4) }, 24, CF(-2.5, 14.6, 0), c)
	-- smokebox door: ring, hinge straps, handwheel
	local ring, wheel = {}, {}
	for k = 0, 28 do
		local a = k / 28 * 2 * math.pi
		ring[k + 1] = V(-17.35, 9.6 + math.sin(a) * 4.45, math.cos(a) * 4.45)
		wheel[k + 1] = V(-19, 9.6 + math.sin(a) * 0.9, math.cos(a) * 0.9)
	end
	b:tube(ring, 0.2, 7, c)
	b:tube(wheel, 0.16, 6, l)
	for k = 0, 1 do
		b:tube({ V(-19, 9.6 - 0.9 * k, -0.9 * (1 - k)), V(-19, 9.6 + 0.9 * k, 0.9 * (1 - k)) }, 0.1, 5, l)
	end
	for _, y in { 7.6, 11.6 } do
		b:tube(Mesh.curve({ V(-17.6, y, 4), V(-18.1, y, 2), V(-18.3, y, 0.2) }, 3), 0.17, 6, c)
	end
	-- handrails with stanchions
	for _, s in { -1, 1 } do
		b:tube({ V(18, 12.6, s * 5.4), V(-8, 12.6, s * 5.2), V(-16.8, 12.6, s * 5) }, 0.13, 6, l)
		for x = -14, 16, 6 do
			b:blob(V(0.26, 0.26, 0.26), 1, CF(x, 12.6, s * 5.15), c)
		end
		b:box(V(37, 0.18, 0.2), 0.05, CF(0.5, 6.5, s * 8.05), c)
		b:box(V(37, 0.18, 0.2), 0.05, CF(0.5, 5.1, s * 8.05), c)
	end
	-- bell in its cradle
	b:tube(
		Mesh.curve({ V(1.4, 14.8, -1), V(1.4, 17.3, -0.9), V(1.4, 17.6, 0), V(1.4, 17.3, 0.9), V(1.4, 14.8, 1) }, 4),
		0.14,
		6,
		c
	)
	b:lathe({ V2(0.95, 15.5), V2(0.8, 15.8), V2(0.55, 16.7), V2(0, 17.1) }, 18, CF(1.4, 0, 0), l)
	-- headlamp body
	b:lathe(
		{ V2(0, 14.4), V2(1.55, 14.5), V2(1.75, 16.6), V2(1.55, 16.9), V2(1.45, 16.6) },
		26,
		CF(0, 17, 0) * ANG(0, 0, rad(90)),
		c
	)
	b:lathe({ V2(0.7, 0), V2(0.45, 0.4), V2(0.5, 1), V2(0, 1.2) }, 14, CF(-15.5, 18.6, 0), l)
	b:box(V(2, 1.4, 1), 0.1, CF(-15.5, 15.2, 0), c)
	return b:build({ material = METAL, smooth = 45, name = "LocoBrass", reflectance = 0.18 })
end
function jobs.locoRed()
	local b = Mesh.new()
	b:box(V(1, 2.6, 15.4), 0.16, CF(-18, 4.6, 0), P.Red)
	b:shade({ low = 0.7, high = 1.1 })
	return b:build({ material = PLASTIC, name = "LocoRed", reflectance = 0.05 })
end

-- Spoked driving wheel, axis along z, radius r.
local function wheelMesh(r: number, spokes: number, color: Color3): Mesh.Builder
	local b = Mesh.new()
	local z = ANG(rad(90), 0, 0)
	b:lathe({
		V2(r - 0.42, -0.35),
		V2(r + 0.16, -0.35),
		V2(r + 0.16, -0.2),
		V2(r, -0.1),
		V2(r, 0.35),
		V2(r - 0.42, 0.35),
		V2(r - 0.42, -0.35),
	}, 30, z, P.IronLight)
	b:lathe({ V2(0, -0.45), V2(r * 0.24, -0.45), V2(r * 0.24, 0.45), V2(0, 0.5) }, 14, z, color)
	for k = 0, spokes - 1 do
		local a = k / spokes * 2 * math.pi
		local d = V(math.cos(a), math.sin(a), 0)
		b:tube({ d * r * 0.15, d * (r - 0.3) }, 0.15, 5, color)
	end
	-- counterweight and crank pin
	b:box(V(r * 1.1, r * 0.42, 0.5), 0.1, CF(0, -r * 0.62, 0), color)
	b:lathe({ V2(0.28, -0.9), V2(0.28, 0.9), V2(0, 0.95) }, 10, CF(0, r * 0.5, 0) * z, P.Brass)
	return b
end
function jobs.driver()
	return wheelMesh(2.7, 14, P.Red:Lerp(P.Velvet, 0.45)):build({ material = METAL, smooth = 40, name = "Driver" })
end
function jobs.wheel()
	return wheelMesh(1.5, 9, P.Iron):build({ material = METAL, smooth = 40, name = "Wheel" })
end
function jobs.rod()
	local b = Mesh.new()
	b:box(V(13.4, 0.62, 0.3), 0.1, nil, P.IronLight)
	for x = -1, 1 do
		b:lathe(
			{ V2(0, -0.25), V2(0.62, -0.25), V2(0.62, 0.25), V2(0, 0.25) },
			14,
			CF(x * 6.2, 0, 0) * ANG(rad(90), 0, 0),
			P.Brass
		)
	end
	return b:build({ material = METAL, smooth = 40, name = "Rod", reflectance = 0.15 })
end
function jobs.bogie()
	local b = Mesh.new()
	b:box(V(22, 1.4, 9), 0.2, CF(0, 2.8, 0), P.Iron)
	for _, x in { -7.5, 7.5 } do
		for _, s in { -1, 1 } do
			b:box(V(6.4, 0.8, 0.5), 0.12, CF(x, 1.9, s * 5.6), P.IronLight)
			b:box(V(1.6, 1.3, 0.6), 0.14, CF(x, 2.4, s * 5.6), P.Iron)
		end
	end
	for _, s in { -1, 1 } do
		b:lathe(
			{ V2(0, -2.6), V2(0.9, -2.5), V2(0.95, 2.5), V2(0, 2.6) },
			14,
			CF(0, 1.8, s * 4) * ANG(0, 0, rad(90)),
			P.LacquerDark
		)
	end
	return b:build({ material = METAL, smooth = 40, name = "Bogie" })
end
function jobs.steps()
	local b = Mesh.new()
	for k = 0, 2 do
		b:box(V(4.6, 0.24, 1), 0.06, CF(0, 3.9 - k * 1.2, 0.5 + k * 0.1), P.IronLight)
	end
	for _, s in { -1, 1 } do
		b:tube(Mesh.curve({ V(s * 2.6, 4, 0.5), V(s * 2.7, 8, 0.7), V(s * 2.6, 12, 0.4) }, 4), 0.12, 6, P.BrassLight)
	end
	return b:build({ material = METAL, smooth = 40, name = "Steps" })
end
-- Track panel, 60 studs of rails and sleepers half buried in snow.
function jobs.track()
	local b = Mesh.new()
	for k = 0, 14 do
		b:box(V(1.3, 0.5, 12.5), 0.12, CF(-28 + k * 4, 0, 0), P.MahoganyDark:Lerp(P.SnowShade, 0.3))
	end
	for _, s in { -1, 1 } do
		b:box(V(60, 0.7, 0.5), 0.1, CF(0, 0.3, s * 4.4), P.IronLight:Lerp(P.Snow, 0.25))
	end
	return b:build({ material = PLASTIC, name = "Track", reflectance = 0.05 })
end

-- Country ------------------------------------------------------------------------------------
local NEEDLE = Color3.fromRGB(38, 74, 84)
local NEEDLE_DARK = Color3.fromRGB(20, 42, 60)
local function pine(seed: number, h: number, w: number, snow: number): Mesh.Builder
	local b = Mesh.new()
	local rng = Random.new(seed)
	b:lathe({ V2(w * 0.12, -2), V2(w * 0.09, h * 0.2), V2(0, h * 0.3) }, 6, nil, P.MahoganyDark)
	local tiers = 6
	for i = 0, tiers - 1 do
		local t = i / tiers
		local y = h * (0.12 + 0.8 * t)
		local r = w * (1 - t) ^ 0.85 * rng:NextNumber(0.9, 1.08)
		local n = 9
		local spin = rng:NextNumber(0, 6)
		local drop = h * 0.075
		local top = b:vert(V(0, y + h * 0.26, 0), P.Snow:Lerp(NEEDLE, 0.25))
		local mids, tips, unders = {}, {}, {}
		for k = 0, n * 2 - 1 do
			local a = spin + k / (n * 2) * 2 * math.pi
			local long = k % 2 == 0
			local rr = r * (if long then rng:NextNumber(0.94, 1.08) else 0.66)
			local d = V(math.cos(a), 0, math.sin(a))
			mids[k] =
				b:vert(d * rr * 0.55 + V(0, y + h * 0.1, 0), P.Snow:Lerp(NEEDLE, 1 - snow * (if long then 1 else 0.55)))
			tips[k] = b:vert(
				d * rr + V(0, y - (if long then drop else 0), 0),
				if long then P.Snow:Lerp(NEEDLE, 0.62 - snow * 0.4) else NEEDLE_DARK
			)
			unders[k] = b:vert(d * rr * 0.3 + V(0, y - drop * 0.2, 0), NEEDLE_DARK)
		end
		for k = 0, n * 2 - 1 do
			local j = (k + 1) % (n * 2)
			b:tri(top, mids[j], mids[k])
			b:quad(mids[k], mids[j], tips[j], tips[k])
			b:quad(tips[k], tips[j], unders[j], unders[k])
		end
	end
	return b
end
function jobs.pineA()
	return pine(3, 26, 7.5, 0.75):build({ material = PLASTIC, smooth = 25, name = "PineA" })
end
function jobs.pineB()
	return pine(8, 34, 8, 0.6):build({ material = PLASTIC, smooth = 25, name = "PineB" })
end
function jobs.pineC()
	return pine(21, 17, 6.4, 0.95):build({ material = PLASTIC, smooth = 25, name = "PineC" })
end

-- Ground beside the line: z runs away from the track. Flat near the rails, then rolling banks.
local function ground(seed: number, bank: number, dip: number): MeshPart?
	local b = Mesh.new()
	local function h(x: number, z: number): number
		local d = z + 75 -- 0 at the rails
		local rise = math.clamp((d - 26) / 60, 0, 1)
		local edge = math.cos(x / 120 * math.pi) ^ 2 -- the seam between chunks is always level
		local n = math.noise(x / 34, d / 30, seed) * 9 + math.noise(x / 12, d / 11, seed + 9) * 2.4
		return -0.4
			+ rise * bank
			+ rise * n * edge
			- dip * edge * rise
			+ (if d < 26 then math.noise(x / 9, d / 7, seed) * 0.5 * edge else 0)
	end
	sheet(
		b,
		121,
		150,
		22,
		20,
		h,
		function(pos: Vector3): Color3
			local n = math.noise(pos.X / 16, pos.Z / 10, seed + 4)
			return P.Snow:Lerp(P.SnowShade, math.clamp(0.28 + n * 0.6 - pos.Y * 0.006, 0, 0.8))
		end :: any
	)
	return b:build({ material = PLASTIC, smooth = 60, name = "Ground" })
end
function jobs.groundA()
	return ground(1.3, 12, 0)
end
function jobs.groundB()
	return ground(7.7, 22, 0)
end
function jobs.groundLake()
	return ground(4.1, 0, 5)
end

function jobs.cliff()
	local b = Mesh.new()
	b:blob(V(34, 40, 16), 3, CF(0, 12, 0), Color3.fromRGB(58, 70, 104), Mesh.rough(0.34, 0.12, 5))
	b:blob(V(20, 26, 14), 3, CF(-30, 6, -6), Color3.fromRGB(52, 64, 98), Mesh.rough(0.34, 0.14, 12))
	b:blob(V(18, 20, 12), 3, CF(32, 4, -8), Color3.fromRGB(56, 68, 100), Mesh.rough(0.36, 0.15, 19))
	b:paint(function(pos: Vector3, color: Color3): Color3
		local n = math.noise(pos.X / 7, pos.Y / 5, pos.Z / 7)
		return color:Lerp(P.Snow, math.clamp((pos.Y - 24) / 20 + n * 1.1, 0, 0.92))
	end)
	return b:build({ material = PLASTIC, smooth = 0, name = "Cliff" })
end

local function cottage(w: number, d: number, h: number, wall: Color3, seed: number): Mesh.Builder
	local b = Mesh.new()
	local lit = Color3.fromRGB(255, 196, 104)
	b:box(V(w, h, d), 0.15, CF(0, h / 2, 0), wall)
	b:box(V(w + 0.5, 1.6, d + 0.5), 0.2, CF(0, 0.6, 0), P.IronLight)
	for _, x in { -w / 2, -w / 6, w / 6, w / 2 } do
		b:box(V(0.5, h, 0.4), 0.06, CF(x, h / 2, -d / 2 - 0.1), P.MahoganyDark)
	end
	b:box(V(w, 0.5, 0.4), 0.06, CF(0, h - 0.3, -d / 2 - 0.1), P.MahoganyDark)
	-- gabled roof deep in snow
	local rh = d * 0.62
	for _, s in { -1, 1 } do
		b:box(
			V(w + 3, 1, (d / 2 + 1.8) * 1.28),
			0.35,
			CF(0, h + rh * 0.42, s * (d / 4 + 0.4)) * ANG(s * rad(38), 0, 0),
			P.Snow:Lerp(P.SnowShade, 0.3)
		)
	end
	for _, s in { -1, 1 } do
		local x = s * w / 2
		face(b, V(x, h, -d / 2), V(x, h, d / 2), V(x, h + rh, 0.1), V(x, h + rh, -0.1), V(s, 0, 0), wall)
	end
	b:box(V(2, 6, 2), 0.2, CF(w * 0.28, h + rh * 0.8, 0.6), Color3.fromRGB(112, 74, 66))
	b:box(V(2.6, 0.7, 2.6), 0.25, CF(w * 0.28, h + rh * 0.8 + 3.2, 0.6), P.Snow)
	for i, x in { -w / 3, w / 3 } do
		if (i + seed) % 3 ~= 0 then
			b:box(V(w * 0.2, h * 0.36, 0.3), 0.06, CF(x, h * 0.52, -d / 2 - 0.12), lit)
			b:box(V(0.2, h * 0.36, 0.5), 0.04, CF(x, h * 0.52, -d / 2 - 0.12), P.MahoganyDark)
			b:box(V(w * 0.2, 0.2, 0.5), 0.04, CF(x, h * 0.52, -d / 2 - 0.12), P.MahoganyDark)
		end
	end
	b:box(V(w * 0.17, h * 0.62, 0.3), 0.08, CF(0, h * 0.34, -d / 2 - 0.12), P.Velvet)
	return b
end
function jobs.cottageA()
	return cottage(16, 12, 8, P.CreamDark:Lerp(P.Cobalt, 0.35), 1):build({
		material = PLASTIC,
		smooth = 25,
		name = "CottageA",
	})
end
function jobs.cottageB()
	return cottage(12, 11, 11, P.Velvet:Lerp(P.Cobalt, 0.35), 2):build({
		material = PLASTIC,
		smooth = 25,
		name = "CottageB",
	})
end
function jobs.chapel()
	local b = cottage(12, 18, 10, P.CreamDark:Lerp(P.Cobalt, 0.3), 0)
	b:box(V(7, 24, 7), 0.2, CF(-9, 12, 0), P.CreamDark:Lerp(P.Cobalt, 0.35))
	b:lathe(
		{ V2(6, 23.5), V2(5, 25), V2(0.4, 40), V2(0, 42) },
		4,
		CF(-9, 0, 0) * ANG(0, rad(45), 0),
		P.Snow:Lerp(P.LacquerLight, 0.5)
	)
	b:box(V(2.4, 3.4, 0.3), 0.1, CF(-9, 18, -3.6), Color3.fromRGB(255, 196, 104))
	return b:build({ material = PLASTIC, smooth = 25, name = "Chapel" })
end
function jobs.pole()
	local b = Mesh.new()
	b:lathe({ V2(0.45, -2), V2(0.32, 24), V2(0, 24.2) }, 7, nil, P.MahoganyDark)
	for _, y in { 20, 22.2 } do
		b:box(V(0.4, 0.4, 6.4), 0.08, CF(0, y, 0), P.MahoganyDark)
		b:box(V(0.5, 0.22, 6.4), 0.08, CF(0, y + 0.28, 0), P.Snow)
		for _, z in { -2.8, -1.4, 1.4, 2.8 } do
			b:lathe({ V2(0.16, 0), V2(0.2, 0.5), V2(0, 0.6) }, 6, CF(0, y + 0.3, z), P.Mint)
		end
	end
	return b:build({ material = PLASTIC, smooth = 35, name = "Pole" })
end
function jobs.trestle()
	local b = Mesh.new()
	local c = P.MahoganyDark:Lerp(P.Cobalt, 0.25)
	for _, s in { -1, 1 } do
		b:box(V(121, 2, 0.8), 0.15, CF(0, -1.6, s * 8.2), P.Iron)
		for k = 0, 10 do
			local x = -55 + k * 11
			b:tube({ V(x, -0.6, s * 8.6), V(x, 3.4, s * 8.6) }, 0.22, 5, P.Iron)
		end
		b:tube({ V(-60, 3.4, s * 8.6), V(60, 3.4, s * 8.6) }, 0.2, 5, P.IronLight)
		b:tube({ V(-60, 1.6, s * 8.6), V(60, 1.6, s * 8.6) }, 0.14, 5, P.IronLight)
	end
	for k = -1, 1 do
		local x = k * 40
		for _, s in { -1, 1 } do
			b:box(V(3, 76, 3), 0.3, CF(x, -39, s * 9) * ANG(s * rad(-5), 0, 0), c)
		end
		for j = 0, 3 do
			b:box(V(2, 1.6, 24), 0.2, CF(x, -10 - j * 17, 0), c)
		end
	end
	return b:build({ material = PLASTIC, smooth = 25, name = "Trestle" })
end
function jobs.gorge()
	local b = Mesh.new()
	sheet(
		b,
		121,
		330,
		26,
		40,
		function(x: number, z: number): number
			local d = math.abs(x)
			local wall = math.clamp((d - 26) / 26, 0, 1)
			local n = math.noise(x / 13, z / 14, 3) * 7 * math.sin(math.clamp(wall, 0, 1) * math.pi)
			return -68 + 67.6 * wall ^ 0.6 + n
		end,
		function(pos: Vector3): Color3
			local n = math.noise(pos.X / 9, pos.Y / 7, pos.Z / 9)
			if pos.Y < -66 then
				return Color3.fromRGB(96, 150, 196)
			end
			return Color3.fromRGB(56, 68, 104):Lerp(P.Snow, math.clamp((pos.Y + 24) / 24 + n, 0, 0.85))
		end :: any
	)
	return b:build({ material = PLASTIC, smooth = 25, name = "Gorge" })
end
function jobs.tunnel()
	local b = Mesh.new()
	local n = 14
	for i = 0, n - 1 do
		local a0, a1 = math.pi * i / n, math.pi * (i + 1) / n
		for j = 0, 5 do
			local x0, x1 = -60 + j * 20.1, -60 + (j + 1) * 20.1
			local function at(a: number, x: number): Vector3
				return V(x, math.sin(a) * 25 - 1, math.cos(a) * 15.5)
			end
			local k = 0.7 + 0.3 * ((i * 3 + j * 5) % 4) / 3
			local c = Color3.fromRGB(math.floor(52 * k), math.floor(56 * k), math.floor(78 * k))
			local mid = (a0 + a1) / 2
			face(b, at(a0, x0), at(a0, x1), at(a1, x1), at(a1, x0), -V(0, math.sin(mid), math.cos(mid)), c)
		end
	end
	return b:build({ material = Enum.Material.Slate, smooth = 0, name = "Tunnel", uv = 8 })
end
function jobs.portal()
	local b = Mesh.new()
	for i = 0, 12 do
		local a = math.pi * i / 12
		b:box(
			V(4, 5, 5.4),
			0.4,
			CF(0, math.sin(a) * 27 - 1, math.cos(a) * 17.5) * ANG(-a, 0, 0),
			Color3.fromRGB(92, 98, 124)
		)
	end
	-- boulders heaped round the arch, never across the mouth: carriages have to fit through it
	for i = 0, 8 do
		local a = math.pi * i / 8
		b:blob(
			V(16, 17 + 4 * (i % 3), 19),
			2,
			CF(9 + 2 * (i % 2), math.sin(a) * 38 - 2, math.cos(a) * 29) * ANG(-a, i, 0),
			Color3.fromRGB(58, 70, 104),
			Mesh.rough(0.22, 1.7, i)
		)
	end
	b:paint(function(pos: Vector3, color: Color3): Color3
		return color:Lerp(P.Snow, math.clamp((pos.Y - 26) / 20 + math.noise(pos.Y / 5, pos.Z / 6), 0, 0.9))
	end)
	return b:build({ material = PLASTIC, smooth = 0, name = "Portal" })
end
function jobs.peaks()
	local b = Mesh.new()
	sheet(
		b,
		1500,
		260,
		60,
		9,
		function(x: number, z: number): number
			local ridge = 1 - math.abs(z / 130)
			local n = math.abs(math.noise(x / 170, z / 120, 2.2)) * 260 + math.abs(math.noise(x / 60, z / 50, 7)) * 90
			return -30 + ridge * (50 + n)
		end,
		function(pos: Vector3): Color3
			local n = math.noise(pos.X / 40, pos.Y / 26, pos.Z / 40)
			return Color3.fromRGB(92, 118, 176)
				:Lerp(Color3.fromRGB(226, 238, 255), math.clamp((pos.Y - 50) / 110 + n * 0.8, 0, 0.9))
		end :: any
	)
	return b:build({ material = PLASTIC, smooth = 24, name = "Range" })
end

-- Station ------------------------------------------------------------------------------------
function jobs.deck()
	local b = Mesh.new()
	for k = 0, 9 do
		local c = P.Mahogany:Lerp(P.SnowShade, 0.32 + 0.1 * (k % 3))
		b:box(V(22, 0.4, 1.92), 0.07, CF(0, -0.2, -9 + k * 2), c)
	end
	b:box(V(22, 0.5, 0.7), 0.1, CF(0, -0.18, -10), P.CreamDark)
	b:box(V(22, 4, 1), 0.1, CF(0, -2.6, -9.2), P.IronLight)
	b:box(V(22, 4, 1), 0.1, CF(0, -2.6, 9.6), P.Iron)
	b:shade({ grain = 0.06 })
	return b:build({ material = WOOD, name = "Deck", uv = 6 })
end
function jobs.drift()
	local b = Mesh.new()
	b:blob(V(9, 1.7, 2.4), 3, nil, P.Snow:Lerp(P.SnowShade, 0.2), Mesh.rough(0.2, 0.5, 2))
	return b:build({ material = PLASTIC, smooth = 60, name = "Drift" })
end
-- Origin: centre of the front wall at platform level; the front faces -z.
function jobs.station()
	local b = Mesh.new()
	local wall = P.CreamDark:Lerp(P.Cobalt, 0.22)
	local lit = Color3.fromRGB(255, 190, 100)
	b:box(V(58, 13, 4), 0.1, CF(0, 6.5, 2), wall)
	b:box(V(58.6, 3.2, 4.4), 0.1, CF(0, 1.6, 2), P.Velvet:Lerp(P.MahoganyDark, 0.4))
	for k = 0, 9 do
		b:box(V(0.7, 13, 0.6), 0.1, CF(-28.8 + k * 6.4, 6.5, -0.15), P.MahoganyDark)
	end
	b:box(V(58.6, 0.7, 0.8), 0.1, CF(0, 12.6, -0.2), P.MahoganyDark)
	for k = 0, 8 do
		local x = -25.6 + k * 6.4
		if k == 2 or k == 6 then
			b:box(V(4, 8, 0.4), 0.1, CF(x, 4, -0.1), P.Lacquer)
			b:box(V(2.8, 3, 0.5), 0.1, CF(x, 5.8, -0.12), lit)
			b:blob(V(0.2, 0.2, 0.2), 1, CF(x + 1.5, 3.6, -0.5), P.BrassLight)
		else
			b:box(V(4.4, 5, 0.4), 0.1, CF(x, 7, -0.06), P.MahoganyDark)
			b:box(V(3.8, 4.4, 0.4), 0.06, CF(x, 7, -0.12), lit)
			for _, dx in { -0.95, 0.95 } do
				b:box(V(0.18, 4.4, 0.5), 0.04, CF(x + dx, 7, -0.14), P.MahoganyDark)
			end
			b:box(V(3.8, 0.18, 0.5), 0.04, CF(x, 7.7, -0.14), P.MahoganyDark)
			b:box(V(5, 0.35, 1), 0.1, CF(x, 4.4, -0.3), P.Snow)
		end
	end
	-- deep snow roof
	b:box(V(62, 1.3, 13), 0.5, CF(0, 16.4, 4) * ANG(rad(-32), 0, 0), P.Snow:Lerp(P.SnowShade, 0.28))
	b:box(V(61.5, 0.5, 12.6), 0.1, CF(0, 15.7, 4) * ANG(rad(-32), 0, 0), P.MahoganyDark)
	for _, x in { -18, 18 } do
		b:box(V(2.6, 7, 2.6), 0.2, CF(x, 20, 5), Color3.fromRGB(112, 74, 66))
		b:box(V(3.3, 0.9, 3.3), 0.3, CF(x, 23.6, 5), P.Snow)
	end
	-- clock tower
	b:box(V(10, 34, 8), 0.2, CF(0, 17, 3), wall)
	for _, x in { -5, 5 } do
		b:box(V(0.8, 34, 0.8), 0.12, CF(x, 17, -1), P.MahoganyDark)
	end
	b:box(V(11.4, 1, 9.4), 0.25, CF(0, 25.6, 3), P.MahoganyDark)
	b:box(V(11.4, 1, 9.4), 0.25, CF(0, 34, 3), P.MahoganyDark)
	b:lathe(
		{ V2(9, 34.4), V2(7.4, 37), V2(3, 45), V2(0.4, 51), V2(0, 54) },
		4,
		CF(0, 0, 3) * ANG(0, rad(45), 0),
		P.Snow:Lerp(P.LacquerLight, 0.42)
	)
	b:shade({ low = 0.78, high = 1.08 })
	return b:build({ material = PLASTIC, smooth = 25, name = "Station" })
end
function jobs.clockFace()
	local b = Mesh.new()
	b:lathe({ V2(3.2, 0), V2(3.5, 0.3), V2(3.1, 0.6), V2(3, 0.3), V2(0, 0.3) }, 36, ANG(rad(-90), 0, 0), P.Brass)
	b:lathe({ V2(3.02, 0.32), V2(0, 0.33) }, 36, ANG(rad(-90), 0, 0), Color3.fromRGB(255, 226, 164))
	for k = 0, 11 do
		local a = k / 12 * 2 * math.pi
		b:box(V(0.2, 0.7, 0.1), 0.03, CF(math.sin(a) * 2.5, math.cos(a) * 2.5, -0.38) * ANG(0, 0, -a), P.Ink)
	end
	b:box(V(0.24, 2.3, 0.1), 0.04, CF(0.5, 0.9, -0.42) * ANG(0, 0, rad(-28)), P.Ink)
	b:box(V(0.32, 1.6, 0.1), 0.04, CF(-0.2, 0.7, -0.42) * ANG(0, 0, rad(16)), P.Ink)
	return b:build({ smooth = 45, name = "ClockFace" })
end
function jobs.canopy()
	local b = Mesh.new()
	-- one bay, 12 studs: iron column, curled brackets, fretted valance, snow on top
	b:lathe(
		{ V2(0.9, 0), V2(0.9, 0.6), V2(0.45, 1.2), V2(0.36, 9.6), V2(0.7, 10.2), V2(0.7, 10.6), V2(0, 10.7) },
		12,
		CF(0, 0, -6.4),
		P.Lacquer
	)
	for _, s in { -1, 1 } do
		b:tube(Mesh.curve({ V(0, 7.4, -6.4), V(s * 1.6, 8.2, -6.4), V(s * 3.6, 10.6, -6.4) }, 5), 0.2, 6, P.Lacquer)
	end
	b:tube(Mesh.curve({ V(0, 7.4, -6.4), V(0, 8.2, -4.6), V(0, 11, -2) }, 5), 0.2, 6, P.Lacquer)
	b:box(V(12, 0.6, 0.6), 0.1, CF(0, 10.7, -6.4), P.LacquerDark)
	b:box(V(12, 0.5, 9.4), 0.1, CF(0, 11.9, -3.6) * ANG(rad(-9), 0, 0), P.LacquerDark)
	b:box(V(12.02, 0.8, 9.6), 0.36, CF(0, 12.5, -3.6) * ANG(rad(-9), 0, 0), P.Snow:Lerp(P.SnowShade, 0.2))
	for k = 0, 11 do
		b:extrude(
			{ V2(-0.44, 0.7), V2(-0.44, -0.3), V2(0, -0.9), V2(0.44, -0.3), V2(0.44, 0.7) },
			0.2,
			0.03,
			CF(-5.5 + k, 10.8, -8.1),
			if k % 2 == 0 then P.Cream else P.Velvet
		)
	end
	return b:build({ material = PLASTIC, smooth = 35, name = "Canopy" })
end
function jobs.lampPost()
	local b = Mesh.new()
	b:lathe({
		V2(0.66, 0),
		V2(0.62, 0.5),
		V2(0.42, 0.7),
		V2(0.4, 1.5),
		V2(0.26, 1.8),
		V2(0.17, 8.3),
		V2(0.32, 8.5),
		V2(0.3, 8.8),
		V2(0, 8.9),
	}, 20, nil, P.Lacquer)
	b:tube(Mesh.curve({ V(0, 8.6, 0), V(0, 10.4, -0.3), V(0, 11, -1.6), V(0, 10.2, -2.6) }, 6), 0.11, 8, P.Lacquer)
	b:lathe({ V2(0.25, 10.4), V2(1.5, 9.5), V2(1.4, 9.4), V2(0, 9.7) }, 18, CF(0, 0, -2.6), P.LacquerDark)
	b:lathe({ V2(0.5, 10.5), V2(1.3, 9.9), V2(0, 10.7) }, 12, CF(0, 0.06, -2.6), P.Snow)
	return b:build({ material = PLASTIC, smooth = 40, name = "LampPost" })
end
function jobs.fence()
	local b = Mesh.new()
	local wood = P.Cobalt:Lerp(P.Mahogany, 0.45)
	for k = -3, 3 do
		local x = k * 1.12
		b:box(V(0.6, 3 + (k % 2) * 0.25, 0.2), 0.05, CF(x, 1.5, 0) * ANG(0, 0, rad((k * 37 % 5) - 2)), wood)
		b:box(V(0.66, 0.3, 0.34), 0.12, CF(x, 3.08 + (k % 2) * 0.12, 0), P.Snow)
	end
	for _, y in { 1, 2.3 } do
		b:box(V(8, 0.3, 0.18), 0.05, CF(0, y, 0.18), wood)
	end
	b:blob(V(4.4, 0.8, 1.3), 2, CF(0.6, 0.1, -0.2), P.Snow)
	return b:build({ material = WOOD, smooth = 40, name = "Fence" })
end
function jobs.bulb()
	local b = Mesh.new()
	b:blob(V(0.62, 0.7, 0.62), 2, nil, Color3.fromRGB(255, 218, 146))
	return b:build({ smooth = 60, name = "Bulb" })
end
function jobs.bench()
	local b = Mesh.new()
	for k = 0, 2 do
		b:box(V(6.4, 0.24, 0.6), 0.08, CF(0, 1.8, -0.7 + k * 0.7), P.LacquerLight:Lerp(P.LacquerDark, 0.55))
		b:box(V(6.4, 0.6, 0.2), 0.08, CF(0, 2.6 + k * 0.75, 1.05 + k * 0.1), P.LacquerLight:Lerp(P.LacquerDark, 0.55))
	end
	for _, x in { -2.8, 2.8 } do
		b:tube(Mesh.curve({ V(x, 0, -1), V(x, 1.7, -0.9), V(x, 1.7, 0.8), V(x, 4.5, 1.4) }, 4), 0.18, 8, P.Iron)
		b:tube({ V(x, 0, 1.1), V(x, 1.7, 0.8) }, 0.18, 8, P.Iron)
	end
	b:box(V(6.5, 0.3, 0.5), 0.14, CF(0, 4.4, 1.3), P.Snow)
	return b:build({ material = PLASTIC, smooth = 40, name = "Bench" })
end
function jobs.stall()
	local b = Mesh.new()
	b:box(V(6.6, 3, 2.4), 0.12, CF(0, 1.5, 0), P.Mahogany)
	for k = -1, 1 do
		b:box(V(1.8, 2, 0.2), 0.08, CF(k * 2.05, 1.5, -1.24), P.MahoganyLight)
	end
	b:box(V(7.2, 0.3, 3), 0.12, CF(0, 3.15, -0.1), P.MahoganyDark)
	for _, x in { -3.2, 3.2 } do
		b:tube({ V(x, 3, -1.2), V(x, 8, -1.2) }, 0.14, 6, P.Brass)
		b:tube({ V(x, 0, 1.6), V(x, 9, 1.6) }, 0.14, 6, P.Brass)
	end
	for k = 0, 7 do
		local x = -3.5 + k * 1
		local c = if k % 2 == 0 then P.Cream else P.Velvet
		face(
			b,
			V(x - 0.5, 9.2, 1.8),
			V(x + 0.5, 9.2, 1.8),
			V(x + 0.5, 7.7, -2.4),
			V(x - 0.5, 7.7, -2.4),
			V(0, 1, -0.3),
			c
		)
		face(
			b,
			V(x - 0.5, 9.15, 1.8),
			V(x + 0.5, 9.15, 1.8),
			V(x + 0.5, 7.65, -2.4),
			V(x - 0.5, 7.65, -2.4),
			V(0, -1, 0),
			c
		)
		b:extrude(
			{ V2(-0.5, 0.1), V2(-0.5, -0.5), V2(0, -0.95), V2(0.5, -0.5), V2(0.5, 0.1) },
			0.12,
			0.03,
			CF(x, 7.7, -2.4),
			c
		)
	end
	return b:build({ material = PLASTIC, smooth = 35, name = "Stall" })
end
function jobs.crate()
	local b = Mesh.new()
	b:box(V(3, 2.6, 2.6), 0.08, CF(0, 1.3, 0), P.MahoganyLight)
	for _, y in { 0.3, 2.3 } do
		b:box(V(3.2, 0.5, 2.8), 0.07, CF(0, y, 0), P.Mahogany)
	end
	for _, x in { -1.35, 1.35 } do
		b:box(V(0.5, 2.6, 2.84), 0.07, CF(x, 1.3, 0), P.Mahogany)
	end
	b:box(V(3.1, 0.3, 2.7), 0.14, CF(0, 2.7, 0), P.Snow)
	b:shade({ grain = 0.08, low = 0.8 })
	return b:build({ material = WOOD, name = "Crate" })
end
function jobs.lever()
	local b = Mesh.new()
	b:box(V(3, 0.8, 1.6), 0.2, CF(0, 0.4, 0), P.Iron)
	b:tube({ V(0, 0.6, 0), V(1.2, 5, 0) }, 0.2, 7, P.Red)
	b:tube({ V(1.2, 5, 0), V(1.45, 6, 0) }, 0.28, 7, P.BrassLight)
	b:lathe({ V2(1.2, -0.2), V2(1.2, 0.2), V2(0, 0.24) }, 18, CF(-1, 3, 0) * ANG(rad(90), 0, 0), P.Cream)
	b:tube({ V(-1, 0.5, 0), V(-1, 3, 0) }, 0.14, 6, P.Iron)
	return b:build({ material = METAL, smooth = 40, name = "Lever" })
end
function jobs.snares()
	local b = Mesh.new()
	for _, x in { -2.4, 2.4 } do
		b:tube({ V(x - 0.8, 0, 0), V(x + 0.1, 4.8, 0) }, 0.16, 5, P.Mahogany)
		b:tube({ V(x + 0.8, 0, 0), V(x - 0.1, 4.8, 0) }, 0.16, 5, P.Mahogany)
	end
	b:tube({ V(-2.8, 4.4, 0), V(2.8, 4.4, 0) }, 0.16, 5, P.MahoganyLight)
	for k = -1, 1 do
		b:tube({ V(k * 1.4, 4.4, 0), V(k * 1.4, 3.6, 0) }, 0.05, 4, P.CreamDark)
		b:blob(V(0.55, 1.1, 0.45), 2, CF(k * 1.4, 2.5, 0), Color3.fromRGB(168, 74, 62), Mesh.rough(0.16, 2, k + 3))
		b:blob(V(0.2, 0.3, 0.2), 1, CF(k * 1.4, 3.6, 0), P.Cream)
	end
	return b:build({ material = PLASTIC, smooth = 40, name = "Snares" })
end
function jobs.signPost()
	local b = Mesh.new()
	for _, x in { -5.2, 5.2 } do
		b:lathe({ V2(0.3, 0), V2(0.26, 9), V2(0.44, 9.2), V2(0, 9.9) }, 10, CF(x, 0, 0), P.Lacquer)
	end
	b:box(V(10.8, 2.9, 0.4), 0.16, CF(0, 7, 0), P.Brass)
	b:box(V(10.4, 2.5, 0.5), 0.12, CF(0, 7, 0), P.Lacquer)
	b:box(V(10.8, 0.4, 0.8), 0.18, CF(0, 8.6, 0), P.Snow)
	return b:build({ material = PLASTIC, smooth = 40, name = "SignPost", reflectance = 0.04 })
end

return SculptOut
