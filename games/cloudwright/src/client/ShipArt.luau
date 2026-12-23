--!strict
--!native
-- Every airship in the game, sculpted from its loadout: lofted hulls, striped envelopes, brass engines.
-- ShipArt.sculpt works for flying ships, moored scenery and the shipyard turntable alike.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Mesh = require(script.Parent.Kit.Mesh)
local ShipStats = require(ReplicatedStorage.Shared.Sim.ShipStats)

local C = Color3.fromRGB
local V = Vector3.new
local sin, cos, pi = math.sin, math.cos, math.pi

local BRASS = C(222, 164, 78)
local BRASS_HI = C(255, 214, 130)
local IRON = C(74, 72, 86)
local OAK = C(150, 98, 62)
local OAK_DARK = C(92, 56, 42)
local ROPE = C(206, 176, 128)

export type Spin = { weld: Weld, at: CFrame, off: Vector3, kind: string, rate: number }
export type Rig = {
	root: BasePart,
	parts: { BasePart },
	balloon: { BasePart },
	spins: { Spin },
	flag: Attachment?,
	flagBeam: Beam?,
	flagBase: Vector3?,
	winch: Spin?,
	smoke: ParticleEmitter?,
	smokeRate: number,
	length: number,
	beam: number,
	deckCargo: CFrame,
	destroy: () -> (),
}

local ShipArt = {}

local cache: { [string]: MeshPart | boolean } = {}
local function template(key: string, make: () -> MeshPart?): MeshPart?
	while cache[key] == false do
		task.wait()
	end
	local got = cache[key]
	if got then
		return got :: MeshPart
	end
	cache[key] = false
	local ok, part = pcall(make)
	if ok and part then
		cache[key] = part
		return part
	end
	cache[key] = nil :: any
	if not ok then
		warn("[Cloudwright] ship mesh " .. key .. ": " .. tostring(part))
	end
	return nil
end
ShipArt.template = template

type Lines = {
	zAt: (t: number) -> number,
	half: (t: number) -> number,
	sheer: (t: number) -> number,
	keel: (t: number) -> number,
}

-- The hull's lines. t runs 0 at the transom to 1 at the stem.
local function lines(length: number, beam: number): Lines
	local halfL, halfB = length / 2, beam / 2
	local total = length + 10
	return {
		zAt = function(t)
			return halfL + 1 - total * t
		end,
		half = function(t)
			local w = if t < 0.42
				then 0.8 + 0.22 * sin(t / 0.42 * pi / 2)
				else 1.02 * cos((t - 0.42) / 0.6 * pi / 2) ^ 0.62
			return math.max(0.18, halfB * w)
		end,
		sheer = function(t)
			return 2.5 + 2.6 * (1 - t) ^ 4 + 5.4 * t ^ 4
		end,
		keel = function(t)
			local deep = beam * 0.42 + 0.6
			return -deep * math.clamp(sin(math.clamp(t * 0.86 + 0.16, 0, 1) * pi), 0.02, 1) ^ 0.7 + 4.6 * t ^ 5
		end,
	}
end

local function sideX(l: Lines, t: number, y: number): number
	local top, bottom = l.sheer(t), l.keel(t)
	local k = math.clamp((top - y) / (top - bottom), 0, 1)
	return l.half(t) * (1 - k ^ 2.6) ^ 0.55 * (1 + 0.07 * sin(k * pi))
end

local function buildHull(length: number, beam: number): MeshPart?
	local l = lines(length, beam)
	local b = Mesh.new()
	local rings: { { Vector3 } } = {}
	local count = 26
	for i = 0, count do
		local t = i / count
		local z = l.zAt(t)
		local top, bottom = l.sheer(t), l.keel(t)
		local ring = {}
		for s = 0, 7 do
			local k = s / 7.4
			local y = top + (bottom - top) * k
			table.insert(ring, V(sideX(l, t, y), y, z))
		end
		table.insert(ring, V(0, bottom, z))
		for s = 7, 0, -1 do
			local k = s / 7.4
			local y = top + (bottom - top) * k
			table.insert(ring, V(-sideX(l, t, y), y, z))
		end
		local inner = math.max(0.06, l.half(t) - 0.55)
		local deck = math.min(top - 0.1, 0.82 + math.max(0, t - 0.8) * 14)
		table.insert(ring, V(-inner, top, z))
		table.insert(ring, V(-inner, deck, z))
		table.insert(ring, V(inner, deck, z))
		table.insert(ring, V(inner, top, z))
		rings[i + 1] = ring
	end
	b:loft(rings, C(255, 255, 255))
	b:paint(function(p)
		local strake = math.abs(((p.Y + 20) * 0.62) % 1 - 0.5) * 2
		local v = 0.86 + 0.14 * strake
		return if p.Y < -beam * 0.26 then Color3.new(v * 0.62, v * 0.56, v * 0.6) else Color3.new(v, v, v)
	end)
	b:shade({ low = 0.62, high = 1.04, under = 0.2, grain = 0.05, tint = C(70, 54, 110) })
	return b:build({ smooth = 48, material = Enum.Material.WoodPlanks, uv = 7, name = "Hull" })
end

local function buildTimber(length: number, beam: number): MeshPart?
	local l = lines(length, beam)
	local b = Mesh.new()
	-- Gunwale cap and two rub rails that follow the sheer.
	for _, spec in { { 0.12, 0.36, OAK }, { 1.5, 0.26, OAK_DARK }, { 3.0, 0.22, OAK } } do
		local path = {}
		for i = 0, 22 do
			local t = 0.005 + i / 22 * 0.985
			local y = l.sheer(t) - spec[1] :: number
			table.insert(path, V(sideX(l, t, y) + 0.1, y + (if spec[1] == 0.12 then 0.2 else 0), l.zAt(t)))
		end
		b:tube(path, spec[2] :: number, 6, spec[3] :: Color3)
	end
	-- Ribs against the topsides.
	for i = 1, 6 do
		local t = 0.08 + i * 0.115
		local path = {}
		for s = 0, 6 do
			local y = l.sheer(t) - 0.2 + (l.keel(t) * 0.75 - l.sheer(t)) * s / 6
			table.insert(path, V(sideX(l, t, y) + 0.05, y, l.zAt(t)))
		end
		b:tube(path, 0.2, 5, OAK_DARK)
	end
	b:mirrorX()
	-- Keel, stem post and bowsprit.
	local keel = {}
	for i = 0, 24 do
		local t = i / 24
		table.insert(keel, V(0, l.keel(t) - 0.15, l.zAt(t)))
	end
	table.insert(keel, V(0, l.sheer(1) + 1.6, l.zAt(1) - 0.9))
	b:tube(keel, 0.42, 6, OAK_DARK)
	local tip = l.zAt(1)
	b:tube(
		{ V(0, l.sheer(0.9), tip + 5), V(0, l.sheer(1) + 1.4, tip - 2), V(0, l.sheer(1) + 3.4, tip - 8) },
		function(t)
			return 0.42 - t * 0.24
		end,
		7,
		OAK
	)
	-- Transom boards and a taffrail with turned posts.
	local st = l.sheer(0)
	b:box(V(l.half(0) * 2.04, 0.5, 0.7), 0.12, CFrame.new(0, st + 0.15, l.zAt(0)), OAK)
	for i = -2, 2 do
		b:box(V(0.34, st - 0.6, 0.3), 0.08, CFrame.new(i * l.half(0) * 0.36, st / 2 + 0.2, l.zAt(0) + 0.2), OAK_DARK)
	end
	-- Deck fittings: hatch, bitts, helm pedestal.
	b:box(V(beam * 0.34, 0.5, 4.2), 0.12, CFrame.new(0, 1.05, -length * 0.06), OAK)
	for i = -1, 1 do
		b:box(V(beam * 0.3, 0.16, 0.18), 0.04, CFrame.new(0, 1.36, -length * 0.06 + i * 1.2), OAK_DARK)
	end
	local helmZ = length / 2 - 5
	b:lathe({
		Vector2.new(0.95, 0.8),
		Vector2.new(0.8, 1.2),
		Vector2.new(0.42, 1.7),
		Vector2.new(0.5, 3.1),
		Vector2.new(0.2, 3.5),
	}, 10, CFrame.new(0, 0, helmZ), OAK)
	b:shade({ low = 0.72, high = 1.08, grain = 0.08 })
	return b:build({ smooth = 40, material = Enum.Material.Wood, name = "Timber" })
end

local function buildWheel(): MeshPart?
	local b = Mesh.new()
	local rim = {}
	for i = 0, 20 do
		local a = i / 20 * 2 * pi
		table.insert(rim, V(cos(a) * 1.35, sin(a) * 1.35, 0))
	end
	b:tube(rim, 0.16, 6, OAK)
	for i = 0, 7 do
		local a = i / 8 * 2 * pi
		b:tube({ V(0, 0, 0), V(cos(a) * 1.9, sin(a) * 1.9, 0) }, 0.1, 5, OAK_DARK)
	end
	b:lathe(
		{ Vector2.new(0, -0.25), Vector2.new(0.36, -0.2), Vector2.new(0.36, 0.2), Vector2.new(0, 0.3) },
		10,
		CFrame.Angles(pi / 2, 0, 0),
		BRASS_HI
	)
	b:shade({ low = 0.85 })
	return b:build({ smooth = 40, material = Enum.Material.Wood, name = "Wheel" })
end

local function buildBrass(length: number, beam: number, mounts: { Vector3 }): MeshPart?
	local l = lines(length, beam)
	local b = Mesh.new()
	-- Stern lantern frames and cleats.
	for _, x in { -1, 1 } do
		local at = CFrame.new(x * l.half(0) * 0.92, l.sheer(0) + 0.4, l.zAt(0) - 0.2)
		b:lathe({
			Vector2.new(0.14, 0),
			Vector2.new(0.14, 1.1),
			Vector2.new(0.62, 1.25),
			Vector2.new(0.62, 1.4),
			Vector2.new(0.3, 1.42),
		}, 8, at, BRASS)
		b:lathe(
			{ Vector2.new(0.66, 2.7), Vector2.new(0.62, 2.82), Vector2.new(0.2, 3.3), Vector2.new(0, 3.7) },
			8,
			at,
			BRASS
		)
		for i = 0, 3 do
			local a = i / 4 * 2 * pi + pi / 4
			b:tube({
				at:PointToWorldSpace(V(cos(a) * 0.52, 1.4, sin(a) * 0.52)),
				at:PointToWorldSpace(V(cos(a) * 0.52, 2.75, sin(a) * 0.52)),
			}, 0.06, 4, BRASS)
		end
	end
	-- Figurehead: a gilded gull with raised wings.
	local GILT = C(236, 168, 62)
	local top = V(0, l.sheer(1) + 1.2, l.zAt(1) - 1)
	b:blob(V(1.3, 1.3, 3), 2, CFrame.new(top + V(0, 0.6, -0.8)) * CFrame.Angles(0.5, 0, 0), GILT)
	b:blob(V(1, 1, 1.2), 2, CFrame.new(top + V(0, 1.9, -2.2)), GILT)
	b:lathe(
		{ Vector2.new(0.24, 0), Vector2.new(0, 0.9) },
		6,
		CFrame.new(top + V(0, 1.8, -2.7)) * CFrame.Angles(-pi / 2, 0, 0),
		C(255, 150, 70)
	)
	for _, x in { -1, 1 } do
		local wing: { { Vector3 } } = {}
		for i = 0, 5 do
			local t = i / 5
			local cf = CFrame.new(top + V(x * (0.4 + t * 2.5), 0.9 + sin(t * 1.5) * 2.2, -0.4 + t * 1.8))
				* CFrame.Angles(0, x * -pi / 2, 0)
			wing[i + 1] = Mesh.ring(cf, (1.9 - t * 1.3), 0.34 * (1 - t * 0.7), 8)
		end
		b:loft(wing, GILT)
	end
	-- Hull bands.
	for _, t in { 0.17, 0.71 } do
		local path = {}
		for s = 0, 7 do
			local y = l.sheer(t) - 0.1 + (l.keel(t) - l.sheer(t)) * s / 7
			table.insert(
				path,
				V(if s == 7 then 0 else sideX(l, t, y) + 0.14, y - (if s == 7 then 0.2 else 0), l.zAt(t))
			)
		end
		b:tube(path, 0.24, 5, BRASS)
		local other = {}
		for i, p in path do
			other[i] = V(-p.X, p.Y, p.Z)
		end
		b:tube(other, 0.24, 5, BRASS)
	end
	for _, m in mounts do
		local side = math.sign(m.X)
		local at = CFrame.new(side * (beam / 2 - 0.4), 3.1, m.Z) * CFrame.Angles(0, 0, -side * pi / 2)
		b:lathe({
			Vector2.new(0, -1.3),
			Vector2.new(0.4, -1.1),
			Vector2.new(0.66, -0.9),
			Vector2.new(0.6, 0.6),
			Vector2.new(0.5, 2.2),
			Vector2.new(0.68, 2.5),
			Vector2.new(0.66, 2.8),
			Vector2.new(0.34, 2.82),
			Vector2.new(0.3, 1.9),
		}, 12, at, IRON)
		b:box(V(1.4, 0.9, 1.5), 0.2, CFrame.new(side * (beam / 2 - 0.9), 2.2, m.Z), BRASS)
	end
	b:shade({ low = 0.8, high = 1.1, grain = 0.03 })
	return b:build({ smooth = 45, material = Enum.Material.Metal, reflectance = 0.06, name = "Brass" })
end

local function buildWinch(level: number): MeshPart?
	local b = Mesh.new()
	local k = 1 + level * 0.08
	b:lathe(
		{ Vector2.new(1.1 * k, -0.9), Vector2.new(0.9 * k, -0.5), Vector2.new(0.5, 0.1), Vector2.new(0.5, 0.5) },
		12,
		nil,
		BRASS
	)
	b:lathe({
		Vector2.new(0, -1.1 * k),
		Vector2.new(0.95 * k, -1.1 * k),
		Vector2.new(0.95 * k, -0.9 * k),
		Vector2.new(0.6 * k, -0.85 * k),
		Vector2.new(0.6 * k, 0.85 * k),
		Vector2.new(0.95 * k, 0.9 * k),
		Vector2.new(0.95 * k, 1.1 * k),
		Vector2.new(0, 1.1 * k),
	}, 14, CFrame.new(0, 1, 0.3) * CFrame.Angles(0, 0, pi / 2), ROPE)
	-- The grapple gun: a barrel with a three-claw hook seated in it.
	b:lathe({
		Vector2.new(0.34, 0),
		Vector2.new(0.42, 0.4),
		Vector2.new(0.36, 2.6),
		Vector2.new(0.52, 2.8),
		Vector2.new(0.52, 3),
		Vector2.new(0.2, 3),
	}, 10, CFrame.new(0, 1.6, -0.2) * CFrame.Angles(-pi / 2 + 0.12, 0, 0), BRASS_HI)
	for i = 0, 2 do
		local a = i / 3 * 2 * pi
		local out = V(cos(a), sin(a), 0)
		b:tube(
			Mesh.curve({
				V(0, 1.95, -3.1),
				V(0, 1.95, -3.9) + out * 0.2,
				V(0, 1.95, -4) + out * 0.8,
				V(0, 1.95, -3.3) + out * 1.05,
			}, 4),
			function(t)
				return 0.15 - t * 0.1
			end,
			5,
			IRON
		)
	end
	b:shade({ low = 0.8 })
	return b:build({ smooth = 45, material = Enum.Material.Metal, name = "Winch" })
end

local function buildEnvelope(half: number, long: number, tinted: boolean, grand: number): MeshPart?
	local b = Mesh.new()
	local gores = 16
	local rings = 18
	local function radius(t: number): number
		-- A fat nose and a tapering tail.
		return half * math.max(0, sin(pi * t ^ 0.78)) ^ 0.62
	end
	for g = 0, gores - 1 do
		if (g % 2 == 0) == tinted then
			local rows: { { number } } = {}
			for i = 0, rings do
				local t = i / rings
				local r = radius(t)
				local row = {}
				for s = 0, 3 do
					local a = (g + s / 3) / gores * 2 * pi
					local puff = 1 + 0.045 * sin(s / 3 * pi)
					local col = if tinted then C(255, 255, 255) else C(255, 240, 214)
					row[s + 1] = b:vert(V(cos(a) * r * puff, sin(a) * r * puff * 0.94, -long / 2 + t * long), col)
				end
				rows[i + 1] = row
			end
			for i = 1, rings do
				for s = 1, 3 do
					b:quad(rows[i][s], rows[i][s + 1], rows[i + 1][s + 1], rows[i + 1][s])
				end
			end
		end
	end
	if tinted then
		-- Tail fins like a paper fish.
		for i = 0, 3 do
			if i == 2 and grand <= 1 then
				continue -- no keel fin: from the helm it would cut the view in half
			end
			local a = i / 4 * 2 * pi + pi / 4 * (if grand > 1 then 1 else 0) + pi / 2
			local cf = CFrame.new(0, 0, long * 0.36) * CFrame.Angles(0, 0, a)
			local fin: { { Vector3 } } = {}
			for k = 0, 5 do
				local t = k / 5
				local ring = Mesh.ring(CFrame.Angles(0, pi / 2, 0), long * (0.24 - t * 0.1), 0.5 - t * 0.3, 8)
				local moved = {}
				for j, p in ring do
					moved[j] =
						cf:PointToWorldSpace(V(half * (0.35 + t * 0.95), 0, 0) + V(0, p.Y, p.Z + t * t * long * 0.12))
				end
				fin[k + 1] = moved
			end
			b:loft(fin, C(255, 255, 255))
		end
	end
	b:shade({ low = 0.9, high = 1.0, under = 0.04, grain = 0.02, tint = C(200, 130, 150) })
	return b:build({
		smooth = 70,
		material = Enum.Material.SmoothPlastic,
		uv = 6,
		name = if tinted then "EnvelopeTint" else "EnvelopeCream",
	})
end

local function buildRigging(
	length: number,
	beam: number,
	half: number,
	long: number,
	y: number,
	z: number,
	xs: { number }
): MeshPart?
	local l = lines(length, beam)
	local b = Mesh.new()
	for _, x in xs do
		for _, t in { 0.24, 0.42, 0.6, 0.78 } do
			local r = half * math.max(0, sin(pi * t ^ 0.78)) ^ 0.62 * 1.055
			local band = {}
			for i = 0, 28 do
				local a = i / 28 * 2 * pi
				table.insert(band, V(x + cos(a) * r, y + sin(a) * r * 0.94, z - long / 2 + t * long))
			end
			b:tube(band, 0.13, 4, ROPE)
			-- Ropes fall from each band to the gunwale.
			for _, s in { -1, 1 } do
				local zz = z - long / 2 + t * long
				local ht = math.clamp((length / 2 + 1 - zz) / (length + 10), 0.03, 0.93)
				b:tube({
					V(x + s * r * 0.92, y - r * 0.34, zz),
					V(s * (l.half(ht) - 0.1), l.sheer(ht) + 0.2, zz * 0.94),
				}, 0.1, 4, ROPE)
			end
		end
		-- Spine batten under the belly.
		b:tube({
			V(x, y - half * 0.98, z - long * 0.3),
			V(x, y - half * 1.05, z),
			V(x, y - half * 0.9, z + long * 0.28),
		}, 0.24, 6, OAK_DARK)
	end
	b:shade({ low = 0.75 })
	return b:build({ smooth = 60, material = Enum.Material.SmoothPlastic, name = "Rigging" })
end

local function buildEngine(level: number): MeshPart?
	local b = Mesh.new()
	local k = 1 + level * 0.1
	local turn = CFrame.Angles(pi / 2, 0, 0)
	b:lathe({
		Vector2.new(0, -2.6 * k),
		Vector2.new(0.7 * k, -2.4 * k),
		Vector2.new(1.35 * k, -1.5 * k),
		Vector2.new(1.45 * k, 0.6 * k),
		Vector2.new(1.05 * k, 1.7 * k),
		Vector2.new(0.4 * k, 2.1 * k),
		Vector2.new(0.36 * k, 3 * k),
		Vector2.new(0, 3 * k),
	}, 18, turn, BRASS)
	for _, z in { -1.4, -0.4, 0.6 } do
		b:lathe({
			Vector2.new(1.4 * k, z * k - 0.14),
			Vector2.new(1.62 * k, z * k - 0.1),
			Vector2.new(1.62 * k, z * k + 0.1),
			Vector2.new(1.4 * k, z * k + 0.14),
		}, 18, turn, if level >= 3 then C(120, 190, 200) else C(172, 96, 58))
	end
	for i = 0, 5 do
		local a = i / 6 * 2 * pi
		b:tube(
			{ V(cos(a) * 1.55 * k, sin(a) * 1.55 * k, -1.3 * k), V(cos(a) * 1.55 * k, sin(a) * 1.55 * k, 0.5 * k) },
			0.12,
			5,
			C(172, 96, 58)
		)
	end
	b:tube(
		Mesh.curve({ V(0, 1.2 * k, -0.8), V(0, 2.6 * k, -0.7), V(0, 3.6 * k, 0.4), V(0, 4.6 * k, 0.6) }, 4),
		function(t)
			return 0.4 + t * 0.12
		end,
		9,
		IRON
	)
	b:shade({ low = 0.7, high = 1.1, grain = 0.03 })
	return b:build({ smooth = 45, material = Enum.Material.Metal, reflectance = 0.05, name = "Engine" })
end

local function buildProp(radius: number, blades: number, flat: boolean): MeshPart?
	local b = Mesh.new()
	local base = if flat then CFrame.Angles(-pi / 2, 0, 0) else CFrame.identity
	for i = 0, blades - 1 do
		local cf = base * CFrame.Angles(0, 0, i / blades * 2 * pi)
		local rings: { { Vector3 } } = {}
		for s = 0, 7 do
			local t = s / 7
			local ring = Mesh.ring(
				CFrame.Angles(-pi / 2, 0, 0) * CFrame.Angles(0, 0, 0.75 - t * 0.5),
				radius * (0.12 + 0.2 * sin(t * pi * 0.86 + 0.2)),
				0.2 - t * 0.12,
				8
			)
			local moved = {}
			for j, p in ring do
				moved[j] = cf:PointToWorldSpace(p + V(0, 0.25 + t * radius, 0))
			end
			rings[s + 1] = moved
		end
		b:loft(rings, {
			C(168, 104, 62),
			C(168, 104, 62),
			C(176, 110, 66),
			C(176, 110, 66),
			C(184, 118, 70),
			C(184, 118, 70),
			BRASS_HI,
			BRASS_HI,
		})
	end
	b:lathe(
		{ Vector2.new(0.6, -0.5), Vector2.new(0.55, 0.2), Vector2.new(0.3, 0.8), Vector2.new(0, 1) },
		12,
		base * CFrame.Angles(pi / 2, 0, 0),
		BRASS_HI
	)
	b:shade({ low = 0.85 })
	return b:build({ smooth = 45, material = Enum.Material.Wood, name = "Prop" })
end

local function buildSail(width: number, height: number): MeshPart?
	local b = Mesh.new()
	b:sheet(width, height, 10, 8, function(x, z)
		local u, v = x / width * 2, z / height * 2
		local seam = if math.abs((x / width * 5 + 20) % 1 - 0.5) > 0.42 then 0.84 else 1
		return (1 - u * u) * (1 - v * v * 0.6) * width * 0.2, Color3.new(seam, seam, seam)
	end, CFrame.Angles(pi / 2, 0, 0), true)
	return b:build({ smooth = 80, material = Enum.Material.SmoothPlastic, uv = 5, name = "Sail" })
end

local function styleColor(list: { { number } }, index: number, premium: { number }): Color3
	local c = if index == 99 then premium else list[math.clamp(index, 1, #list)]
	return C(c[1], c[2], c[3])
end

-- Hull dyes are muted by the wood texture, so lift them a little.
local HULLS = {
	C(214, 146, 94),
	C(120, 158, 186),
	C(206, 84, 72),
	C(92, 170, 128),
	C(104, 98, 124),
	C(255, 240, 214),
}
local SAILS = {
	C(232, 98, 66),
	C(206, 58, 60),
	C(74, 134, 200),
	C(246, 190, 74),
	C(122, 88, 160),
	C(44, 158, 152),
}
function ShipArt.hullColor(i: number): Color3
	return HULLS[i] or styleColor(Config.Styles.HullColors, i, Config.Styles.PremiumHull)
end
function ShipArt.sailColor(i: number): Color3
	return SAILS[i] or styleColor(Config.Styles.SailColors, i, Config.Styles.PremiumSail)
end

function ShipArt.sculpt(
	loadout: ShipStats.Loadout,
	hullStyle: number,
	sailStyle: number,
	root: BasePart,
	plain: boolean?
): Rig
	local load = ShipStats.clamp(Config.Ship, loadout)
	local stats = ShipStats.compute(Config.Ship, load)
	local length, beam, mounts = stats.length, stats.beam, stats.mounts
	local parts: { BasePart } = {}
	local balloon: { BasePart } = {}
	local spins: { Spin } = {}
	local dead = false

	local function attach(t: MeshPart?, cf: CFrame, scale: number?, color: Color3?): (BasePart?, Weld?)
		if not t or dead then
			return nil, nil
		end
		local part = Mesh.attach(t, root, cf, scale)
		if color then
			part.Color = color
		end
		part.CastShadow = part.Size.Magnitude > 6
		table.insert(parts, part)
		return part, part:FindFirstChildOfClass("Weld")
	end
	local function spinner(t: MeshPart?, cf: CFrame, kind: string, rate: number, scale: number?): Spin?
		local _, weld = attach(t, cf, scale)
		if t and weld then
			local off = ((t:GetAttribute("Offset") :: Vector3?) or Vector3.zero) * (scale or 1)
			local spin: Spin = { weld = weld, at = cf, off = off, kind = kind, rate = rate }
			table.insert(spins, spin)
			return spin
		end
		return nil
	end

	local hullKey = string.format("%d_%d", length, beam)
	attach(
		template("hull" .. hullKey, function()
			return buildHull(length, beam)
		end),
		CFrame.identity,
		nil,
		ShipArt.hullColor(hullStyle)
	)
	attach(
		template("timber" .. hullKey, function()
			return buildTimber(length, beam)
		end),
		CFrame.identity
	)

	-- Envelope: placed forward so the helm and stern stay open to the sky.
	local half = beam * (0.42 + load.Rig * 0.018)
	local long = length * (0.86 + load.Rig * 0.03)
	local envY, envZ = 8.6 + half + beam * 0.12, -length * 0.13
	local xs: { number } = { 0 }
	if load.Rig >= 4 then
		half *= 0.72
		xs = { -half * 1.12, half * 1.12 }
	end
	local envKey = string.format("%.1f_%.1f", half, long)
	local tint = ShipArt.sailColor(sailStyle)
	local tintT = template("envA" .. envKey, function()
		return buildEnvelope(half, long, true, load.Rig)
	end)
	local creamT = template("envB" .. envKey, function()
		return buildEnvelope(half, long, false, load.Rig)
	end)
	for _, x in xs do
		local stripes = attach(tintT, CFrame.new(x, envY, envZ), nil, tint)
		local cream = attach(creamT, CFrame.new(x, envY, envZ))
		if stripes and cream then
			table.insert(balloon, stripes)
			table.insert(balloon, cream)
		end
	end
	attach(
		template("rigging" .. envKey .. hullKey, function()
			return buildRigging(length, beam, half, long, envY, envZ, xs)
		end),
		CFrame.identity
	)

	local mountList: { Vector3 } = {}
	for i = 1, mounts do
		local side = if i % 2 == 1 then -1 else 1
		local pairsTotal = math.max(1, math.ceil(mounts / 2))
		local spread = length * 0.52
		table.insert(mountList, V(side, 0, -spread / 2 + (math.ceil(i / 2) - 0.5) * (spread / pairsTotal)))
	end
	attach(
		template("brass" .. hullKey .. "_" .. mounts, function()
			return buildBrass(length, beam, mountList)
		end),
		CFrame.identity
	)

	local l = lines(length, beam)
	spinner(template("wheel", buildWheel), CFrame.new(0, 3.5, length / 2 - 4.4), "wheel", 1)
	local winch = spinner(
		template("winch" .. load.Winch, function()
			return buildWinch(load.Winch)
		end),
		CFrame.new(0, 1.7, -length / 2 + 2.4),
		"winch",
		0
	)

	-- Engines and their propellers.
	local engine = template("engine" .. load.Engine, function()
		return buildEngine(load.Engine)
	end)
	local propR = 2.7 + load.Engine * 0.25
	local prop = template("prop" .. load.Engine, function()
		return buildProp(propR, 3 + load.Engine // 2, false)
	end)
	local pods: { CFrame } = if load.Engine >= 2
		then {
			CFrame.new(-beam / 2 - 2, 0.4, length / 2 - 5),
			CFrame.new(beam / 2 + 2, 0.4, length / 2 - 5),
		}
		else { CFrame.new(0, -beam * 0.24, length / 2 + 0.6) }
	local smoke: ParticleEmitter? = nil
	for _, at in pods do
		local pod = attach(engine, at)
		spinner(prop, at * CFrame.new(0, 0, 3 * (1 + load.Engine * 0.1)), "prop", 1)
		if pod and not plain and not smoke then
			local a = Instance.new("Attachment")
			a.Position = V(0, pod.Size.Y / 2, 0.6)
			a.Parent = pod
			local e = Instance.new("ParticleEmitter")
			e.Texture = "rbxasset://textures/particles/smoke_main.dds"
			e.Color = ColorSequence.new(C(255, 236, 214), C(214, 190, 214))
			e.LightInfluence = 0.6
			e.Size = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 0.8),
				NumberSequenceKeypoint.new(1, 5),
			})
			e.Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 0.55),
				NumberSequenceKeypoint.new(1, 1),
			})
			e.Lifetime = NumberRange.new(1.2, 2)
			e.Rate = 7
			e.Speed = NumberRange.new(2, 4)
			e.Rotation = NumberRange.new(0, 360)
			e.RotSpeed = NumberRange.new(-30, 30)
			e.SpreadAngle = Vector2.new(12, 12)
			e.Parent = a
			smoke = e
		end
	end

	if load.Rig >= 2 then
		-- Steering sails on outriggers.
		local sail = template("sail" .. hullKey, function()
			return buildSail(beam * 0.86, beam * 0.62)
		end)
		for _, s in { -1, 1 } do
			attach(
				sail,
				CFrame.new(s * (beam / 2 + beam * 0.36), 5.4, length * 0.04) * CFrame.Angles(0, 0, s * 0.42),
				nil,
				tint
			)
		end
	end
	if load.Rig >= 3 then
		local rotor = template("rotor" .. hullKey, function()
			return buildProp(beam * 0.62, 4, true)
		end)
		local bow = CFrame.new(0, envY + half + 1.6, envZ)
		spinner(rotor, bow, "rotor", 1)
	end

	-- Lantern glass.
	for i, x in { -1, 1 } do
		if plain or dead then
			break
		end
		local glass = Instance.new("Part")
		glass.Shape = Enum.PartType.Ball
		glass.Size = V(1, 1, 1)
		glass.Material = Enum.Material.Neon
		glass.Color = C(255, 190, 92)
		glass.CanCollide = false
		glass.CanQuery = false
		glass.CanTouch = false
		glass.Massless = true
		glass.CastShadow = false
		local cf = CFrame.new(x * l.half(0) * 0.92, l.sheer(0) + 2.45, l.zAt(0) - 0.2)
		glass.CFrame = root.CFrame * cf
		local w = Instance.new("Weld")
		w.Part0, w.Part1, w.C0 = root, glass, cf
		w.Parent = glass
		if i == 1 then
			local light = Instance.new("PointLight")
			light.Color = C(255, 178, 96)
			light.Range = 18
			light.Brightness = 1.1
			light.Parent = glass
		end
		glass.Parent = root
		table.insert(parts, glass)
	end

	-- A long pennant from the tail that streams with speed.
	local flag: Attachment? = nil
	local flagBeam: Beam? = nil
	local flagBase: Vector3? = nil
	if not plain and not dead then
		local a0 = Instance.new("Attachment")
		a0.CFrame = CFrame.new(0, envY + half * 1.12, envZ - long * 0.12)
		a0.Parent = root
		flagBase = a0.Position
		local a1 = Instance.new("Attachment")
		a1.CFrame = CFrame.new(0, envY + half * 1.12, envZ - long * 0.12 + 6)
		a1.Parent = root
		local beamFx = Instance.new("Beam")
		beamFx.Attachment0, beamFx.Attachment1 = a0, a1
		beamFx.Color = ColorSequence.new(tint, tint:Lerp(C(255, 226, 180), 0.6))
		beamFx.LightInfluence = 1
		beamFx.Transparency = NumberSequence.new(0)
		beamFx.Width0, beamFx.Width1 = 1, 0.1
		beamFx.Segments = 14
		beamFx.FaceCamera = true
		beamFx.Parent = root
		flag, flagBeam = a1, beamFx
		root.Destroying:Once(function()
			dead = true
		end)
	end

	return {
		root = root,
		parts = parts,
		spins = spins,
		flag = flag,
		flagBeam = flagBeam,
		flagBase = flagBase,
		winch = winch,
		smoke = smoke,
		smokeRate = -1,
		length = length,
		beam = beam,
		balloon = balloon,
		deckCargo = CFrame.new(0, 0.8, -length * 0.06),
		destroy = function()
			dead = true
			for _, p in parts do
				p:Destroy()
			end
			if flag then
				flag:Destroy()
			end
			if flagBeam then
				if flagBeam.Attachment0 then
					flagBeam.Attachment0:Destroy()
				end
				flagBeam:Destroy()
			end
		end,
	}
end

-- Call once a frame per visible ship. `drive` 0..1 is throttle, `steer` -1..1 turns the wheel.
function ShipArt.animate(rig: Rig, t: number, dt: number, drive: number, steer: number)
	for _, s in rig.spins do
		if s.weld.Parent then
			if s.kind == "prop" then
				s.rate = (s.rate + dt * (3 + drive * 22)) % (2 * pi)
				s.weld.C0 = s.at * CFrame.Angles(0, 0, s.rate) * CFrame.new(s.off)
			elseif s.kind == "rotor" then
				s.rate = (s.rate + dt * (6 + drive * 8)) % (2 * pi)
				s.weld.C0 = s.at * CFrame.Angles(0, s.rate, 0) * CFrame.new(s.off)
			elseif s.kind == "wheel" then
				s.rate += (steer * 2.6 - s.rate) * math.min(1, dt * 6)
				s.weld.C0 = s.at * CFrame.Angles(0, 0, -s.rate) * CFrame.new(s.off)
			end
		end
	end
	local flag, beam, base = rig.flag, rig.flagBeam, rig.flagBase
	if flag and beam and base then
		local wave = sin(t * 4.2)
		flag.Position = base
			+ V(cos(t * 2.7) * (1.8 - drive) - steer * 3, 0.6 + wave * 0.8 - 1.2 * (1 - drive), 6 + drive * 2.5)
		beam.CurveSize0 = 2 + sin(t * 6) * 1.4
		beam.CurveSize1 = 2 + cos(t * 5.3) * 1.4
	end
	if rig.smoke then
		local wantRate = 4 + drive * 14
		if math.abs(wantRate - rig.smokeRate) > 0.15 then
			rig.smokeRate = wantRate
			rig.smoke.Rate = wantRate
		end
	end
end

return ShipArt
