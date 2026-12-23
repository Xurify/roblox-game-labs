--!strict
-- The four hunters: same frame, four outlines you can name in fog. Joints at the origin, facing -Z.
local Kit = script.Parent.Parent.Kit
local Mesh = require(Kit.Mesh)

local HunterMesh = {}

local hex = Color3.fromHex
local v3 = Vector3.new
local pi, cos, sin, abs = math.pi, math.cos, math.sin, math.abs

export type Look = { cloth: Color3, cape: Color3, trim: Color3, glow: Color3, fur: Color3 }

local LEATHER, STRAP, BONE, IRON, DARK = hex("7A5638"), hex("4A3324"), hex("E8DCC0"), hex("5E6A6C"), hex("22201F")

HunterMesh.Looks = {
	Snarer = {
		cloth = hex("76603B"),
		cape = hex("94662A"),
		trim = hex("FFB45A"),
		glow = hex("FFB03A"),
		fur = hex("6A4A30"),
	},
	Mender = {
		cloth = hex("5D7664"),
		cape = hex("A39E88"),
		trim = hex("6FF0C0"),
		glow = hex("4CF0B0"),
		fur = hex("A9B59A"),
	},
	Warden = {
		cloth = hex("4F6A7A"),
		cape = hex("3A637C"),
		trim = hex("8CD3F2"),
		glow = hex("6CC8FF"),
		fur = hex("8E9AA0"),
	},
	Striker = {
		cloth = hex("6F4136"),
		cape = hex("A23B23"),
		trim = hex("FF7A4A"),
		glow = hex("FF5A2A"),
		fur = hex("3A2A28"),
	},
} :: { [string]: Look }

local UP = CFrame.Angles(pi / 2, 0, 0) -- rings stacked upward instead of forward

local function mix(a: Color3, b: Color3, t: number): Color3
	return a:Lerp(b, math.clamp(t, 0, 1))
end

local function column(b: Mesh.Builder, list: { { number } }, sides: number, color: Color3 | { Color3 }, shape: number?)
	local rings: { { Vector3 } } = {}
	for i, s in list do
		rings[i] = Mesh.ring(CFrame.new(s[5] or 0, s[1], s[4] or 0) * UP, s[2] * 2, s[3] * 2, sides, shape or 2.3)
	end
	b:loft(rings, color)
end

local function limb(b: Mesh.Builder, len: number, radii: { number }, color: Color3, wraps: Color3?)
	local rings: { { Vector3 } } = {}
	local colors: { Color3 } = {}
	for i, r in radii do
		local t = (i - 1) / (#radii - 1)
		rings[i] = Mesh.ring(CFrame.new(0, 0, -len * t), r * 2, r * 2.1, 10)
		colors[i] = if wraps and i % 2 == 0 then wraps else color
	end
	b:loft(rings, colors)
end

local function spike(b: Mesh.Builder, path: { Vector3 }, r: number, c0: Color3, c1: Color3)
	b:tube(path, function(t: number): number
		return r * (1 - t) + 0.006
	end, 6, { c0, mix(c0, c1, 0.6), c1 })
end

local function furRing(b: Mesh.Builder, at: Vector3, r: number, depth: number, color: Color3)
	for i = 0, 15 do
		local a = i / 16 * 2 * pi
		local d = v3(cos(a), 0, sin(a) * depth)
		local p = at + d * r
		b:blob(v3(0.42, 0.34, 0.42), 1, CFrame.new(p), mix(color, BONE, (i * 7 % 5) * 0.05), Mesh.rough(0.2, 2, i))
		spike(b, { p, p + d * 0.24 + v3(0, 0.02, 0), p + d * 0.34 - v3(0, 0.2, 0) }, 0.13, color, mix(color, BONE, 0.4))
	end
end

local function torso(role: string, look: Look): MeshPart?
	local b = Mesh.new()
	-- Coat with a skirt of hide panels, belt, chest straps and shoulder armour.
	column(
		b,
		{
			{ -0.85, 0.74, 0.6, 0.02 },
			{ -0.35, 0.64, 0.5, 0.02 },
			{ 0.12, 0.54, 0.4, 0 },
			{ 0.6, 0.55, 0.39, 0 },
			{ 1.15, 0.7, 0.45, 0 },
			{ 1.6, 0.8, 0.46, 0.02 },
			{ 1.9, 0.6, 0.4, 0.02 },
			{ 2.12, 0.3, 0.3, 0 },
		},
		20,
		{
			mix(look.cloth, DARK, 0.35),
			look.cloth,
			look.cloth,
			look.cloth,
			look.cloth,
			look.cloth,
			look.cloth,
			look.fur,
		}
	)
	b:paint(function(p: Vector3, c: Color3): Color3
		if p.Y < -0.1 and abs(p.X) < 0.12 then
			return mix(c, DARK, 0.7)
		end
		return mix(c, DARK, math.noise(p.X * 2, p.Y * 2, p.Z * 2) * 0.25)
	end)
	column(b, { { 0.02, 0.62, 0.47 }, { 0.08, 0.64, 0.49 }, { 0.24, 0.64, 0.49 }, { 0.3, 0.61, 0.46 } }, 18, STRAP)
	b:box(v3(0.34, 0.3, 0.12), 0.06, CFrame.new(0, 0.16, -0.5), mix(BONE, look.trim, 0.35))
	for side = -1, 1, 2 do
		b:box(
			v3(0.3, 0.36, 0.22),
			0.07,
			CFrame.new(side * 0.5, 0.04, -0.34) * CFrame.Angles(0, side * -0.5, 0),
			LEATHER
		)
		b:tube(
			Mesh.curve({ v3(side * 0.66, 1.72, -0.2), v3(side * 0.2, 1.05, -0.5), v3(side * -0.42, 0.3, -0.44) }, 4),
			0.07,
			6,
			STRAP
		)
	end
	b:blob(v3(0.36, 0.36, 0.14), 1, CFrame.new(0, 1.02, -0.5), look.trim)
	if role == "Warden" then
		-- Shell pauldrons, twice the shoulder.
		for side = -1, 1, 2 do
			for i = 0, 2 do
				b:blob(
					v3(1.0 - i * 0.12, 0.42, 1.15 - i * 0.1),
					2,
					CFrame.new(side * (0.86 + i * 0.16), 1.86 - i * 0.24, 0)
						* CFrame.Angles(0, 0, side * (-0.35 - i * 0.2)),
					mix(look.fur, look.cape, i * 0.3),
					Mesh.rough(0.05, 2, i)
				)
			end
			spike(b, { v3(side * 1.05, 2.0, 0), v3(side * 1.35, 2.35, 0), v3(side * 1.4, 2.7, 0) }, 0.16, BONE, LEATHER)
		end
	elseif role == "Snarer" then
		furRing(b, v3(0, 1.92, 0.05), 0.62, 0.75, look.fur)
		-- A coil of rope across the chest.
		for i = 0, 2 do
			local loop: { Vector3 } = {}
			for j = 0, 18 do
				local a = j / 18 * 2 * pi
				loop[j + 1] = v3(
					cos(a) * (0.78 + i * 0.05) * 0.75 - sin(a) * 0.5,
					0.95 + sin(a) * 1.0 + i * 0.09,
					sin(a) * 0.05 - cos(a) * 0.08
				) + v3(0, 0, if sin(a) > -2 then -0.0 else 0)
			end
			local wrap: { Vector3 } = {}
			for j, p in loop do
				wrap[j] = v3(p.X, p.Y, (if j <= 10 then -0.52 else 0.5))
			end
			b:tube(wrap, 0.055, 5, mix(look.trim, LEATHER, 0.5))
		end
	elseif role == "Mender" then
		-- A tall collar and little pots of glowing spores on the belt.
		column(b, { { 1.8, 0.66, 0.5, 0.05 }, { 2.1, 0.6, 0.5, 0.1 }, { 2.45, 0.66, 0.56, 0.16 } }, 18, look.cape)
		for i = -1, 1 do
			b:lathe({
				Vector2.new(0.02, 0),
				Vector2.new(0.12, 0.02),
				Vector2.new(0.13, 0.2),
				Vector2.new(0.07, 0.26),
				Vector2.new(0.08, 0.32),
			}, 8, CFrame.new(i * 0.28, -0.24, -0.56), mix(look.trim, hex("1F5A5E"), 0.2))
		end
	else
		furRing(b, v3(0, 1.88, 0.12), 0.55, 0.7, look.fur)
		for side = -1, 1, 2 do
			b:blob(
				v3(0.62, 0.4, 0.72),
				2,
				CFrame.new(side * 0.86, 1.8, 0) * CFrame.Angles(0, 0, side * -0.5),
				look.cape,
				Mesh.rough(0.04, 2, 1)
			)
			b:blob(
				v3(0.5, 0.34, 0.6),
				2,
				CFrame.new(side * 1.0, 1.56, 0) * CFrame.Angles(0, 0, side * -0.8),
				mix(look.cape, DARK, 0.3),
				Mesh.rough(0.04, 2, 4)
			)
		end
	end
	b:shade({ low = 0.72, high = 1.12, under = 0.3 })
	return b:build({ material = Enum.Material.Leather, uv = 3, smooth = 45, name = "Torso" })
end

local function head(role: string, look: Look): MeshPart?
	local b = Mesh.new()
	if role == "Snarer" then
		-- Wide hide hat over a slatted bone mask.
		column(
			b,
			{ { 0.05, 0.26, 0.28 }, { 0.3, 0.4, 0.42 }, { 0.62, 0.45, 0.47 }, { 0.95, 0.4, 0.42 } },
			16,
			hex("4A3A30")
		)
		b:lathe({
			Vector2.new(1.18, 0.82),
			Vector2.new(1.12, 0.92),
			Vector2.new(0.55, 1.0),
			Vector2.new(0.48, 1.38),
			Vector2.new(0.3, 1.5),
			Vector2.new(0.01, 1.46),
		}, 20, CFrame.Angles(-0.08, 0, 0), look.cape)
		b:lathe({ Vector2.new(0.4, 0.84), Vector2.new(1.17, 0.81) }, 20, CFrame.Angles(-0.08, 0, 0), DARK)
		b:lathe(
			{ Vector2.new(0.53, 1.02), Vector2.new(0.55, 1.06), Vector2.new(0.52, 1.18), Vector2.new(0.5, 1.2) },
			20,
			CFrame.Angles(-0.08, 0, 0),
			STRAP
		)
		b:blob(v3(0.72, 0.8, 0.36), 2, CFrame.new(0, 0.48, -0.3), BONE, Mesh.rough(0.03, 2, 1))
		for i = -2, 2 do
			b:box(v3(0.045, 0.34, 0.05), 0.02, CFrame.new(i * 0.1, 0.26, -0.48 + abs(i) * 0.02), DARK)
		end
		for side = -1, 1, 2 do
			spike(
				b,
				{ v3(side * 0.5, 1.1, -0.1), v3(side * 0.66, 1.4, 0), v3(side * 0.62, 1.8, 0.15) },
				0.08,
				BONE,
				LEATHER
			)
		end
	elseif role == "Mender" then
		-- A hood and a long bird mask.
		column(b, {
			{ 0.0, 0.42, 0.44, 0.06 },
			{ 0.3, 0.56, 0.58, 0.08 },
			{ 0.7, 0.58, 0.6, 0.06 },
			{ 1.05, 0.44, 0.5, 0.1 },
			{ 1.32, 0.2, 0.3, 0.26 },
			{ 1.45, 0.05, 0.08, 0.46 },
		}, 20, look.cape)
		b:blob(v3(0.8, 0.86, 0.5), 2, CFrame.new(0, 0.58, -0.34), DARK)
		b:loft({
			Mesh.ring(CFrame.new(0, 0.55, -0.42), 0.6, 0.62, 12),
			Mesh.ring(CFrame.new(0, 0.5, -0.75), 0.36, 0.36, 12),
			Mesh.ring(CFrame.new(0, 0.36, -1.1), 0.2, 0.2, 12),
			Mesh.ring(CFrame.new(0, 0.12, -1.42), 0.06, 0.07, 12),
		}, { BONE, BONE, mix(BONE, LEATHER, 0.4), LEATHER })
	elseif role == "Warden" then
		-- An iron pot helm with bull horns and a barred visor.
		column(b, {
			{ 0.0, 0.42, 0.42 },
			{ 0.2, 0.52, 0.54 },
			{ 0.62, 0.55, 0.57 },
			{ 0.98, 0.46, 0.5 },
			{ 1.18, 0.24, 0.28 },
		}, 18, IRON, 2.6)
		b:box(v3(0.16, 0.86, 0.12), 0.05, CFrame.new(0, 0.6, -0.55), mix(IRON, BONE, 0.4))
		b:box(v3(0.92, 0.14, 0.14), 0.05, CFrame.new(0, 0.86, -0.48), mix(IRON, BONE, 0.4))
		b:box(v3(0.8, 0.16, 0.06), 0.03, CFrame.new(0, 0.64, -0.53), DARK)
		for side = -1, 1, 2 do
			spike(
				b,
				Mesh.curve({
					v3(side * 0.44, 0.8, 0),
					v3(side * 0.86, 0.92, -0.05),
					v3(side * 1.06, 1.24, -0.2),
					v3(side * 0.94, 1.56, -0.4),
				}, 3),
				0.17,
				BONE,
				LEATHER
			)
		end
	else
		-- A wolf mask with ears, and a crest that streams back.
		column(b, {
			{ 0.02, 0.32, 0.34 },
			{ 0.3, 0.46, 0.48 },
			{ 0.72, 0.48, 0.5 },
			{ 1.02, 0.34, 0.4 },
			{ 1.14, 0.12, 0.18 },
		}, 16, look.fur)
		b:loft({
			Mesh.ring(CFrame.new(0, 0.66, -0.3), 0.9, 0.78, 14, 2.4),
			Mesh.ring(CFrame.new(0, 0.6, -0.54), 0.72, 0.56, 14, 2.4),
			Mesh.ring(CFrame.new(0, 0.44, -0.86), 0.38, 0.32, 14, 2.4),
			Mesh.ring(CFrame.new(0, 0.36, -1.22), 0.26, 0.22, 14, 2.4),
			Mesh.ring(CFrame.new(0, 0.38, -1.3), 0.14, 0.12, 14, 2.4),
		}, { look.cape, look.cape, mix(look.cape, BONE, 0.35), mix(look.cape, BONE, 0.5), DARK })
		for side = -1, 1, 2 do
			for i = 0, 2 do
				local z = -0.92 - i * 0.12
				spike(
					b,
					{ v3(side * (0.15 - i * 0.015), 0.32, z), v3(side * 0.15, 0.22, z), v3(side * 0.14, 0.1, z) },
					0.045,
					BONE,
					BONE
				)
			end
			b:blob(
				v3(0.3, 0.12, 0.3),
				1,
				CFrame.new(side * 0.22, 0.86, -0.5) * CFrame.Angles(0.3, 0, side * 0.35),
				look.fur
			)
		end
		for side = -1, 1, 2 do
			spike(
				b,
				{ v3(side * 0.3, 0.92, -0.06), v3(side * 0.46, 1.34, 0), v3(side * 0.5, 1.78, 0.06) },
				0.2,
				look.cape,
				look.fur
			)
		end
		for i = 0, 4 do
			local z = -0.12 + i * 0.13
			spike(
				b,
				{ v3(0, 1.08 - i * 0.04, z), v3(0, 1.36 - i * 0.05, z + 0.16), v3(0, 1.44 - i * 0.1, z + 0.46) },
				0.11,
				look.cape,
				look.trim
			)
		end
	end
	b:shade({ low = 0.78, high = 1.12, under = 0.3 })
	return b:build({ material = Enum.Material.Leather, uv = 2.5, smooth = 45, name = "Head" })
end

local function eyes(role: string, look: Look): MeshPart?
	local b = Mesh.new()
	local at = ({
		Snarer = v3(0.17, 0.58, -0.45),
		Mender = v3(0.2, 0.68, -0.58),
		Warden = v3(0.2, 0.64, -0.55),
		Striker = v3(0.22, 0.74, -0.6),
	} :: { [string]: Vector3 })[role]
	for side = -1, 1, 2 do
		b:blob(
			v3(0.16, if role == "Mender" then 0.16 else 0.07, 0.07),
			1,
			CFrame.new(at.X * side, at.Y, at.Z) * CFrame.Angles(0, 0, side * 0.25),
			look.glow
		)
	end
	return b:build({ material = Enum.Material.Neon, name = "Eyes" })
end

local function pack(role: string, look: Look): MeshPart?
	local b = Mesh.new()
	-- Everyone flies: two burners under whatever they carry.
	for side = -1, 1, 2 do
		b:lathe({
			Vector2.new(0.1, -0.5),
			Vector2.new(0.21, -0.44),
			Vector2.new(0.17, -0.22),
			Vector2.new(0.24, -0.1),
			Vector2.new(0.24, 0.5),
			Vector2.new(0.14, 0.66),
			Vector2.new(0.01, 0.68),
		}, 12, CFrame.new(side * 0.33, 1.0, 0.72), if role == "Striker" then look.cape else IRON)
		b:lathe(
			{ Vector2.new(0.26, 0.06), Vector2.new(0.27, 0.14), Vector2.new(0.26, 0.22) },
			12,
			CFrame.new(side * 0.33, 1.0, 0.72),
			look.trim
		)
	end
	if role == "Snarer" then
		-- A trap: folded bone jaws, taller than his hat.
		for side = -1, 1, 2 do
			spike(
				b,
				Mesh.curve({
					v3(side * 0.2, 0.5, 0.9),
					v3(side * 0.95, 1.1, 1.0),
					v3(side * 0.9, 2.1, 0.95),
					v3(side * 0.35, 2.75, 0.8),
				}, 3),
				0.15,
				BONE,
				look.trim
			)
			spike(
				b,
				Mesh.curve({
					v3(side * 0.2, 0.7, 1.0),
					v3(side * 0.6, 1.2, 1.15),
					v3(side * 0.55, 1.8, 1.1),
					v3(side * 0.15, 2.2, 0.95),
				}, 3),
				0.11,
				BONE,
				look.trim
			)
		end
		b:box(v3(0.7, 0.5, 0.34), 0.1, CFrame.new(0, 0.7, 0.95), LEATHER)
	elseif role == "Mender" then
		-- Fungus grows out of the satchel.
		b:box(v3(0.9, 0.8, 0.5), 0.16, CFrame.new(0, 0.95, 0.85), LEATHER)
		for i, s in { { -0.28, 1.6, 0.42 }, { 0.2, 1.95, 0.56 }, { 0.42, 1.5, 0.34 }, { -0.05, 1.45, 0.3 } } do
			b:tube({ v3(s[1] * 0.6, 1.2, 0.85), v3(s[1], s[2] - 0.05, 0.9) }, 0.06, 6, BONE)
			b:lathe({
				Vector2.new(0.03, -0.02),
				Vector2.new(s[3], -0.06),
				Vector2.new(s[3] * 0.85, 0.12),
				Vector2.new(s[3] * 0.4, 0.26),
				Vector2.new(0.01, 0.28),
			}, 12, CFrame.new(s[1], s[2], 0.9) * CFrame.Angles(0.2, 0, i * 0.2 - 0.4), mix(look.glow, BONE, 0.25))
		end
	elseif role == "Warden" then
		-- A tower shield made from one shell plate.
		b:lathe(
			{
				Vector2.new(0.02, 0.42),
				Vector2.new(0.4, 0.4),
				Vector2.new(0.85, 0.26),
				Vector2.new(1.12, 0.06),
				Vector2.new(1.16, -0.04),
				Vector2.new(1.0, -0.08),
			},
			7,
			CFrame.new(0, 1.1, 0.95) * CFrame.Angles(pi / 2, 0, 0) * CFrame.Angles(0, 0.2, 0),
			mix(look.cape, BONE, 0.25)
		)
		for i = 0, 6 do
			local a = i / 7 * 2 * pi + 0.2
			spike(b, {
				v3(cos(a) * 1.0, 1.1 + sin(a) * 1.0, 1.0),
				v3(cos(a) * 1.25, 1.1 + sin(a) * 1.25, 1.12),
				v3(cos(a) * 1.45, 1.1 + sin(a) * 1.45, 1.1),
			}, 0.12, BONE, LEATHER)
		end
	else
		-- Bigger burners and a cell of ember between them.
		b:lathe({
			Vector2.new(0.05, -0.3),
			Vector2.new(0.3, -0.2),
			Vector2.new(0.32, 0.7),
			Vector2.new(0.2, 0.95),
			Vector2.new(0.02, 1.0),
		}, 12, CFrame.new(0, 1.05, 0.98), DARK)
		for side = -1, 1, 2 do
			b:box(
				v3(0.12, 0.9, 0.5),
				0.05,
				CFrame.new(side * 0.72, 1.2, 0.8) * CFrame.Angles(0.35, side * 0.5, side * -0.25),
				look.cape
			)
		end
	end
	b:shade({ low = 0.75, high = 1.12, under = 0.25 })
	return b:build({ material = Enum.Material.Leather, uv = 2.5, smooth = 40, name = "Pack" })
end

-- Held at the shoulder: grip at the origin, barrel down -Z.
HunterMesh.Muzzle = {
	Snarer = v3(0, 0.1, -2.9),
	Mender = v3(0, 0.25, -3.0),
	Warden = v3(0, 0.05, -2.6),
	Striker = v3(0, 0.1, -3.1),
} :: { [string]: Vector3 }

local function weapon(role: string, look: Look): MeshPart?
	local b = Mesh.new()
	if role == "Snarer" then
		-- Harpoon crossbow.
		b:box(v3(0.22, 0.32, 2.3), 0.07, CFrame.new(0, 0, -0.75), LEATHER)
		b:box(v3(0.2, 0.5, 0.6), 0.08, CFrame.new(0, -0.14, 0.55) * CFrame.Angles(0.3, 0, 0), LEATHER)
		for side = -1, 1, 2 do
			spike(
				b,
				Mesh.curve({
					v3(0, 0.08, -1.7),
					v3(side * 0.6, 0.1, -1.75),
					v3(side * 1.05, 0.12, -1.4),
					v3(side * 1.2, 0.14, -0.95),
				}, 3),
				0.12,
				BONE,
				LEATHER
			)
			b:tube({ v3(side * 1.18, 0.14, -0.98), v3(0, 0.16, -0.35) }, 0.022, 4, look.trim)
		end
		b:tube({ v3(0, 0.2, -0.3), v3(0, 0.2, -2.5) }, 0.05, 6, IRON)
		spike(b, { v3(0, 0.2, -2.4), v3(0, 0.2, -2.7), v3(0, 0.2, -3.05) }, 0.16, IRON, BONE)
		b:lathe(
			{ Vector2.new(0.24, -0.16), Vector2.new(0.3, -0.14), Vector2.new(0.3, 0.14), Vector2.new(0.24, 0.16) },
			12,
			CFrame.new(0, -0.32, -0.9) * CFrame.Angles(0, 0, pi / 2),
			look.trim
		)
	elseif role == "Mender" then
		-- A lantern staff that spits spores.
		b:tube(
			Mesh.curve({ v3(0, -0.2, 1.4), v3(0, 0.02, 0), v3(0, 0.08, -1.6), v3(0, 0.3, -2.5) }, 4),
			0.085,
			7,
			mix(LEATHER, BONE, 0.25)
		)
		for i = 0, 2 do
			local a = i / 3 * 2 * pi
			spike(
				b,
				Mesh.curve({
					v3(0, 0.25, -2.35),
					v3(cos(a) * 0.36, 0.28 + sin(a) * 0.36, -2.65),
					v3(cos(a) * 0.3, 0.28 + sin(a) * 0.3, -3.05),
					v3(cos(a) * 0.08, 0.28 + sin(a) * 0.08, -3.3),
				}, 3),
				0.07,
				BONE,
				look.trim
			)
		end
		b:blob(v3(0.4, 0.4, 0.4), 2, CFrame.new(0, 0.28, -2.8), look.glow)
	elseif role == "Warden" then
		-- A short, fat cannon.
		b:loft({
			Mesh.ring(CFrame.new(0, 0, 0.5), 0.5, 0.5, 12),
			Mesh.ring(CFrame.new(0, 0, 0.3), 0.68, 0.68, 12),
			Mesh.ring(CFrame.new(0, 0, -1.2), 0.56, 0.56, 12),
			Mesh.ring(CFrame.new(0, 0, -1.9), 0.5, 0.5, 12),
			Mesh.ring(CFrame.new(0, 0, -2.2), 0.76, 0.76, 12),
			Mesh.ring(CFrame.new(0, 0, -2.45), 0.7, 0.7, 12),
			Mesh.ring(CFrame.new(0, 0, -2.3), 0.4, 0.4, 12),
		}, { IRON, IRON, mix(IRON, BONE, 0.2), IRON, BONE, BONE, look.glow })
		for i = 0, 2 do
			b:lathe(
				{ Vector2.new(0.36, -0.06), Vector2.new(0.39, 0), Vector2.new(0.36, 0.06) },
				12,
				CFrame.new(0, 0, -0.1 - i * 0.5) * CFrame.Angles(pi / 2, 0, 0),
				look.trim
			)
		end
		b:box(v3(0.16, 0.5, 0.24), 0.05, CFrame.new(0, -0.45, 0.1), LEATHER)
	else
		-- A long rifle with a drum of ember.
		b:box(v3(0.26, 0.42, 1.5), 0.08, CFrame.new(0, 0, -0.35), DARK)
		b:box(v3(0.2, 0.42, 0.8), 0.08, CFrame.new(0, -0.12, 0.7) * CFrame.Angles(0.2, 0, 0), LEATHER)
		b:lathe(
			{ Vector2.new(0.05, -0.2), Vector2.new(0.36, -0.18), Vector2.new(0.36, 0.18), Vector2.new(0.05, 0.2) },
			14,
			CFrame.new(0, -0.32, -0.5) * CFrame.Angles(0, 0, pi / 2),
			look.cape
		)
		for i = 0, 2 do
			local a = i / 3 * 2 * pi
			b:tube(
				{ v3(cos(a) * 0.1, 0.06 + sin(a) * 0.1, -1.0), v3(cos(a) * 0.1, 0.06 + sin(a) * 0.1, -3.0) },
				0.07,
				6,
				IRON
			)
		end
		for i = 0, 1 do
			b:lathe(
				{ Vector2.new(0.2, -0.05), Vector2.new(0.24, 0), Vector2.new(0.2, 0.05) },
				10,
				CFrame.new(0, 0.06, -1.7 - i * 0.9) * CFrame.Angles(pi / 2, 0, 0),
				look.trim
			)
		end
	end
	b:shade({ low = 0.8, high = 1.15, under = 0.2 })
	return b:build({ material = Enum.Material.Metal, uv = 2, smooth = 35, name = "Weapon" })
end

-- A strip of cloak hung from the origin, curved round the back. Two of these make the whole cape.
local function cape(role: string, look: Look, lower: boolean): MeshPart?
	local b = Mesh.new()
	local long = if role == "Mender" then 1.75 elseif role == "Warden" then 1.3 else 1.5
	local nu, nv = 14, 6
	for face = 1, 2 do
		local base = #b.p
		for i = 0, nu do
			local u = i / nu * 2 - 1
			for j = 0, nv do
				local v = j / nv
				local r0 = if lower then 0.98 else 0.74
				local r = r0 + v * (if lower then 0.3 else 0.24)
				local a = u * (if lower then 1.15 else 1.28)
				local torn = if lower and j == nv then abs(math.noise(i * 0.9, 3, 7)) * 0.9 + (i % 3) * 0.1 else 0
				local fold = sin(u * 11) * 0.05 * (v + (if lower then 1 else 0))
				local p = v3(sin(a) * (r + fold), -v * long + torn, cos(a) * (r + fold) * 0.72 - 0.55)
				local col = mix(look.cape, DARK, 0.12 + (if face == 2 then 0.4 else 0) + math.noise(u * 3, v * 3) * 0.3)
				if lower and v > 0.72 and v < 0.9 then
					col = mix(col, look.trim, 0.55)
				end
				b:vert(p, col)
			end
		end
		for i = 0, nu - 1 do
			for j = 0, nv - 1 do
				local a = base + i * (nv + 1) + j + 1
				local c = a + nv + 1
				if face == 1 then
					b:quad(a, a + 1, c + 1, c)
				else
					b:quad(a, c, c + 1, a + 1)
				end
			end
		end
	end
	return b:build({ material = Enum.Material.Leather, uv = 3, smooth = 60, name = "Cape" })
end

local function arm(look: Look, lower: boolean): MeshPart?
	local b = Mesh.new()
	if lower then
		limb(b, 1.0, { 0.2, 0.23, 0.22, 0.2, 0.18, 0.17 }, LEATHER, STRAP)
		b:blob(v3(0.36, 0.34, 0.44), 1, CFrame.new(0, 0, -1.08), DARK)
		b:box(v3(0.4, 0.12, 0.6), 0.05, CFrame.new(0, 0.2, -0.4), mix(BONE, look.trim, 0.2))
	else
		limb(b, 0.95, { 0.24, 0.3, 0.27, 0.23, 0.2 }, look.cloth)
	end
	b:shade({ low = 0.8, high = 1.1 })
	return b:build({ material = Enum.Material.Leather, uv = 2.5, smooth = 50, name = "Arm" })
end

local function leg(look: Look, lower: boolean): MeshPart?
	local b = Mesh.new()
	if lower then
		limb(b, 1.35, { 0.25, 0.3, 0.28, 0.25, 0.23, 0.24 }, LEATHER, STRAP)
		b:blob(v3(0.36, 0.4, 0.3), 1, CFrame.new(0, 0.18, -0.06), BONE)
		-- Boot, sole at the end of the shin; +Y is forward.
		b:blob(v3(0.46, 0.86, 0.38), 2, CFrame.new(0, 0.18, -1.38), DARK, function(d: Vector3): number
			return if d.Z < -0.3 then 0.8 else 1
		end)
	else
		limb(b, 1.3, { 0.3, 0.36, 0.33, 0.29, 0.26 }, mix(look.cloth, DARK, 0.25))
	end
	b:shade({ low = 0.8, high = 1.1 })
	return b:build({ material = Enum.Material.Leather, uv = 2.5, smooth = 50, name = "Leg" })
end

export type Set = { [string]: MeshPart }
local cache: { [string]: Set } = {}
local building: { [string]: boolean } = {}
local hurry: { [string]: boolean } = {}

function HunterMesh.get(role: string, calm: boolean?): Set
	if building[role] and not calm then
		hurry[role] = true
	end
	while building[role] do
		task.wait()
	end
	if cache[role] then
		return cache[role]
	end
	building[role] = true
	local look = HunterMesh.Looks[role]
	local jobs: { [string]: () -> MeshPart? } = {
		torso = function()
			return torso(role, look)
		end,
		head = function()
			return head(role, look)
		end,
		eyes = function()
			return eyes(role, look)
		end,
		pack = function()
			return pack(role, look)
		end,
		weapon = function()
			return weapon(role, look)
		end,
		capeUpper = function()
			return cape(role, look, false)
		end,
		capeLower = function()
			return cape(role, look, true)
		end,
		armUpper = function()
			return arm(look, false)
		end,
		armLower = function()
			return arm(look, true)
		end,
		legUpper = function()
			return leg(look, false)
		end,
		legLower = function()
			return leg(look, true)
		end,
	}
	if calm then
		local set: Set = {}
		for name, job in table.clone(jobs) do
			if hurry[role] then
				break
			end
			local built = job()
			if built then
				set[name] = built
			end
			jobs[name] = nil
			task.wait()
		end
		if next(jobs) ~= nil then
			for name, part in Mesh.all(jobs) do
				set[name] = part
			end
		end
		cache[role] = set
	else
		cache[role] = Mesh.all(jobs)
	end
	building[role] = nil
	hurry[role] = nil
	return cache[role]
end

return HunterMesh
