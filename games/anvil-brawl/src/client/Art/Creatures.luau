--!strict
-- Everyone who fights: slag imps, ingot golems, tongs crabs, the walking furnace, festival smiths
-- and the straw dummies. The server only moves an invisible root; each client sculpts the body here
-- and poses it every frame (idle, stride, wind-up, strike, flinch, spawn, death).
-- Creature space: ground at y = -2.6, facing -Z, the root's centre at the origin.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config)
local Layout = require(ReplicatedStorage.Shared.Layout) :: any
local Kit = script.Parent.Parent.Kit
local Dress = require(Kit.Dress)
local Mesh = require(Kit.Mesh)
local Sfx = require(Kit.Sfx)
local Net = require(script.Parent.Parent.Net)
local Palette = require(script.Parent.Palette)
local Shapes = require(script.Parent.Shapes)
local P = Palette.C

local V2, V3, CF, ANG = Vector2.new, Vector3.new, CFrame.new, CFrame.Angles
local cos, sin, pi = math.cos, math.sin, math.pi
local Metal, Smooth, Neon = Enum.Material.Metal, Enum.Material.SmoothPlastic, Enum.Material.Neon
local rgb = Color3.fromRGB
local W = Color3.new(1, 1, 1)

local Creatures = {}
local T: { [string]: MeshPart } = {}
Creatures.templates = T
Creatures.ready = false
Creatures.onRingOut = function(_: Vector3) end
Creatures.slow = 1 -- time scale for everyone's animation (slow motion on a big hit)

local jobs: { [string]: () -> MeshPart? } = {}

---------------------------------------------------------------------------------------------------- slag imp
local CRUST = rgb(112, 122, 160) -- cooled slag: slate blue, so imps stand out against the hot floor
jobs.imp_crust = function()
	local b = Mesh.new()
	b:blob(V3(3.3, 2.9, 3), 2, CF(0, -0.55, 0), CRUST, Mesh.rough(0.15, 1.7, 3))
	for _, s in { -1, 1 } do -- slag horns
		local path = Mesh.curve({ V3(s * 0.8, 0.55, -0.1), V3(s * 1.45, 1.2, -0.1), V3(s * 1.5, 2, 0.1) }, 4)
		b:tube(path, function(t)
			return 0.34 * (1 - t) + 0.05
		end, 6, P.Bone)
		b:blob(V3(0.34, 0.4, 0.3), 1, CF(s * 0.52, -0.2, -1.62), rgb(40, 14, 20)) -- pupils
		b:box(V3(0.98, 0.26, 0.4), 0.08, CF(s * 0.62, 0.36, -1.36) * ANG(0, 0, s * 0.42), rgb(58, 62, 96)) -- brows
	end
	for i = -2, 2 do -- teeth
		b:lathe({ V2(0.15, 0), V2(0, 0.34) }, 4, CF(i * 0.31, -1.36 + math.abs(i) * 0.06, -1.42), P.Bone)
	end
	b:shade({ low = 0.8, high = 1.15, grain = 0.07 })
	return b:build({ smooth = 30, material = Smooth })
end
jobs.imp_glow = function()
	local b = Mesh.new()
	b:blob(V3(3.08, 2.7, 2.8), 2, CF(0, -0.55, 0), P.Ember, Mesh.rough(0.17, 2.6, 41))
	for _, s in { -1, 1 } do
		b:blob(V3(0.86, 0.84, 0.5), 2, CF(s * 0.6, -0.12, -1.36), P.White)
	end
	b:blob(V3(1.9, 0.62, 0.7), 2, CF(0, -1.12, -1.18), P.Molten)
	return b:build({ smooth = 40, material = Neon })
end
jobs.imp_hand = function()
	local b = Mesh.new()
	b:blob(V3(0.86, 0.8, 0.86), 1, nil, CRUST, Mesh.rough(0.14, 2, 9))
	for i = -1, 1 do
		b:lathe({ V2(0.15, 0), V2(0, 0.46) }, 5, CF(i * 0.24, -0.06, -0.32) * ANG(-pi / 2, 0, 0), P.Molten)
	end
	b:shade({ low = 0.8, high = 1.12 })
	return b:build({ smooth = 30, material = Smooth })
end
jobs.imp_foot = function()
	local b = Mesh.new()
	b:blob(V3(0.95, 0.72, 1.3), 1, CF(0, 0.3, -0.16), rgb(70, 76, 112), Mesh.rough(0.1, 2, 5))
	b:shade({ low = 0.8 })
	return b:build({ smooth = 30, material = Smooth })
end

---------------------------------------------------------------------------------------------------- ingot golem
local function ingot(b: any, size: Vector3, cf: CFrame, color: Color3)
	local x, y, z = size.X / 2, size.Y / 2, size.Z / 2
	local t = 0.78
	b:loft(
		{
			{ V3(x, -y, z), V3(x, -y, -z), V3(-x, -y, -z), V3(-x, -y, z) },
			{
				V3(x * t, y * 0.8, z * t),
				V3(x * t, y * 0.8, -z * t),
				V3(-x * t, y * 0.8, -z * t),
				V3(-x * t, y * 0.8, z * t),
			},
			{
				V3(x * t * 0.9, y, z * t * 0.86),
				V3(x * t * 0.9, y, -z * t * 0.86),
				V3(-x * t * 0.9, y, -z * t * 0.86),
				V3(-x * t * 0.9, y, z * t * 0.86),
			},
		} :: any,
		color,
		true,
		true
	)
	local _ = cf
end
local function placed(size: Vector3, cf: CFrame, color: Color3): any
	local c = Mesh.new()
	ingot(c, size, CFrame.identity, color)
	return { c, cf }
end
local STEEL, COPPER, BRASS = rgb(170, 160, 186), rgb(226, 128, 86), rgb(236, 180, 92)
jobs.golem_body = function()
	local b = Mesh.new()
	for _, e in
		{
			placed(V3(2.3, 0.9, 1.8), CF(0, -1.05, 0), COPPER),
			placed(V3(3.5, 1.15, 2.2), CF(0.08, -0.05, 0) * ANG(0, 0.12, pi), STEEL),
			placed(V3(4.1, 1.1, 2.4), CF(0, 1.06, 0) * ANG(0, -0.08, 0), STEEL),
			placed(V3(1.9, 0.6, 1.3), CF(-1.2, 1.8, 0.1) * ANG(0, 0.3, 0.1), BRASS),
		}
	do
		b:add(e[1], e[2])
	end
	for _, s in { -1, 1 } do
		Shapes.rivet(b, CF(s * 1.3, 1, -1.16) * ANG(-pi / 2, 0, 0), 0.2, BRASS)
	end
	b:shade({ low = 0.72, high = 1.1, grain = 0.05 })
	return b:build({ smooth = 10, material = Metal })
end
jobs.golem_glow = function()
	local b = Mesh.new()
	b:box(V3(2.3, 0.2, 1.7), 0.05, CF(0, -0.6, 0), P.Ember)
	b:box(V3(3.1, 0.24, 1.9), 0.05, CF(0, 0.5, 0), P.Ember)
	b:extrude({ V2(0, -0.5), V2(0.5, 0), V2(0, 0.5), V2(-0.5, 0) }, 0.3, 0.05, CF(0, 0, -1.02), P.Molten)
	return b:build({ smooth = 10, material = Neon })
end
jobs.golem_head = function()
	local b = Mesh.new()
	local e = placed(V3(1.7, 1.25, 1.5), CF(0, 0.5, 0), STEEL)
	b:add(e[1], e[2])
	b:box(V3(1.8, 0.3, 0.7), 0.06, CF(0, 0.86, -0.52), COPPER)
	b:box(V3(1.1, 0.24, 0.4), 0.05, CF(0, 0.12, -0.66), COPPER)
	b:shade({ low = 0.8, high = 1.1 })
	return b:build({ smooth = 10, material = Metal })
end
jobs.golem_eyes = function()
	local b = Mesh.new()
	for _, s in { -1, 1 } do
		b:box(V3(0.42, 0.3, 0.2), 0.05, CF(s * 0.36, 0.5, -0.72) * ANG(0, 0, s * 0.22), P.White)
	end
	return b:build({ smooth = 10, material = Neon })
end
jobs.golem_fist = function()
	local b = Mesh.new()
	local e = placed(V3(1.5, 1.3, 1.7), CF(0, -0.4, 0) * ANG(pi, 0, 0), COPPER)
	b:add(e[1], e[2])
	b:box(V3(1.2, 0.5, 1.3), 0.08, CF(0, 0.45, 0), STEEL)
	b:box(V3(1.3, 0.1, 1.4), 0.02, CF(0, 0.16, 0), P.Ember)
	for i = -1, 1 do
		Shapes.rivet(b, CF(i * 0.4, -0.5, -0.8) * ANG(-pi / 2, 0, 0), 0.15, BRASS)
	end
	b:shade({ low = 0.8, high = 1.08 })
	return b:build({ smooth = 10, material = Metal })
end
jobs.golem_foot = function()
	local b = Mesh.new()
	local e = placed(V3(1.3, 1, 1.7), CF(0, 0.5, -0.1), STEEL)
	b:add(e[1], e[2])
	b:shade({ low = 0.7 })
	return b:build({ smooth = 10, material = Metal })
end

---------------------------------------------------------------------------------------------------- tongs crab
local SHELL = rgb(64, 150, 142)
jobs.crab_body = function()
	local b = Mesh.new()
	b:lathe({ V2(1.2, -1.3), V2(2.3, -0.7), V2(2.6, -0.1), V2(2.2, 0.7), V2(1.2, 1.25), V2(0, 1.4) }, 12, nil, {
		P.IronDark,
		P.IronPale,
		SHELL,
		SHELL,
		SHELL,
	})
	b:lathe({ V2(2.62, -0.34), V2(2.86, -0.22), V2(2.86, 0.02), V2(2.6, 0.12) }, 12, nil, BRASS)
	for i = 0, 7 do
		local a = i / 8 * pi * 2 + pi / 8
		Shapes.rivet(b, CF(cos(a) * 1.72, 0.94, sin(a) * 1.72) * ANG(sin(a) * 0.6, 0, -cos(a) * 0.6), 0.26, BRASS)
	end
	for _, s in { -1, 1 } do
		b:tube({ V3(s * 0.6, 0.5, -1.7), V3(s * 0.75, 1.3, -2) }, 0.16, 6, P.IronPale)
	end
	b:shade({ low = 0.7, high = 1.12 })
	return b:build({ smooth = 32, material = Metal })
end
jobs.crab_glow = function()
	local b = Mesh.new()
	for _, s in { -1, 1 } do
		b:blob(V3(0.72, 0.72, 0.72), 2, CF(s * 0.78, 1.5, -2.05), P.Molten)
	end
	b:box(V3(1.7, 0.3, 0.4), 0.08, CF(0, -0.62, -2.12), P.Ember)
	return b:build({ smooth = 40, material = Neon })
end
jobs.crab_arm = function()
	local b = Mesh.new()
	b:tube(Mesh.curve({ V3(0, 0, 0), V3(0.9, 0.35, -0.5), V3(1.1, 0.2, -1.6) }, 4), 0.32, 8, P.IronPale)
	b:lathe({ V2(0.5, -0.3), V2(0.55, 0), V2(0.5, 0.3) }, 10, CF(1.1, 0.2, -1.7), BRASS)
	b:shade({ low = 0.8 })
	return b:build({ smooth = 40, material = Metal })
end
jobs.crab_jaw = function() -- one half of the tongs, opening towards -X
	local b = Mesh.new()
	b:extrude({
		V2(0, -0.3),
		V2(0.9, -0.2),
		V2(1.4, 0.5),
		V2(1.2, 1.5),
		V2(0.2, 2.3),
		V2(0.1, 1.8),
		V2(0.62, 1.2),
		V2(0.7, 0.6),
		V2(0.3, 0.3),
		V2(-0.1, 0.3),
	}, 0.8, 0.14, ANG(-pi / 2, 0, 0), SHELL)
	b:box(V3(0.2, 0.5, 0.7), 0.05, CF(1.15, 0, -1.1), BRASS)
	b:shade({ low = 0.8, high = 1.12 })
	return b:build({ smooth = 24, material = Metal })
end
jobs.crab_leg = function()
	local b = Mesh.new()
	b:tube(Mesh.curve({ V3(0, 0, 0), V3(1.1, 0.7, 0), V3(1.7, -0.5, 0), V3(1.8, -1.7, 0) }, 3), function(t)
		return 0.3 * (1 - t * 0.7)
	end, 6, P.IronPale)
	b:shade({ low = 0.7 })
	return b:build({ smooth = 40, material = Metal })
end

---------------------------------------------------------------------------------------------------- walking furnace
-- near-black iron, so the boss is one dark shape with a single fire in it
local SOOT, SOOT_PALE, HOOP = rgb(30, 29, 44), rgb(62, 64, 90), rgb(112, 122, 156)
jobs.furnace_body = function()
	local b = Mesh.new()
	b:lathe({
		V2(1.0, -1.35),
		V2(1.75, -1.15),
		V2(2.05, -0.4),
		V2(2.1, 0.6),
		V2(1.75, 1.5),
		V2(1.1, 2.0),
		V2(0, 2.1),
	}, 14, nil, { SOOT, SOOT_PALE, SOOT, SOOT_PALE, SOOT, SOOT })
	for _, y in { -0.72, 1.1 } do
		local r = if y < 0 then 2.02 else 1.96
		b:lathe(
			{ V2(r - 0.1, y - 0.16), V2(r + 0.14, y - 0.12), V2(r + 0.14, y + 0.12), V2(r - 0.1, y + 0.16) },
			14,
			nil,
			HOOP
		)
	end
	-- the furnace mouth's frame, with grate teeth
	for i = 0, 12 do
		local a0, a1 = i / 13 * pi * 2, (i + 1) / 13 * pi * 2
		Shapes.beam(
			b,
			V3(cos(a0) * 1.12, 0.12 + sin(a0) * 0.86, -1.98),
			V3(cos(a1) * 1.12, 0.12 + sin(a1) * 0.86, -1.98),
			0.34,
			0.4,
			HOOP,
			0.06
		)
	end
	for i = -2, 2 do
		b:lathe({ V2(0.2, 0), V2(0, 0.62) }, 4, CF(i * 0.4, -0.62 + math.abs(i) * 0.09, -2.02), P.Bone)
		b:lathe({ V2(0.2, 0), V2(0, 0.5) }, 4, CF(i * 0.4, 0.88 - math.abs(i) * 0.09, -2.02) * ANG(pi, 0, 0), P.Bone)
	end
	for _, s in { -1, 1 } do -- chimneys and brow plates
		b:lathe(
			{ V2(0.42, 0), V2(0.42, 1.5), V2(0.6, 1.6), V2(0.6, 1.95), V2(0.36, 1.95), V2(0.34, 1.5) },
			9,
			CF(s * 1.1, 1.35, 0.5) * ANG(-0.12, 0, -s * 0.24),
			SOOT_PALE
		)
		b:box(V3(1.1, 0.34, 0.5), 0.1, CF(s * 0.68, 1.72, -1.32) * ANG(0.3, 0, s * 0.36), SOOT)
	end
	b:shade({ low = 0.72, high = 1.12, grain = 0.05 })
	return b:build({ smooth = 30, material = Metal })
end
jobs.furnace_glow = function()
	local b = Mesh.new()
	b:blob(V3(2.2, 1.7, 1), 2, CF(0, 0.12, -1.66), P.Ember)
	b:blob(V3(1.4, 0.9, 0.6), 2, CF(0, 0, -1.96), P.Molten)
	for _, s in { -1, 1 } do
		b:blob(V3(0.62, 0.42, 0.36), 2, CF(s * 0.66, 1.42, -1.5) * ANG(0, 0, s * 0.3), P.White)
		b:lathe(
			{ V2(0.34, 0), V2(0.3, 0.1), V2(0, 0.14) },
			9,
			CF(s * 1.1, 1.35, 0.5) * ANG(-0.12, 0, -s * 0.24) * CF(0, 1.8, 0),
			P.EmberDeep
		)
	end
	return b:build({ smooth = 40, material = Neon })
end
jobs.furnace_fist = function() -- an anvil for a hand
	local b = Mesh.new()
	b:lathe({ V2(0.42, 0.3), V2(0.5, 0.7), V2(0.42, 1.1) }, 9, nil, HOOP)
	b:box(V3(1.5, 0.7, 2.1), 0.14, CF(0, 0, 0), SOOT_PALE)
	b:box(V3(1, 0.5, 1.3), 0.1, CF(0, -0.5, 0), SOOT)
	b:box(V3(1.6, 0.5, 1.9), 0.14, CF(0, -0.9, 0), SOOT_PALE)
	b:box(V3(1.52, 0.12, 2.12), 0.02, CF(0, 0.2, 0), P.EmberDeep)
	b:shade({ low = 0.75, high = 1.1 })
	return b:build({ smooth = 24, material = Metal })
end
jobs.furnace_foot = function()
	local b = Mesh.new()
	b:lathe({ V2(0.72, 0), V2(0.78, 0.3), V2(0.5, 0.75), V2(0.42, 1.3) }, 9, nil, { SOOT_PALE, SOOT, HOOP })
	for i = -1, 1 do
		b:blob(V3(0.42, 0.42, 0.6), 1, CF(i * 0.38, 0.2, -0.72), SOOT_PALE)
	end
	b:shade({ low = 0.7 })
	return b:build({ smooth = 30, material = Metal })
end

---------------------------------------------------------------------------------------------------- festival smith
local SKINTONE = rgb(224, 160, 126)
jobs.smith_body = function() -- shirt, tinted per smith
	local b = Mesh.new()
	b:loft({
		Mesh.ring(CF(0, -1.1, 0), 1.7, 1.2, 12, 3),
		Mesh.ring(CF(0, -0.4, 0), 2, 1.36, 12, 3),
		Mesh.ring(CF(0, 0.5, 0), 2.35, 1.4, 12, 3),
		Mesh.ring(CF(0, 0.98, 0), 1.9, 1.16, 12, 3),
		Mesh.ring(CF(0, 1.14, 0), 0.9, 0.8, 12, 2),
	}, W, true, true)
	b:shade({ low = 0.8, high = 1.08 })
	return b:build({ smooth = 50, material = Smooth })
end
-- slate hide, not tan: smiths must not share the lava's colour. Your own side wears pale teal instead: a clear
-- step above the dark floor and the black boss, and a step below the player's cream.
local HIDE, HIDE_DARK = rgb(74, 78, 108), rgb(48, 50, 72)
local ALLY, ALLY_DARK, ALLY_SHIRT = rgb(102, 190, 178), rgb(54, 120, 116), rgb(76, 154, 148)
local function dressed(name: string, sculpt: (hide: Color3, dark: Color3) -> MeshPart?)
	jobs["smith_" .. name] = function()
		return sculpt(HIDE, HIDE_DARK)
	end
	jobs["ally_" .. name] = function()
		return sculpt(ALLY, ALLY_DARK)
	end
end
dressed("apron", function(hide: Color3, dark: Color3)
	local b = Mesh.new()
	local function ring(y: number, w: number, d: number)
		return Mesh.ring(CF(0, y, 0), w, d, 12, 3)
	end
	b:loft(
		{ ring(-1.75, 2.0, 1.5), ring(-1.1, 1.86, 1.4), ring(-0.4, 2.1, 1.48), ring(-0.2, 2.12, 1.48) },
		hide,
		false,
		false
	)
	b:box(V3(1.4, 1.1, 0.12), 0.04, CF(0, 0.24, -0.72), hide)
	b:lathe({ V2(1.0, -0.62), V2(1.09, -0.55), V2(1.09, -0.35), V2(1.0, -0.28) }, 12, CFrame.identity, dark)
	b:box(V3(0.5, 0.44, 0.16), 0.06, CF(0, -0.45, -1.0), P.Brass)
	b:box(V3(0.7, 0.5, 0.12), 0.05, CF(0.35, -1.1, -0.76), dark)
	for _, s in { -1, 1 } do
		b:box(V3(0.24, 0.9, 0.12), 0.04, CF(s * 0.6, 0.86, -0.62) * ANG(0.42, 0, 0), dark)
		Shapes.rivet(b, CF(s * 0.6, 0.62, -0.79) * ANG(-pi / 2, 0, 0), 0.12, P.Brass)
	end
	b:shade({ low = 0.8, high = 1.1 })
	return b:build({ smooth = 40, material = Smooth })
end)
jobs.smith_sash = function() -- worn by your side only: a broad teal band over one shoulder
	local b = Mesh.new()
	local TEAL = rgb(74, 232, 206)
	local tilt = CF(0, 0.22, 0) * ANG(0, 0, 0.72)
	b:loft({
		Mesh.ring(tilt * CF(0, -0.34, 0), 2.95, 1.66, 14, 3),
		Mesh.ring(tilt * CF(0, 0, 0), 3.08, 1.78, 14, 3),
		Mesh.ring(tilt * CF(0, 0.34, 0), 2.95, 1.66, 14, 3),
	}, TEAL, false, false)
	b:box(V3(0.5, 1.3, 0.14), 0.05, CF(-1.12, -1.1, 0.5) * ANG(0.12, 0.5, -0.1), TEAL)
	b:shade({ low = 0.85, high = 1.1 })
	return b:build({ smooth = 40, material = Smooth })
end
jobs.smith_head = function()
	local b = Mesh.new()
	b:blob(V3(1.5, 1.5, 1.45), 2, CF(0, 0.7, 0), SKINTONE)
	b:blob(V3(1.56, 0.9, 1.5), 2, CF(0, 1.14, 0.08), rgb(120, 62, 40)) -- cap of hair
	b:blob(V3(1.34, 0.96, 0.8), 2, CF(0, 0.2, -0.46), rgb(150, 76, 44), Mesh.rough(0.12, 2.4, 6)) -- beard
	b:blob(V3(0.36, 0.34, 0.36), 1, CF(0, 0.64, -0.78), SKINTONE:Lerp(P.Coral, 0.4))
	for _, s in { -1, 1 } do
		b:blob(V3(0.17, 0.24, 0.12), 1, CF(s * 0.29, 0.84, -0.7), rgb(40, 26, 34))
		b:lathe(
			{ V2(0.3, 0), V2(0.34, 0.08), V2(0.34, 0.2), V2(0.22, 0.24), V2(0, 0.24) },
			10,
			CF(s * 0.34, 1.24, -0.6) * ANG(-pi / 2 + 0.25, 0, 0),
			{ P.Brass, P.Brass, P.Brass, P.Teal }
		)
	end
	b:lathe(
		{ V2(0.78, -0.09), V2(0.82, -0.05), V2(0.82, 0.05), V2(0.78, 0.09) },
		14,
		CF(0, 1.24, 0) * ANG(0.05, 0, 0),
		HIDE_DARK
	)
	b:shade({ low = 0.86, high = 1.08, grain = 0.03 })
	return b:build({ smooth = 50, material = Smooth })
end
dressed("glove", function(hide: Color3, dark: Color3)
	local b = Mesh.new()
	b:blob(V3(0.78, 0.78, 0.86), 1, nil, hide)
	b:lathe({ V2(0.3, 0.2), V2(0.46, 0.34), V2(0.5, 0.62), V2(0.4, 0.66) }, 9, nil, dark)
	b:shade({ low = 0.86, high = 1.1 })
	return b:build({ smooth = 40, material = Smooth })
end)
dressed("boot", function(hide: Color3, dark: Color3)
	local b = Mesh.new()
	b:blob(V3(0.86, 0.72, 1.36), 1, CF(0, 0.32, -0.16), dark)
	b:lathe({ V2(0.38, 0.4), V2(0.44, 1.1), V2(0.5, 1.2), V2(0.46, 1.34) }, 9, nil, hide)
	b:shade({ low = 0.75 })
	return b:build({ smooth = 40, material = Smooth })
end)

---------------------------------------------------------------------------------------------------- straw dummy
jobs.dummy_body = function()
	local b = Mesh.new()
	local straw = rgb(240, 192, 104)
	b:lathe({ V2(0.2, -2.6), V2(0.2, 2) }, 8, nil, P.WoodDark)
	b:lathe({ V2(1.3, -2.6), V2(1.3, -2.34), V2(1.1, -2.24), V2(0, -2.24) }, 10, nil, P.Wood)
	b:lathe({
		V2(0.5, -1.7),
		V2(1.05, -1.4),
		V2(1.2, -0.7),
		V2(0.98, -0.1),
		V2(1.2, 0.5),
		V2(1.05, 1.1),
		V2(0.5, 1.36),
	}, 12, nil, { straw, straw, straw, straw, straw, straw })
	for _, y in { -0.1, 1.2, -1.5 } do -- rope
		local r = if y == -0.1 then 1.06 elseif y > 0 then 0.96 else 1.0
		b:lathe(
			{ V2(r - 0.1, y - 0.14), V2(r + 0.08, y - 0.06), V2(r + 0.08, y + 0.06), V2(r - 0.1, y + 0.14) },
			12,
			nil,
			P.Coral
		)
	end
	b:tube({ V3(-2.2, 0.72, 0), V3(2.2, 0.72, 0) }, 0.2, 8, P.WoodDark)
	for _, s in { -1, 1 } do
		b:blob(V3(1.2, 0.9, 0.9), 1, CF(s * 1.75, 0.72, 0), straw, Mesh.rough(0.12, 2, 4))
	end
	-- a painted target on the chest
	for i, r in { 0.72, 0.48, 0.24 } do
		b:lathe(
			{ V2(r, 0), V2(r * 0.9, 0.05), V2(0, 0.05) },
			16,
			CF(0, 0.42, -1.12 - i * 0.05) * ANG(-pi / 2, 0, 0),
			if i == 2 then P.Bone else P.Coral
		)
	end
	b:shade({ low = 0.75, high = 1.1, grain = 0.1 })
	return b:build({ smooth = 36, material = Smooth })
end
jobs.dummy_head = function()
	local b = Mesh.new()
	b:blob(V3(1.5, 1.4, 1.4), 2, CF(0, 0.55, 0), P.Bone)
	b:lathe(
		{ V2(1.02, 0.86), V2(0.98, 1.02), V2(0.74, 1.06), V2(0.62, 1.8), V2(0, 1.84) },
		12,
		nil,
		{ P.IronPale, P.IronPale, P.Iron, P.IronPale }
	)
	for _, s in { -1, 1 } do -- stitched cross eyes
		for _, a in { -1, 1 } do
			b:box(V3(0.34, 0.09, 0.06), 0.02, CF(s * 0.3, 0.56, -0.7) * ANG(0, 0, a * pi / 4), rgb(60, 30, 40))
		end
	end
	b:box(V3(0.5, 0.08, 0.06), 0.02, CF(0, 0.2, -0.64), rgb(60, 30, 40))
	b:shade({ low = 0.85, high = 1.08 })
	return b:build({ smooth = 40, material = Smooth })
end

local prewarmPools: () -> ()

function Creatures.load()
	for name, part in Mesh.all(jobs) do
		T[name] = part
	end
	prewarmPools()
	Creatures.ready = true
end

---------------------------------------------------------------------------------------------------- posing

type Bit = {
	part: MeshPart,
	tplSize: Vector3,
	off: Vector3,
	k: number,
	color: Color3,
	material: Enum.Material,
	baseColor: Color3,
	baseMaterial: Enum.Material,
	castShadow: boolean,
	scale: number,
}
type RigPool = {
	look: string,
	folder: Model,
	bits: { [string]: Bit },
	bar: BillboardGui?,
	fill: Frame?,
	pendingChunks: number,
}
type Body = {
	model: Model,
	root: BasePart,
	hum: Humanoid,
	look: string,
	k: number,
	bits: { [string]: Bit },
	folder: Model,
	stride: number,
	walk: number,
	born: number,
	attackAt: number,
	windUp: number,
	hurtAt: number,
	hp: number,
	seed: number,
	bar: BillboardGui?,
	fill: Frame?,
	flash: boolean,
	tint: Color3,
	clock: number,
	veil: number,
	flight: number?, -- seconds since it left as a cannonball
	lit: boolean?, -- winding up a blow at you
	ally: boolean,
	barShown: boolean,
	lastHpFrac: number,
	weaponGrip: BasePart?,
	pooled: RigPool?,
}
local bodies: { [Instance]: Body } = {}
local crowd: Model
local rigPools: { [string]: { RigPool } } = {}
local MAX_RIG_POOL = 6
local POOLABLE: { [string]: boolean } = { imp = true, golem = true, brute = true }

type Set = (name: string, cf: CFrame) -> ()

local poseParts: { BasePart } = {}
local poseCfs: { CFrame } = {}
local poseBody: Body? = nil
local poseFrame = CFrame.identity

local function emitPose(name: string, cf: CFrame)
	local b = poseBody
	if not b then
		return
	end
	local bit = b.bits[name]
	if bit then
		local n = #poseParts + 1
		poseParts[n] = bit.part
		poseCfs[n] = poseFrame * (cf.Rotation + cf.Position * b.k) * CF(bit.off * b.k)
	end
end

local function out(t: number): number
	return 1 - (1 - math.clamp(t, 0, 1)) ^ 3
end

local poses: { [string]: (b: Body, set: Set, t: number, wind: number, hit: number) -> () } = {}

-- wind: 0..1 while winding up; hit: 1 at the blow, easing to 0 during follow-through
poses.imp = function(b: any, set: any, t: number, wind: number, hit: number)
	local hop = math.abs(sin(b.stride * 1.1)) * b.walk
	local lift = hop * 0.9 + sin(t * 5) * 0.06
	local base = CF(0, lift + wind * 0.5 - hit * 0.3, hit * -1.1 + wind * 0.5)
		* ANG(-wind * -0.45 - hit * 0.5, 0, sin(b.stride * 1.1) * 0.14 * b.walk)
	set("imp_crust", base)
	set("imp_glow", base)
	for i, s in { -1, 1 } do
		local sw = sin(b.stride * 1.1 + i * pi) * b.walk
		set(
			"imp_hand" .. i,
			base
				* CF(
					s * (1.75 - hit * 0.7),
					-0.7 + wind * 2 + sw * 0.35 + sin(t * 5 + i) * 0.1,
					-0.5 - hit * 1.5 + wind * 0.5
				)
		)
		set("imp_foot" .. i, CF(s * 0.72, -2.6 + math.max(0, sw) * 0.8 + lift * 0.4, sw * 0.7))
	end
end
poses.golem = function(b: any, set: any, t: number, wind: number, hit: number)
	local step = sin(b.stride * 0.7)
	local sway = step * 0.1 * b.walk
	local base = CF(sway * 1.5, math.abs(step) * 0.22 * b.walk + sin(t * 2) * 0.05 + wind * 0.15 - hit * 0.3, 0)
		* ANG(wind * 0.3 - hit * 0.4, wind * 0.3 - hit * 0.3, sway)
	set("golem_body", base)
	set("golem_glow", base)
	local head = base * CF(0.2, 1.62, -0.25) * ANG(-wind * 0.2, sin(t * 0.8) * 0.25, 0)
	set("golem_head", head)
	set("golem_eyes", head)
	set("golem_fist1", base * CF(-2.35, -0.5 + sin(t * 2 + 1) * 0.1, step * 0.6 * b.walk - 0.2))
	set(
		"golem_fist2",
		base
			* CF(
				2.35 - hit * 1.2,
				-0.5 + wind * 2.9 - hit * 0.3 + sin(t * 2) * 0.1,
				-0.2 - step * 0.6 * b.walk - hit * 2.1 + wind * 0.6
			)
			* ANG(wind * 1.2 - hit * 0.6, 0, 0)
	)
	for i, s in { -1, 1 } do
		local sw = sin(b.stride * 0.7 + i * pi) * b.walk
		set("golem_foot" .. i, CF(s * 0.86, -2.6 + math.max(0, sw) * 0.55, sw * 0.6))
	end
end
poses.brute = function(b: any, set: any, t: number, wind: number, hit: number)
	local base = CF(
		sin(b.stride * 1.4) * 0.12 * b.walk,
		-0.5 + math.abs(sin(b.stride * 1.4)) * 0.2 * b.walk + sin(t * 2.4) * 0.07,
		-hit * 0.8 + wind * 0.5
	) * ANG(wind * 0.22 - hit * 0.22, 0, sin(b.stride * 1.4) * 0.06)
	set("crab_body", base)
	set("crab_glow", base)
	for i, s in { -1, 1 } do
		local arm = base * CF(s * 1.7, 0, -1.1) * ANG(wind * 0.8 - hit * 0.3, -s * (wind * 0.5 - hit * 0.5), 0)
		-- the arm mesh bends to +X: turn it over for the left side
		local flip = if s > 0 then CFrame.identity else ANG(0, 0, pi)
		set("crab_arm" .. i, arm * flip)
		local claw = arm * CF(s * 1.1, 0.2 * s, -1.9)
		local open = 0.18 + math.max(0, sin(t * 3 + i * 2)) * 0.12 + wind * 0.6 - hit * 0.18
		set("crab_jaw" .. i .. "a", claw * ANG(0, -open, 0))
		set("crab_jaw" .. i .. "b", claw * ANG(0, open, 0) * ANG(0, 0, pi))
		for j = 0, 2 do
			local sw = sin(b.stride * 1.6 + j * 2.1 + i * pi) * b.walk
			set(
				"crab_leg" .. i .. j,
				CF(s * 1.5, -0.95 + math.max(0, sw) * 0.4, -0.7 + j * 0.9)
					* ANG(0, (if s > 0 then 0 else pi) + sw * 0.3 + (1 - j) * 0.35 * s, 0)
			)
		end
	end
end
poses.furnace = function(b: any, set: any, t: number, wind: number, hit: number)
	local step = sin(b.stride * 0.6)
	local base = CF(
		step * 0.18 * b.walk,
		0.1 + math.abs(step) * 0.25 * b.walk + sin(t * 1.8) * 0.06 + wind * 0.4 - hit * 0.5,
		0
	) * ANG(wind * 0.28 - hit * 0.34, sin(t * 0.7) * 0.08, step * 0.07 * b.walk)
	set("furnace_body", base)
	set("furnace_glow", base * CF(0, 0, -0.04 - math.max(wind, hit) * 0.16))
	for i, s in { -1, 1 } do
		local sw = sin(b.stride * 0.6 + i * pi) * b.walk
		set(
			"furnace_fist" .. i,
			base
				* CF(
					s * (2.75 - hit * 0.7),
					-0.35 + wind * 3.4 - hit * 1.1 + sin(t * 1.8 + i) * 0.12,
					-0.5 - hit * 1.7 + sw * 0.5
				)
				* ANG(wind * 0.9, 0, s * 0.1)
		)
		set("furnace_foot" .. i, CF(s * 1.05, -2.6 + math.max(0, sw) * 0.6, sw * 0.6))
	end
end
poses.smith = function(b: any, set: any, t: number, wind: number, hit: number)
	local step = sin(b.stride * 0.95)
	local base = CF(0, math.abs(step) * 0.18 * b.walk + sin(t * 2.6) * 0.04, 0)
		* ANG(-0.16 * b.walk + wind * 0.14 - hit * 0.2, wind * -0.35 + hit * 0.45, step * 0.05 * b.walk)
	set("smith_body", base)
	set("smith_apron", base)
	set("smith_sash", base)
	set(
		"smith_head",
		base * CF(0, 1.1, 0) * ANG(sin(t * 1.3) * 0.05 + 0.12 * b.walk, sin(t * 0.9) * 0.2 * (1 - b.walk), 0)
	)
	for i, s in { -1, 1 } do
		local sw = sin(b.stride * 0.95 + i * pi) * b.walk
		set(
			"smith_boot" .. i,
			CF(s * 0.52, -2.6 + math.max(0, sw) * 0.6, sw * 0.8) * ANG(-math.max(0, -sw) * 0.5, 0, 0)
		)
	end
	-- both gloves hold the haft
	local grip = b.weaponGrip
	if not (grip and grip.Parent) then
		local weapon = b.model:FindFirstChild("Weapon")
		grip = if weapon and weapon:IsA("Model") then weapon.PrimaryPart else nil
		b.weaponGrip = grip
	end
	if grip then
		local rel = b.root.CFrame:ToObjectSpace(grip.CFrame)
		set("smith_glove1", rel * CF(0, 0.42, 0) * ANG(0, 0, 0.6))
		set("smith_glove2", rel * CF(0, -0.32, 0) * ANG(0, 0, -0.6))
	else
		set("smith_glove1", base * CF(-1.5, -0.6 + sin(t * 2.6) * 0.06, step * 0.7 * b.walk))
		set("smith_glove2", base * CF(1.5, -0.6 + sin(t * 2.6) * 0.06, -step * 0.7 * b.walk))
	end
end
poses.dummy = function(b: any, set: any, t: number, _wind: number, _hit: number)
	local since = t - b.hurtAt
	local wob = math.exp(-since * 3.2) * sin(since * 17) * 0.62
	local base = CF(0, -2.6, 0) * ANG(wob, 0, wob * 0.35 + sin(t * 1.4 + b.seed) * 0.015) * CF(0, 2.6, 0)
	set("dummy_body", base)
	set("dummy_head", base * CF(0, 1.5, 0) * ANG(wob * 0.8, sin(t * 0.8 + b.seed) * 0.1, wob))
end

local PARTS: { [string]: { { string } } } = {
	imp = { { "imp_crust" }, { "imp_glow" }, { "imp_hand1" }, { "imp_hand2" }, { "imp_foot1" }, { "imp_foot2" } },
	golem = {
		{ "golem_body" },
		{ "golem_glow" },
		{ "golem_head" },
		{ "golem_eyes" },
		{ "golem_fist1" },
		{ "golem_fist2" },
		{ "golem_foot1" },
		{ "golem_foot2" },
	},
	brute = {
		{ "crab_body" },
		{ "crab_glow" },
		{ "crab_arm1" },
		{ "crab_arm2" },
		{ "crab_jaw1a" },
		{ "crab_jaw1b" },
		{ "crab_jaw2a" },
		{ "crab_jaw2b" },
		{ "crab_leg10" },
		{ "crab_leg11" },
		{ "crab_leg12" },
		{ "crab_leg20" },
		{ "crab_leg21" },
		{ "crab_leg22" },
	},
	furnace = {
		{ "furnace_body" },
		{ "furnace_glow" },
		{ "furnace_fist1" },
		{ "furnace_fist2" },
		{ "furnace_foot1" },
		{ "furnace_foot2" },
	},
	smith = {
		{ "smith_body" },
		{ "smith_apron" },
		{ "smith_sash" },
		{ "smith_head" },
		{ "smith_glove1" },
		{ "smith_glove2" },
		{ "smith_boot1" },
		{ "smith_boot2" },
	},
	dummy = { { "dummy_body" }, { "dummy_head" } },
}

local function templateOf(name: string): MeshPart?
	return T[name] or T[(string.gsub(name, "%d+[ab]?$", ""))]
end

-- A posed copy for a poster or a menu card: anchored parts in a Model, no brain.
function Creatures.statue(look: string, tint: Color3?): Model
	local m = Instance.new("Model")
	local fake: any = {
		model = m,
		root = nil,
		stride = 0.6,
		walk = 0.35,
		hurtAt = -100,
		seed = 1,
	}
	poses[look](fake, function(name, cf)
		local tpl = if name ~= "smith_sash" then templateOf(name) else nil
		if tpl then
			local part = Mesh.place(tpl, cf, m, 1)
			part.Anchored = true
			if tint and (name == "smith_body" or name == "furnace_body") then
				part.Color = if look == "furnace" then W:Lerp(tint, 0.55) else tint
			end
		end
	end, 0.4, if look == "furnace" then 0.3 else 0.12, 0)
	return m
end

---------------------------------------------------------------------------------------------------- effects

local puffs: { [string]: ParticleEmitter } = {}
local fxPart: Part
local function emitter(props: { [string]: any }): ParticleEmitter
	local e = Instance.new("ParticleEmitter")
	e.Enabled = false
	e.Rate = 0
	for k, v in props do
		(e :: any)[k] = v
	end
	return e
end

function Creatures.burst(at: Vector3, count: number, size: number?)
	local k = size or 1
	fxPart.CFrame = CF(at)
	puffs.spark.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.5 * k),
		NumberSequenceKeypoint.new(1, 0),
	})
	puffs.spark:Emit(count)
	puffs.smoke:Emit(math.ceil(count / 4))
end

type Chunk = {
	part: MeshPart,
	v: Vector3,
	spin: Vector3,
	t: number,
	life: number,
	size: Vector3,
	owner: RigPool?,
	bit: Bit?,
}
local chunks: { Chunk } = {}
local rng = Random.new()

local function returnRig(entry: RigPool)
	entry.folder.Parent = nil
	if entry.bar then
		entry.bar.Enabled = false
		(entry.bar :: any).Adornee = nil
	end
	local bucket = rigPools[entry.look]
	if not bucket then
		bucket = {}
		rigPools[entry.look] = bucket
	end
	if #bucket >= MAX_RIG_POOL then
		entry.folder:Destroy()
		return
	end
	for _, bit in entry.bits do
		bit.part.Parent = entry.folder
		bit.part.Size = bit.tplSize
		bit.part.Color = bit.baseColor
		bit.part.Material = bit.baseMaterial
		bit.part.CastShadow = bit.castShadow
		bit.part.LocalTransparencyModifier = 0
	end
	table.insert(bucket, entry)
end

local function shatter(b: Body, where: Vector3?)
	local at = where or b.root.Position
	local entry = b.pooled
	if entry then
		entry.pendingChunks = 0
		b.pooled = nil
		if entry.bar then
			entry.bar.Enabled = false
			(entry.bar :: any).Adornee = nil
		end
		entry.folder.Parent = nil
	end
	for _, bit in b.bits do
		local away = (bit.part.Position - at) * V3(1, 0.4, 1)
		local dir = if away.Magnitude > 0.2 then away.Unit else rng:NextUnitVector()
		bit.part.Color = bit.color
		bit.part.Material = bit.material
		bit.part.Parent = crowd.Parent
		if entry then
			entry.pendingChunks += 1
		end
		table.insert(chunks, {
			part = bit.part,
			v = dir * rng:NextNumber(12, 26) + V3(0, rng:NextNumber(24, 40), 0),
			spin = rng:NextUnitVector() * rng:NextNumber(4, 12),
			t = 0,
			life = rng:NextNumber(0.7, 1.05) * (if b.look == "furnace" then 1.7 else 1),
			size = bit.part.Size,
			owner = entry,
			bit = bit,
		})
	end
	Creatures.burst(at, if b.look == "furnace" then 90 else 26, b.k * 1.4)
	Sfx.play(if b.look == "imp" then "impPop" else "golemPop", { at = at })
	b.bits = {}
end

-- The foe you finished flies on, white-hot and tumbling, until it hits another one, leaves the ring or cools off.
local function fly(b: Body, dt: number, tClock: number): boolean
	local v = b.model:GetAttribute("Cannon") :: Vector3?
	if not v or not next(b.bits) then
		return false
	end
	local burst = b.model:GetAttribute("Burst") :: Vector3?
	if not b.flight then
		b.flight = 0
		for name, bit in b.bits do
			bit.part.Material = Neon
			bit.part.Color = if string.find(name, "glow") then P.White else P.Ember
			bit.part.CastShadow = false
		end
	end
	local t = (b.flight or 0) + dt
	b.flight = t
	local at = b.root.Position + v * t + V3(0, 15 * t - 26 * t * t, 0)
	local ring = Layout.Arenas.pit
	local outside = ((at - ring.center) * V3(1, 0, 1)).Magnitude > ring.radius
	local over = t >= Config.Cannon.Secs and not (outside and at.Y > Layout.LakeY and t < 1.5)
	if burst or over then
		shatter(b, burst or at)
		if outside and not burst then -- over the rail: the stands love it
			Creatures.burst(at, 60, 2.4)
			Creatures.onRingOut(at)
		end
		return true
	end
	fxPart.CFrame = CF(at)
	puffs.spark:Emit(3)
	local side = V3(0, 1, 0):Cross(v.Unit)
	poseBody = b
	poseFrame = CF(at) * CFrame.fromAxisAngle(side, t * 15) * b.root.CFrame.Rotation
	poses[b.look](b, emitPose, tClock, 0, 0)
	return true
end

---------------------------------------------------------------------------------------------------- lifecycle

local function remove(b: Body)
	bodies[b.model] = nil
	if b.pooled then
		local entry = b.pooled
		b.pooled = nil
		returnRig(entry)
		return
	end
	b.folder:Destroy()
	if b.bar then
		b.bar:Destroy()
	end
end

local function makeNameplate(parent: Instance, isHero: boolean): (BillboardGui, Frame)
	local gui = Instance.new("BillboardGui")
	gui.Name = "Plate"
	gui.Size = UDim2.fromScale(3.4, 0.42)
	gui.AlwaysOnTop = false
	gui.LightInfluence = 0
	gui.MaxDistance = 90
	gui.Enabled = false
	local back = Instance.new("Frame")
	back.Size = UDim2.fromScale(1, 1)
	back.BackgroundColor3 = rgb(38, 26, 40)
	back.BorderSizePixel = 0
	back.Parent = gui
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0.5, 0)
	c.Parent = back
	local fill = Instance.new("Frame")
	fill.AnchorPoint = V2(0, 0.5)
	fill.Position = UDim2.fromScale(0.03, 0.5)
	fill.Size = UDim2.fromScale(0.94, 0.6)
	fill.BorderSizePixel = 0
	fill.BackgroundColor3 = if isHero then P.Teal else P.Ember
	fill.Parent = back
	c:Clone().Parent = fill
	gui.Parent = parent
	return gui, fill
end

local function buildPooledRig(look: string): RigPool
	local folder = Instance.new("Model")
	folder.Name = look
	local bits: { [string]: Bit } = {}
	for _, e in PARTS[look] do
		local name = e[1]
		local tpl = templateOf(name)
		if tpl then
			local part = tpl:Clone()
			part.Anchored = true
			part.CanCollide = false
			part.CanQuery = false
			part.CanTouch = false
			local castShadow = not string.find(name, "glow")
			part.CastShadow = castShadow
			part.Parent = folder
			bits[name] = {
				part = part,
				tplSize = tpl.Size,
				off = (tpl:GetAttribute("Offset") :: Vector3?) or Vector3.zero,
				k = 1,
				color = part.Color,
				material = part.Material,
				baseColor = part.Color,
				baseMaterial = part.Material,
				castShadow = castShadow,
				scale = 1,
			}
		end
	end
	local bar, fill = makeNameplate(folder, false)
	return {
		look = look,
		folder = folder,
		bits = bits,
		bar = bar,
		fill = fill,
		pendingChunks = 0,
	}
end

prewarmPools = function()
	for _, spec in { { "imp", 4 }, { "golem", 3 }, { "brute", 2 } } do
		local look, count = spec[1] :: string, spec[2] :: number
		local bucket = rigPools[look]
		if not bucket then
			bucket = {}
			rigPools[look] = bucket
		end
		for _ = 1, count do
			table.insert(bucket, buildPooledRig(look))
		end
	end
end

local function adopt(inst: Instance, keep: (any) -> any)
	local t0 = os.clock()
	while not Creatures.ready and os.clock() - t0 < 25 do
		task.wait(0.05)
	end
	local model = inst :: Model
	-- A tag can reach the client before the children do.
	local root = model:WaitForChild("HumanoidRootPart", 5)
	local hum = model:WaitForChild("Humanoid", 5) :: Humanoid?
	if not (root and root:IsA("BasePart") and hum) or not Creatures.ready then
		return
	end
	local look = tostring(model:GetAttribute("Look"))
	if not poses[look] then
		look = "golem"
	end
	local k = (model:GetAttribute("Scale") :: number?) or 1
	local tint = (model:GetAttribute("Tint") :: Color3?) or W
	local ally = model:GetAttribute("Side") == "hero"
	local folder: Model
	local bits: { [string]: Bit }
	local bar: BillboardGui? = nil
	local fill: Frame? = nil
	local pooled: RigPool? = nil
	if POOLABLE[look] and not ally then
		local bucket = rigPools[look]
		local entry: RigPool
		if bucket and #bucket > 0 then
			entry = bucket[#bucket]
			bucket[#bucket] = nil
		else
			entry = buildPooledRig(look)
		end
		pooled = entry
		folder = entry.folder
		bits = entry.bits
		bar = entry.bar
		fill = entry.fill
		for _, bit in bits do
			bit.k = k
			bit.part.Size = bit.tplSize * k
			bit.part.CFrame = root.CFrame
			bit.part.Color = bit.baseColor
			bit.part.Material = bit.baseMaterial
			bit.part.CastShadow = bit.castShadow
			bit.part.LocalTransparencyModifier = 0
			bit.color = bit.baseColor
			bit.material = bit.baseMaterial
			bit.part.Parent = folder
		end
		if bar then
			bar.Size = UDim2.fromScale(3.4 * math.sqrt(k), 0.42)
			bar.StudsOffsetWorldSpace = V3(0, (if look == "imp" then 2.4 else 3) * k + 0.7, 0)
			bar.Adornee = root
			bar.Enabled = false
		end
		if fill then
			fill.Size = UDim2.fromScale(0.94, 0.6)
		end
	else
		folder = Instance.new("Model")
		folder.Name = look
		bits = {}
		for _, e in PARTS[look] do
			local name = e[1]
			local tpl = if ally or name ~= "smith_sash" then templateOf(name) else nil
			if ally then
				tpl = templateOf((string.gsub(name, "^smith_", "ally_"))) or tpl
			end
			if tpl then
				local part = tpl:Clone()
				part.Anchored = true
				part.CanCollide = false
				part.CanQuery = false
				part.CanTouch = false
				local castShadow = not string.find(name, "glow")
				part.CastShadow = castShadow
				part.Size = tpl.Size * k
				if name == "smith_body" then
					part.Color = if ally then ALLY_SHIRT else tint
				elseif name == "furnace_body" then
					part.Color = W:Lerp(tint, 0.4)
				end
				part.CFrame = root.CFrame
				part.Parent = folder
				bits[name] = {
					part = part,
					tplSize = tpl.Size,
					off = (tpl:GetAttribute("Offset") :: Vector3?) or Vector3.zero,
					k = k,
					color = part.Color,
					material = part.Material,
					baseColor = part.Color,
					baseMaterial = part.Material,
					castShadow = castShadow,
					scale = 1,
				}
			end
		end
		if look ~= "furnace" then
			bar, fill = makeNameplate(folder, ally)
			bar.Size = UDim2.fromScale(3.4 * math.sqrt(k), 0.42)
			bar.StudsOffsetWorldSpace =
				V3(0, (if look == "smith" then 3.6 elseif look == "imp" then 2.4 else 3) * k + 0.7, 0)
			bar.Adornee = root
		end
	end
	folder.Parent = crowd
	local b: Body = {
		model = model,
		root = root,
		hum = hum,
		look = look,
		k = k,
		bits = bits,
		folder = folder,
		stride = rng:NextNumber(0, 6),
		walk = 0,
		born = os.clock(),
		attackAt = -10,
		windUp = 0.3,
		hurtAt = -10,
		hp = hum.Health,
		seed = rng:NextNumber(0, 9),
		bar = bar,
		fill = fill,
		flash = false,
		tint = tint,
		clock = os.clock(),
		veil = 0,
		flight = nil,
		lit = false,
		ally = ally,
		barShown = false,
		lastHpFrac = -1,
		weaponGrip = nil,
		pooled = pooled,
	}
	bodies[model] = b
	if look ~= "dummy" and look ~= "smith" then
		Creatures.burst(root.Position - V3(0, 2 * k, 0), 14, k)
	end
	keep(function()
		if bodies[model] == b then
			if next(b.bits) and model:GetAttribute("Dead") then
				shatter(b)
			end
			remove(b)
		end
	end)
end

function Creatures.nearest(at: Vector3, range: number): BasePart?
	local best, bd = nil, range
	for _, b in bodies do
		if b.model:GetAttribute("Side") ~= "hero" and next(b.bits) then
			local d = (b.root.Position - at).Magnitude
			if d < bd then
				best, bd = b.root, d
			end
		end
	end
	return best
end

-- Bodies that stand between the lens and the fight turn to glass.
local glass: { [Instance]: boolean } = {}
function Creatures.clear(eye: Vector3, range: number)
	for key, b in bodies do
		local off = b.root.Position + V3(0, 1, 0) - eye
		local near = off.Magnitude < range + (if glass[key] then 1 else 0)
		if near ~= (glass[key] == true) then
			glass[key] = if near then true else nil
			for _, p in b.model:GetDescendants() do
				if p:IsA("BasePart") then
					p.LocalTransparencyModifier = if near then 0.85 else 0
				end
			end
			for _, bit in b.bits do
				(bit :: any).part.LocalTransparencyModifier = if near then 0.85 else 0
			end
		end
	end
end

-- Where the fight is: the average direction to every living foe, near ones counting most. Flat, in studs.
function Creatures.crowdFrom(at: Vector3, range: number): Vector3?
	local sum, weight = Vector3.zero, 0
	for _, b in bodies do
		if b.model:GetAttribute("Side") ~= "hero" and not b.model:GetAttribute("Dead") then
			local off = (b.root.Position - at) * V3(1, 0, 1)
			if off.Magnitude < range then
				local w = 1 / (8 + off.Magnitude)
				sum += off * w
				weight += w
			end
		end
	end
	return if weight > 0 then sum / weight else nil
end

function Creatures.start()
	local folder = Instance.new("Folder")
	folder.Name = "Creatures"
	folder.Parent = Workspace
	crowd = Instance.new("Model")
	crowd.Name = "Crowd"
	crowd.Parent = folder
	-- one dark outline round the whole crowd cuts every enemy out of the lava; only the hero is lit cold
	local rim = Instance.new("Highlight")
	rim.FillTransparency = 1
	rim.OutlineColor = Color3.fromRGB(22, 8, 26)
	rim.OutlineTransparency = 0
	rim.DepthMode = Enum.HighlightDepthMode.Occluded
	rim.Adornee = crowd
	rim.Parent = folder

	fxPart = Instance.new("Part")
	fxPart.Anchored = true
	fxPart.CanCollide = false
	fxPart.CanQuery = false
	fxPart.CanTouch = false
	fxPart.Transparency = 1
	fxPart.Size = V3(1.5, 1.5, 1.5)
	fxPart.Parent = folder
	puffs.spark = emitter({
		Texture = "rbxasset://textures/particles/sparkles_main.dds",
		Color = ColorSequence.new(P.Molten, P.Ember),
		LightEmission = 1,
		LightInfluence = 0,
		Brightness = 3,
		Speed = NumberRange.new(14, 38),
		Drag = 2,
		Acceleration = V3(0, -50, 0),
		SpreadAngle = V2(180, 180),
		Lifetime = NumberRange.new(0.3, 0.75),
		Rotation = NumberRange.new(0, 360),
	})
	puffs.spark.Parent = fxPart
	puffs.smoke = emitter({
		Texture = "rbxasset://textures/particles/smoke_main.dds",
		Color = ColorSequence.new(rgb(120, 80, 90)),
		Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(1, 1) }),
		Size = NumberSequence.new(1.6, 4),
		Speed = NumberRange.new(3, 9),
		SpreadAngle = V2(180, 180),
		Lifetime = NumberRange.new(0.5, 0.9),
		RotSpeed = NumberRange.new(-60, 60),
		Rotation = NumberRange.new(0, 360),
	})
	puffs.smoke.Parent = fxPart

	Dress.on("AnvilFoe", adopt :: any)
	Net.on("swing", function(d)
		local b = d.m and bodies[d.m]
		if b then
			b.attackAt = b.clock
			b.windUp = d.w or 0.3
			local mine = Players.LocalPlayer.Character
			local me = mine and mine:FindFirstChild("HumanoidRootPart") :: BasePart?
			if me and not b.ally and (me.Position - b.root.Position).Magnitude < 9 + 3 * b.k then
				b.lit = true -- about to hit you: it wears the danger colour until the blow lands
				for _, bit in b.bits do
					bit.part.Color = P.Danger
					bit.part.Material = Neon
				end
			end
		end
	end)
	Net.on("clang", function(d) -- a broken blow is never followed through
		local b = d.m and bodies[d.m]
		if b then
			b.attackAt = -10
		end
	end)
	Net.on("telegraph", function(d)
		local b = d.m and bodies[d.m]
		if b then
			b.attackAt = b.clock
			b.windUp = d.t
		end
	end)

	local lastChar: Model? = nil
	local cachedMe: BasePart? = nil
	RunService.RenderStepped:Connect(function(dt)
		table.clear(poseParts)
		table.clear(poseCfs)
		local cam = Workspace.CurrentCamera
		local camPos = if cam then cam.CFrame.Position else nil
		local step = dt * Creatures.slow
		local nowClock = os.clock()
		local mine = Players.LocalPlayer.Character
		if mine ~= lastChar then
			lastChar = mine
			local r = mine and mine:FindFirstChild("HumanoidRootPart")
			cachedMe = if r and r:IsA("BasePart") then r else nil
		elseif mine and not (cachedMe and cachedMe.Parent == mine) then
			local r = mine:FindFirstChild("HumanoidRootPart")
			cachedMe = if r and r:IsA("BasePart") then r else nil
		end
		local me = cachedMe
		for _, b in bodies do
			b.clock += step
			local t = b.clock
			if b.model:GetAttribute("Dead") or (b.hum.Health <= 0 and nowClock - b.born > 0.5) then
				if b.bar and b.barShown then
					b.bar.Enabled = false
					b.barShown = false
				end
				local flying = fly(b, dt, t)
				if not flying and next(b.bits) then
					shatter(b)
				end
				continue
			end
			if not b.root.Parent then
				continue
			end
			local rootPos = b.root.Position
			if me and camPos and (rootPos - me.Position).Magnitude < 24 then
				if b.look == "dummy" then
					-- a dummy between the camera and the hero turns to glass
					local eye, to = camPos, me.Position
					local ray = to - eye
					local along = (rootPos - eye):Dot(ray) / ray:Dot(ray)
					local gap = (eye + ray * math.clamp(along, 0, 1) - rootPos) * V3(1, 0.3, 1)
					local veil = if along > 0.05 and along < 0.93 and gap.Magnitude < 3.4 then 0.78 else 0
					if math.abs(veil - b.veil) > 0.002 then
						b.veil += (veil - b.veil) * math.min(1, dt * 12)
						if math.abs(veil - b.veil) <= 0.002 then
							b.veil = veil
						end
						for _, bit in b.bits do
							bit.part.LocalTransparencyModifier = b.veil
						end
					end
				elseif b.look == "furnace" then
					-- nobody stands inside a furnace
					local d = (me.Position - rootPos) * V3(1, 0, 1)
					local r = 1.9 * b.k + 1
					if d.Magnitude < r and d.Magnitude > 0.05 then
						me.CFrame += d.Unit * (r - d.Magnitude) * math.min(1, dt * 14)
					end
				end
			elseif b.look == "dummy" and b.veil > 0 then
				b.veil = 0
				for _, bit in b.bits do
					bit.part.LocalTransparencyModifier = 0
				end
			end
			if b.hum.Health < b.hp - 0.01 then
				b.hurtAt = t
				b.flash = true
				-- three smiths on one boss would leave it white for good, so big bodies only redden
				local big = b.look == "furnace"
				for _, bit in b.bits do
					bit.part.Color = if big then bit.color:Lerp(P.Ember, 0.45) else P.White
					if not big then
						bit.part.Material = Neon
					end
				end
			end
			b.hp = b.hum.Health
			local over = b.lit and t - b.attackAt >= b.windUp
			if over or (b.flash and t - b.hurtAt > 0.07) then
				b.flash = false
				b.lit = b.lit and not over
				for _, bit in b.bits do
					bit.part.Color = if b.lit then P.Danger else bit.color
					bit.part.Material = if b.lit then Neon else bit.material
				end
			end
			if b.bar and b.fill then
				local f = b.hum.Health / math.max(1, b.hum.MaxHealth)
				local wantBar = f < 0.995 and f > 0
				if wantBar ~= b.barShown then
					b.bar.Enabled = wantBar
					b.barShown = wantBar
				end
				if wantBar and math.abs(f - b.lastHpFrac) > 0.002 then
					b.lastHpFrac = f
					b.fill.Size = UDim2.fromScale(0.94 * f, 0.6)
				end
			end
			if camPos and (rootPos - camPos).Magnitude > 260 then
				continue
			end
			local v = b.root.AssemblyLinearVelocity
			local speed = math.sqrt(v.X * v.X + v.Z * v.Z) / b.k
			b.stride += speed * step
			b.walk += (math.clamp(speed / 9, 0, 1) - b.walk) * math.min(1, step * 9)
			local a = t - b.attackAt
			local wind = if a < b.windUp then out(a / b.windUp) else 0
			local hit = if a >= b.windUp and a < b.windUp + 0.35 then 1 - ((a - b.windUp) / 0.35) ^ 2 else 0
			local grow = math.clamp((nowClock - b.born) / 0.4, 0, 1)
			local rise = if grow < 1 and b.look ~= "dummy" then (grow - 1) * 3.2 * b.k + sin(grow * pi) * 1.4 else 0
			local flinch = math.max(0, 1 - (t - b.hurtAt) / 0.22)
			poseBody = b
			poseFrame = b.root.CFrame
				* CF(0, rise, flinch * 0.4)
				* ANG(flinch * 0.34, 0, flinch * sin(b.seed * 40 + b.hurtAt) * 0.2)
			poses[b.look](b, emitPose, t, wind, hit)
		end
		poseBody = nil
		for i = #chunks, 1, -1 do
			local c = chunks[i]
			c.t += step
			if c.t >= c.life then
				table.remove(chunks, i)
				local owner = c.owner
				if owner then
					c.part.Parent = owner.folder
					owner.pendingChunks -= 1
					if owner.pendingChunks <= 0 then
						returnRig(owner)
					end
				else
					c.part:Destroy()
				end
			else
				c.v += V3(0, -95 * step, 0)
				local f = c.t / c.life
				local n = #poseParts + 1
				poseParts[n] = c.part
				poseCfs[n] = (c.part.CFrame.Rotation * ANG(c.spin.X * step, c.spin.Y * step, c.spin.Z * step))
					+ c.part.Position
					+ c.v * step
				if f > 0.55 then
					c.part.Size = c.size * math.max(0.05, 1 - (f - 0.55) / 0.45)
				end
			end
		end
		if #poseParts > 0 then
			Workspace:BulkMoveTo(poseParts, poseCfs, Enum.BulkMoveMode.FireCFrameChanged)
		end
	end)
end

return Creatures
