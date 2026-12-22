--!strict
-- Vault: the buried city. A drowned throne hall under the dunes: banded columns, a sleeping stone king,
-- sand pouring through the roof and gold heaped where the tide left it.
local Dress = require(script.Parent.Parent.Kit.Dress)
local Mesh = require(script.Parent.Parent.Kit.Mesh)
local Ink = require(script.Parent.Ink)

local Vault = {}
local V, V2, K = Vector3.new, Vector2.new, Ink.C
local CN, CA = CFrame.new, CFrame.Angles
local rgb = Color3.fromRGB
local STONE, STONE2, DARK = rgb(118, 84, 140), rgb(96, 66, 122), rgb(62, 42, 88)
local TILE_A, TILE_B = rgb(196, 122, 116), rgb(170, 98, 110)
local GOLD, GOLD2 = rgb(255, 199, 92), rgb(240, 156, 60)

local function column(): MeshPart?
	local b = Mesh.new()
	b:box(V(13, 3, 13), 0.7, CN(0, 1.5, 0), STONE2)
	b:lathe({
		V2(5.4, 3),
		V2(5.6, 5),
		V2(4.3, 6.4),
		V2(4.0, 20),
		V2(3.7, 38),
		V2(5, 40.5),
		V2(6.6, 44),
	}, 12, nil, STONE)
	for i = 0, 2 do
		local y = 10 + i * 11
		b:lathe(
			{ V2(4.1, y - 1.2), V2(4.6, y - 0.8), V2(4.6, y + 0.8), V2(4.1, y + 1.2) },
			12,
			nil,
			if i == 1 then K.teal else GOLD2
		)
	end
	b:box(V(14, 3.4, 14), 0.7, CN(0, 45.6, 0), STONE2)
	return Ink.done(b, { line = 0.22, low = 0.8, high = 1.05, name = "Column" })
end

-- one 90-stud bay of wall: courses of block, a niche with a coloured back, a carved frieze
local function wall(): MeshPart?
	local b = Mesh.new()
	local r = Random.new(5)
	b:box(V(92, 52, 2), 0, CN(0, 25, 1.6), DARK)
	for row = 0, 6 do
		local x = -46 + (row % 2) * -5
		while x < 46 do
			local w = r:NextNumber(9, 15)
			local cx = x + w / 2
			local niche = math.abs(cx) < 13 and row < 5
			if not niche then
				b:box(
					V(w - 0.5, 6.4, 3 + r:NextNumber(0, 1)),
					0.5,
					CN(cx, row * 7 + 3.4, 0),
					if r:NextNumber() < 0.3 then STONE2 else STONE
				)
			end
			x += w
		end
	end
	b:box(V(26, 34, 1), 0, CN(0, 17, 1), rgb(44, 92, 122))
	b:box(V(3, 36, 5), 0.6, CN(-14, 18, -0.6), GOLD2)
	b:box(V(3, 36, 5), 0.6, CN(14, 18, -0.6), GOLD2)
	b:box(V(34, 4, 6), 0.7, CN(0, 37, -0.8), GOLD)
	-- the sun over a walker's legs, the city's old sign
	b:lathe({ V2(0.01, 0.9), V2(6, 0.7), V2(6.4, 0) }, 18, CN(0, 23, 0.4) * CA(-math.pi / 2, 0, 0), K.saffron)
	for i = -2, 2 do
		if i ~= 0 then
			Ink.beam(b, V(i * 1.6, 17, 0.2), V(i * 4, 9, 0.2), 0.9, 0.9, K.saffron, 0.2)
			Ink.beam(b, V(i * 4, 9, 0.2), V(i * 4.6, 2, 0.2), 0.9, 0.9, K.saffron, 0.2)
		end
	end
	for i = 0, 8 do
		b:box(V(9.4, 3, 4.6), 0.5, CN(-41 + i * 10.2, 47.4, -0.4), if i % 2 == 0 then K.teal else GOLD2)
	end
	return Ink.done(b, { line = 0.2, low = 0.78, high = 1.04, name = "Wall" })
end

local function floor(): MeshPart?
	local b = Mesh.new()
	local r = Random.new(8)
	b:box(V(180, 0.4, 180), 0, CN(0, -0.5, 0), K.ink)
	for x = 0, 9 do
		for z = 0, 9 do
			local ring = math.max(math.abs(x - 4.5), math.abs(z - 4.5))
			local col = if ring < 1 then K.saffron elseif (x + z) % 2 == 0 then TILE_A else TILE_B
			b:box(
				V(17.5, 0.8, 17.5),
				0.3,
				CN(-81 + x * 18, -0.34 + r:NextNumber(-0.12, 0.12), -81 + z * 18) * CA(0, r:NextNumber(-0.01, 0.01), 0),
				col
			)
		end
	end
	return b:build({ name = "Tiles" })
end

local function drift(): MeshPart?
	local b = Mesh.new()
	b:blob(V(34, 11, 26), 4, CN(0, -1, 0), K.dune, Mesh.rough(0.08, 1.6, 3))
	b:blob(V(20, 6, 18), 3, CN(20, -1, 7), K.duneLit, Mesh.rough(0.08, 1.6, 9))
	return Ink.done(b, { line = 0.18, low = 0.86, name = "Drift" })
end

local function gold(): MeshPart?
	local b = Mesh.new()
	local r = Random.new(12)
	b:blob(V(15, 6.4, 13), 3, CN(0, 0, 0), GOLD2, Mesh.rough(0.12, 2.6, 4))
	for i = 1, 60 do
		local a, q = i * 2.4, math.sqrt(i / 60)
		local x, z = math.cos(a) * q * 7.4, math.sin(a) * q * 6.4
		local y = 3.1 * math.sqrt(math.max(0, 1 - q * q))
		b:lathe(
			{ V2(0.01, 0.16), V2(0.7, 0.14), V2(0.7, -0.14), V2(0.01, -0.16) },
			8,
			CN(x, y + 0.2, z) * CA(r:NextNumber(-0.7, 0.7), 0, r:NextNumber(-0.7, 0.7)),
			if i % 3 == 0 then K.cream else GOLD
		)
	end
	-- a crown and a sword that nobody came back for
	b:lathe({ V2(1.5, 3), V2(1.7, 4.6), V2(1.4, 4.6), V2(1.3, 3) }, 10, CN(1.6, 0.2, 0) * CA(0.2, 0, 0.3), K.coral)
	Ink.beam(b, V(-3, 1, 1), V(-4.4, 8, 0), 0.8, 0.22, K.cream, 0.08)
	Ink.beam(b, V(-5.4, 6.2, 0.1), V(-2.8, 6.8, 0.1), 0.5, 0.5, K.indigo, 0.1)
	return Ink.done(b, { line = 0.12, low = 0.84, high = 1.08, name = "Gold" })
end

local function chest(): MeshPart?
	local b = Mesh.new()
	b:box(V(6.2, 3, 4.4), 0.24, CN(0, 1.5, 0), K.indigo)
	b:box(V(6.6, 0.8, 4.8), 0.2, CN(0, 3, 0), GOLD)
	b:box(V(6.2, 2.4, 4.4), 0.6, CN(0, 4.4, 1.9) * CA(0.85, 0, 0), K.indigo)
	b:blob(V(5.4, 2, 3.6), 2, CN(0, 3.3, -0.1), GOLD, Mesh.rough(0.1, 3, 2))
	for _, x in { -2.3, 2.3 } do
		b:box(V(0.8, 3.4, 4.8), 0.14, CN(x, 1.6, 0), GOLD2)
	end
	b:box(V(1.3, 1.4, 0.5), 0.14, CN(0, 2.3, -2.4), K.coral)
	return Ink.done(b, { line = 0.13, name = "VaultChest" })
end

local function dais(): MeshPart?
	local b = Mesh.new()
	b:lathe(
		{ V2(9.6, 0), V2(9.6, 0.9), V2(8.4, 1), V2(8.4, 1.5), V2(0.01, 1.5) },
		20,
		nil,
		{ STONE2, STONE2, GOLD2, GOLD2, STONE }
	)
	b:lathe({ V2(5.4, 1.5), V2(5.4, 1.75), V2(0.01, 1.75) }, 16, nil, K.sky)
	for i = 0, 5 do
		local a = i / 6 * math.pi * 2
		Ink.pole(
			b,
			V(math.cos(a) * 8.9, 0.8, math.sin(a) * 8.9),
			V(math.cos(a) * 8.9, 4.4, math.sin(a) * 8.9),
			0.5,
			0.3,
			GOLD
		)
		b:blob(V(1.2, 1.2, 1.2), 1, CN(math.cos(a) * 8.9, 4.9, math.sin(a) * 8.9), K.sky)
	end
	return Ink.done(b, { line = 0.14, name = "Dais" })
end

-- above ground: a leaning doorway half drowned in sand
local function gate(): MeshPart?
	local b = Mesh.new()
	b:box(V(7, 34, 8), 0.8, CN(-10, 10, 0), STONE)
	b:box(V(7, 34, 8), 0.8, CN(10, 10, 0), STONE)
	b:box(V(32, 7, 10), 1, CN(0, 29, 0), STONE2)
	b:box(V(24, 5, 9), 0.9, CN(0, 34.6, 0), GOLD2)
	b:lathe({ V2(0.01, 1.2), V2(4, 1), V2(4.4, 0) }, 16, CN(0, 34.6, -4.6) * CA(-math.pi / 2, 0, 0), K.saffron)
	b:box(V(13.4, 26, 1), 0, CN(0, 12, 1), rgb(60, 172, 184))
	b:box(V(9, 22, 1), 0, CN(0, 10, 0.6), rgb(128, 226, 220))
	for i = 0, 3 do
		b:box(V(7.6, 1.6, 8.6), 0.3, CN(-10, 4 + i * 6.4, 0), if i % 2 == 0 then K.teal else GOLD2)
		b:box(V(7.6, 1.6, 8.6), 0.3, CN(10, 4 + i * 6.4, 0), if i % 2 == 0 then K.teal else GOLD2)
	end
	b:blob(V(30, 9, 22), 3, CN(-9, -2, -2), K.dune, Mesh.rough(0.08, 1.6, 3))
	b:blob(V(24, 7, 20), 3, CN(12, -2, 2), K.duneLit, Mesh.rough(0.08, 1.6, 7))
	return Ink.done(b, { line = 0.24, name = "Gate" })
end

function Vault.jobs(): { [string]: () -> MeshPart? }
	return {
		v_column = column,
		v_wall = wall,
		v_floor = floor,
		v_drift = drift,
		v_gold = gold,
		v_chest = chest,
		v_dais = dais,
		v_gate = gate,
	}
end

local function lamp(at: Vector3, color: Color3, range: number, power: number, parent: Instance)
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Transparency = 1
	p.Size = Vector3.one
	p.Position = at
	local l = Instance.new("PointLight")
	l.Color = color
	l.Range = range
	l.Brightness = power
	l.Shadows = false
	l.Parent = p
	p.Parent = parent
end

-- a slab of light falling through the broken roof, with sand running down inside it
local function shaft(top: Vector3, h: number, w: number, color: Color3, parent: Instance)
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Transparency = 1
	p.Size = Vector3.one
	p.Position = top
	local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
	a1.Position = V(0, -h, 0)
	a0.Parent = p
	a1.Parent = p
	for i, s in { { w, 0.72 }, { w * 0.3, 0.2 } } do
		local beam = Instance.new("Beam")
		beam.Attachment0 = a0
		beam.Attachment1 = a1
		beam.Width0 = s[1] * 0.7
		beam.Width1 = s[1]
		beam.FaceCamera = true
		beam.LightInfluence = 0
		beam.LightEmission = if i == 1 then 0.5 else 0
		beam.Color = ColorSequence.new(if i == 1 then color else K.duneLit)
		beam.Transparency = NumberSequence.new(s[2], if i == 1 then 0.95 else 0.35)
		beam.Parent = p
	end
	p.Parent = parent
end

function Vault.start(t: { [string]: MeshPart })
	local function put(name: string, cf: CFrame, parent: Instance, scale: number?): MeshPart?
		local tpl = t[name]
		return if tpl then Mesh.place(tpl, cf, parent, scale) else nil
	end
	Dress.on("VaultHall", function(inst, keep)
		local base = inst :: BasePart
		local folder = base.Parent
		local m = Instance.new("Model")
		m.Name = "VaultLook"
		m.Parent = workspace
		keep(m)
		-- the plain parts stay as colliders
		if folder then
			local function hide(p: Instance)
				if p:IsA("BasePart") and (p.Name == "VaultWall" or p.Name == "Pillar" or p.Name == "VaultFloor") then
					Dress.hide(p)
				elseif p:IsA("BasePart") and p.Name == "VaultCeiling" then
					p.Color = DARK
					p.Material = Enum.Material.SmoothPlastic
				end
			end
			for _, p in folder:GetChildren() do
				hide(p)
			end
			keep(folder.ChildAdded:Connect(hide))
		end
		local o = base.CFrame * CN(0, base.Size.Y / 2, 0)
		put("v_floor", o * CN(0, 0.1, 0), m)
		for i = 0, 3 do
			for _, x in { -45, 45 } do
				put("v_wall", o * CA(0, i * math.pi / 2, 0) * CN(x, 0, 87), m)
			end
		end
		for _, x in { -45, 45 } do
			for _, z in { -45, 45 } do
				put("v_column", o * CN(x, 0, z), m)
				lamp((o * CN(x * 0.8, 16, z * 0.8)).Position, rgb(255, 176, 104), 60, 2.2, m)
			end
			put("v_drift", o * CN(x * 1.6, 0, -62) * CA(0, x, 0), m, 1.3)
			put("v_drift", o * CN(x * 1.7, 0, 20) * CA(0, x + 1, 0), m, 0.9)
			put("v_gold", o * CN(x * 0.62, 0, -50) * CA(0, x, 0), m, 1.25)
			put("v_gold", o * CN(x * 1.15, 0, -14) * CA(0, x * 2, 0), m, 0.8)
			put("hand", o * CN(x * 1.1, -4, -76) * CA(0, math.pi, 0), m, 0.34)
		end
		-- the king asleep at the end of the hall
		put("head", o * CN(0, -9, -72) * CA(-0.12, math.pi, 0.1), m, 0.34)
		lamp((o * CN(0, 20, -40)).Position, rgb(255, 214, 150), 70, 2.4, m)
		lamp((o * CN(0, 26, 10)).Position, rgb(120, 214, 220), 80, 1.6, m)
		shaft((o * CN(24, 47, -30)).Position, 47, 9, K.sun, m)
		shaft((o * CN(-38, 47, 8)).Position, 47, 7, K.sun, m)
	end)
	Dress.on("VaultCrate", function(inst, keep)
		local p = inst :: BasePart
		Dress.hide(p)
		keep(put("v_chest", p.CFrame * CN(0, -p.Size.Y / 2 - 1.8, 0) * CA(0, math.pi, 0), workspace, 1.15))
	end)
	Dress.on("VaultExit", function(inst, keep)
		local p = inst :: BasePart
		Dress.hide(p)
		keep(put("v_dais", p.CFrame * CN(0, -0.9, 0), workspace))
		local m = Instance.new("Model")
		m.Parent = workspace
		keep(m)
		shaft(p.Position + V(0, 46, 0), 46, 11, K.sky, m)
	end)
	Dress.on("VaultGate", function(inst, keep)
		local p = inst :: BasePart
		Dress.hide(p)
		local glow = p.Parent and p.Parent:FindFirstChild("VaultGlow")
		if glow and glow:IsA("BasePart") then
			Dress.hide(glow)
		end
		keep(put("v_gate", p.CFrame * CN(0, -p.Size.Y / 2, 0) * CA(0.05, 0, 0.07), workspace))
	end)
end

return Vault
