--!strict
-- The Collector: a tall stitched gentleman with a lantern, button eyes and a very good nose.
-- One rig serves the bot and a human in the role. It walks, sways, leans in to sniff, bonks and gets dizzy.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Kit = script.Parent.Parent.Kit
local Dress = require(Kit.Dress)
local Mesh = require(Kit.Mesh)
local Motion = require(Kit.Motion)
local Sfx = require(Kit.Sfx)
local Sound = require(script.Parent.Parent.Sound)
local Alive = require(script.Parent.Alive)
local Critters = require(script.Parent.Critters)

local Collector = {}

local RGB, V3, V2 = Color3.fromRGB, Vector3.new, Vector2.new
local CF, ANG = CFrame.new, CFrame.Angles
local rad, sin, cos = math.rad, math.sin, math.cos
local FACE = Enum.Material.SmoothPlastic

local LINEN = RGB(236, 208, 170)
local INK = RGB(46, 30, 62)
local BUTTER = RGB(250, 206, 116)
local CORAL = RGB(236, 112, 96)
local BRASS = RGB(226, 168, 84)

type Suit = { coat: Color3, dark: Color3, trim: Color3, light: Color3 }
local SUITS: { [string]: Suit } = {
	Collector = {
		coat = RGB(126, 88, 178),
		dark = RGB(88, 58, 134),
		trim = CORAL,
		light = RGB(255, 186, 92),
	},
	Warden = {
		coat = RGB(48, 112, 122),
		dark = RGB(30, 72, 88),
		trim = RGB(150, 226, 180),
		light = RGB(150, 255, 206),
	},
}

local made: { [string]: { [string]: MeshPart } } = {}

local function disc(b: Mesh.Builder, at: CFrame, r: number, t: number, color: Color3)
	b:lathe({ V2(r * 0.82, 0), V2(r, t * 0.4), V2(r, t), V2(r * 0.8, t * 1.25), V2(r * 0.6, t * 0.9) }, 16, at, color)
	for i = 0, 3 do
		local a = rad(45 + i * 90)
		b:blob(V3(r * 0.24, t * 0.5, r * 0.24), 1, at * CF(cos(a) * r * 0.3, t * 0.95, sin(a) * r * 0.3), INK)
	end
end

local function stitches(b: Mesh.Builder, path: { Vector3 }, color: Color3, size: number)
	for i = 1, #path - 1 do
		if i % 2 == 1 then
			b:tube({ path[i], path[i + 1] }, size, 5, color)
		end
	end
end

local function sculpt(name: string): { [string]: MeshPart }
	if made[name] then
		return made[name]
	end
	local s = SUITS[name] or SUITS.Collector
	local out: { [string]: any } = {}

	local b = Mesh.new()
	b:lathe({
		V2(1.98, -3.55),
		V2(2.12, -3.45),
		V2(1.72, -2.4),
		V2(1.4, -1.2),
		V2(1.18, 0),
		V2(1.02, 0.5),
	}, 28, nil, { s.trim, s.trim, s.coat, s.coat, s.coat, s.coat }, true)
	for i, p in b.p do
		local a = math.atan2(p.Z, p.X)
		local k = math.clamp((0.3 - p.Y) / 3.8, 0, 1)
		local r = 1 + sin(a * 7) * 0.1 * k
		b.p[i] = V3(p.X * r, p.Y + sin(a * 3 + 1) * 0.16 * k, p.Z * r)
	end
	b:box(V3(0.95, 1.05, 0.12), 0.05, CF(1.02, -1.8, -1.2) * ANG(-0.2, -0.6, 0.12), s.trim)
	b:lathe({ V2(1.2, -0.12), V2(1.27, 0), V2(1.27, 0.2), V2(1.16, 0.34) }, 24, nil, INK)
	b:box(V3(0.62, 0.5, 0.14), 0.05, CF(0, 0.1, -1.24), BRASS)
	b:shade({ low = 0.62, high = 1.06, under = 0.2, grain = 0.06 })
	out.Skirt = b:build({ smooth = 60, material = FACE, name = "Skirt" })

	b = Mesh.new()
	b:lathe({
		V2(1.08, 0),
		V2(1.22, 0.7),
		V2(1.42, 1.7),
		V2(1.5, 2.5),
		V2(1.22, 3.1),
		V2(0.6, 3.5),
	}, 24, nil, s.coat)
	for i, p in b.p do
		b.p[i] = V3(p.X, p.Y, p.Z * 0.84)
	end
	for _, side in { -1, 1 } do
		b:blob(V3(1.1, 0.9, 1.1), 2, CF(side * 1.36, 2.72, 0), s.coat)
		-- lapels
		b:box(V3(0.62, 1.9, 0.14), 0.06, CF(side * 0.5, 2.1, -1.14) * ANG(0.1, side * -0.34, side * 0.3), s.dark)
	end
	for i = 0, 2 do
		disc(b, CF(0, 0.45 + i * 0.72, -1.02 - i * 0.12) * ANG(rad(-90), 0, 0), 0.24, 0.12, BUTTER)
	end
	-- striped scarf with one long tail
	for i = 0, 11 do
		local a = i / 12 * math.pi * 2
		b:blob(
			V3(0.72, 0.6, 0.62),
			2,
			CF(cos(a) * 0.86, 3.28 + sin(a * 2) * 0.05, sin(a) * 0.78) * ANG(0, -a, 0),
			if i % 2 == 0 then s.trim else RGB(255, 236, 206)
		)
	end
	for i = 0, 5 do
		b:box(
			V3(0.66, 0.42, 0.18),
			0.07,
			CF(-0.72 - i * 0.03, 2.95 - i * 0.38, -1.05 - 0.05 * (2.5 - math.abs(i - 2.5))) * ANG(0, 0.2, -0.06),
			if i % 2 == 0 then s.trim else RGB(255, 236, 206)
		)
	end
	-- the sack over his shoulder, lumpy with collected toys
	b:blob(V3(3, 3.4, 2.3), 3, CF(0.5, 1.5, 1.75) * ANG(0.15, 0, -0.14), RGB(186, 142, 100), Mesh.rough(0.16, 1.6, 4))
	b:lathe(
		{ V2(0.34, 0), V2(0.42, 0.1), V2(0.62, 0.62), V2(0.5, 0.6) },
		12,
		CF(0.86, 3, 1.5) * ANG(0.3, 0, -0.2),
		RGB(204, 160, 114)
	)
	b:tube(
		Mesh.curve({ V3(0.86, 3.02, 1.5), V3(1.3, 3.2, 0.4), V3(1.1, 2.7, -1), V3(0.4, 1.7, -1.3) }, 5),
		0.1,
		6,
		BRASS
	)
	b:box(V3(0.8, 0.8, 0.14), 0.05, CF(0.9, 1.4, 2.86) * ANG(0.1, 0, 0.3), CORAL)
	b:shade({ low = 0.8, high = 1.08, under = 0.16, grain = 0.06 })
	out.Torso = b:build({ smooth = 60, material = FACE, name = "Torso" })

	b = Mesh.new()
	local folds = {}
	for i = 0, 12 do
		table.insert(folds, V2(if i % 2 == 0 then 0.75 else 0.64, i / 12 - 0.5))
	end
	b:lathe(folds, 16, nil, RGB(226, 188, 150))
	out.Neck = b:build({ smooth = 60, material = FACE, name = "Neck" })

	b = Mesh.new()
	-- origin at the neck; a pear-shaped linen head
	b:blob(V3(2.3, 2.5, 2.2), 3, CF(0, 1.25, 0), LINEN, function(p: Vector3)
		return 1 + math.max(0, -p.Y) * 0.1
	end)
	b:tube(Mesh.curve({ V3(0, 1.2, -0.95), V3(0, 1.28, -1.7), V3(0.05, 1.05, -2.35) }, 6), function(t: number)
		return 0.36 + sin(t * math.pi) * 0.04 - t * 0.08
	end, 12, RGB(240, 176, 146))
	b:blob(V3(0.66, 0.6, 0.6), 2, CF(0.05, 1.03, -2.42), RGB(238, 130, 112))
	disc(b, CF(-0.52, 1.6, -0.9) * ANG(rad(-90), 0, 0) * ANG(0, 0, rad(-14)), 0.44, 0.16, INK)
	disc(b, CF(0.54, 1.62, -0.88) * ANG(rad(-90), 0, 0) * ANG(0, 0, rad(14)), 0.36, 0.16, RGB(238, 92, 82))
	-- crooked stitched smile
	local smile = {}
	for i = 0, 10 do
		local a = (i / 10 - 0.5) * 1.7
		table.insert(
			smile,
			V3(sin(a) * 1.05, 0.52 + (a * a) * 0.2 + (if i % 2 == 0 then 0.05 else -0.05), -cos(a) * 1.08)
		)
	end
	b:tube(smile, 0.045, 5, INK)
	for i = 2, 10, 2 do
		local p = smile[i]
		b:tube({ p + V3(0, 0.16, 0), p - V3(0, 0.16, 0) }, 0.04, 5, INK)
	end
	stitches(b, Mesh.curve({ V3(0.9, 2.2, -0.62), V3(1.12, 1.4, -0.4), V3(1.06, 0.6, -0.4) }, 5), CORAL, 0.05)
	for _, side in { -1, 1 } do
		b:blob(V3(0.3, 0.7, 0.6), 2, CF(side * 1.16, 1.25, 0.05), RGB(226, 188, 150))
		-- woolly eyebrows
		b:tube({ V3(side * 0.22, 2.16, -1.02), V3(side * 0.6, 2.34, -0.92), V3(side * 0.92, 2.18, -0.7) }, 0.11, 6, INK)
	end
	-- bent stovepipe hat
	local hat = CF(0.05, 2.18, 0.06) * ANG(-0.08, 0, 0.1)
	b:lathe({ V2(1.72, 0), V2(1.8, 0.08), V2(1.7, 0.2), V2(1.06, 0.18), V2(1.02, 0.6) }, 24, hat, s.dark)
	b:lathe({ V2(1.06, 0.2), V2(1.1, 0.28), V2(1.08, 0.66), V2(1.0, 0.72) }, 24, hat, s.trim)
	b:loft({
		Mesh.ring(hat * CF(0, 0.6, 0) * ANG(math.pi / 2, 0, 0), 2, 2, 20, 1),
		Mesh.ring(hat * CF(0.05, 1.5, 0.02) * ANG(math.pi / 2, 0.08, 0), 2.05, 2.05, 20, 1),
		Mesh.ring(hat * CF(0.28, 2.3, 0.05) * ANG(math.pi / 2, 0.24, 0), 2.3, 2.3, 20, 1),
		Mesh.ring(hat * CF(0.36, 2.48, 0.05) * ANG(math.pi / 2, 0.28, 0), 1.9, 1.9, 20, 1),
	}, s.dark, false, true)
	b:box(V3(0.6, 0.66, 0.1), 0.04, CF(-0.62, 3.5, -0.86) * ANG(0.05, 0.5, 0.2), BUTTER)
	b:shade({ low = 0.84, high = 1.06, under = 0.14, grain = 0.05 })
	out.Head = b:build({ smooth = 60, material = FACE, name = "Head" })

	-- arms hang from the shoulder along -Y
	b = Mesh.new()
	b:tube(Mesh.curve({ V3(0, 0, 0), V3(0.1, -1.3, 0.1), V3(0, -2.7, -0.15) }, 5), function(t: number)
		return 0.4 + t * 0.12
	end, 12, s.coat)
	b:lathe({ V2(0.5, 0), V2(0.62, 0.1), V2(0.62, 0.4), V2(0.52, 0.5) }, 14, CF(0, -2.9, -0.15), s.trim)
	b:blob(V3(0.74, 0.8, 0.74), 2, CF(0, -3.2, -0.18), RGB(255, 240, 214))
	for i = -1, 1 do
		b:blob(V3(0.24, 0.62, 0.28), 1, CF(i * 0.24, -3.55, -0.24), RGB(255, 240, 214))
	end
	b:shade({ low = 0.84, high = 1.06, under = 0.12, grain = 0.05 })
	out.Arm = b:build({ smooth = 60, material = FACE, name = "Arm" })

	b = Mesh.new()
	b:blob(V3(1.1, 0.8, 1.9), 2, CF(0, 0.4, -0.35), INK)
	b:lathe({ V2(0.44, 0.3), V2(0.5, 0.6), V2(0.46, 1.8), V2(0.4, 2.1) }, 12, nil, INK)
	b:box(V3(1.1, 0.16, 1.95), 0.06, CF(0, 0.08, -0.32), RGB(150, 100, 74))
	b:box(V3(0.5, 0.36, 0.14), 0.05, CF(0, 0.72, -1.02) * ANG(0.5, 0, 0), BRASS)
	out.Boot = b:build({ smooth = 60, material = FACE, name = "Boot" })

	-- lantern hangs from its ring
	b = Mesh.new()
	b:tube(Mesh.curve({ V3(-0.5, -0.8, 0), V3(-0.3, -0.1, 0), V3(0.3, -0.1, 0), V3(0.5, -0.8, 0) }, 5), 0.06, 6, BRASS)
	b:lathe({ V2(0.16, -0.5), V2(0.3, -0.62), V2(0.72, -0.95), V2(0.74, -1.06), V2(0.6, -1.08) }, 12, nil, BRASS)
	b:lathe({ V2(0.6, -2.42), V2(0.76, -2.34), V2(0.76, -2.16), V2(0.6, -2.1) }, 12, nil, BRASS)
	for i = 0, 5 do
		local a = i / 6 * math.pi * 2
		b:tube({ V3(cos(a) * 0.62, -1.05, sin(a) * 0.62), V3(cos(a) * 0.62, -2.2, sin(a) * 0.62) }, 0.05, 5, BRASS)
	end
	out.Lantern = b:build({ smooth = 60, material = FACE, name = "Lantern", reflectance = 0.06 })
	b = Mesh.new()
	-- a real little flame, so the cage around it stays readable
	b:lathe({ V2(0.08, -2.12), V2(0.25, -1.98), V2(0.3, -1.8), V2(0.2, -1.5), V2(0.04, -1.2) }, 12, nil, s.light)
	out.Glass = b:build({ smooth = 60, material = Enum.Material.Neon, name = "Glass", color = s.light })

	-- croquet mallet, gripped at the origin, head at the far end
	b = Mesh.new()
	b:tube({ V3(0, 0.6, 0), V3(0, -4.2, 0) }, 0.14, 8, RGB(196, 140, 92))
	b:lathe(
		{
			V2(0.62, -1.15),
			V2(0.72, -1.05),
			V2(0.72, -0.82),
			V2(0.64, -0.76),
			V2(0.64, 0.76),
			V2(0.72, 0.82),
			V2(0.72, 1.05),
			V2(0.62, 1.15),
		},
		16,
		CF(0, -4.2, 0) * ANG(math.pi / 2, 0, 0),
		{
			BUTTER,
			BUTTER,
			BUTTER,
			s.trim,
			s.trim,
			BUTTER,
			BUTTER,
			BUTTER,
		}
	)
	b:shade({ low = 0.86, high = 1.05, grain = 0.05 })
	out.Mallet = b:build({ smooth = 60, material = FACE, name = "Mallet" })

	for k, p in out do
		if p then
			p.CanCollide, p.CanQuery, p.CanTouch, p.Anchored = false, false, false, true
			p.CastShadow = k == "Torso" or k == "Skirt" or k == "Head"
		else
			out[k] = nil
		end
	end
	made[name] = out
	return out
end

-- Party pieces he wears over the stovepipe hat, sculpted in head space.
local hats: { [string]: MeshPart } = {}
local function hatOf(id: string): MeshPart?
	if hats[id] then
		return hats[id]
	end
	local b = Mesh.new()
	local options: any = { smooth = 60, material = FACE, name = "Hat" }
	if id == "Antlers" then
		for _, side in { -1, 1 } do
			local bone = RGB(214, 170, 124)
			local root = V3(side * 1, 2.9, 0.1)
			local a, c = V3(side * 2.1, 3.7, 0), V3(side * 2.5, 5.1, 0.1)
			b:tube(Mesh.curve({ root, a, c, V3(side * 2, 6.2, 0.1) }, 6), 0.2, 7, bone)
			b:tube({ a, V3(side * 3.1, 4.4, -0.1) }, 0.15, 6, bone)
			b:tube({ c, V3(side * 3.2, 5.9, 0) }, 0.13, 6, bone)
			b:blob(V3(0.5, 0.5, 0.5), 2, CF(side * 3.1, 4.45, -0.1), CORAL)
		end
	elseif id == "Halo" then
		b:tube(Mesh.ring(CF(0.4, 5.6, 0) * ANG(math.pi / 2 + 0.16, 0, 0), 3, 3, 28, 1), 0.17, 8, RGB(255, 226, 130))
		options.material = Enum.Material.Neon
	elseif id == "Crown" then
		b:lathe({ V2(1.24, 0), V2(1.36, 0.1), V2(1.42, 0.8), V2(1.3, 0.82) }, 20, CF(0.1, 2.5, 0), BUTTER)
		for i = 0, 6 do
			local a = i / 7 * math.pi * 2
			b:blob(
				V3(0.5, 1.1, 0.3),
				2,
				CF(0.1 + cos(a) * 1.4, 3.5, sin(a) * 1.4) * ANG(0, -a + math.pi / 2, 0),
				BUTTER
			)
			b:blob(V3(0.34, 0.34, 0.34), 2, CF(0.1 + cos(a) * 1.44, 4.12, sin(a) * 1.44), CORAL)
		end
	elseif id == "Lantern" then
		b:tube(Mesh.curve({ V3(0.2, 4.4, 0), V3(0.8, 6, -0.6), V3(1.4, 5.9, -2), V3(1.4, 5, -2.5) }, 6), 0.1, 6, BRASS)
		b:lathe(
			{ V2(0.2, 0.7), V2(0.62, 0.4), V2(0.62, -0.5), V2(0.3, -0.72) },
			12,
			CF(1.4, 4.3, -2.5),
			RGB(150, 255, 206)
		)
		options.material = Enum.Material.Neon
	else
		return nil
	end
	local p = b:build(options)
	if p then
		p.CanCollide, p.CanQuery, p.CanTouch, p.Anchored, p.CastShadow = false, false, false, true, false
		hats[id] = p
	end
	return p
end

-- A still figure of him for the menu.
function Collector.figure(suit: string, hat: string?, fright: number?): Model
	local parts = sculpt(suit)
	local f = fright or 0
	local model = Instance.new("Model")
	local function put(t: MeshPart?, cf: CFrame)
		if t then
			local p = t:Clone()
			p.CFrame = cf * CF(t:GetAttribute("Offset") :: Vector3)
			p.Parent = model
		end
	end
	local hip = CF(0, 4.05, 0)
	put(parts.Skirt, hip)
	local torso = hip * CF(0, 0.2, 0) * ANG(-0.1 + f * 0.26, 0, f * 0.05)
	put(parts.Torso, torso)
	local head = torso * CF(0, 3.42, -0.1) * ANG(-0.04 - f * 0.12, -0.12, 0.1 + f * 0.1)
	put(parts.Head, head)
	if hat and hat ~= "" then
		put(hatOf(hat), head)
	end
	local armL = torso * CF(-1.45, 2.75, 0) * ANG(1.05 + f * 1.35, 0, -0.2 - f * 0.55)
	put(parts.Arm, armL)
	local hang = CF((armL * CF(0, -3.45, -0.25)).Position)
	put(parts.Lantern, hang)
	put(parts.Glass, hang)
	local armR = torso * CF(1.45, 2.75, 0) * ANG(0.32 + f * 2.3, 0, 0.16 + f * 0.6)
	put(parts.Arm, armR)
	put(parts.Mallet, armR * CF(0, -3.3, -0.2) * ANG(1.15, 0, 0))
	put(parts.Boot, CF(-0.62 - f * 0.5, 0, 0) * ANG(f * 0.3, 0.12, f * -0.4))
	put(parts.Boot, CF(0.62 + f * 0.5, f * 0.5, 0) * ANG(f * -0.4, -0.12, f * 0.4))
	return model
end

export type Rig = {
	id: string,
	act: string,
	actAt: number,
	sniff: number,
	at: CFrame,
	speed: number,
	target: Vector3,
	head: MeshPart?,
	scale: number,
	thinUntil: number, -- half see-through until this os.clock()
}
Collector.rigs = {} :: { [string]: Rig }
-- set by the game client
Collector.onStep = nil :: ((at: Vector3) -> ())?
Collector.onSniff = nil :: ((at: Vector3, target: Vector3) -> ())?

local function info(id: string): Instance?
	local f = ReplicatedStorage:FindFirstChild("ActorInfo")
	return if f then f:FindFirstChild(id) else nil
end

local folder = Instance.new("Folder")
folder.Name = "Collectors"
folder.Parent = workspace
Collector.folder = folder

-- Puts a Collector on whatever `where` reports (feet position, facing), until the returned function is called.
function Collector.add(id: string, suit: string, scale: number, model: Model?, where: () -> CFrame?): () -> ()
	local parts = sculpt(suit)
	local s = SUITS[suit] or SUITS.Collector
	local bits: { [string]: MeshPart } = {}
	local offsets: { [string]: CFrame } = {}
	local moveParts: { BasePart } = {}
	local moveCfs: { CFrame } = {}
	local gone = false
	local function bit(name: string, key: string): MeshPart?
		local t = parts[name]
		if not t then
			return nil
		end
		local p = t:Clone()
		p.Size = t.Size * scale
		p.Parent = folder
		bits[key] = p
		offsets[key] = CF(((p:GetAttribute("Offset") :: Vector3?) or Vector3.zero) * scale)
		return p
	end
	for _, name in { "Skirt", "Torso", "Neck", "Head", "Lantern", "Glass", "Mallet" } do
		bit(name, name)
	end
	bit("Arm", "ArmL")
	bit("Arm", "ArmR")
	bit("Boot", "BootL")
	bit("Boot", "BootR")
	local function put(key: string, cf: CFrame)
		local p = bits[key]
		if p then
			local n = #moveParts + 1
			moveParts[n] = p
			moveCfs[n] = cf * (offsets[key] or CFrame.identity)
		end
	end
	local first = info(id)
	local worn = first and first:GetAttribute("Hat")
	if type(worn) == "string" and worn ~= "" then
		local t = hatOf(worn)
		if t then
			local p = t:Clone()
			p.Size = t.Size * scale
			p.Parent = folder
			bits.Hat = p
			offsets.Hat = CF(((p:GetAttribute("Offset") :: Vector3?) or Vector3.zero) * scale)
		end
	end
	local ghosted, thin = 0, 0
	local glass = bits.Glass
	local lamp = Instance.new("PointLight")
	lamp.Color = s.light
	lamp.Range = 18
	lamp.Brightness = 1.05
	lamp.Shadows = false
	lamp.Parent = glass
	-- the sweeping beam: a real spotlight and a soft visible cone of dust
	local eyePart = Instance.new("Part")
	eyePart.Size = V3(0.2, 0.2, 0.2)
	eyePart.Transparency = 1
	eyePart.Anchored, eyePart.CanCollide, eyePart.CanQuery, eyePart.CanTouch = true, false, false, false
	eyePart.Parent = folder
	local spot = Instance.new("SpotLight")
	spot.Color = s.light
	spot.Range = 52
	spot.Angle = 52
	spot.Brightness = 1.5
	spot.Shadows = true
	spot.Face = Enum.NormalId.Front
	spot.Parent = eyePart
	local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
	a0.Parent, a1.Parent = eyePart, eyePart
	a1.Position = V3(0, 0, -26 * scale)
	local beam = Instance.new("Beam")
	beam.Attachment0, beam.Attachment1 = a0, a1
	beam.Width0, beam.Width1 = 0.6 * scale, 19 * scale
	beam.FaceCamera = true
	beam.LightEmission = 1
	beam.LightInfluence = 0
	beam.Segments = 1
	beam.Color = ColorSequence.new(s.light)
	beam.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.72),
		NumberSequenceKeypoint.new(0.35, 0.88),
		NumberSequenceKeypoint.new(1, 1),
	})
	beam.Parent = eyePart
	local dust = Instance.new("ParticleEmitter")
	dust.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	dust.Rate = 16
	dust.Lifetime = NumberRange.new(1.4, 2.6)
	dust.Speed = NumberRange.new(6, 12)
	dust.SpreadAngle = Vector2.new(20, 20)
	dust.EmissionDirection = Enum.NormalId.Front
	dust.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0),
		NumberSequenceKeypoint.new(0.3, 0.22),
		NumberSequenceKeypoint.new(1, 0),
	})
	dust.Drag = 1.4
	dust.Color = ColorSequence.new(s.light)
	dust.LightEmission = 0.8
	dust.Parent = eyePart

	local rig: Rig = {
		id = id,
		act = "",
		actAt = 0,
		sniff = 0,
		at = where() or CF(0, 0, 0),
		speed = 0,
		target = Vector3.zero,
		head = bits.Head,
		scale = scale,
		thinUntil = 0,
	}
	Collector.rigs[id] = rig
	local phase, lean, reach, swayV, sway, tilt, sniffClock = 0, 0, 0, 0, 0, 0, 0
	local appear = 0
	local headYaw = 0
	local cachedMeta: Instance? = first
	local beamOn = true

	local stop = Alive.add(Vector3.zero, 1e9, function(t, dt)
		local goal = where()
		if not goal then
			return
		end
		table.clear(moveParts)
		table.clear(moveCfs)
		local before = rig.at.Position
		rig.at = if (goal.Position - before).Magnitude > 16 then goal else rig.at:Lerp(goal, 1 - math.exp(-dt * 10))
		local moved = rig.at.Position - before
		local v = math.sqrt(moved.X * moved.X + moved.Z * moved.Z) / math.max(dt, 1 / 240)
		rig.speed += (math.min(v, 30) - rig.speed) * math.min(1, dt * 8)
		local walk = math.clamp(rig.speed / 9, 0, 1)
		appear = math.min(1, appear + dt * 2.5)

		local was = math.floor(phase / math.pi)
		phase += dt * (2.4 + rig.speed * 0.36) * walk
		if math.floor(phase / math.pi) ~= was and walk > 0.3 then
			swayV += 2.2
			if Collector.onStep then
				Collector.onStep(rig.at.Position)
			end
		end

		local stunned = false
		if not (cachedMeta and cachedMeta.Parent) then
			cachedMeta = info(id)
		end
		local meta = cachedMeta
		local now = workspace:GetServerTimeNow()
		if meta then
			local stunUntil = meta:GetAttribute("StunUntil")
			stunned = type(stunUntil) == "number" and stunUntil > now
		end
		local sniffing, target = false, rig.at.Position
		if model then
			local till, from, spotAt =
				model:GetAttribute("SniffUntil"), model:GetAttribute("SniffFrom"), model:GetAttribute("SniffAt")
			if type(till) == "number" and type(from) == "number" and typeof(spotAt) == "Vector3" then
				sniffing = now < till - 0.7 and now > from + 0.15
				target = spotAt
			end
		end
		rig.sniff = if sniffing then 1 else 0
		rig.target = target
		lean += ((if sniffing then 1 else 0) - lean) * (1 - math.exp(-dt * (if sniffing then 2.6 else 4.5)))
		local gap = (V3(target.X, 0, target.Z) - V3(rig.at.X, 0, rig.at.Z)).Magnitude
		reach += ((if sniffing then math.clamp(gap - 2.4, 0, 4) else 0) - reach) * math.min(1, dt * 3)
		if sniffing then
			sniffClock -= dt
			if sniffClock <= 0 then
				sniffClock = 0.55 + math.random() * 0.5
				tilt = (math.random() - 0.5) * 0.9
				if Collector.onSniff then
					Collector.onSniff(rig.at.Position, target)
				end
			end
		else
			sniffClock = 0.7
			tilt += (sin(t * 0.7) * 0.12 - tilt) * math.min(1, dt * 3)
		end

		swayV += (-sway * 60 - swayV * 4) * dt
		sway += swayV * dt

		-- bonk: wind up, slam, wobble back
		local swing = 0
		if rig.act == "swing" then
			local k = os.clock() - rig.actAt
			if k < 0.1 then
				swing = -k / 0.1 * 0.7
			elseif k < 0.2 then
				swing = -0.7 + (k - 0.1) / 0.1 * 2.5
			elseif k < 0.75 then
				swing = 1.8 * (1 - (k - 0.2) / 0.55) ^ 2
			else
				rig.act = ""
			end
		end
		-- boo: both boots off the floor, arms up, hat in the air, and it lands back on his head crooked
		local fright, hop, hatUp, hatSpin = 0, 0, 0, 0
		if rig.act == "scare" then
			local k = os.clock() - rig.actAt
			if k < 0.55 then
				hop = sin(k / 0.55 * math.pi) * 2.7
			elseif k < 0.8 then
				hop = sin((k - 0.55) / 0.25 * math.pi) * 0.5
			end
			fright = if k < 0.08 then k / 0.08 elseif k < 1.1 then 1 else math.max(0, 1 - (k - 1.1) / 0.5)
			if k < 1.2 then
				hatUp = math.max(0, 17 * k - 14.2 * k * k)
				hatSpin = k / 1.2 * math.pi * 4
			end
			if k > 1.6 then
				rig.act = ""
			end
		end
		local bob = math.abs(sin(phase)) * 0.34 * walk + sin(t * 1.6) * 0.06
		local dizzy = if stunned then 1 else 0
		local feet = rig.at * CF(0, ((appear - 1) * 3 + hop) * scale, 0)
		local hip = feet
			* CF(
				(sin(phase) * 0.16 * walk + sin(t * 9) * 0.1 * dizzy) * scale,
				(4.05 + bob - lean * 1.0) * scale,
				lean * -0.3 * scale
			)
		put(
			"Skirt",
			hip * ANG(-0.05 * walk + lean * 0.08, sin(phase) * 0.08 * walk, sin(phase) * 0.06 * walk + sway * 0.05)
		)
		local torso = hip
			* CF(0, 0.2 * scale, 0)
			* ANG(
				-0.12 * walk - lean * 1.12 - math.max(0, swing) * 0.3 + math.min(0, swing) * -0.2 + fright * 0.22,
				-swing * 0.28,
				-sin(phase) * 0.05 * walk + sin(t * 7) * 0.14 * dizzy
			)
		put("Torso", torso)
		headYaw += ((if walk < 0.3 and not sniffing then sin(t * 0.9) * 0.55 else 0) - headYaw) * math.min(1, dt * 4)
		local nose = if sniffing then math.max(0, sin(t * 22)) * 0.12 * lean else 0
		local head = torso
			* CF(0, (3.42 + math.min(reach, 2) * 0.35) * scale, (-0.1 - reach * 0.35) * scale)
			* ANG(
				lean * 0.62 + nose - 0.05 * walk,
				headYaw + sin(t * 6) * 0.6 * dizzy,
				tilt * (0.4 + lean * 0.6) + sin(t * 8) * 0.25 * dizzy
			)
		put("Head", head)
		-- the neck is a stretchy sock between collar and chin
		local neck = bits.Neck
		if neck then
			local from, to = (torso * CF(0, 2.9 * scale, 0)).Position, (head * CF(0, 0.5 * scale, 0.1 * scale)).Position
			local long = (to - from).Magnitude
			neck.Size = V3(1.5 * scale, long, 1.5 * scale)
			local n = #moveParts + 1
			moveParts[n] = neck
			moveCfs[n] = CFrame.lookAt((from + to) / 2, to, torso.LookVector) * ANG(-math.pi / 2, 0, 0)
		end
		put("Hat", head * CF(0, (hatUp - hop * 0.6 * math.min(1, hatUp)) * scale, 0) * ANG(hatSpin * 0.5, hatSpin, 0))
		-- left arm holds the lantern out; it lags behind him and swings
		local armL = torso
			* CF(-1.45 * scale, 2.75 * scale, 0)
			* ANG(
				0.95 - lean * 0.75 + sin(phase) * 0.1 * walk + fright * (1.5 + sin(t * 34) * 0.16),
				0,
				-0.16 - lean * 0.85 - fright * 0.5
			)
		put("ArmL", armL)
		local grip = armL * CF(0, -3.45 * scale, -0.25 * scale)
		local hang = CF(grip.Position)
			* CFrame.lookAt(Vector3.zero, rig.at.LookVector).Rotation
			* ANG(sway * 0.35 + sin(t * 2.1) * 0.06, 0, sway * 0.3 + sin(t * 1.7) * 0.08)
		put("Lantern", hang)
		put("Glass", hang)
		local armR = torso
			* CF(1.45 * scale, 2.75 * scale, 0)
			* ANG(
				if swing ~= 0
					then 0.7 - swing * -0.9 + (if swing < 0 then 2 * -swing else 0)
					else 0.16 + lean * 0.75 - sin(phase) * 0.3 * walk + fright * (2.3 + sin(t * 31) * 0.16),
				0,
				0.14 + fright * 0.5
			)
		put("ArmR", armR)
		put(
			"Mallet",
			armR * CF(0, -3.3 * scale, -0.2 * scale) * ANG(0.85 - lean * 0.7 + math.max(0, swing) * 0.4, 0, 0)
		)
		for i, key in { "BootL", "BootR" } do
			local side = if i == 1 then -1 else 1
			local p = phase + (if i == 1 then 0 else math.pi)
			put(
				key,
				feet
					* CF(side * 0.62 * scale, math.max(0, cos(p)) * 0.7 * walk * scale, sin(p) * -1.15 * walk * scale)
					* ANG(-math.max(0, cos(p)) * 0.3 * walk, side * -0.12, 0)
			)
		end
		local aim = if sniffing
			then CFrame.lookAt(hang.Position, target + V3(0, 1, 0))
			else CFrame.lookAt(hang.Position, hang.Position + (feet * ANG(-0.12, headYaw * 0.8, 0)).LookVector)
		local en = #moveParts + 1
		moveParts[en] = eyePart
		moveCfs[en] = aim * CF(0, -1.6 * scale, 0)
		workspace:BulkMoveTo(moveParts, moveCfs, Enum.BulkMoveMode.FireCFrameChanged)
		local wantBeam = not stunned
		if wantBeam ~= beamOn then
			beamOn = wantBeam
			beam.Enabled = wantBeam
		end
		-- never fill the lens: he thins out when he brushes past the camera
		local eye = workspace.CurrentCamera.CFrame.Position
		local near = (V3(eye.X, 0, eye.Z) - V3(rig.at.X, 0, rig.at.Z)).Magnitude
		local ghost = if eye.Y < rig.at.Y + 11 * scale then math.clamp((7 - near) / 1.2, 0, 1) * 0.9 else 0
		local half = if os.clock() < rig.thinUntil then 0.55 else 0
		thin = if math.abs(half - thin) < 0.02 then half else thin + (half - thin) * math.min(1, dt * 9)
		ghost = math.max(ghost, thin)
		if ghost ~= ghosted then
			ghosted = ghost
			for _, p in bits do
				p.LocalTransparencyModifier = ghost
			end
		end
		lamp.Brightness = 1.05 - lean * 0.55 + sin(t * 11) * 0.05 + sin(t * 5.3) * 0.06
		Critters.hunters[id] = CFrame.lookAt(rig.at.Position, rig.at.Position + rig.at.LookVector)
	end)

	return function()
		if gone then
			return
		end
		gone = true
		stop()
		Collector.rigs[id] = nil
		Critters.hunters[id] = nil
		for _, p in bits do
			p:Destroy()
		end
		eyePart:Destroy()
	end
end

-- Plays the bonk on whichever Collector stands nearest to `at`.
function Collector.swing(at: Vector3)
	local best, who = 26, nil :: Rig?
	for _, r in Collector.rigs do
		local d = (r.at.Position - at).Magnitude
		if d < best then
			best, who = d, r
		end
	end
	if who then
		who.act = "swing"
		who.actAt = os.clock()
	end
end

-- Boo! He leaves the floor and his hat leaves his head.
function Collector.scare(at: Vector3)
	local away, who = Collector.nearest(at)
	if who and away < 26 then
		who.act = "scare"
		who.actAt = os.clock()
	end
end

-- Nearest Collector: distance and rig.
-- Your own back must not hide the toys you are hunting. Call a few times a second while you wear the coat.
function Collector.peek(id: string, eye: Vector3)
	local rig = Collector.rigs[id]
	if rig then
		local k = rig.scale
		if Critters.behind(eye, rig.at * CF(0, 5.2 * k, 0), V3(2.5, 5.2, 2.2) * k, 46) then
			-- it lingers a moment, so he does not flicker while you turn
			rig.thinUntil = os.clock() + 0.7
		end
	end
end

function Collector.nearest(p: Vector3): (number, Rig?)
	local best, who = math.huge, nil :: Rig?
	for _, r in Collector.rigs do
		local d = (r.at.Position - p).Magnitude
		if d < best then
			best, who = d, r
		end
	end
	return best, who
end

function Collector.start()
	Collector.onStep = function(at: Vector3)
		Sound.boot(at + V3(0, 1, 0))
		local camera = workspace.CurrentCamera
		local d = (camera.CFrame.Position - at).Magnitude
		if d < 34 then
			Motion.shake((1 - d / 34) * 0.35)
		end
	end
	Collector.onSniff = function(at: Vector3)
		Sfx.play("sniff", { at = at + V3(0, 6, 0), range = 70 })
	end
	Dress.on("PP_Hunter", function(inst, keep)
		local model = inst :: Model
		Dress.hide(model)
		local id = tostring(model:GetAttribute("ActorId"))
		local meta = info(id)
		local suit = if meta and meta:GetAttribute("HunterType") == "Warden" then "Warden" else "Collector"
		keep(Collector.add(id, suit, 1, model, function()
			return if model.Parent then model:GetPivot() else nil
		end))
	end)
	-- people who take the role wear the same suit, a little smaller
	task.spawn(function()
		local worn: { [Player]: { off: () -> (), char: Model } } = {}
		while true do
			task.wait(0.25)
			for pl, w in worn do
				local meta = info("P" .. pl.UserId)
				if pl.Parent == nil or pl.Character ~= w.char or not meta or meta:GetAttribute("Role") ~= "hunter" then
					w.off()
					worn[pl] = nil
				end
			end
			for _, pl in Players:GetPlayers() do
				local meta = info("P" .. pl.UserId)
				local char = pl.Character
				if not worn[pl] and char and meta and meta:GetAttribute("Role") == "hunter" then
					local root = char:FindFirstChild("HumanoidRootPart")
					if root and root:IsA("BasePart") then
						local suit = if meta:GetAttribute("HunterType") == "Warden" then "Warden" else "Collector"
						local shades: { [BasePart]: number } = {}
						local function hide(d: Instance)
							if d:IsA("BasePart") and shades[d] == nil then
								-- the server notes a part's real look in OrigT while a disguise covers it
								local real = d:GetAttribute("OrigT")
								shades[d] = if type(real) == "number" then real else d.Transparency
								d.Transparency = 1
							elseif d:IsA("Decal") then
								d.Transparency = 1
							end
						end
						for _, d in char:GetDescendants() do
							hide(d)
						end
						local link = char.DescendantAdded:Connect(hide)
						local off = Collector.add("P" .. pl.UserId, suit, 0.78, nil, function()
							return if root.Parent then root.CFrame * CF(0, -3, 0) else nil
						end)
						worn[pl] = {
							char = char,
							off = function()
								off()
								link:Disconnect()
								for p, tr in shades do
									-- already a toy again: the disguise keeps the avatar hidden
									if p.Parent and p:GetAttribute("OrigT") == nil then
										p.Transparency = tr
									end
								end
								local face = char:FindFirstChild("face", true)
								if face and face:IsA("Decal") and face:GetAttribute("OrigT") == nil then
									face.Transparency = 0
								end
							end,
						}
					end
				end
			end
		end
	end)
end

return Collector
