--!strict
-- Wares: every item in the shop and the locker as a small sculpted object, turned slowly on its shelf.
local Kit = script.Parent.Parent.Kit
local Mesh = require(Kit.Mesh)
local Stage = require(Kit.Stage)
local P = require(script.Parent.Parent.Art.Palette)

local Wares = {}
local V, V2 = Vector3.new, Vector2.new
local cache: { [string]: Model } = {}

local function lathe(b: Mesh.Builder, pts: { number }, c: Color3, at: CFrame?)
	local profile = {}
	for i = 1, #pts, 2 do
		table.insert(profile, V2(pts[i], pts[i + 1]))
	end
	b:lathe(profile, 20, at, c)
end
local function ball(c: Color3, size: number, at: Vector3, mat: Enum.Material, alpha: number?): Part
	local p = Instance.new("Part")
	p.Shape = Enum.PartType.Ball
	p.Size = Vector3.one * size
	p.Position = at
	p.Color = c
	p.Material = mat
	p.Transparency = alpha or 0
	return p
end

local makers: { [string]: (Mesh.Builder, Color3, Model) -> () } = {}
function makers.Lantern(b, c, m)
	lathe(b, { 0, -1.5, 0.95, -1.5, 1, -1.3, 0.78, -1.1, 0.7, -0.95, 0, -0.95 }, P.Brass)
	lathe(b, { 0, 0.75, 0.78, 0.7, 0.86, 0.85, 0.5, 1.15, 0.3, 1.45, 0.34, 1.55, 0, 1.6 }, P.Brass)
	for i = 0, 3 do
		local a = i / 4 * math.pi * 2 + 0.4
		b:tube(
			{ V(math.cos(a) * 0.8, -1, math.sin(a) * 0.8), V(math.cos(a) * 0.8, 0.8, math.sin(a) * 0.8) },
			0.05,
			6,
			P.BrassDark
		)
	end
	local ring = {}
	for i = 0, 16 do
		local a = i / 16 * math.pi * 2
		table.insert(ring, V(math.cos(a) * 0.45, 1.95 + math.sin(a) * 0.45, 0))
	end
	b:tube(ring, 0.06, 6, P.BrassLight)
	local glass = ball(c, 1.35, V(0, -0.1, 0), Enum.Material.Neon)
	glass.Parent = m
	ball(c:Lerp(Color3.new(1, 1, 1), 0.7), 0.6, V(0, -0.1, -0.5), Enum.Material.Neon).Parent = m
end
function makers.Trim(b, c, _m)
	-- a brass-capped bobbin wound with braid
	lathe(b, { 0, -1.45, 1.05, -1.45, 1.1, -1.3, 1.05, -1.15, 0.5, -1.1 }, P.Mahogany)
	lathe(b, { 0.5, 1.1, 1.05, 1.15, 1.1, 1.3, 1.05, 1.45, 0, 1.5 }, P.Mahogany)
	for i = 0, 6 do
		local y = -1.02 + i * 0.3
		local tone = if i % 2 == 0 then c else c:Lerp(P.Cream, 0.35)
		lathe(b, { 0.7, y, 0.95, y + 0.05, 1, y + 0.15, 0.95, y + 0.25, 0.7, y + 0.3 }, tone)
	end
	b:tube(Mesh.curve({ V(0.9, -0.6, -0.4), V(1.2, -1, -0.9), V(0.8, -1.4, -1.4), V(1.5, -1.45, -1.7) }, 6), 0.12, 6, c)
end
function makers.cab_quilt(b, c, _m)
	for i = 0, 3 do
		b:box(
			V(2.7 - i * 0.12, 0.5, 2),
			0.18,
			CFrame.new(0, -1.1 + i * 0.52, 0) * CFrame.Angles(0, (i % 2) * 0.09, 0),
			if i % 2 == 0 then c else P.Cream
		)
	end
	b:box(V(0.35, 2.2, 2.12), 0.06, CFrame.new(0.3, -0.3, 0), P.Red)
end
function makers.cab_samovar(b, c, m)
	lathe(b, {
		0,
		-1.5,
		0.9,
		-1.5,
		0.9,
		-1.35,
		0.4,
		-1.15,
		0.45,
		-0.95,
		0.95,
		-0.5,
		1.05,
		0.3,
		0.85,
		0.75,
		0.5,
		0.95,
		0.55,
		1.1,
		0.3,
		1.25,
		0.12,
		1.45,
		0,
		1.6,
	}, c)
	b:tube(Mesh.curve({ V(0, -0.5, -0.9), V(0, -0.5, -1.35), V(0, -0.75, -1.45) }, 5), 0.12, 8, P.BrassDark)
	for _, x in { -1, 1 } do
		b:tube(
			Mesh.curve({ V(x, 0.4, 0), V(x * 1.45, 0.35, 0), V(x * 1.4, -0.1, 0), V(x, -0.2, 0) }, 5),
			0.09,
			6,
			P.Mahogany
		)
	end
	local _ = m
end
function makers.cab_map(b, c, _m)
	b:box(V(3.2, 2.3, 0.2), 0.08, CFrame.new(0, 0, 0.1), P.Mahogany)
	b:box(V(2.8, 1.9, 0.1), 0.02, CFrame.new(0, 0, -0.05), P.Paper)
	b:tube(
		Mesh.curve({ V(-1.2, -0.5, -0.15), V(-0.5, 0.3, -0.15), V(0.3, -0.1, -0.15), V(1.2, 0.6, -0.15) }, 6),
		0.05,
		5,
		P.Red
	)
	for _, p in { V(-1.2, -0.5, -0.17), V(-0.4, 0.3, -0.17), V(0.4, -0.05, -0.17), V(1.2, 0.6, -0.17) } do
		b:box(V(0.2, 0.2, 0.1), 0.05, CFrame.new(p), c)
	end
end
function makers.cab_globe(b, c, m)
	lathe(b, { 0, -1.5, 1.1, -1.5, 1.05, -1.2, 0.8, -0.95, 0.8, -0.8, 0, -0.75 }, P.Mahogany)
	b:lathe({ V2(0, -0.8), V2(0.95, -0.6), V2(0, -0.35) }, 14, nil, P.Snow)
	b:lathe({ V2(0.5, -0.45), V2(0, 0.6) }, 7, nil, P.Lacquer)
	b:lathe({ V2(0.38, -0.05), V2(0, 0.85) }, 7, nil, P.LacquerLight)
	ball(c, 2.25, V(0, 0.15, 0), Enum.Material.Glass, 0.7).Parent = m
end
function makers.cab_stove(b, c, m)
	b:box(V(2, 2.3, 1.5), 0.12, CFrame.new(0, -0.2, 0), c)
	b:box(V(2.3, 0.25, 1.8), 0.08, CFrame.new(0, 1.05, 0), P.Cream)
	b:box(V(2.3, 0.3, 1.8), 0.08, CFrame.new(0, -1.4, 0), P.Cream)
	b:tube({ V(0.5, 1.1, 0.2), V(0.5, 2, 0.2) }, 0.2, 10, P.IronLight)
	b:box(V(1.1, 0.9, 0.1), 0.05, CFrame.new(0, -0.4, -0.78), P.Iron)
	local fire = Instance.new("Part")
	fire.Size = V(0.8, 0.6, 0.1)
	fire.Position = V(0, -0.4, -0.84)
	fire.Color = P.Flame
	fire.Material = Enum.Material.Neon
	fire.Parent = m
end
function makers.cab_sky(b, c, m)
	local ring = {}
	for i = 0, 24 do
		local a = i / 24 * math.pi * 2
		table.insert(ring, V(math.cos(a) * 1.35, math.sin(a) * 1.35, 0))
	end
	b:tube(ring, 0.2, 8, P.Brass)
	b:tube({ V(-1.3, 0, 0), V(1.3, 0, 0) }, 0.07, 6, P.Brass)
	b:tube({ V(0, -1.3, 0), V(0, 1.3, 0) }, 0.07, 6, P.Brass)
	for i = 0, 5 do
		local p = Instance.new("Part")
		p.Size = V(0.42, 2.3 - math.abs(i - 2.5) * 0.42, 0.05)
		p.Position = V(-1.06 + i * 0.42, 0, 0.1)
		p.Color = c:Lerp(if i % 2 == 0 then P.Mint else P.Cobalt, 0.45)
		p.Material = Enum.Material.Neon
		p.Parent = m
	end
end

local FORMS: { [string]: string } = {
	quilt = "cab_quilt",
	samovar = "cab_samovar",
	map = "cab_map",
	globe = "cab_globe",
	stove = "cab_stove",
	skylight = "cab_sky",
}
local function formOf(item: any): string
	if item.slot == "Cabin" then
		local n = string.lower(item.name)
		for word, form in FORMS do
			if string.find(n, word, 1, true) then
				return form
			end
		end
		return "cab_quilt"
	end
	return if item.slot == "Lantern" then "Lantern" else "Trim"
end
function Wares.color(item: any): Color3
	local r = item.rgb
	return if r then Color3.new(r[1], r[2], r[3]) else P.Velvet
end

local function model(item: any): Model
	local key = tostring(item.name)
	if cache[key] then
		return cache[key]
	end
	local m = Instance.new("Model")
	local b = Mesh.new()
	makers[formOf(item)](b, Wares.color(item), m)
	b:shade({ low = 0.72, high = 1.1 })
	local t = b:build()
	if t then
		Mesh.place(t, CFrame.new(), m)
	end
	cache[key] = m
	return m
end

function Wares.show(parent: GuiObject, item: any, spin: number?): ViewportFrame
	return Stage.show(parent, model(item), {
		yaw = 158,
		pitch = 12,
		zoom = 0.98,
		spin = spin,
		ambient = Color3.fromRGB(150, 134, 140),
		light = Color3.fromRGB(255, 226, 180),
	})
end

Wares.Rarity = (
	{
		Common = Color3.fromRGB(150, 132, 108),
		Rare = Color3.fromRGB(58, 106, 176),
		Epic = Color3.fromRGB(142, 60, 124),
		Legendary = Color3.fromRGB(214, 138, 32),
	} :: any
) :: { [string]: Color3 }

return Wares
