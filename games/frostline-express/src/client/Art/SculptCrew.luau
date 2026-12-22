--!strict
-- SculptCrew: the passengers. Every figure is built from these pieces, tinted by coat, skin and scarf.
-- Pieces are modelled around their joint, facing -Z: body at the hips, arms at the shoulder, legs at the hip.
local Mesh = require(script.Parent.Parent.Kit.Mesh)
local P = require(script.Parent.Palette)

local V = Vector3.new
local V2 = Vector2.new
local CF = CFrame.new
local ANG = CFrame.Angles
local rad = math.rad
local PLASTIC = Enum.Material.SmoothPlastic
local WHITE = Color3.new(1, 1, 1)
local function grey(k: number): Color3
	return Color3.new(k, k, k)
end

local function squash(b: any, k: number)
	for i, p in b.p do
		b.p[i] = V(p.X, p.Y, p.Z * k)
	end
end
local function finish(b: any, name: string, smooth: number?): MeshPart?
	return b:build({ material = PLASTIC, smooth = smooth or 50, name = name })
end

local jobs: { [string]: () -> MeshPart? } = {}

-- Long travelling coat. White, so the coat colour multiplies cleanly.
function jobs.crewCoat()
	local b = Mesh.new()
	b:lathe({
		V2(0.0, -0.62),
		V2(1.0, -0.62),
		V2(1.06, -0.52),
		V2(0.92, -0.1),
		V2(0.8, 0.32),
		V2(0.86, 0.7),
		V2(0.95, 1.12),
		V2(0.9, 1.42),
		V2(0.66, 1.64),
		V2(0.36, 1.74),
		V2(0, 1.76),
	}, 18, CF(), WHITE)
	squash(b, 0.76)
	-- lapels, pocket flaps, hem piping
	for _, s in { -1, 1 } do
		b:box(V(0.3, 0.8, 0.1), 0.04, CF(s * 0.24, 1.18, -0.66) * ANG(rad(-10), 0, s * rad(-24)), grey(0.8))
		b:box(V(0.42, 0.2, 0.1), 0.04, CF(s * 0.5, 0.02, -0.68) * ANG(rad(16), s * rad(-28), 0), grey(0.78))
	end
	b:box(V(0.06, 1.7, 0.08), 0.02, CF(0, 0.35, -0.69), grey(0.62))
	b:tube(
		Mesh.curve({
			V(-0.52, 1.6, 0.28),
			V(-0.48, 1.66, -0.24),
			V(0, 1.5, -0.52),
			V(0.48, 1.66, -0.24),
			V(0.52, 1.6, 0.28),
			V(0, 1.72, 0.42),
			V(-0.52, 1.6, 0.28),
		}, 4),
		0.13,
		7,
		grey(0.86)
	)
	b:shade({ low = 0.72, high = 1.05, under = 0.3 })
	return finish(b, "Coat")
end

-- Belt, buttons and a brass badge: these keep their own colours.
function jobs.crewTrim()
	local b = Mesh.new()
	b:lathe({ V2(0.83, 0.2), V2(0.87, 0.22), V2(0.87, 0.42), V2(0.83, 0.44) }, 18, CF(), Color3.fromRGB(58, 34, 26))
	squash(b, 0.77)
	b:box(V(0.36, 0.3, 0.1), 0.05, CF(0, 0.32, -0.68), P.Brass)
	for _, y in { 0.66, 0.94, -0.06, -0.32 } do
		for _, s in { -1, 1 } do
			b:blob(V(0.13, 0.13, 0.09), 1, CF(s * 0.17, y, -0.72 - (if y < 0 then 0.03 else 0)), P.BrassLight)
		end
	end
	return finish(b, "Trim")
end

local function headShape(b: any)
	b:blob(V(1.42, 1.5, 1.36), 3, CF(0, 0, 0), WHITE, function(d: Vector3): number
		return 1 + 0.05 * math.max(0, -d.Y) * math.max(0, -d.Z) - 0.05 * math.max(0, d.Y)
	end)
	for _, s in { -1, 1 } do
		b:blob(V(0.2, 0.34, 0.26), 1, CF(s * 0.72, -0.04, 0.05), grey(0.94))
	end
end
-- Heads: white skin (tinted per person) with painted-dark features that survive the tint.
function jobs.crewHead()
	local b = Mesh.new()
	headShape(b)
	b:blob(V(0.24, 0.24, 0.26), 2, CF(0, -0.08, -0.72), Color3.new(1, 0.86, 0.82)) -- nose
	for _, s in { -1, 1 } do
		b:blob(V(0.17, 0.26, 0.1), 2, CF(s * 0.27, 0.06, -0.655) * ANG(0, s * rad(-20), 0), Color3.fromRGB(26, 18, 22))
		b:blob(V(0.3, 0.2, 0.08), 2, CF(s * 0.42, -0.2, -0.57) * ANG(0, s * rad(-34), 0), Color3.new(1, 0.72, 0.68))
	end
	b:tube(
		Mesh.curve({ V(-0.16, -0.36, -0.62), V(0, -0.41, -0.655), V(0.16, -0.36, -0.62) }, 4),
		0.03,
		5,
		Color3.fromRGB(110, 44, 44)
	)
	return finish(b, "Head", 70)
end
function jobs.crewGlint()
	local b = Mesh.new()
	for _, s in { -1, 1 } do
		b:blob(V(0.055, 0.07, 0.04), 1, CF(s * 0.27 - 0.035, 0.12, -0.712), WHITE)
	end
	return finish(b, "Glint")
end

-- The clockmaker's round spectacles, and the card sharp's coin.
function jobs.crewGlasses()
	local b = Mesh.new()
	for _, s in { -1, 1 } do
		local ring = {}
		for i = 0, 14 do
			local a = i / 14 * 2 * math.pi
			table.insert(
				ring,
				V(s * 0.28 + math.cos(a) * 0.21, 0.05 + math.sin(a) * 0.21, -0.78 + math.abs(math.cos(a) * s) * 0.03)
			)
		end
		b:tube(ring, 0.035, 5, P.Brass)
		b:tube({ V(s * 0.48, 0.07, -0.76), V(s * 0.74, 0.06, -0.3), V(s * 0.76, 0, 0.06) }, 0.03, 5, P.Brass)
	end
	b:tube({ V(-0.08, 0.08, -0.8), V(0, 0.12, -0.83), V(0.08, 0.08, -0.8) }, 0.03, 5, P.Brass)
	return finish(b, "Glasses")
end
function jobs.crewCoin()
	local b = Mesh.new()
	b:lathe({ V2(0, -0.03), V2(0.16, -0.03), V2(0.16, 0.03), V2(0, 0.03) }, 14, CF(), P.BrassLight)
	return finish(b, "Coin")
end

-- Hair and whiskers, white so each person gets their own colour.
local function cap(b: any, low: number)
	b:blob(V(1.54, 1.56, 1.48), 3, CF(0, 0.05, 0.06), grey(1), function(d: Vector3): number
		local front = math.max(0, -d.Z)
		if d.Y < low + front * 0.75 then
			return 0.86
		end
		return 1 + 0.03 * math.sin(d.X * 14)
	end)
end
function jobs.hairShort()
	local b = Mesh.new()
	cap(b, -0.15)
	for _, s in { -1, 1 } do
		b:box(V(0.32, 0.08, 0.1), 0.03, CF(s * 0.28, 0.3, -0.665) * ANG(0, s * rad(-20), s * rad(8)), grey(0.9))
		b:blob(V(0.16, 0.44, 0.3), 1, CF(s * 0.7, -0.05, -0.12), grey(0.95))
	end
	return finish(b, "Hair", 60)
end
function jobs.hairBun()
	local b = Mesh.new()
	cap(b, -0.3)
	b:blob(V(0.62, 0.56, 0.5), 2, CF(0, 0.3, 0.86), grey(0.94))
	for _, s in { -1, 1 } do
		b:box(V(0.28, 0.06, 0.1), 0.02, CF(s * 0.28, 0.3, -0.665) * ANG(0, s * rad(-20), s * rad(-6)), grey(0.9))
		b:blob(V(0.22, 0.8, 0.4), 2, CF(s * 0.7, -0.1, 0.02), grey(0.95))
	end
	return finish(b, "Hair", 60)
end
function jobs.hairMoustache()
	local b = Mesh.new()
	cap(b, 0)
	for _, s in { -1, 1 } do
		b:tube(
			Mesh.curve(
				{ V(0, -0.24, -0.76), V(s * 0.24, -0.3, -0.73), V(s * 0.46, -0.24, -0.6), V(s * 0.58, -0.1, -0.52) },
				4
			),
			function(t: number): number
				return 0.11 * (1 - t * 0.8)
			end,
			6,
			grey(1)
		)
		b:box(V(0.34, 0.11, 0.1), 0.04, CF(s * 0.28, 0.31, -0.665) * ANG(0, s * rad(-20), s * rad(-10)), grey(0.9))
	end
	return finish(b, "Hair", 60)
end
function jobs.hairBeard()
	local b = Mesh.new()
	cap(b, 0)
	b:blob(V(1.36, 1.0, 1.1), 3, CF(0, -0.44, -0.18), grey(1), function(d: Vector3): number
		if d.Y > 0.3 then
			return 0.8
		end
		return 1 + 0.06 * math.sin(d.X * 11) + 0.1 * math.max(0, -d.Y)
	end)
	for _, s in { -1, 1 } do
		b:box(V(0.34, 0.12, 0.1), 0.04, CF(s * 0.28, 0.32, -0.665) * ANG(0, s * rad(-20), 0), grey(0.9))
	end
	return finish(b, "Hair", 60)
end

function jobs.crewArm()
	local b = Mesh.new()
	b:tube({ V(0, 0.06, 0), V(0.05, -0.4, 0), V(0.05, -0.86, -0.05), V(0.03, -1.16, -0.1) }, function(t: number): number
		return 0.27 - 0.04 * t
	end, 9, WHITE)
	b:lathe({ V2(0.2, -0.14), V2(0.32, -0.12), V2(0.32, 0.1), V2(0.2, 0.12) }, 10, CF(0.03, -1.1, -0.09), grey(0.74))
	b:blob(V(0.5, 0.52, 0.5), 2, CF(0.02, -1.4, -0.12), Color3.fromRGB(52, 38, 36))
	b:blob(V(0.2, 0.32, 0.2), 1, CF(-0.18, -1.32, -0.26), Color3.fromRGB(52, 38, 36))
	b:shade({ low = 0.8, high = 1.04 })
	return finish(b, "Arm")
end
function jobs.crewLeg()
	local b = Mesh.new()
	b:tube({ V(0, 0.1, 0), V(0, -0.5, 0), V(0, -1.1, 0.02) }, 0.31, 9, Color3.fromRGB(54, 48, 62))
	b:lathe(
		{ V2(0.3, -0.2), V2(0.37, -0.18), V2(0.38, 0.12), V2(0.28, 0.16) },
		10,
		CF(0, -0.98, 0.02),
		Color3.fromRGB(74, 46, 32)
	)
	b:box(V(0.6, 0.38, 0.94), 0.16, CF(0, -1.35, -0.13), Color3.fromRGB(66, 40, 28))
	b:box(V(0.64, 0.12, 0.98), 0.04, CF(0, -1.51, -0.13), Color3.fromRGB(30, 22, 22))
	return finish(b, "Leg")
end
function jobs.crewScarf()
	local b = Mesh.new()
	local ring = {}
	for i = 0, 14 do
		local a = i / 14 * math.pi * 2
		table.insert(ring, V(math.sin(a) * 0.52, 0.04 * math.sin(a * 2), math.cos(a) * 0.46))
	end
	b:tube(ring, 0.21, 8, WHITE)
	b:box(V(0.42, 1.15, 0.16), 0.06, CF(0.3, -0.62, -0.56) * ANG(rad(-6), 0, rad(6)), grey(0.94))
	for i = 0, 2 do
		b:box(
			V(0.44, 0.1, 0.18),
			0.03,
			CF(0.32 + i * 0.03, -0.72 - i * 0.18, -0.58 + i * 0.01) * ANG(rad(-6), 0, rad(6)),
			grey(0.66)
		)
	end
	return finish(b, "Scarf")
end

-- Hats, one silhouette per trade.
function jobs.hatEngineer()
	local b = Mesh.new()
	local blue, stripe = Color3.fromRGB(52, 74, 122), Color3.fromRGB(196, 206, 226)
	local cols = {}
	b:lathe(
		{ V2(0.76, 0), V2(0.8, 0.02), V2(0.8, 0.26), V2(0.86, 0.3), V2(0.88, 0.62), V2(0.72, 0.78), V2(0, 0.82) },
		20,
		CF(0, 0.36, 0.02),
		cols and blue
	)
	b:paint(function(pos: Vector3, c: Color3): Color3
		return if pos.Y > 0.64 and math.floor(math.atan2(pos.Z, pos.X) / math.pi * 10) % 2 == 0 then stripe else c
	end)
	b:extrude(
		{ V2(-0.7, 0), V2(0.7, 0), V2(0.56, 0.42), V2(0.24, 0.58), V2(-0.24, 0.58), V2(-0.56, 0.42) },
		0.09,
		0.03,
		CF(0, 0.44, -0.56) * ANG(rad(-80), 0, 0),
		Color3.fromRGB(24, 28, 44)
	)
	b:box(V(1.0, 0.3, 0.14), 0.07, CF(0, 0.74, -0.8) * ANG(rad(6), 0, 0), P.BrassDark)
	for _, s in { -1, 1 } do
		b:lathe(
			{ V2(0, 0), V2(0.2, 0), V2(0.2, 0.14), V2(0.14, 0.16), V2(0, 0.1) },
			10,
			CF(s * 0.25, 0.74, -0.84) * ANG(rad(-84), 0, 0),
			Color3.fromRGB(148, 214, 236)
		)
	end
	return finish(b, "Hat")
end
function jobs.hatCook()
	local b = Mesh.new()
	b:lathe({ V2(0.74, 0), V2(0.78, 0.02), V2(0.76, 0.42), V2(0.7, 0.46) }, 20, CF(0, 0.38, 0.03), grey(0.78))
	b:blob(V(2.0, 0.95, 1.9), 3, CF(0, 1.1, 0.06), grey(0.82), function(d: Vector3): number
		return 1 + 0.07 * math.sin(math.atan2(d.Z, d.X) * 7) * (1 - math.abs(d.Y))
	end)
	b:shade({ low = 0.86, high = 1.02, tint = Color3.fromRGB(150, 170, 220) })
	return finish(b, "Hat")
end
function jobs.hatHunter()
	local b = Mesh.new()
	local fur, hide = Color3.fromRGB(164, 128, 92), Color3.fromRGB(104, 64, 42)
	b:lathe({ V2(0.8, 0.0), V2(0.86, 0.3), V2(0.8, 0.62), V2(0.5, 0.84), V2(0, 0.9) }, 18, CF(0, 0.34, 0.04), hide)
	b:blob(V(1.5, 0.56, 0.4), 3, CF(0, 0.6, -0.72), fur, Mesh.rough(0.1, 6, 3))
	for _, s in { -1, 1 } do
		b:blob(V(0.3, 1.1, 0.72), 3, CF(s * 0.84, -0.06, 0.08) * ANG(0, 0, s * rad(8)), fur, Mesh.rough(0.1, 6, 5))
	end
	b:blob(V(1.4, 0.8, 0.34), 3, CF(0, 0.2, 0.74), fur, Mesh.rough(0.1, 6, 8))
	return finish(b, "Hat")
end
function jobs.hatDoctor()
	local b = Mesh.new()
	local felt = Color3.fromRGB(38, 34, 46)
	b:lathe({
		V2(0.7, 0),
		V2(1.12, -0.02),
		V2(1.16, 0.08),
		V2(0.78, 0.1),
		V2(0.78, 0.4),
		V2(0.72, 0.68),
		V2(0.48, 0.86),
		V2(0, 0.92),
	}, 20, CF(0, 0.42, 0.02), felt)
	b:lathe({ V2(0.79, 0.1), V2(0.81, 0.12), V2(0.81, 0.3), V2(0.79, 0.32) }, 20, CF(0, 0.42, 0.02), P.VelvetLight)
	for _, s in { -1, 1 } do -- spectacles
		local ring = {}
		for i = 0, 10 do
			local a = i / 10 * math.pi * 2
			table.insert(ring, V(s * 0.28 + math.cos(a) * 0.19, 0.05 + math.sin(a) * 0.19, -0.75))
		end
		b:tube(ring, 0.026, 5, P.BrassLight)
	end
	b:tube({ V(-0.09, 0.07, -0.76), V(0.09, 0.07, -0.76) }, 0.026, 5, P.BrassLight)
	return finish(b, "Hat")
end
function jobs.hatConductor()
	local b = Mesh.new()
	local navy = Color3.fromRGB(28, 40, 78)
	b:lathe(
		{ V2(0.76, 0), V2(0.8, 0.02), V2(0.8, 0.3), V2(0.98, 0.62), V2(0.9, 0.72), V2(0, 0.76) },
		20,
		CF(0, 0.38, 0.03) * ANG(rad(6), 0, 0),
		navy
	)
	b:lathe(
		{ V2(0.8, 0.06), V2(0.83, 0.08), V2(0.83, 0.2), V2(0.8, 0.22) },
		20,
		CF(0, 0.38, 0.03) * ANG(rad(6), 0, 0),
		P.Red
	)
	b:extrude(
		{ V2(-0.68, 0), V2(0.68, 0), V2(0.52, 0.34), V2(0.2, 0.46), V2(-0.2, 0.46), V2(-0.52, 0.34) },
		0.08,
		0.03,
		CF(0, 0.42, -0.62) * ANG(rad(-68), 0, 0),
		Color3.fromRGB(16, 18, 28)
	)
	b:blob(V(0.34, 0.34, 0.12), 2, CF(0, 0.76, -0.86), P.BrassLight)
	return finish(b, "Hat")
end

-- Trade tools carried in the right hand; origin is the grip, reaching down -Y and forward -Z.
function jobs.toolSpanner()
	local b = Mesh.new()
	b:box(V(0.16, 1.3, 0.12), 0.05, CF(0, -0.3, 0), P.IronLight)
	for _, s in { -1, 1 } do
		b:box(V(0.16, 0.42, 0.14), 0.05, CF(s * 0.17, -1.08, 0) * ANG(0, 0, s * rad(-14)), P.IronLight)
	end
	b:box(V(0.42, 0.18, 0.14), 0.05, CF(0, -0.92, 0), P.IronLight)
	return finish(b, "Tool")
end
function jobs.toolLadle()
	local b = Mesh.new()
	b:tube({ V(0, 0.4, 0), V(0, -0.8, 0), V(0, -1.05, -0.1) }, 0.05, 6, P.Brass)
	b:lathe(
		{ V2(0, -0.2), V2(0.24, -0.12), V2(0.3, 0.06), V2(0.25, 0.04), V2(0, -0.08) },
		12,
		CF(0, -1.1, -0.34),
		P.Brass
	)
	return finish(b, "Tool")
end
function jobs.toolLantern()
	local b = Mesh.new()
	b:tube(
		Mesh.curve({ V(-0.26, -0.5, 0), V(-0.2, -0.12, 0), V(0, 0.02, 0), V(0.2, -0.12, 0), V(0.26, -0.5, 0) }, 4),
		0.035,
		5,
		P.Brass
	)
	b:lathe({ V2(0, -0.36), V2(0.16, -0.38), V2(0.34, -0.52), V2(0.3, -0.56), V2(0, -0.56) }, 12, CF(), P.Brass)
	b:lathe({ V2(0, -1.24), V2(0.34, -1.24), V2(0.36, -1.12), V2(0.28, -1.06), V2(0, -1.06) }, 12, CF(), P.Brass)
	for i = 0, 3 do
		local a = i / 4 * math.pi * 2 + 0.785
		b:tube(
			{ V(math.cos(a) * 0.29, -0.54, math.sin(a) * 0.29), V(math.cos(a) * 0.29, -1.1, math.sin(a) * 0.29) },
			0.03,
			5,
			P.BrassDark
		)
	end
	return finish(b, "Tool")
end
function jobs.toolGlass()
	local b = Mesh.new()
	b:lathe(
		{ V2(0.1, -0.54), V2(0.2, -0.5), V2(0.24, -0.4), V2(0.24, 0.1), V2(0.2, 0.2), V2(0.1, 0.24) },
		12,
		CF(0, -0.8, 0),
		WHITE
	)
	return finish(b, "Glass")
end
function jobs.toolBag()
	local b = Mesh.new()
	b:box(V(0.5, 0.72, 1.16), 0.14, CF(0, -0.68, 0), Color3.fromRGB(96, 54, 34))
	b:box(V(0.54, 0.12, 1.2), 0.04, CF(0, -0.44, 0), P.Brass)
	b:tube(
		Mesh.curve({ V(0, -0.34, -0.3), V(0, -0.02, -0.2), V(0, -0.02, 0.2), V(0, -0.34, 0.3) }, 4),
		0.05,
		5,
		Color3.fromRGB(60, 34, 24)
	)
	b:box(V(0.56, 0.1, 0.34), 0.02, CF(0, -0.74, 0), P.Cream)
	b:box(V(0.56, 0.34, 0.1), 0.02, CF(0, -0.74, 0), P.Cream)
	return finish(b, "Tool")
end

return { jobs = jobs }
