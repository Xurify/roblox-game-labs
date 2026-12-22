--!strict
--!native
-- Wrecks, cargo, strongboxes and sky folk.
local Mesh = require(script.Parent.Kit.Mesh)
local Paint = require(script.Parent.Kit.Paint)
local ShipArt = require(script.Parent.ShipArt)

local C = Color3.fromRGB
local V = Vector3.new
local V2 = Vector2.new
local sin, cos, pi = math.sin, math.cos, math.pi
local template = ShipArt.template

local OAK, OAK_DARK, BRASS = C(158, 108, 72), C(94, 62, 54), C(230, 176, 88)
local ROPE = C(212, 184, 138)

local ThingArt = {}

-- A liner broken in two, ribs bare, mast snapped, still held up by one tired balloon. About 60 long.
function ThingArt.wreck(kind: number): MeshPart?
	return template("wreck" .. kind, function()
		local b = Mesh.new()
		local function half(cf: CFrame, bow: boolean)
			local rings: { { Vector3 } } = {}
			local cols: { Color3 } = {}
			for i = 0, 9 do
				local t = i / 9
				local w = if bow then 8 * math.max(0.05, cos(t * pi / 2) ^ 0.6) else 8 - (1 - t) * 0.6
				local z = -t * 20
				local ring = {}
				for s = 0, 14 do
					local a = s / 14 * pi
					local ragged = if i == 0 then math.noise(s * 1.9, kind, 3) * 7 else 0
					local lift = if bow then t ^ 3 * 5 else 0
					table.insert(
						ring,
						(
							cf:PointToWorldSpace(
								V(cos(a) * w, -sin(a) ^ 0.8 * 7.6 * (1 - t * 0.3) + lift + 2.4, z + ragged)
							)
						)
					)
				end
				for s = 14, 0, -1 do
					local a = s / 14 * pi
					local ragged = if i == 0 then math.noise(s * 1.9, kind, 3) * 7 else 0
					local lift = if bow then t ^ 3 * 5 else 0
					table.insert(
						ring,
						(
							cf:PointToWorldSpace(
								V(cos(a) * (w - 0.6), -sin(a) ^ 0.8 * 7 * (1 - t * 0.3) + lift + 2.6, z + ragged)
							)
						)
					)
				end
				rings[i + 1] = ring
				cols[i + 1] = if i % 2 == 0 then C(150, 104, 82) else C(168, 120, 90)
			end
			b:loft(rings, cols)
			-- Bare ribs reaching past the break.
			for i = 0, 2 do
				local z = 2 + i * 3.4
				local path = {}
				for s = 0, 10 do
					local a = s / 10 * pi
					if s <= 7 - i then
						table.insert(
							path,
							(
								cf:PointToWorldSpace(
									V(cos(a) * (7.8 - i * 0.4), -sin(a) ^ 0.8 * (7.4 - i * 0.6) + 2.4, z)
								)
							)
						)
					end
				end
				b:tube(path, 0.42, 6, OAK_DARK)
			end
			local rail = {}
			for i = 0, 8 do
				local t = i / 9
				local w = if bow then 8 * math.max(0.05, cos(t * pi / 2) ^ 0.6) else 8 - (1 - t) * 0.6
				table.insert(rail, (cf:PointToWorldSpace(V(w, 2.8 + (if bow then t ^ 3 * 5 else 0), -t * 20))))
			end
			b:tube(rail, 0.44, 6, OAK)
			for i = 1, 6 do
				b:box(
					V(13 - (if bow then i * 1.3 else 0), 0.4, 2),
					0.1,
					cf * CFrame.new(math.noise(i, kind) * 1.4, 0.3, -i * 2.6),
					if i % 2 == 0 then OAK else C(140, 98, 76)
				)
			end
		end
		half(CFrame.new(0, 0, -5) * CFrame.Angles(0.24, 0.1, 0.16), true)
		half(CFrame.new(1, -1.6, 5) * CFrame.Angles(0.2, pi - 0.16, 0.26), false)
		-- Snapped mast with the top hanging in its own shrouds.
		b:tube({ V(0, -3, -9), V(0.8, 8, -9.6), V(1.2, 13, -10) }, 0.9, 8, OAK)
		b:tube({ V(1.6, 13.6, -10), V(8, 11, -8), V(15, 4, -5) }, function(t)
			return 0.8 - t * 0.4
		end, 8, OAK)
		b:tube({ V(-1, 9.4, -15), V(3, 10, -4) }, 0.42, 6, OAK_DARK)
		-- Torn sail.
		local col = ({ C(206, 92, 76), C(70, 128, 142), C(226, 184, 118) })[kind]
		local rows: { { number } } = {}
		for i = 0, 6 do
			local row = {}
			for s = 0, 6 do
				local u, t = s / 6, i / 6
				local top = V(1.4 + u * 12, 13 - u * 7, -9.8 + u * 4)
				local drop = t * (11 - u * 3 + math.noise(s * 2.3, kind, 1) * 7)
				row[s + 1] = b:vert(
					top + V(sin(t * 3 + u * 2) * 1.2, -drop, sin(u * 5 + t * 2) * 1.4),
					col:Lerp(C(255, 238, 210), if s % 2 == 0 then 0.5 else 0)
				)
			end
			rows[i + 1] = row
		end
		for i = 1, 6 do
			for s = 1, 6 do
				if not (i == 5 and s == 3) and not (i == 6 and s % 2 == kind % 2) then
					b:quad(rows[i][s], rows[i + 1][s], rows[i + 1][s + 1], rows[i][s + 1])
					b:quad(rows[i][s + 1], rows[i + 1][s + 1], rows[i + 1][s], rows[i][s])
				end
			end
		end
		-- The last gasbag, patched and leaning.
		b:blob(V(13, 11.6, 22), 3, CFrame.new(-5, 21, 6) * CFrame.Angles(0.16, 0.3, 0.2), C(232, 206, 176), function(d)
			return 1 + 0.05 * math.abs(sin(math.atan2(d.Y, d.X) * 6))
		end)
		for i = -1, 1 do
			b:tube({ V(-5 - 5 * (i % 2), 16.4, 6 + i * 6), V(-7, 3, 6 + i * 5) }, 0.16, 4, ROPE)
			b:tube({ V(0, 17, 6 + i * 6), V(6.6, 2.6, 6 + i * 5) }, 0.16, 4, ROPE)
		end
		b:shade({ low = 0.62, high = 1.06, under = 0.3, grain = 0.1, tint = C(70, 52, 112), seed = kind })
		return b:build({ smooth = 36, material = Enum.Material.WoodPlanks, uv = 9, name = "Wreck" })
	end)
end

-- Sky cargo: a brass-bound chest with a lifting ring, about 5 studs wide.
function ThingArt.crate(rare: boolean): MeshPart?
	return template("crate" .. tostring(rare), function()
		local b = Mesh.new()
		local wood = if rare then C(255, 255, 255) else C(206, 142, 88)
		b:box(V(4.6, 2.9, 3.4), 0.24, CFrame.new(0, -0.5, 0), wood)
		-- Barrel lid.
		local rings: { { Vector3 } } = {}
		for i = 0, 1 do
			local ring = {}
			for s = 0, 10 do
				local a = s / 10 * pi
				table.insert(ring, V(2.3 - i * 4.6, 0.95 + sin(a) * 1.25, -cos(a) * 1.7))
			end
			rings[i + 1] = ring
		end
		b:loft(rings, wood:Lerp(C(255, 226, 170), 0.18))
		for _, x in { -1.9, 0, 1.9 } do
			local band = {}
			for s = 0, 10 do
				local a = s / 10 * pi
				table.insert(band, V(x, 0.95 + sin(a) * 1.34, -cos(a) * 1.8))
			end
			table.insert(band, V(x, -2, 1.8))
			table.insert(band, V(x, -2, -1.8))
			table.insert(band, band[1])
			b:tube(band, 0.24, 5, BRASS)
		end
		for _, z in { -1.72, 1.72 } do
			b:tube({ V(-2.4, 0.95, z), V(2.4, 0.95, z) }, 0.2, 5, BRASS)
			b:box(V(1.2, 1.3, 0.4), 0.14, CFrame.new(0, 0.7, z * 1.05), C(255, 218, 130))
		end
		for _, x in { -1, 1 } do
			for _, y in { -1.9, 0.7 } do
				for _, z in { -1, 1 } do
					b:blob(V(0.7, 0.7, 0.7), 1, CFrame.new(x * 2.3, y, z * 1.7), BRASS)
				end
			end
		end
		local ring = {}
		for i = 0, 14 do
			local a = i / 14 * 2 * pi
			table.insert(ring, V(cos(a) * 0.8, 3 + sin(a) * 0.8, 0))
		end
		b:tube(ring, 0.17, 5, C(255, 218, 130))
		b:shade({ low = 0.76, high = 1.1, grain = 0.05 })
		return b:build({ smooth = 36, material = Enum.Material.Wood, uv = 5, name = "Crate" })
	end)
end

-- The small balloon that keeps a crate afloat.
function ThingArt.crateFloat(): MeshPart?
	return template("float", function()
		local b = Mesh.new()
		b:lathe(
			{ V2(0, 5.4), V2(0.5, 5.4), V2(1.5, 6.6), V2(2.1, 8.2), V2(1.9, 9.8), V2(1.1, 10.9), V2(0, 11.3) },
			14,
			nil,
			C(255, 255, 255)
		)
		b:paint(function(p, c)
			local seg = math.floor((math.atan2(p.Z, p.X) / pi + 1) * 4 + 0.02) % 2
			return if seg == 0 then c else C(255, 234, 200)
		end)
		for i = 0, 3 do
			local a = i / 4 * 2 * pi + 0.4
			b:tube({ V(0, 3.6, 0), V(cos(a) * 1.3, 6.8, sin(a) * 1.3) }, 0.06, 4, ROPE)
		end
		b:shade({ low = 0.8, high = 1.02, tint = C(130, 80, 130) })
		return b:build({ smooth = 60, material = Enum.Material.SmoothPlastic, name = "CrateFloat" })
	end)
end

-- A paper sky lantern: ribbed oiled paper, brass collar and crown, a tray for the flame. About 11 tall.
-- White paper, so the part colour can be the skipper's sail.
function ThingArt.lantern(): MeshPart?
	return template("paperLantern", function()
		local b = Mesh.new()
		b:lathe(
			{
				V2(1.9, -4.6),
				V2(2.6, -4.2),
				V2(3.5, -2.6),
				V2(3.95, -0.6),
				V2(4, 1.2),
				V2(3.5, 3.2),
				V2(2.3, 4.6),
				V2(1.3, 5.1),
			},
			20,
			nil,
			{
				C(255, 170, 104),
				C(255, 200, 138),
				C(255, 236, 190),
				C(255, 250, 226),
				C(255, 246, 224),
				C(255, 226, 190),
				C(246, 200, 164),
				C(236, 186, 150),
			}
		)
		b:lathe({ V2(2, -5), V2(2.3, -4.9), V2(2.2, -4.3), V2(1.9, -4.3) }, 16, nil, BRASS)
		b:lathe({ V2(1.5, 4.9), V2(1.7, 5.2), V2(1, 6), V2(0.3, 6.4), V2(0.2, 7), V2(0, 7) }, 14, nil, BRASS)
		for i = 0, 9 do
			local a = i / 10 * 2 * pi
			local rib = {}
			for _, p in
				{
					V2(2.62, -4.2),
					V2(3.55, -2.6),
					V2(4, -0.6),
					V2(4.05, 1.2),
					V2(3.55, 3.2),
					V2(2.35, 4.6),
					V2(1.4, 5.1),
				}
			do
				table.insert(rib, V(cos(a) * p.X, p.Y, sin(a) * p.X))
			end
			b:tube(rib, 0.1, 4, C(196, 120, 82))
		end
		-- Three cords and a tassel.
		for i = 0, 2 do
			local a = i / 3 * 2 * pi
			b:tube({ V(cos(a) * 2, -4.9, sin(a) * 2), V(0, -6.6, 0) }, 0.09, 4, ROPE)
		end
		b:lathe({ V2(0, -6.3), V2(0.45, -6.6), V2(0.3, -7), V2(0.6, -8.6), V2(0, -8.6) }, 8, nil, C(216, 65, 47))
		b:shade({ low = 0.98, high = 1.04, under = 0.05, grain = 0.03 })
		return b:build({ smooth = 50, material = Enum.Material.SmoothPlastic, name = "PaperLantern" })
	end)
end

local haloPic: Content? = nil
-- A soft round light for things that must be found from far away.
function ThingArt.halo(): Content?
	if not haloPic then
		haloPic = Paint.image(64, 64, function(x, y)
			local d = math.min(1, math.sqrt((x - 32) ^ 2 + (y - 32) ^ 2) / 31)
			local a = (1 - d) ^ 2.2 * 0.8 + math.max(0, 1 - d * 4) * 0.6
			return 1, 1, 1, math.clamp(a, 0, 1)
		end)
	end
	return haloPic
end

-- The captain's strongbox: teal enamel, heavy brass, too heavy for a winch.
function ThingArt.strongbox(): MeshPart?
	return template("strongbox", function()
		local b = Mesh.new()
		b:box(V(6, 5, 5), 0.6, nil, C(38, 116, 126))
		for _, y in { -2.2, 2.2 } do
			b:box(V(6.5, 0.8, 5.5), 0.25, CFrame.new(0, y, 0), BRASS)
		end
		for _, x in { -2.7, 2.7 } do
			b:box(V(0.9, 5, 5.5), 0.25, CFrame.new(x, 0, 0), BRASS)
		end
		for _, z in { -1, 1 } do
			b:lathe(
				{ V2(0, 0), V2(1.6, 0), V2(1.5, 0.5), V2(1, 0.6), V2(0.9, 0.3), V2(0, 0.3) },
				16,
				CFrame.new(0, 0, z * 2.5) * CFrame.Angles(z * pi / 2, 0, 0),
				C(255, 218, 130)
			)
			for i = 0, 3 do
				local a = i / 4 * 2 * pi + 0.4
				b:tube({ V(0, 0, z * 3.1), V(cos(a) * 1.3, sin(a) * 1.3, z * 3.2) }, 0.16, 5, BRASS)
			end
		end
		b:tube(Mesh.curve({ V(-1.6, 2.6, 0), V(-1.2, 4.2, 0), V(1.2, 4.2, 0), V(1.6, 2.6, 0) }, 5), 0.3, 6, BRASS)
		b:shade({ low = 0.74, high = 1.1 })
		return b:build({ smooth = 34, material = Enum.Material.Metal, reflectance = 0.06, name = "Strongbox" })
	end)
end

------------------------------------------------------------------ sky folk (feet at y 0, about 5.2 tall, facing -Z)

export type Folk = { body: MeshPart?, head: MeshPart?, armL: MeshPart?, armR: MeshPart? }

local COATS = { C(42, 112, 122), C(206, 82, 58), C(226, 170, 78), C(84, 94, 152), C(122, 146, 88) }
local HATS = { C(94, 62, 54), C(38, 84, 98), C(170, 62, 52), C(72, 66, 104), C(200, 146, 84) }
local SKINS = { C(238, 186, 150), C(172, 116, 86), C(250, 206, 174), C(126, 82, 66), C(210, 152, 116) }

function ThingArt.folkBody(k: number): MeshPart?
	return template("folkBody" .. k, function()
		local b = Mesh.new()
		local coat = COATS[k]
		for _, x in { -0.55, 0.55 } do
			b:lathe(
				{ V2(0, 0), V2(0.52, 0.05), V2(0.5, 0.7), V2(0.42, 1), V2(0.44, 2) },
				9,
				CFrame.new(x, 0, 0),
				C(72, 52, 58)
			)
			b:blob(V(0.9, 0.6, 1.3), 1, CFrame.new(x, 0.3, -0.2), C(72, 52, 58))
		end
		b:lathe({
			V2(0, 1.1),
			V2(1.5, 1.1),
			V2(1.34, 1.7),
			V2(1, 2.4),
			V2(1.02, 3),
			V2(0.9, 3.5),
			V2(0.42, 3.85),
			V2(0, 3.9),
		}, 14, nil, coat)
		b:lathe({ V2(1.04, 2.1), V2(1.16, 2.2), V2(1.16, 2.45), V2(1.04, 2.55) }, 14, nil, C(94, 62, 54))
		b:box(V(0.5, 0.5, 0.2), 0.08, CFrame.new(0, 2.32, -1.12), BRASS)
		for i = 0, 2 do
			b:blob(V(0.2, 0.2, 0.14), 1, CFrame.new(0.2, 2.8 + i * 0.32, -0.98 + i * 0.03), BRASS)
		end
		b:lathe(
			{ V2(0.4, 3.5), V2(0.86, 3.5), V2(0.92, 3.8), V2(0.56, 4.05), V2(0.4, 4) },
			12,
			nil,
			if k == 2 then C(250, 226, 180) else C(214, 74, 54)
		)
		b:shade({ low = 0.75, high = 1.08 })
		return b:build({ smooth = 50, material = Enum.Material.SmoothPlastic, name = "FolkBody" })
	end)
end

function ThingArt.folkHead(k: number): MeshPart?
	return template("folkHead" .. k, function()
		local b = Mesh.new()
		-- Origin at the neck.
		b:blob(V(1.7, 1.7, 1.6), 3, CFrame.new(0, 0.85, 0), SKINS[k])
		b:blob(V(0.36, 0.34, 0.4), 1, CFrame.new(0, 0.78, -0.84), SKINS[k]:Lerp(C(220, 90, 80), 0.25))
		for _, x in { -0.34, 0.34 } do
			b:blob(V(0.26, 0.36, 0.14), 2, CFrame.new(x, 0.98, -0.75), C(44, 28, 40))
			b:blob(V(0.09, 0.1, 0.06), 1, CFrame.new(x + 0.05, 1.06, -0.83), C(255, 255, 255))
		end
		if k % 2 == 1 then
			b:blob(V(1.1, 0.7, 0.6), 2, CFrame.new(0, 0.4, -0.6), C(236, 220, 206))
		end
		local hat = HATS[k]
		if k % 3 == 0 then
			-- Knitted cap with a bobble.
			b:lathe({ V2(0.92, 1.1), V2(0.96, 1.3), V2(0.84, 1.7), V2(0.4, 2.1), V2(0, 2.2) }, 12, nil, hat)
			b:blob(V(0.6, 0.6, 0.6), 1, CFrame.new(0, 2.3, 0), C(250, 226, 180))
		else
			-- Wide navigator's hat with one side pinned up.
			b:lathe(
				{ V2(0, 1.16), V2(1.6, 1.2), V2(1.66, 1.32), V2(0.86, 1.4), V2(0.8, 2), V2(0.6, 2.26), V2(0, 2.3) },
				16,
				nil,
				hat
			)
			b:lathe({ V2(0.88, 1.36), V2(0.92, 1.4), V2(0.9, 1.64), V2(0.84, 1.66) }, 16, nil, BRASS)
			b:tube(Mesh.curve({ V(0.8, 1.5, 0.1), V(1.2, 2.2, 0.4), V(1, 2.8, 1) }, 4), function(t)
				return 0.16 * (1 - t) + 0.02
			end, 5, C(255, 240, 220))
		end
		b:shade({ low = 0.84, high = 1.06, under = 0.15 })
		return b:build({ smooth = 60, material = Enum.Material.SmoothPlastic, name = "FolkHead" })
	end)
end

function ThingArt.folkArm(k: number): MeshPart?
	return template("folkArm" .. k, function()
		local b = Mesh.new()
		-- Origin at the shoulder, hanging down.
		b:tube({ V(0, 0.1, 0), V(0, -0.8, 0), V(0, -1.4, -0.2) }, function(t)
			return 0.36 + t * 0.06
		end, 8, COATS[k])
		b:lathe(
			{ V2(0.42, -1.5), V2(0.5, -1.42), V2(0.5, -1.2), V2(0.42, -1.12) },
			9,
			CFrame.new(0, 0, -0.14),
			C(250, 226, 180)
		)
		b:blob(V(0.6, 0.62, 0.6), 1, CFrame.new(0, -1.66, -0.24), SKINS[k])
		b:shade({ low = 0.82 })
		return b:build({ smooth = 60, material = Enum.Material.SmoothPlastic, name = "FolkArm" })
	end)
end

ThingArt.FolkKinds = 5

export type Person = {
	step: (t: number, act: string, power: number) -> (),
	destroy: () -> (),
}

-- Dresses `root` (any part) as a person whose feet sit `feet` studs below its centre.
function ThingArt.person(root: BasePart, k: number, feet: number, scale: number?): Person
	local s = scale or 1
	local welds: { { w: Weld, at: CFrame, off: Vector3 } } = {}
	local parts: { BasePart } = {}
	local kind = (k - 1) % ThingArt.FolkKinds + 1
	local base = CFrame.new(0, -feet, 0)
	for _, spec in
		{
			{ ThingArt.folkBody(kind), CFrame.new(0, 0, 0) },
			{ ThingArt.folkHead(kind), CFrame.new(0, 3.75 * s, 0) },
			{ ThingArt.folkArm(kind), CFrame.new(-1.12 * s, 3.4 * s, 0) },
			{ ThingArt.folkArm(kind), CFrame.new(1.12 * s, 3.4 * s, 0) },
		} :: { { any } }
	do
		local t: MeshPart? = spec[1]
		if t then
			local p = Mesh.attach(t, root, base * spec[2], s)
			p.CastShadow = false
			table.insert(parts, p)
			table.insert(welds, {
				w = p:FindFirstChildOfClass("Weld") :: Weld,
				at = base * spec[2],
				off = ((t:GetAttribute("Offset") :: Vector3?) or Vector3.zero) * s,
			})
		end
	end
	local seed = k * 1.7
	return {
		step = function(t, act, power)
			if #welds < 4 or not welds[1].w.Parent then
				return
			end
			local bob = sin(t * 2.2 + seed) * 0.05
			local look = sin(t * 0.5 + seed) * 0.5
			local l, r = 0.12, 0.12
			local lx, rx = sin(t * 2.2 + seed) * 0.08, -sin(t * 2.2 + seed) * 0.08
			if act == "haul" then
				local h = sin(t * 11) * 0.5
				lx, rx, l, r = 1.5 + h, 1.5 - h, -0.1, -0.1
			elseif act == "wave" then
				rx, r = 2.7 + sin(t * 9 + seed) * 0.3, 0.5 + sin(t * 9 + seed) * 0.4
			elseif act == "cheer" then
				lx, rx = 2.9 + sin(t * 12) * 0.2, 2.9 - sin(t * 12) * 0.2
				bob = math.abs(sin(t * 8 + seed)) * 0.7 * power
			end
			local lean = CFrame.new(0, bob * s, 0)
			welds[1].w.C0 = lean * welds[1].at * CFrame.new(welds[1].off)
			welds[2].w.C0 = lean
				* welds[2].at
				* CFrame.Angles(bob, look, sin(t + seed) * 0.05)
				* CFrame.new(welds[2].off)
			welds[3].w.C0 = lean * welds[3].at * CFrame.Angles(lx, 0, -l) * CFrame.new(welds[3].off)
			welds[4].w.C0 = lean * welds[4].at * CFrame.Angles(rx, 0, r) * CFrame.new(welds[4].off)
		end,
		destroy = function()
			for _, p in parts do
				p:Destroy()
			end
		end,
	}
end

return ThingArt
