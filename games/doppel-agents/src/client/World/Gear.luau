--!strict
-- The things you touch: writing desks, the vault, the case, the red carpet and the ceiling eyes.
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Kit = script.Parent.Parent.Kit
local Dress = require(Kit.Dress)
local Mesh = require(Kit.Mesh)
local P = require(script.Parent.Parent.Palette)
local Paints = require(script.Parent.Paints)
local Props = require(script.Parent.Props)
local Shell = require(script.Parent.Shell)

local Gear = {}

local C = Color3.fromRGB
local V2, V3, CF, Ang = Vector2.new, Vector3.new, CFrame.new, CFrame.Angles
local pi, sin, cos = math.pi, math.sin, math.cos
local STEEL, DARK = C(74, 82, 100), C(34, 34, 48)
local root, deco = Shell.root, Shell.deco
local M: { [string]: MeshPart } = {}

local function lathe(b: any, pts: { { number } }, sides: number, cf: CFrame, color: any)
	local prof = {}
	for i, p in pts do
		prof[i] = V2(p[1], p[2])
	end
	b:lathe(prof, sides, cf, color)
end

local function finish(b: any, name: string, smooth: number?): MeshPart?
	b:shade({ low = 0.72, high = 1.1, under = 0.4, grain = 0.03, tint = C(90, 56, 100) })
	return b:build({ smooth = smooth or 35, name = name })
end

local J: { [string]: () -> MeshPart? } = {}

-- A lady's bureau: turned legs, open flap, pigeonholes full of other people's letters.
function J.bureau()
	local b = Mesh.new()
	local wood, light = C(122, 64, 38), C(150, 84, 48)
	for x = -1, 1, 2 do
		for z = -1, 1, 2 do
			lathe(b, {
				{ 0, 0 },
				{ 0.1, 0 },
				{ 0.14, 0.2 },
				{ 0.08, 0.35 },
				{ 0.17, 1.1 },
				{ 0.2, 1.4 },
				{ 0, 1.4 },
			}, 9, CF(x * 1.5, 0, z * 0.8), { P.brass, P.brass, P.brass, wood, wood, wood, wood })
		end
	end
	b:box(V3(3.5, 1.05, 2.1), 0.07, CF(0, 1.85, 0), wood)
	for s = -1, 1, 2 do
		b:box(V3(1.52, 0.72, 0.1), 0.05, CF(s * 0.82, 1.86, -1.07), light)
		b:tube(
			{ V3(s * 0.82 - 0.28, 1.88, -1.12), V3(s * 0.82, 1.78, -1.24), V3(s * 0.82 + 0.28, 1.88, -1.12) },
			0.05,
			6,
			P.brass
		)
	end
	b:box(V3(3.7, 0.14, 2.35), 0.06, CF(0, 2.44, -0.05), light)
	b:box(V3(2.9, 0.04, 1.2), 0.01, CF(0, 2.53, -0.45), P.deepTeal)
	-- Pigeonholes.
	b:box(V3(3.4, 0.1, 0.9), 0.03, CF(0, 3.66, 0.6), light)
	b:box(V3(3.3, 1.15, 0.1), 0.02, CF(0, 3.05, 1), C(66, 32, 26))
	for i = -2, 2 do
		b:box(V3(0.09, 1.15, 0.85), 0.02, CF(i * 0.81, 3.05, 0.6), wood)
	end
	b:box(V3(3.3, 0.07, 0.8), 0.02, CF(0, 3.08, 0.6), wood)
	local paper = { P.ivory, P.manila, P.ivory, P.red, P.ivory, P.teal, P.manila, P.ivory }
	for i = 1, 8 do
		local x = ((i - 1) % 4 - 1.5) * 0.81
		local y = if i > 4 then 3.32 else 2.78
		b:box(V3(0.5, 0.36, 0.5), 0.01, CF(x, y, 0.42) * Ang(0, 0, (i % 3 - 1) * 0.16), paper[i])
	end
	-- Banker's lamp; the bulb itself is the server's.
	lathe(
		b,
		{ { 0, 0 }, { 0.32, 0 }, { 0.26, 0.09 }, { 0.05, 0.15 }, { 0.05, 0.36 }, { 0, 0.36 } },
		12,
		CF(1.05, 3.7, 0.35),
		P.brass
	)
	b:tube(
		Mesh.curve({ V3(1.05, 4, 0.35), V3(1.05, 4.5, 0.4), V3(1.05, 4.62, -0.05), V3(1.05, 4.36, -0.3) }, 4),
		0.05,
		6,
		P.brass
	)
	lathe(b, {
		{ 0, 0.5 },
		{ 0.14, 0.48 },
		{ 0.62, 0.02 },
		{ 0.58, 0 },
		{ 0.12, 0.42 },
		{ 0, 0.42 },
	}, 14, CF(1.05, 3.94, -0.3), { P.teal, P.teal, P.teal, P.ivory, P.ivory, P.ivory })
	-- Inkwell and quill.
	lathe(b, { { 0, 0 }, { 0.16, 0 }, { 0.12, 0.18 }, { 0, 0.18 } }, 8, CF(-1.25, 2.52, -0.7), P.ink)
	b:tube({ V3(-1.25, 2.65, -0.7), V3(-1.1, 3.15, -0.6), V3(-0.8, 3.55, -0.5) }, function(t: number)
		return 0.02 + sin(t * pi) * 0.07
	end, 5, P.ivory)
	return finish(b, "bureau", 32)
end

-- The folder you came for. It lies on the flap until somebody takes it.
function J.dossier()
	local b = Mesh.new()
	b:box(V3(1.25, 0.05, 0.9), 0.015, CF(0, 0.03, 0), P.manila)
	b:box(V3(1.12, 0.05, 0.8), 0.01, CF(0.05, 0.07, 0.01) * Ang(0, 0.05, 0), P.ivory)
	b:box(V3(1.25, 0.04, 0.9), 0.015, CF(0, 0.115, 0) * Ang(0, 0.02, 0), P.manila)
	b:box(V3(0.4, 0.04, 0.14), 0.01, CF(-0.35, 0.11, 0.5), P.manila)
	b:box(V3(0.14, 0.03, 0.92), 0.01, CF(0.3, 0.15, 0) * Ang(0, 0.02, 0), P.red)
	lathe(b, { { 0, 0 }, { 0.14, 0 }, { 0.12, 0.05 }, { 0, 0.05 } }, 10, CF(0.3, 0.16, 0), P.burgundy)
	return finish(b, "dossier", 30)
end

local function star(b: any, at: CFrame, n: number, r: number, color: Color3)
	for i = 1, n do
		local a = i / n * 2 * pi
		lathe(
			b,
			{ { 0, 0 }, { 0.17, 0 }, { 0.13, 0.12 }, { 0, 0.14 } },
			8,
			at * CF(cos(a) * r, sin(a) * r, 0) * Ang(-pi / 2, 0, 0),
			color
		)
	end
end

-- Origin at the floor, front to -z. A real hole, so the case can be seen once the door swings.
function J.vault()
	local b = Mesh.new()
	b:box(V3(7.6, 1.2, 2.2), 0.16, CF(0, 0.6, 1), P.brass)
	b:box(V3(7.6, 1.1, 2.2), 0.16, CF(0, 6.85, 1), P.brass)
	for s = -1, 1, 2 do
		b:box(V3(1.75, 6, 2), 0.1, CF(s * 2.75, 3.3, 1), DARK)
		b:box(V3(0.34, 5.1, 0.3), 0.08, CF(s * 3.4, 3.72, -0.05), P.brass)
	end
	b:box(V3(4, 0.5, 2), 0.05, CF(0, 1.35, 1), DARK)
	b:box(V3(4, 0.6, 2), 0.05, CF(0, 6, 1), DARK)
	b:box(V3(4, 5, 0.2), 0.02, CF(0, 3.5, 1.9), P.burgundy)
	b:box(V3(2.3, 0.7, 1), 0.12, CF(0, 1.95, 1), P.wine)
	-- Jaw ring.
	local ring = CF(0, 3.6, 0.1) * Ang(-pi / 2, 0, 0)
	lathe(b, {
		{ 2.02, -0.6 },
		{ 2.02, 0.16 },
		{ 2.16, 0.24 },
		{ 2.5, 0.2 },
		{ 2.62, 0.04 },
		{ 2.62, -0.2 },
	}, 40, ring, { DARK, P.brass, P.brass, P.brass, P.darkBrass, P.darkBrass })
	star(b, CF(0, 3.6, -0.08), 16, 2.36, STEEL)
	return finish(b, "vault", 30)
end

-- Origin on the hinge side at the door's middle; the face looks to -z.
function J.door()
	local b = Mesh.new()
	local at = CF(2.2, 0, 0)
	lathe(
		b,
		{
			{ 0, -0.3 },
			{ 1.8, -0.3 },
			{ 2, 0.02 },
			{ 2.2, 0.05 },
			{ 2.24, 0.34 },
			{ 2.1, 0.44 },
			{ 1.62, 0.44 },
			{ 1.56, 0.34 },
			{ 1.02, 0.34 },
			{ 0.96, 0.46 },
			{ 0, 0.5 },
		},
		40,
		at * Ang(-pi / 2, 0, 0),
		{
			DARK,
			DARK,
			STEEL,
			STEEL,
			STEEL,
			C(110, 118, 136),
			C(110, 118, 136),
			DARK,
			DARK,
			P.brass,
			P.brass,
		}
	)
	star(b, at * CF(0, 0, -0.4), 12, 1.86, P.brass)
	for i = 1, 8 do
		local a = i / 8 * 2 * pi
		b:tube(
			{ V3(2.2 + cos(a) * 1.02, sin(a) * 1.02, -0.36), V3(2.2 + cos(a) * 1.6, sin(a) * 1.6, -0.36) },
			0.09,
			6,
			P.brass
		)
	end
	for s = -1, 1, 2 do
		b:tube({ V3(-0.12, s * 1.1 - 0.4, 0), V3(-0.12, s * 1.1 + 0.4, 0) }, 0.2, 9, P.brass)
		b:box(V3(0.9, 0.34, 0.24), 0.05, CF(0.3, s * 1.1, -0.14), P.brass)
	end
	return finish(b, "vaultdoor", 30)
end

function J.wheel()
	local b = Mesh.new()
	local rim = {}
	for i = 0, 24 do
		local a = i / 24 * 2 * pi
		rim[i + 1] = V3(cos(a) * 0.88, sin(a) * 0.88, -0.55)
	end
	b:tube(rim, 0.1, 8, P.ochre)
	for i = 1, 5 do
		local a = i / 5 * 2 * pi
		b:tube({ V3(0, 0, -0.42), V3(cos(a) * 1.14, sin(a) * 1.14, -0.56) }, 0.075, 7, P.ochre)
		b:blob(V3(0.15, 0.15, 0.15), 1, CF(cos(a) * 1.18, sin(a) * 1.18, -0.56), P.burgundy)
	end
	lathe(b, { { 0, 0 }, { 0.32, 0 }, { 0.26, 0.4 }, { 0, 0.46 } }, 14, CF(0, 0, -0.2) * Ang(-pi / 2, 0, 0), P.brass)
	return finish(b, "wheel", 45)
end

function J.case()
	local b = Mesh.new()
	b:box(V3(1.9, 1.2, 0.56), 0.14, CF(0, 0, 0), P.burgundy)
	b:box(V3(1.94, 0.07, 0.6), 0.02, CF(0, 0.18, 0), P.brass)
	for x = -1, 1, 2 do
		b:box(V3(0.24, 0.26, 0.08), 0.03, CF(x * 0.55, 0.17, -0.3), P.ochre)
		for y = -1, 1, 2 do
			b:box(V3(0.3, 0.3, 0.6), 0.1, CF(x * 0.83, y * 0.48, 0), P.brass)
		end
	end
	b:tube(
		Mesh.curve({ V3(-0.36, 0.56, 0), V3(-0.3, 0.86, 0), V3(0.3, 0.86, 0), V3(0.36, 0.56, 0) }, 4),
		0.07,
		7,
		P.ochre
	)
	return finish(b, "case", 40)
end

function J.eye()
	-- A brass ceiling eye. Origin at the pivot, lens to -z.
	local b = Mesh.new()
	lathe(
		b,
		{
			{ 0, -0.9 },
			{ 0.42, -0.8 },
			{ 0.56, -0.3 },
			{ 0.56, 0.5 },
			{ 0.72, 0.62 },
			{ 0.72, 0.86 },
			{ 0.5, 0.9 },
			{ 0.4, 0.7 },
			{ 0, 0.72 },
		},
		18,
		Ang(-pi / 2, 0, 0),
		{
			P.brass,
			P.brass,
			P.burgundy,
			P.burgundy,
			P.brass,
			P.brass,
			P.brass,
			P.ink,
			P.ink,
		}
	)
	b:box(V3(1.5, 0.08, 0.9), 0.03, CF(0, 0.66, -0.75) * Ang(0.16, 0, 0), P.brass)
	return finish(b, "eye", 40)
end

function J.stalk()
	local b = Mesh.new()
	b:tube({ V3(0, 0.4, 0), V3(0, 2, 0) }, 0.1, 8, P.brass)
	lathe(b, { { 0, 0 }, { 0.2, 0 }, { 0.6, 0.3 }, { 0.6, 0.4 }, { 0, 0.4 } }, 14, CF(0, 1.8, 0), P.brass)
	return finish(b, "stalk", 40)
end

function Gear.prepare()
	for name, part in Mesh.all(J) do
		M[name] = part
	end
end

local function put(name: string, cf: CFrame): MeshPart?
	local t = M[name]
	return if t then Mesh.place(t, cf, root) else nil
end

function Gear.case(cf: CFrame): MeshPart?
	return put("case", cf)
end

local function follow(p: MeshPart?, info: TweenInfo, to: CFrame)
	if p then
		TweenService:Create(p, info, { CFrame = to }):Play()
	end
end

function Gear.install()
	Dress.on("DA_Terminal", function(inst, keep)
		local base = inst :: BasePart
		Dress.hide(base)
		local cf = base.CFrame * CF(0, -base.Size.Y / 2, 0)
		local body = keep(put("bureau", cf)) :: MeshPart?
		if body then
			body.CastShadow = true
		end
		local home = cf * CF(-0.15, 2.56, -0.55) * Ang(0, 0.18, 0)
		local folder = keep(put("dossier", home)) :: MeshPart?
		local lamp = base.Parent
			and base.Parent:WaitForChild("TerminalLamp_" .. tostring(base:GetAttribute("Index")), 5)
		if not lamp or not folder then
			return
		end
		local bulb = lamp :: BasePart
		bulb.Size = V3(0.34, 0.34, 0.34)
		local function show()
			local ready = bulb:GetAttribute("Ready") ~= false
			folder.Transparency = if ready then 0 else 1
			if ready then
				folder.CFrame = home * CF(0, 1.2, 0)
				follow(folder, TweenInfo.new(0.5, Enum.EasingStyle.Bounce), home)
			end
		end
		keep(bulb:GetAttributeChangedSignal("Ready"):Connect(show))
		show()
	end)

	Dress.on("DA_Vault", function(inst, keep)
		local frame = inst :: BasePart
		Dress.hide(frame)
		local cf = frame.CFrame * CF(0, -3.3, -0.9)
		keep(put("vault", cf))
		local glow = keep(deco(V3(3, 0.1, 0.4), cf * CF(0, 5.6, 1.2), C(255, 206, 120), Enum.Material.Neon)) :: Part
		local light = Instance.new("PointLight")
		light.Color = C(255, 206, 130)
		light.Range = 9
		light.Brightness = 1.4
		light.Parent = glow
	end)

	Dress.on("DA_VaultDoor", function(inst, keep)
		local door = inst :: BasePart
		Dress.hide(door)
		local hinge = door.CFrame * CF(-2.2, 0.3, 0.05)
		local slab = keep(put("door", hinge)) :: MeshPart?
		local wheelAt = CF(2.2, 0, 0)
		local wheel = keep(put("wheel", hinge * wheelAt)) :: MeshPart?
		local angle, spin = 0, 0
		local goal = 0
		local running: RBXScriptConnection? = nil
		local function stop()
			if running then
				running:Disconnect()
				running = nil
			end
		end
		keep(stop)
		local function show()
			goal = if door:GetAttribute("Open") then 1 else 0
			if running then
				return
			end
			running = RunService.Heartbeat:Connect(function(dt)
				-- The wheel spins first, then the slab follows with some weight.
				spin += (goal - spin) * math.min(1, dt * 2.6)
				local want = if goal > 0 then math.clamp((spin - 0.55) / 0.4, 0, 1) else 0
				angle += (want - angle) * math.min(1, dt * 3.2)
				local at = hinge * Ang(0, angle * 1.95, 0)
				if slab then
					slab.CFrame = at
				end
				if wheel then
					wheel.CFrame = at * wheelAt * Ang(0, 0, spin * 9)
				end
				if math.abs(goal - spin) < 0.002 and math.abs(want - angle) < 0.002 then
					stop()
				end
			end)
		end
		keep(door:GetAttributeChangedSignal("Open"):Connect(show))
		show()
	end)

	-- Someone dropped it: the case floats and turns over an ochre paper disc so anyone can spot it.
	Dress.on("DA_Dropped", function(inst, keep)
		local plain = inst :: BasePart
		Dress.hide(plain)
		local at = plain.Position
		local case = keep(put("case", CF(at))) :: MeshPart?
		local disc =
			keep(deco(V3(0.06, 5, 5), CF(at - V3(0, 1.05, 0)) * Ang(0, 0, math.pi / 2), C(224, 160, 48))) :: Part
		disc.Shape = Enum.PartType.Cylinder
		local started = os.clock()
		keep(RunService.Heartbeat:Connect(function()
			local t = os.clock() - started
			if case then
				case.CFrame = CF(at + V3(0, 0.5 + math.sin(t * 2.4) * 0.25, 0)) * Ang(0, t * 1.6, 0.12)
			end
			local swell = 4.6 + math.sin(t * 4.8) * 0.5
			disc.Size = V3(0.06, swell, swell)
		end))
	end)

	Dress.on("DA_Package", function(inst, keep)
		local plain = inst :: BasePart
		Dress.hide(plain)
		local home = plain.CFrame * CF(0, 0.05, 1.2)
		local case = keep(put("case", home)) :: MeshPart?
		if not case then
			return
		end
		local function show()
			case.Transparency = if plain.Transparency > 0.9 then 1 else 0
		end
		keep(plain:GetPropertyChangedSignal("Transparency"):Connect(show))
		show()
	end)

	Dress.on("DA_Extract", function(inst, keep)
		local pad = inst :: BasePart
		local cf = CF(pad.Position - V3(0, 0.12, 0))
		local rug = keep(deco(V3(5.4, 0.1, 9), cf * CF(0, 0.06, 0), P.red)) :: Part
		Shell.picture(rug, Enum.NormalId.Top, Paints.rug("carpet", P.red, P.burgundy, P.ochre, 0.6))
		for s = -1, 1, 2 do
			for _, z in { -4, 0, 4 } do
				keep(Props.place("post", cf * CF(s * 3.1, 0, z) * Ang(0, pi / 2, 0)))
			end
			for _, z in { -2, 2 } do
				keep(Props.place("rope", cf * CF(s * 3.1, 0, z) * Ang(0, pi / 2, 0)))
			end
		end
		-- When the case is out, a searchlight comes down on the way out.
		local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
		a0.Position, a1.Position = V3(0, 13, 0), V3(0, 0, 0)
		a0.Parent, a1.Parent = rug, rug
		local beam = Instance.new("Beam")
		beam.Attachment0, beam.Attachment1 = a0, a1
		beam.Width0, beam.Width1 = 1.2, 7.5
		beam.FaceCamera = true
		beam.LightEmission = 0.9
		beam.LightInfluence = 0
		beam.Segments = 1
		beam.Color = ColorSequence.new(C(255, 226, 150))
		beam.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.35),
			NumberSequenceKeypoint.new(0.7, 0.72),
			NumberSequenceKeypoint.new(1, 0.9),
		})
		beam.Enabled = false
		beam.Parent = rug
		local lamp = Instance.new("PointLight")
		lamp.Color = C(255, 214, 140)
		lamp.Range = 16
		lamp.Brightness = 0
		lamp.Parent = rug
		local function show()
			local on = pad:GetAttribute("Active") == true
			beam.Enabled = on
			TweenService:Create(lamp, TweenInfo.new(0.5), { Brightness = if on then 1.6 else 0 }):Play()
		end
		keep(pad:GetAttributeChangedSignal("Active"):Connect(show))
		show()
	end)

	Dress.on("DA_Watcher", function(inst, keep)
		local head = inst :: BasePart
		Dress.hide(head)
		keep(put("stalk", CF(head.Position)))
		local eye = keep(put("eye", head.CFrame)) :: MeshPart?
		local iris = keep(deco(V3(0.5, 0.5, 0.12), head.CFrame * CF(0, 0, -0.78), P.red, Enum.Material.Neon)) :: Part
		iris.Shape = Enum.PartType.Ball
		iris.Size = V3(0.42, 0.42, 0.42)
		if eye then
			keep(head:GetPropertyChangedSignal("CFrame"):Connect(function()
				eye.CFrame = head.CFrame
				iris.CFrame = head.CFrame * CF(0, 0, -0.78)
			end))
		end
	end)
end

return Gear
