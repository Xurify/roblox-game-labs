--!strict
-- Sculpt: every mesh on the train, built once from code while the title plays.
local Mesh = require(script.Parent.Parent.Kit.Mesh)
local P = require(script.Parent.Palette)

local V = Vector3.new
local CF = CFrame.new
local ANG = CFrame.Angles
local rad = math.rad

export type Builder = Mesh.Builder
export type Templates = { [string]: MeshPart }

local Sculpt = {}

-- A quad that always faces `want`, so walls and vaults never come out inside out.
local function face(b: Builder, a: Vector3, c: Vector3, d: Vector3, e: Vector3, want: Vector3, color: Color3)
	local n = (c - a):Cross(d - a)
	local i1, i2, i3, i4 = b:vert(a, color), b:vert(c, color), b:vert(d, color), b:vert(e, color)
	if n:Dot(want) >= 0 then
		b:quad(i1, i2, i3, i4)
	else
		b:quad(i4, i3, i2, i1)
	end
end
Sculpt.face = face

local function archY(z: number): number
	return 9.6 + 3 * math.cos(math.clamp(z / 8, -1, 1) * math.pi / 2) ^ 0.85
end
Sculpt.archY = archY

local WOOD = Enum.Material.Wood
local METAL = Enum.Material.Metal
local PLASTIC = Enum.Material.SmoothPlastic
local FABRIC = Enum.Material.SmoothPlastic

type Opt = Mesh.BuildOptions
local function wood(b: Builder, name: string): MeshPart?
	return b:build({ material = WOOD, smooth = 30, name = name, uv = 5 })
end
local function brass(b: Builder, name: string): MeshPart?
	return b:build({ material = METAL, smooth = 45, name = name, reflectance = 0.12 })
end
local function paint(b: Builder, name: string, shine: number?): MeshPart?
	return b:build({ material = PLASTIC, smooth = 45, name = name, reflectance = shine or 0 })
end
local function cloth(b: Builder, name: string): MeshPart?
	return b:build({ material = FABRIC, smooth = 60, name = name, uv = 1 })
end

local jobs: { [string]: () -> MeshPart? } = {}

-- One six-stud bay of wall with a window. Local origin: floor line, inside face at z = 0, outside is +z.
function jobs.bayWood()
	local b = Mesh.new()
	local m, d, l = P.Mahogany, P.MahoganyDark, P.MahoganyLight
	b:box(V(6, 3.3, 0.3), 0.02, CF(0, 1.65, 0.15), m)
	b:box(V(6, 1.9, 0.3), 0.02, CF(0, 8.65, 0.15), m)
	for _, s in { -1, 1 } do
		b:box(V(0.95, 4.5, 0.3), 0.02, CF(s * 2.525, 5.5, 0.15), m)
		b:box(V(0.42, 9.4, 0.34), 0.1, CF(s * 2.86, 4.8, -0.1), d)
		b:box(V(0.62, 0.7, 0.5), 0.14, CF(s * 2.86, 0.4, -0.14), d)
		b:box(V(0.66, 0.6, 0.54), 0.16, CF(s * 2.86, 9.1, -0.16), l)
	end
	b:box(V(4.7, 2.1, 0.2), 0.09, CF(0, 1.75, -0.02), l)
	b:box(V(3.9, 1.35, 0.2), 0.09, CF(0, 1.75, -0.1), m)
	b:box(V(4.7, 1.1, 0.2), 0.08, CF(0, 8.7, -0.02), l)
	b:box(V(5.9, 0.34, 0.5), 0.1, CF(0, 3.28, -0.16), d)
	b:box(V(5.9, 0.4, 0.44), 0.12, CF(0, 0.2, -0.12), d)
	b:shade({ low = 0.8, high = 1.1, under = 0.2, grain = 0.05 })
	return wood(b, "BayWood")
end

function jobs.bayBrass()
	local b = Mesh.new()
	local c = P.Brass
	local x, y0, y1, r = 2.05, 3.45, 7.75, 0.55
	local path = {}
	local function arc(cx: number, cy: number, from: number)
		for i = 0, 4 do
			local a = rad(from + i * 22.5)
			table.insert(path, V(cx + math.cos(a) * r, cy + math.sin(a) * r, -0.06))
		end
	end
	arc(x - r, y1 - r, 0)
	arc(-x + r, y1 - r, 90)
	arc(-x + r, y0 + r, 180)
	arc(x - r, y0 + r, 270)
	table.insert(path, path[1])
	b:tube(path, 0.13, 6, c)
	b:tube({ V(-3, 3.02, -0.42), V(3, 3.02, -0.42) }, 0.09, 6, c)
	b:tube({ V(-2.05, 5.9, 0.12), V(2.05, 5.9, 0.12) }, 0.07, 5, c)
	b:tube({ V(-2.4, 7.72, -0.42), V(2.4, 7.72, -0.42) }, 0.075, 6, c)
	for _, s in { -1, 1 } do
		b:blob(V(0.17, 0.17, 0.17), 1, CF(s * 2.45, 7.72, -0.42), P.BrassLight)
	end
	return brass(b, "BayBrass")
end

function jobs.bayOut()
	local b = Mesh.new()
	local g, d, y = P.Lacquer, P.LacquerDark, P.Brass
	b:box(V(6, 4.6, 0.3), 0.03, CF(0, 1, 0.45), g)
	b:box(V(6, 1.9, 0.3), 0.03, CF(0, 8.65, 0.45), P.CreamDark:Lerp(P.Lacquer, 0.35))
	for _, s in { -1, 1 } do
		b:box(V(0.95, 4.5, 0.3), 0.02, CF(s * 2.525, 5.5, 0.45), P.CreamDark:Lerp(P.Lacquer, 0.35))
		b:box(V(0.5, 11, 0.3), 0.08, CF(s * 3, 4.2, 0.56), d)
	end
	b:box(V(4.9, 2.4, 0.12), 0.05, CF(0, 1.35, 0.62), P.LacquerLight)
	b:box(V(4.6, 2.1, 0.14), 0.05, CF(0, 1.35, 0.64), g)
	b:box(V(6, 0.16, 0.2), 0.05, CF(0, 3.2, 0.64), y)
	b:box(V(6, 0.16, 0.2), 0.05, CF(0, -0.35, 0.64), y)
	b:box(V(6, 0.3, 0.5), 0.1, CF(0, 9.6, 0.66), d)
	b:box(V(6, 1.2, 0.4), 0.1, CF(0, -1.6, 0.36), d)
	b:shade({ low = 0.72, high = 1.12, under = 0.3 })
	return paint(b, "BayOut", 0.06)
end

-- Vaulted ceiling, six studs long, cream inside with mahogany ribs; snow-capped roof outside.
function jobs.vault()
	local b = Mesh.new()
	local n = 14
	for i = 0, n - 1 do
		local z0, z1 = -8 + 16 * i / n, -8 + 16 * (i + 1) / n
		local y0, y1 = archY(z0), archY(z1)
		local mid = (z0 + z1) / 2
		local k = 0.72 + 0.28 * math.cos(mid / 8 * math.pi / 2)
		local c = P.Cream:Lerp(P.Amber, 0.25)
		c = Color3.new(c.R * k, c.G * k, c.B * k)
		face(b, V(-3, y0, z0), V(3, y0, z0), V(3, y1, z1), V(-3, y1, z1), V(0, -1, -mid * 0.15), c)
	end
	return paint(b, "Vault")
end
function jobs.vaultRib()
	local b = Mesh.new()
	local path = {}
	for i = 0, 16 do
		local z = -7.9 + 15.8 * i / 16
		path[i + 1] = V(0, archY(z) - 0.12, z)
	end
	b:tube(path, 0.24, 6, P.Mahogany)
	for _, s in { -1, 1 } do
		b:box(V(6, 0.5, 0.6), 0.16, CF(3, 9.65, s * 7.75), P.MahoganyDark)
		b:box(V(6, 0.18, 0.3), 0.07, CF(3, 11.55, s * 4.6), P.MahoganyLight)
	end
	return wood(b, "VaultRib")
end
function jobs.roof()
	local b = Mesh.new()
	local n = 16
	for i = 0, n - 1 do
		local z0, z1 = -9 + 18 * i / n, -9 + 18 * (i + 1) / n
		local function y(z: number): number
			return 9.5 + 4.1 * math.cos(math.clamp(z / 9.3, -1, 1) * math.pi / 2) ^ 0.75
		end
		local snow = math.abs(z0 + z1) / 2 < 6.4
		local c = if snow then P.Snow:Lerp(P.SnowShade, 0.15 + 0.1 * (i % 3)) else P.LacquerDark
		local lift = if snow then 0.28 else 0
		face(
			b,
			V(-3, y(z0) + lift, z0),
			V(3, y(z0) + lift, z0),
			V(3, y(z1) + lift, z1),
			V(-3, y(z1) + lift, z1),
			V(0, 1, (z0 + z1) * 0.1),
			c
		)
	end
	return paint(b, "Roof")
end
function jobs.glassRib()
	local b = Mesh.new()
	local path = {}
	for i = 0, 16 do
		local z = -7.9 + 15.8 * i / 16
		path[i + 1] = V(0, archY(z), z)
	end
	b:tube(path, 0.16, 6, P.Brass)
	for _, z in { -7.7, -4.6, 0, 4.6, 7.7 } do
		b:tube({ V(0, archY(z), z), V(6, archY(z), z) }, 0.12, 5, P.Brass)
	end
	return brass(b, "GlassRib")
end
function jobs.glassVault()
	local b = Mesh.new()
	local n = 12
	for i = 0, n - 1 do
		local z0, z1 = -8 + 16 * i / n, -8 + 16 * (i + 1) / n
		face(
			b,
			V(-3, archY(z0), z0),
			V(3, archY(z0), z0),
			V(3, archY(z1), z1),
			V(-3, archY(z1), z1),
			V(0, -1, 0),
			P.Cobalt:Lerp(P.Mint, 0.3)
		)
	end
	return paint(b, "GlassVault", 0.1)
end

-- End wall with an arched opening, a carved header and a pair of slim columns.
function jobs.endWall()
	local b = Mesh.new()
	local m, d, l = P.Mahogany, P.MahoganyDark, P.MahoganyLight
	for _, s in { -1, 1 } do
		b:box(V(0.6, 9.8, 5.3), 0.03, CF(0, 4.9, s * 5.35), m)
		b:box(V(0.9, 8.6, 0.5), 0.14, CF(0, 4.3, s * 2.85), d)
		b:box(V(1.05, 0.7, 0.8), 0.16, CF(0, 0.35, s * 2.9), d)
		b:box(V(1.05, 0.6, 0.8), 0.18, CF(0, 8.1, s * 2.9), l)
		b:box(V(0.8, 2.3, 3.7), 0.1, CF(0, 1.8, s * 5.3), l)
		b:box(V(0.86, 1.6, 3), 0.1, CF(0, 1.8, s * 5.3), m)
		b:box(V(0.8, 4.4, 3.7), 0.1, CF(0, 6, s * 5.3), l)
		b:box(V(0.86, 3.7, 3), 0.1, CF(0, 6, s * 5.3), m)
		b:box(V(0.95, 0.35, 5), 0.1, CF(0, 3.35, s * 5.4), d)
	end
	b:box(V(0.6, 1.6, 5.6), 0.03, CF(0, 9, 0), m)
	b:box(V(1, 0.45, 6.6), 0.14, CF(0, 8.45, 0), l)
	for i = 0, 11 do
		local z0, z1 = -8 + 16 * i / 12, -8 + 16 * (i + 1) / 12
		for _, s in { -1, 1 } do
			face(
				b,
				V(s * 0.3, 9.7, z0),
				V(s * 0.3, 9.7, z1),
				V(s * 0.3, archY(z1) + 0.3, z1),
				V(s * 0.3, archY(z0) + 0.3, z0),
				V(s, 0, 0),
				d
			)
		end
	end
	b:shade({ low = 0.8, high = 1.06, under = 0.2, grain = 0.05 })
	return wood(b, "EndWall")
end

function jobs.bellows()
	local b = Mesh.new()
	for i = 0, 5 do
		local x = -2.1 + i * 0.84
		for _, s in { -1, 1 } do
			b:box(V(0.6, 9, 0.5), 0.2, CF(x, 4.4, s * 2.95), P.Coal:Lerp(P.Velvet, 0.25))
		end
		b:box(V(0.6, 0.5, 6.2), 0.2, CF(x, 8.7, 0), P.Coal:Lerp(P.Velvet, 0.25))
	end
	return cloth(b, "Bellows")
end

-- Pendant lamp: origin at the ceiling hook, hangs down.
function jobs.lampBrass()
	local b = Mesh.new()
	local c = P.Brass
	b:lathe({
		Vector2.new(0, 0),
		Vector2.new(0.55, 0),
		Vector2.new(0.5, -0.16),
		Vector2.new(0.12, -0.3),
		Vector2.new(0, -0.3),
	}, 14, nil, c)
	b:tube({ V(0, 0, 0), V(0, -1.35, 0) }, 0.07, 6, c)
	b:lathe(
		{ Vector2.new(0, -1.25), Vector2.new(0.5, -1.35), Vector2.new(0.62, -1.55), Vector2.new(0, -1.6) },
		14,
		nil,
		P.BrassLight
	)
	for i = 0, 3 do
		local a = i / 4 * 2 * math.pi
		local d = V(math.cos(a), 0, math.sin(a))
		b:tube(
			Mesh.curve({ d * 0.56 + V(0, -1.5, 0), d * 0.86 + V(0, -2, 0), d * 0.66 + V(0, -2.75, 0) }, 4),
			0.04,
			5,
			c
		)
	end
	b:lathe({
		Vector2.new(0, -2.95),
		Vector2.new(0.3, -2.86),
		Vector2.new(0.68, -2.72),
		Vector2.new(0.66, -2.62),
		Vector2.new(0, -2.66),
	}, 14, nil, c)
	return brass(b, "LampBrass")
end
-- Wall lamp: origin on the wall, arm reaching into the car along -Z.
function jobs.sconceBrass()
	local b = Mesh.new()
	local c = P.Brass
	b:box(V(0.5, 1.5, 0.14), 0.07, CF(0, 0, -0.05), c)
	b:blob(V(0.2, 0.2, 0.16), 1, CF(0, 0.5, -0.16), P.BrassLight)
	b:blob(V(0.2, 0.2, 0.16), 1, CF(0, -0.5, -0.16), P.BrassLight)
	b:tube(Mesh.curve({ V(0, -0.1, -0.1), V(0, -0.62, -0.42), V(0, -0.62, -0.86), V(0, -0.12, -0.98) }, 6), 0.075, 8, c)
	b:lathe({
		Vector2.new(0, -0.2),
		Vector2.new(0.24, -0.14),
		Vector2.new(0.36, 0.06),
		Vector2.new(0.3, 0.1),
		Vector2.new(0, 0.06),
	}, 18, CF(0, 0, -0.98), P.BrassLight)
	return brass(b, "SconceBrass")
end

function jobs.sconceGlass()
	local b = Mesh.new()
	b:lathe({
		Vector2.new(0.24, 0.08),
		Vector2.new(0.43, 0.34),
		Vector2.new(0.42, 0.62),
		Vector2.new(0.32, 0.86),
		Vector2.new(0.5, 1.12),
	}, 22, CF(0, 0, -0.98), Color3.fromRGB(255, 214, 140))
	-- frosted glass: the flame shows pale in the belly, the rim and foot stay amber
	b:paint(function(pos: Vector3, _: Color3): Color3
		local k = math.clamp(1 - math.abs(pos.Y - 0.46) / 0.5, 0, 1)
		return Color3.fromRGB(214, 128, 62):Lerp(Color3.fromRGB(255, 226, 184), k * k * (3 - 2 * k))
	end)
	return b:build({ smooth = 60, name = "SconceGlass" })
end

function jobs.lampGlass()
	local b = Mesh.new()
	b:lathe(
		{ Vector2.new(0.46, -2.66), Vector2.new(0.72, -2.3), Vector2.new(0.7, -1.95), Vector2.new(0.42, -1.58) },
		24,
		nil,
		Color3.fromRGB(255, 214, 140)
	)
	return b:build({ smooth = 60, name = "LampGlass" })
end

function jobs.curtain()
	local b = Mesh.new()
	-- pleated velvet, gathered at two thirds by a brass tie
	local cols, rows = 14, 8
	local function at(u: number, v: number): Vector3
		local gather = 1 - 0.42 * math.exp(-((v - 0.36) / 0.16) ^ 2)
		local x = (u - 0.5) * 1.35 * gather - (1 - gather) * 0.55
		return V(x, 7.7 - v * 4.7, -0.42 - 0.13 * math.sin(u * math.pi * 7) - 0.05)
	end
	for i = 0, cols - 1 do
		for j = 0, rows - 1 do
			local u0, u1, v0, v1 = i / cols, (i + 1) / cols, j / rows, (j + 1) / rows
			local k = 0.75 + 0.35 * math.max(0, math.sin((u0 + u1) / 2 * math.pi * 7))
			local c = P.Velvet:Lerp(P.VelvetLight, k - 0.75)
			face(b, at(u0, v0), at(u1, v0), at(u1, v1), at(u0, v1), V(0, 0, -1), Color3.new(c.R * k, c.G * k, c.B * k))
		end
	end
	b:tube({ V(-0.86, 5.96, -0.62), V(-0.3, 5.9, -0.78), V(0.2, 5.96, -0.6) }, 0.07, 5, P.Brass)
	return cloth(b, "Curtain")
end

function jobs.rack()
	local b = Mesh.new()
	for i = 0, 5 do
		b:tube({ V(-2.9, 0, -0.4 - i * 0.36), V(2.9, 0, -0.4 - i * 0.36) }, 0.05, 5, P.Brass)
	end
	b:tube({ V(-2.9, 0.42, -2.25), V(2.9, 0.42, -2.25) }, 0.08, 6, P.BrassLight)
	for _, x in { -2.8, 0, 2.8 } do
		b:tube(Mesh.curve({ V(x, -0.9, 0), V(x, -0.55, -1), V(x, 0, -2.2), V(x, 0.42, -2.25) }, 4), 0.09, 6, P.Brass)
		b:tube({ V(x, 0, 0), V(x, 0, -2.25) }, 0.07, 5, P.Brass)
	end
	return brass(b, "Rack")
end

local function case(w: number, h: number, dp: number, c: Color3): Builder
	local b = Mesh.new()
	b:box(V(w, h, dp), 0.14, CF(0, h / 2, 0), c)
	b:box(V(w + 0.05, 0.12, dp + 0.05), 0.04, CF(0, h * 0.66, 0), P.MahoganyDark)
	for _, s in { -1, 1 } do
		b:box(V(0.24, h + 0.07, dp + 0.08), 0.04, CF(s * w * 0.3, h / 2, 0), P.MahoganyDark)
		b:box(V(0.3, 0.3, 0.1), 0.04, CF(s * w * 0.3, h * 0.6, -dp / 2 - 0.05), P.BrassLight)
		for _, z in { -1, 1 } do
			for _, y in { 0, 1 } do
				b:box(
					V(0.34, 0.34, 0.34),
					0.1,
					CF(s * (w / 2 - 0.12), 0.14 + y * (h - 0.28), z * (dp / 2 - 0.12)),
					P.Brass
				)
			end
		end
	end
	b:tube(
		Mesh.curve({
			V(-0.4, h * 0.5, -dp / 2 - 0.02),
			V(-0.3, h * 0.5 + 0.02, -dp / 2 - 0.3),
			V(0.3, h * 0.5 + 0.02, -dp / 2 - 0.3),
			V(0.4, h * 0.5, -dp / 2 - 0.02),
		}, 3),
		0.07,
		5,
		P.MahoganyDark
	)
	b:shade({ low = 0.75, high = 1.1, grain = 0.05 })
	return b
end
function jobs.caseA()
	return paint(case(2.3, 1.4, 1.3, Color3.fromRGB(112, 80, 58)), "CaseA")
end
function jobs.caseB()
	return paint(case(1.8, 1.1, 1.2, Color3.fromRGB(58, 92, 88)), "CaseB")
end
function jobs.trunk()
	local b = case(4.6, 2.5, 2.4, Color3.fromRGB(88, 48, 48))
	return paint(b, "Trunk")
end
function jobs.sack()
	local b = Mesh.new()
	b:blob(V(1.2, 1.35, 1), 2, CF(0, 1.15, 0), Color3.fromRGB(186, 160, 112), Mesh.rough(0.12, 1.8, 3))
	b:lathe(
		{ Vector2.new(0.34, 2.2), Vector2.new(0.22, 2.42), Vector2.new(0.5, 2.9), Vector2.new(0, 2.75) },
		10,
		nil,
		Color3.fromRGB(186, 160, 112)
	)
	b:tube(
		{ V(-0.3, 2.42, 0), V(0, 2.42, 0.3), V(0.3, 2.42, 0), V(0, 2.42, -0.3), V(-0.3, 2.42, 0) },
		0.07,
		5,
		P.Velvet
	)
	b:shade({ low = 0.6, high = 1.1, grain = 0.08 })
	return cloth(b, "Sack")
end

function jobs.table_()
	local b = Mesh.new()
	-- linen falling over a round-cornered table
	b:box(V(3.1, 0.2, 4.1), 0.1, CF(0, 3.05, 0), P.Cream)
	local n = 44
	local ring = {}
	for i = 0, n do
		local t = i / n * 2 * math.pi
		local cx, cz = math.cos(t), math.sin(t)
		local k = 1 / math.max(math.abs(cx) / 1.6, math.abs(cz) / 2.1)
		local fold = 1 + 0.045 * math.sin(i * math.pi / 2)
		ring[i] =
			{ V(cx * k, 3.06, cz * k), V(cx * k * fold * 1.05, 1.55 + 0.12 * math.sin(i * 0.8), cz * k * fold * 1.05) }
	end
	for i = 0, n - 1 do
		local k = 0.8 + 0.16 * math.sin(i * math.pi / 2)
		local c = Color3.new(P.Cream.R * k, P.Cream.G * k, P.Cream.B * k)
		local out = (ring[i][1] + ring[i + 1][1]) * V(1, 0, 1)
		face(b, ring[i][1], ring[i + 1][1], ring[i + 1][2], ring[i][2], out, c)
	end
	b:lathe({
		Vector2.new(0, 0),
		Vector2.new(1.1, 0),
		Vector2.new(0.9, 0.2),
		Vector2.new(0.3, 0.4),
		Vector2.new(0.25, 2.9),
		Vector2.new(0, 2.9),
	}, 12, nil, P.MahoganyDark)
	return cloth(b, "Table")
end
function jobs.setting()
	local b = Mesh.new()
	for _, s in { -1, 1 } do
		b:lathe(
			{ Vector2.new(0, 3.18), Vector2.new(0.42, 3.18), Vector2.new(0.62, 3.26), Vector2.new(0, 3.24) },
			24,
			CF(0.1, 0, s * 1.3),
			Color3.fromRGB(240, 240, 246)
		)
		b:lathe(
			{ Vector2.new(0.24, 3.27), Vector2.new(0.4, 3.45), Vector2.new(0, 3.42) },
			20,
			CF(0.1, 0, s * 1.3),
			Color3.fromRGB(178, 120, 62)
		)
		b:tube({ V(0.85, 3.22, s * 1.3 - 0.35), V(0.85, 3.22, s * 1.3 + 0.4) }, 0.05, 5, P.BrassLight)
		b:lathe({
			Vector2.new(0, 3.18),
			Vector2.new(0.22, 3.2),
			Vector2.new(0.05, 3.3),
			Vector2.new(0.05, 3.6),
			Vector2.new(0.24, 3.85),
			Vector2.new(0.2, 4.15),
			Vector2.new(0, 3.9),
		}, 18, CF(-0.75, 0, s * 0.8), Color3.fromRGB(214, 226, 236))
	end
	b:shade({ low = 0.9, high = 1.05 })
	return paint(b, "Setting", 0.1)
end
function jobs.tableLamp()
	local b = Mesh.new()
	b:lathe({
		Vector2.new(0, 0),
		Vector2.new(0.36, 0),
		Vector2.new(0.3, 0.1),
		Vector2.new(0.08, 0.2),
		Vector2.new(0.07, 1),
		Vector2.new(0, 1),
	}, 18, nil, P.Brass)
	b:lathe({
		Vector2.new(0.72, 0.68),
		Vector2.new(0.66, 0.74),
		Vector2.new(0.5, 1.12),
		Vector2.new(0.34, 1.42),
		Vector2.new(0, 1.42),
	}, 26, nil, Color3.fromRGB(255, 226, 176))
	return b:build({ smooth = 50, name = "TableLamp" })
end

function jobs.chair()
	local b = Mesh.new()
	b:box(V(2, 0.5, 2), 0.2, CF(0, 1.75, 0), P.Velvet)
	b:box(V(2.1, 0.24, 2.1), 0.08, CF(0, 1.45, 0), P.MahoganyDark)
	for _, x in { -1, 1 } do
		for _, z in { -1, 1 } do
			b:tube({ V(x * 0.86, 1.4, z * 0.86), V(x * 0.98, 0, z * 0.98) }, 0.12, 6, P.MahoganyDark)
		end
		b:tube(
			Mesh.curve({ V(x * 0.92, 1.6, 0.92), V(x * 0.95, 3, 1.05), V(x * 0.7, 4.3, 1.25), V(0, 4.6, 1.3) }, 4),
			0.14,
			6,
			P.MahoganyDark
		)
	end
	b:box(V(1.5, 1.9, 0.36), 0.16, CF(0, 3.1, 1.02) * ANG(rad(8), 0, 0), P.VelvetLight)
	b:shade({ low = 0.7, high = 1.1 })
	return paint(b, "Chair")
end
function jobs.armchair()
	local b = Mesh.new()
	b:box(V(3, 1.1, 2.9), 0.34, CF(0, 0.95, 0), P.Velvet)
	b:box(V(2.1, 0.6, 2.2), 0.28, CF(0, 1.7, -0.25), P.VelvetLight)
	b:box(V(2.9, 3, 0.9), 0.42, CF(0, 2.6, 1.15) * ANG(rad(10), 0, 0), P.Velvet)
	for _, s in { -1, 1 } do
		b:box(V(0.75, 1.6, 2.7), 0.34, CF(s * 1.3, 1.9, -0.05), P.Velvet)
		b:blob(V(0.44, 0.44, 0.24), 1, CF(s * 1.3, 2.5, -1.36), P.VelvetLight)
		b:tube({ V(s * 1.2, 0.5, -1.1), V(s * 1.25, 0, -1.2) }, 0.14, 6, P.Brass)
		b:tube({ V(s * 1.2, 0.5, 1.1), V(s * 1.25, 0, 1.2) }, 0.14, 6, P.Brass)
	end
	for x = -1, 1 do
		for y = 0, 1 do
			b:blob(V(0.1, 0.1, 0.1), 1, CF(x * 0.7, 2.5 + y * 0.8, 0.72 + y * 0.13), P.Brass)
		end
	end
	b:shade({ low = 0.62, high = 1.12 })
	return cloth(b, "Armchair")
end
function jobs.sofa()
	local b = Mesh.new()
	b:box(V(7, 1.1, 2.6), 0.34, CF(0, 0.95, 0), P.Velvet)
	for i = -1, 1 do
		b:box(V(1.9, 0.6, 2), 0.26, CF(i * 1.95, 1.7, -0.2), P.VelvetLight)
		b:box(V(2, 2, 0.7), 0.3, CF(i * 1.95, 2.6, 1.05) * ANG(rad(10), 0, 0), P.Velvet)
	end
	b:tube(
		Mesh.curve({ V(-3.4, 2.4, 1.2), V(-2, 3.8, 1.35), V(0, 4.1, 1.4), V(2, 3.8, 1.35), V(3.4, 2.4, 1.2) }, 4),
		0.18,
		7,
		P.Brass
	)
	for _, s in { -1, 1 } do
		b:box(V(0.75, 1.6, 2.5), 0.34, CF(s * 3.2, 1.9, 0), P.Velvet)
	end
	b:shade({ low = 0.62, high = 1.12 })
	return cloth(b, "Sofa")
end

function jobs.range()
	local b = Mesh.new()
	local i = P.Iron
	b:box(V(4.8, 3.6, 3), 0.14, CF(0, 1.9, 0), i)
	b:box(V(5, 0.3, 3.2), 0.1, CF(0, 3.8, 0), P.IronLight)
	for _, x in { -1.25, 1.25 } do
		b:box(V(2, 1.7, 0.2), 0.12, CF(x, 1.9, -1.55), P.IronLight)
		b:tube({ V(x - 0.7, 2.95, -1.75), V(x + 0.7, 2.95, -1.75) }, 0.08, 6, P.Brass)
		b:lathe(
			{ Vector2.new(0, 0), Vector2.new(0.75, 0), Vector2.new(0.75, 0.1), Vector2.new(0, 0.12) },
			16,
			CF(x, 3.94, 0),
			P.Coal
		)
	end
	b:tube({ V(-2.4, 3.5, -1.8), V(2.4, 3.5, -1.8) }, 0.1, 6, P.Brass)
	b:tube(Mesh.curve({ V(1.6, 3.8, 1), V(1.6, 8, 1), V(1.6, 11.5, 0.6) }, 4), 0.42, 10, i)
	b:box(V(4.8, 2, 0.2), 0.08, CF(0, 5, 1.4), P.IronLight)
	b:tube({ V(-2.2, 6.1, 1.1), V(1, 6.1, 1.1) }, 0.06, 5, P.Brass)
	for k = 0, 2 do
		b:lathe({
			Vector2.new(0, 0),
			Vector2.new(0.34 - k * 0.05, 0),
			Vector2.new(0.36 - k * 0.05, 0.5),
			Vector2.new(0, 0.5),
		}, 10, CF(-1.8 + k, 5.1, 1.05), Color3.fromRGB(196, 110, 62))
	end
	b:shade({ low = 0.8, high = 1.15 })
	return brass(b, "Range")
end
function jobs.pot()
	local b = Mesh.new()
	b:lathe({
		Vector2.new(0, 0),
		Vector2.new(0.8, 0),
		Vector2.new(0.92, 0.3),
		Vector2.new(0.9, 1.1),
		Vector2.new(1, 1.16),
		Vector2.new(0.9, 1.2),
		Vector2.new(0.86, 0.95),
		Vector2.new(0, 0.95),
	}, 26, nil, Color3.fromRGB(150, 88, 62))
	for _, s in { -1, 1 } do
		b:tube(
			Mesh.curve({ V(s * 0.88, 0.9, -0.24), V(s * 1.25, 0.95, 0), V(s * 0.88, 0.9, 0.24) }, 4),
			0.07,
			5,
			P.BrassLight
		)
	end
	return brass(b, "Pot")
end
function jobs.bar()
	local b = Mesh.new()
	b:box(V(6, 3.6, 1.5), 0.1, CF(0, 1.8, 0), P.Mahogany)
	for i = -1, 1 do
		b:box(V(1.6, 2.4, 0.2), 0.1, CF(i * 1.9, 1.9, 0.78), P.MahoganyLight)
	end
	b:box(V(6.4, 0.32, 2), 0.14, CF(0, 3.75, 0.1), P.MahoganyDark)
	b:tube({ V(-3, 0.7, 1.15), V(3, 0.7, 1.15) }, 0.11, 6, P.Brass)
	-- back bar shelves
	b:box(V(6, 9, 0.4), 0.1, CF(0, 4.5, -2.2), P.MahoganyDark)
	for i = 0, 2 do
		b:box(V(5.6, 0.18, 0.9), 0.05, CF(0, 4.3 + i * 1.5, -1.8), P.MahoganyLight)
	end
	b:shade({ low = 0.8, high = 1.05, grain = 0.05 })
	return wood(b, "Bar")
end
function jobs.bottles()
	local b = Mesh.new()
	local tints = {
		Color3.fromRGB(60, 130, 90),
		Color3.fromRGB(190, 110, 40),
		Color3.fromRGB(120, 40, 60),
		Color3.fromRGB(70, 110, 160),
		P.Amber,
	}
	for row = 0, 2 do
		for i = 0, 8 do
			local h = 0.62 + ((i * 7 + row * 3) % 5) * 0.09
			b:lathe({
				Vector2.new(0, 0),
				Vector2.new(0.2, 0),
				Vector2.new(0.21, h * 0.6),
				Vector2.new(0.08, h * 0.8),
				Vector2.new(0.08, h * 1.15),
				Vector2.new(0, h * 1.15),
			}, 8, CF(-2.5 + i * 0.62, 4.4 + row * 1.5, -1.75), tints[(i * 3 + row) % 5 + 1])
		end
	end
	return paint(b, "Bottles", 0.15)
end

function jobs.berth()
	local b = Mesh.new()
	local m, d = P.Mahogany, P.MahoganyDark
	for _, y in { 1.2, 5.2 } do
		b:box(V(6.2, 0.7, 3.4), 0.12, CF(0, y, 0), d)
	end
	for _, s in { -1, 1 } do
		b:box(V(0.34, 8.6, 3.5), 0.1, CF(s * 3, 4.3, 0), m)
	end
	b:box(V(6.2, 0.6, 3.5), 0.12, CF(0, 8.7, 0), d)
	b:tube({ V(-2.9, 8.2, -1.85), V(2.9, 8.2, -1.85) }, 0.09, 6, P.Brass)
	for i = 0, 3 do
		b:tube({ V(1.6, 2.1 + i * 0.95, -1.95), V(2.7, 2.1 + i * 0.95, -1.95) }, 0.08, 5, P.Brass)
	end
	b:tube({ V(1.6, 1.4, -1.95), V(1.6, 5.6, -1.95) }, 0.09, 6, P.Brass)
	b:tube({ V(2.7, 1.4, -1.95), V(2.7, 5.6, -1.95) }, 0.09, 6, P.Brass)
	b:shade({ low = 0.8, high = 1.05, grain = 0.05 })
	return wood(b, "Berth")
end
function jobs.bedding()
	local b = Mesh.new()
	for _, y in { 1.85, 5.85 } do
		b:box(V(5.6, 0.7, 3), 0.28, CF(0, y, 0), P.Cream)
		b:box(V(3.9, 0.56, 3.16), 0.26, CF(0.9, y + 0.24, 0), P.Lacquer:Lerp(P.LacquerLight, 0.5))
		b:box(V(0.7, 0.6, 3.2), 0.24, CF(-0.9, y + 0.26, 0), P.CreamDark)
		b:box(V(1.2, 0.6, 2), 0.28, CF(-2, y + 0.56, 0), Color3.fromRGB(250, 244, 232))
	end
	b:shade({ low = 0.75, high = 1.08 })
	return cloth(b, "Bedding")
end
function jobs.drape()
	local b = Mesh.new()
	local cols, rows = 16, 5
	local function at(u: number, v: number): Vector3
		return V((u - 0.5) * 2.2, 8.2 - v * 7, -2 - 0.16 * math.sin(u * math.pi * 8))
	end
	for i = 0, cols - 1 do
		for j = 0, rows - 1 do
			local u0, u1, v0, v1 = i / cols, (i + 1) / cols, j / rows, (j + 1) / rows
			local k = 0.72 + 0.36 * math.max(0, math.sin((u0 + u1) / 2 * math.pi * 8))
			local c = P.Lacquer:Lerp(P.LacquerLight, 0.5)
			local cc = Color3.new(c.R * k, c.G * k, c.B * k)
			face(b, at(u0, v0), at(u1, v0), at(u1, v1), at(u0, v1), V(0, 0, -1), cc)
			face(b, at(u0, v0), at(u1, v0), at(u1, v1), at(u0, v1), V(0, 0, 1), cc)
		end
	end
	return cloth(b, "Drape")
end
function jobs.stove()
	local b = Mesh.new()
	b:lathe({
		Vector2.new(0, 0.6),
		Vector2.new(1.1, 0.6),
		Vector2.new(1.2, 0.9),
		Vector2.new(0.95, 1.1),
		Vector2.new(1.35, 2.2),
		Vector2.new(1.2, 3.3),
		Vector2.new(0.85, 3.7),
		Vector2.new(1.05, 3.85),
		Vector2.new(1, 4.05),
		Vector2.new(0.42, 4.2),
		Vector2.new(0.4, 5),
		Vector2.new(0, 5),
	}, 20, nil, P.Iron)
	b:tube(Mesh.curve({ V(0, 4.8, 0), V(0, 8, 0), V(0, 12.2, 0) }, 3), 0.38, 10, P.Iron)
	for i = 0, 2 do
		local a = i / 3 * 2 * math.pi + 0.5
		b:tube(
			Mesh.curve({
				V(math.cos(a) * 0.8, 0.8, math.sin(a) * 0.8),
				V(math.cos(a) * 1.35, 0.5, math.sin(a) * 1.35),
				V(math.cos(a) * 1.3, 0, math.sin(a) * 1.3),
			}, 3),
			0.15,
			6,
			P.Brass
		)
	end
	b:lathe({ Vector2.new(1.34, 2.5), Vector2.new(1.42, 2.6), Vector2.new(1.32, 2.72) }, 20, nil, P.Brass)
	b:lathe({ Vector2.new(0.44, 6), Vector2.new(0.52, 6.1), Vector2.new(0.44, 6.2) }, 14, nil, P.Brass)
	b:shade({ low = 0.9, high = 1.3 })
	return brass(b, "Stove")
end

-- Hand brake: spoked wheel on a stand, axis along X. Origin at the hub.
function jobs.brakeWheel()
	local b = Mesh.new()
	local ring = {}
	for i = 0, 24 do
		local a = i / 24 * 2 * math.pi
		ring[i + 1] = V(0, math.cos(a) * 1.7, math.sin(a) * 1.7)
	end
	b:tube(ring, 0.17, 7, P.Brass)
	for i = 0, 5 do
		local a = i / 6 * 2 * math.pi
		b:tube({ V(0, 0, 0), V(0, math.cos(a) * 1.7, math.sin(a) * 1.7) }, 0.1, 6, P.BrassDark)
	end
	b:blob(V(0.34, 0.4, 0.4), 1, nil, P.BrassLight)
	b:tube({ V(0, 1.7, 0), V(-0.8, 1.7, 0) }, 0.14, 7, P.MahoganyDark)
	return brass(b, "BrakeWheel")
end
function jobs.brakeStand()
	local b = Mesh.new()
	b:lathe({
		Vector2.new(0, 0),
		Vector2.new(0.9, 0),
		Vector2.new(0.8, 0.3),
		Vector2.new(0.36, 0.7),
		Vector2.new(0.3, 3.8),
		Vector2.new(0.5, 4.2),
		Vector2.new(0, 5),
	}, 14, nil, P.Iron)
	b:tube({ V(-0.7, 4.4, 0), V(0.4, 4.4, 0) }, 0.2, 8, P.Brass)
	return brass(b, "BrakeStand")
end

function jobs.mailRack()
	local b = Mesh.new()
	b:box(V(9, 9, 0.3), 0.06, CF(0, 4.5, 1), P.MahoganyDark)
	for i = 0, 6 do
		b:box(V(0.2, 9, 2.2), 0.05, CF(-4.4 + i * 1.466, 4.5, 0), P.Mahogany)
	end
	for j = 0, 5 do
		b:box(V(9, 0.2, 2.2), 0.05, CF(0, 0.1 + j * 1.76, 0), P.MahoganyLight)
	end
	local tints = { P.Paper, P.CreamDark, Color3.fromRGB(176, 128, 82), Color3.fromRGB(222, 196, 150), P.Snow }
	for i = 0, 5 do
		for j = 0, 4 do
			local k = (i * 5 + j * 3) % 7
			local x, y = -3.67 + i * 1.466, 0.22 + j * 1.76
			if k < 3 then
				for n = 0, 2 + k do
					b:box(
						V(0.09, 1 + (n % 2) * 0.2, 1.4),
						0.02,
						CF(x - 0.4 + n * 0.16, y + 0.6, -0.1) * ANG(0, 0, rad(-6 + n * 3)),
						tints[(i + n) % 5 + 1]
					)
				end
			elseif k < 6 then
				b:box(V(1, 0.9 + (k % 2) * 0.3, 1.5), 0.05, CF(x, y + 0.5, 0), tints[(i + j) % 3 + 2])
				b:box(V(0.1, 1 + (k % 2) * 0.3, 1.54), 0.03, CF(x, y + 0.52, -0.01), P.Velvet)
			end
		end
	end
	b:shade({ low = 0.85, high = 1.05 })
	return paint(b, "MailRack")
end

function jobs.coal()
	local b = Mesh.new()
	local rng = Random.new(4)
	b:blob(V(4.6, 2.2, 2.6), 2, CF(0, 0.6, 0), P.Coal, Mesh.rough(0.22, 1.1, 7))
	for _ = 1, 34 do
		local a, r = rng:NextNumber(0, 6.28), rng:NextNumber(0, 1) ^ 0.6
		local x, z = math.cos(a) * r * 4.3, math.sin(a) * r * 2.4
		local y = 0.6 + 2.1 * math.sqrt(math.max(0, 1 - r * r)) * 0.95
		local k = rng:NextNumber(0.35, 0.75)
		b:blob(
			V(k, k * 0.8, k),
			1,
			CF(x, y, z) * ANG(a, a * 2, 0),
			P.Coal:Lerp(P.IronLight, rng:NextNumber(0, 0.45)),
			Mesh.rough(0.3, 2, a)
		)
	end
	return b:build({ smooth = 0, name = "Coal", reflectance = 0.08 })
end

-- What you see through the fire door: a dark throat with a bed of coals, white-hot in the cracks.
function jobs.embers()
	local b = Mesh.new()
	local rng = Random.new(9)
	b:lathe(
		{ Vector2.new(1.95, 0.1), Vector2.new(0, 0.1) },
		24,
		CF(0, 3.4, 0) * ANG(0, 0, rad(-90)),
		Color3.fromRGB(74, 16, 8)
	)
	for row = 0, 3 do
		for k = -4, 4 do
			local z = (k + 0.5 * (row % 2)) * 0.44
			local y = 2.0 + row * 0.36
			if (z / 1.75) ^ 2 + ((y - 3.4) / 1.6) ^ 2 < 1 then
				local r = rng:NextNumber(0.24, 0.34)
				b:blob(V(r, r * 0.8, r), 1, CF(0.42 - row * 0.07, y, z), P.Flame, Mesh.rough(0.25, 2, k + row * 9))
			end
		end
	end
	b:paint(function(pos: Vector3, _: Color3): Color3
		if pos.X < 0.14 then
			return Color3.fromRGB(150, 38, 12):Lerp(Color3.fromRGB(48, 10, 8), math.clamp((pos.Y - 2.2) / 2.4, 0, 1))
		end
		local n = math.noise(pos.X * 3, pos.Y * 4, pos.Z * 4) * 1.6 + 0.45 - (pos.Y - 2) * 0.22
		return Color3.fromRGB(104, 20, 10):Lerp(Color3.fromRGB(255, 150, 52), math.clamp(n, 0, 1))
	end)
	return b:build({ material = Enum.Material.Neon, smooth = 0, name = "Embers" })
end

-- Firebox end of the boiler. Local +x faces the crew; origin at floor level on the centre line.
function jobs.backhead()
	local b = Mesh.new()
	local i, l = P.Iron, P.IronLight
	b:box(V(0.6, 13, 16), 0.05, CF(-0.6, 6.5, 0), P.LacquerDark)
	b:lathe({
		Vector2.new(0, 0.6),
		Vector2.new(5.2, 0.6),
		Vector2.new(5.6, 0.3),
		Vector2.new(5.7, 0),
		Vector2.new(5.7, -0.4),
	}, 36, CF(0, 5.6, 0) * ANG(0, 0, rad(-90)), i)
	for k = 0, 27 do
		local a = k / 28 * 2 * math.pi
		b:blob(V(0.16, 0.16, 0.16), 1, CF(0.62, 5.6 + math.sin(a) * 4.9, math.cos(a) * 4.9), l)
	end
	-- fire door ring
	local ring = {}
	for k = 0, 20 do
		local a = k / 20 * 2 * math.pi
		ring[k + 1] = V(0.78, 3.4 + math.sin(a) * 1.75, math.cos(a) * 1.95)
	end
	b:tube(ring, 0.28, 8, l)
	b:box(V(0.8, 0.3, 4.8), 0.1, CF(1, 1.3, 0), l)
	b:box(V(2.2, 0.24, 5.4), 0.08, CF(1.4, 0.12, 0), l)
	-- open doors swung to both sides
	for _, s in { -1, 1 } do
		b:box(V(0.2, 3.2, 1.8), 0.1, CF(1.45, 3.4, s * 2.65) * ANG(0, s * rad(-58), 0), i)
		b:box(V(0.24, 0.3, 1.8), 0.08, CF(1.5, 4.3, s * 2.65) * ANG(0, s * rad(-58), 0), l)
		b:box(V(0.24, 0.3, 1.8), 0.08, CF(1.5, 2.5, s * 2.65) * ANG(0, s * rad(-58), 0), l)
	end
	b:shade({ low = 0.8, high = 1.3 })
	return brass(b, "Backhead")
end
function jobs.pipes()
	local b = Mesh.new()
	local c, d = P.Brass:Lerp(P.BrassDark, 0.35), Color3.fromRGB(146, 84, 58)
	local function pipe(pts: { Vector3 }, r: number, col: Color3)
		b:tube(Mesh.curve(pts, 5), r, 8, col)
	end
	for _, s in { -1, 1 } do
		pipe(
			{ V(0.8, 0.4, s * 6.4), V(0.9, 5, s * 6.5), V(0.9, 8.6, s * 5.4), V(0.8, 10.6, s * 2.4), V(0.8, 11.2, 0) },
			0.24,
			d
		)
		pipe({ V(0.8, 0.2, s * 5.6), V(1.2, 3, s * 5.7), V(1.2, 6.4, s * 4.3), V(0.7, 7, s * 3.2) }, 0.17, c)
		-- water glasses
		b:tube({ V(0.95, 6.4, s * 3.9), V(0.95, 8.6, s * 3.9) }, 0.2, 8, P.Snow)
		for _, y in { 6.3, 8.7 } do
			b:blob(V(0.34, 0.3, 0.34), 1, CF(0.95, y, s * 3.9), c)
		end
	end
	-- regulator: the long throttle lever
	b:tube({ V(1, 7.2, 0), V(1.35, 8.4, 2.3) }, 0.13, 7, c)
	b:blob(V(0.3, 0.3, 0.3), 2, CF(1.4, 8.6, 2.6), P.Red)
	b:blob(V(0.6, 0.6, 0.6), 2, CF(0.8, 7.2, 0), c)
	-- whistle cord handle
	b:tube({ V(1.6, 12.2, -2.4), V(1.6, 9.6, -2.4) }, 0.05, 5, P.Cream)
	b:tube({ V(1.6, 9.5, -2.8), V(1.6, 9.5, -2) }, 0.14, 7, P.Mahogany)
	for k = 0, 2 do
		local z = -5.4 + k * 0.7
		b:tube({ V(0.9, 2.2 + k * 0.3, z - 0.6), V(1.7, 3 + k * 0.3, z - 0.6) }, 0.07, 5, c)
		b:blob(V(0.24, 0.24, 0.24), 1, CF(1.75, 3.05 + k * 0.3, z - 0.6), P.Red)
	end
	return brass(b, "Pipes")
end
-- Round gauge, facing +x, radius about 1.
function jobs.gauge()
	local b = Mesh.new()
	b:lathe({
		Vector2.new(0, 0),
		Vector2.new(0.95, 0),
		Vector2.new(1.1, 0.1),
		Vector2.new(1.08, 0.34),
		Vector2.new(0.9, 0.38),
		Vector2.new(0.88, 0.22),
	}, 24, ANG(0, 0, rad(-90)), P.Brass)
	b:lathe({ Vector2.new(0.9, 0.2), Vector2.new(0, 0.2) }, 24, ANG(0, 0, rad(-90)), P.Cream)
	for i = 0, 8 do
		local a = rad(225 - i * 33.75)
		b:box(
			V(0.04, 0.2, 0.07),
			0.01,
			CF(0.22, math.sin(a) * 0.7, -math.cos(a) * 0.7) * ANG(-a + math.pi / 2, 0, 0),
			if i > 6 then P.Red else P.Ink
		)
	end
	return b:build({ smooth = 40, name = "Gauge" })
end
function jobs.needle()
	local b = Mesh.new()
	b:box(V(0.05, 0.75, 0.09), 0.02, CF(0, 0.26, 0), P.Red)
	b:blob(V(0.1, 0.14, 0.14), 1, nil, P.Ink)
	return b:build({ smooth = 40, name = "Needle" })
end
-- Engine valve bank for the repair job; faces +z in local space, origin at its centre.
function jobs.valves()
	local b = Mesh.new()
	b:box(V(4.6, 3.6, 0.3), 0.1, nil, P.Iron)
	b:box(V(4.3, 3.3, 0.2), 0.08, CF(0, 0, 0.12), P.LacquerDark)
	for i = -1, 1 do
		b:tube({ V(i * 1.4, -2.2, 0.5), V(i * 1.4, 2.4, 0.5) }, 0.2, 8, Color3.fromRGB(190, 104, 60))
		local wheel = {}
		for k = 0, 12 do
			local a = k / 12 * 2 * math.pi
			wheel[k + 1] = V(i * 1.4 + math.cos(a) * 0.62, 0.3 * i + math.sin(a) * 0.62, 0.95)
		end
		b:tube(wheel, 0.11, 6, if i == 0 then P.Red else P.Brass)
		for k = 0, 3 do
			local a = k / 4 * 2 * math.pi
			b:tube(
				{ V(i * 1.4, 0.3 * i, 0.9), V(i * 1.4 + math.cos(a) * 0.6, 0.3 * i + math.sin(a) * 0.6, 0.95) },
				0.06,
				5,
				P.Brass
			)
		end
	end
	return brass(b, "Valves")
end
function jobs.watchClock()
	local b = Mesh.new()
	b:box(V(1.5, 2, 0.5), 0.2, nil, P.MahoganyDark)
	b:lathe({
		Vector2.new(0.62, 0),
		Vector2.new(0.66, 0.16),
		Vector2.new(0.54, 0.22),
		Vector2.new(0.5, 0.1),
		Vector2.new(0, 0.1),
	}, 20, CF(0, 0.22, -0.22) * ANG(rad(-90), 0, 0), P.Brass)
	b:lathe({ Vector2.new(0.52, 0.12), Vector2.new(0, 0.12) }, 20, CF(0, 0.22, -0.22) * ANG(rad(-90), 0, 0), P.Cream)
	b:box(V(0.06, 0.36, 0.04), 0.01, CF(0, 0.36, -0.37), P.Ink)
	b:box(V(0.26, 0.06, 0.04), 0.01, CF(0.1, 0.22, -0.37), P.Ink)
	b:tube({ V(0, -0.62, -0.2), V(0, -0.62, -0.55) }, 0.07, 6, P.Brass)
	b:box(V(0.42, 0.26, 0.08), 0.04, CF(0, -0.62, -0.58), P.BrassLight)
	return b:build({ smooth = 40, name = "WatchClock", reflectance = 0.04 })
end
function jobs.shovel()
	local b = Mesh.new()
	b:tube({ V(0, 0, 0), V(0, 3.4, 0) }, 0.1, 7, P.MahoganyLight)
	b:tube({ V(-0.34, 3.5, 0), V(0.34, 3.5, 0) }, 0.1, 6, P.MahoganyDark)
	b:box(V(1.1, 1.3, 0.14), 0.06, CF(0, -0.6, 0.06), P.IronLight)
	b:box(V(0.16, 1.2, 0.3), 0.05, CF(-0.5, -0.6, 0.12), P.IronLight)
	b:box(V(0.16, 1.2, 0.3), 0.05, CF(0.5, -0.6, 0.12), P.IronLight)
	return brass(b, "Shovel")
end

-- Six studs of floor: oak boards with a wine runner down the aisle.
function jobs.floor()
	local b = Mesh.new()
	for k = 0, 9 do
		local c = P.MahoganyLight:Lerp(P.MahoganyDark, 0.25 + 0.12 * (k % 3))
		b:box(V(5.96, 0.3, 1.58), 0.04, CF(0, -0.15, -7.2 + k * 1.6), c)
	end
	b:box(V(6, 0.12, 4.6), 0.02, CF(0, 0.03, 0), P.Velvet)
	for _, s in { -1, 1 } do
		b:box(V(6, 0.13, 0.22), 0.02, CF(0, 0.035, s * 1.95), P.Brass)
		b:box(V(0.7, 0.13, 0.7), 0.02, CF(s * 1.5, 0.035, 0) * ANG(0, rad(45), 0), P.VelvetLight)
	end
	b:shade({ grain = 0.07 })
	return wood(b, "Floor")
end
function jobs.ironFloor()
	local b = Mesh.new()
	b:box(V(6, 0.3, 16), 0.04, CF(0, -0.15, 0), P.IronLight)
	for i = 0, 3 do
		for j = 0, 9 do
			b:box(
				V(0.9, 0.08, 0.14),
				0.02,
				CF(-2.2 + i * 1.5, 0.03, -7.2 + j * 1.6) * ANG(0, rad(if (i + j) % 2 == 0 then 45 else -45), 0),
				P.Iron
			)
		end
	end
	return brass(b, "IronFloor")
end
-- Wall bay with the platform doorway in it. Same origin as the window bay.
function jobs.doorBay()
	local b = Mesh.new()
	for _, s in { -1, 1 } do
		b:box(V(0.7, 9.6, 0.6), 0.06, CF(s * 2.65, 4.8, 0.3), P.Mahogany)
		b:box(V(0.42, 8.6, 0.9), 0.12, CF(s * 2.36, 4.3, 0.25), P.Brass)
		b:box(V(0.7, 11, 0.34), 0.06, CF(s * 2.65, 4.2, 0.62), P.Lacquer)
	end
	b:box(V(6, 1.4, 0.6), 0.06, CF(0, 8.9, 0.3), P.Mahogany)
	b:box(V(5.4, 0.42, 0.9), 0.12, CF(0, 8.4, 0.25), P.Brass)
	b:box(V(6, 1.6, 0.34), 0.06, CF(0, 9, 0.62), P.Lacquer)
	b:box(V(6, 0.3, 0.5), 0.1, CF(0, 9.6, 0.7), P.LacquerDark)
	b:box(V(6, 1, 0.5), 0.1, CF(0, -0.6, 0.4), P.LacquerDark)
	return paint(b, "DoorBay", 0.05)
end
function jobs.door()
	local b = Mesh.new()
	b:box(V(4.4, 3.4, 0.36), 0.08, CF(0, 1.7, 0), P.Lacquer)
	b:box(V(4.4, 1.2, 0.36), 0.08, CF(0, 7.6, 0), P.Lacquer)
	for _, s in { -1, 1 } do
		b:box(V(1, 8.2, 0.36), 0.08, CF(s * 1.7, 4.1, 0), P.Lacquer)
		b:box(V(3, 1.8, 0.12), 0.05, CF(0, 1.7, s * 0.22), P.LacquerLight)
		b:tube({ V(1.6, 3.2, s * 0.4), V(1.6, 4.8, s * 0.4) }, 0.12, 6, P.BrassLight)
	end
	return paint(b, "Door", 0.08)
end
-- Rear balcony: iron railing, lattice and a lantern hook. Origin at floor level, car side at x = 0.
function jobs.balcony()
	local b = Mesh.new()
	b:box(V(11, 0.5, 14), 0.1, CF(5.5, -0.25, 0), P.IronLight)
	local function rail(a: Vector3, c: Vector3)
		b:tube({ a + V(0, 3.6, 0), c + V(0, 3.6, 0) }, 0.17, 7, P.Brass)
		b:tube({ a + V(0, 0.5, 0), c + V(0, 0.5, 0) }, 0.1, 5, P.Lacquer)
		local n = math.floor((c - a).Magnitude / 1.1)
		for i = 0, n do
			local at = a:Lerp(c, i / n)
			b:tube({ at + V(0, 0, 0), at + V(0, 3.6, 0) }, 0.08, 5, P.Lacquer)
		end
	end
	rail(V(0.4, 0, -6.6), V(10.6, 0, -6.6))
	rail(V(0.4, 0, 6.6), V(10.6, 0, 6.6))
	rail(V(10.6, 0, -6.6), V(10.6, 0, 6.6))
	for _, s in { -1, 1 } do
		b:tube(
			Mesh.curve({ V(10.6, 0, s * 6.6), V(10.8, 6, s * 6.6), V(9, 9.8, s * 6.2), V(0, 10, s * 6) }, 5),
			0.2,
			7,
			P.Lacquer
		)
	end
	return brass(b, "Balcony")
end
function jobs.bunker()
	local b = Mesh.new()
	for k = 0, 3 do
		b:box(V(10.4, 0.92, 0.4), 0.08, CF(0, 0.5 + k, 0), P.Mahogany:Lerp(P.IronLight, 0.2 + 0.1 * (k % 2)))
	end
	for _, x in { -5, -1.7, 1.7, 5 } do
		b:box(V(0.5, 4.3, 0.6), 0.1, CF(x, 2.1, 0), P.Iron)
	end
	return wood(b, "Bunker")
end

Sculpt.jobs = jobs
return Sculpt
