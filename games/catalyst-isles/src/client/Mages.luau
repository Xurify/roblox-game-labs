--!strict
-- Porcelain mages: sculpted bodies for every bot and boss, a costume for every player, all animated here.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Art = require(script.Parent.Art)
local Mesh = require(script.Parent.Kit.Mesh)
local Motion = require(script.Parent.Kit.Motion)
local Scenery = require(script.Parent.Scenery)
local Theme = require(script.Parent.Theme)

local LocalPlayer = Players.LocalPlayer
local Mages = {}

type Builder = Mesh.Builder
local V3 = Vector3.new
local C = Art.rgb
local rad, sin, cos, pi = math.rad, math.sin, math.cos, math.pi

local T: { [string]: MeshPart } = {}
local folder: Folder

-- Sculpting ---------------------------------------------------------------------------------------------

type House = { cloth: Color3, trim: Color3, dark: Color3 }
local HOUSES: { House } = {
	{ cloth = C(38, 88, 178), trim = C(246, 241, 230), dark = C(20, 42, 96) },
	{ cloth = C(214, 66, 132), trim = C(250, 232, 226), dark = C(118, 26, 78) },
	{ cloth = C(36, 152, 156), trim = C(244, 240, 222), dark = C(14, 78, 92) },
	{ cloth = C(222, 140, 52), trim = C(250, 238, 214), dark = C(128, 62, 26) },
}

-- Cloth that hangs in folds: a ring whose radius ripples more towards the hem.
local function folds(y: number, r: number, depth: number, n: number, lean: number?): { Vector3 }
	local out: { Vector3 } = {}
	local sides = n * 3
	for i = 1, sides do
		local t = -i / sides * 2 * pi
		local k = r * (1 + depth * cos(t * n))
		out[i] = V3(cos(t) * k, y + depth * 0.5 * sin(t * n), sin(t) * k * 0.88 + (lean or 0))
	end
	return out
end

local function robe(h: House): Builder
	local b = Mesh.new()
	b:loft({
		folds(0.1, 1.5, 0.16, 7, 0.3),
		folds(0.5, 1.38, 0.14, 7, 0.22),
		folds(0.62, 1.34, 0.14, 7, 0.2),
		folds(0.78, 1.28, 0.12, 7, 0.17),
		folds(1.5, 0.98, 0.08, 7, 0.06),
		folds(2.1, 0.74, 0.03, 7),
		folds(2.7, 0.82, 0.01, 7),
		folds(3.2, 0.72, 0, 7),
		folds(3.5, 0.4, 0, 7),
	}, { h.trim, h.trim, Art.Gold, h.cloth, h.cloth, h.cloth, h.cloth, h.cloth, h.dark })
	-- Sash with a hanging tail and a gold clasp.
	b:lathe(
		{ Vector2.new(0.72, 1.9), Vector2.new(0.86, 1.98), Vector2.new(0.86, 2.2), Vector2.new(0.74, 2.28) },
		14,
		nil,
		h.trim
	)
	b:plainBox(V3(0.42, 1.15, 0.1), CFrame.new(0.42, 1.36, -0.94) * CFrame.Angles(rad(-14), 0, rad(-7)), h.trim)
	b:plainBox(V3(0.42, 0.14, 0.12), CFrame.new(0.5, 0.86, -1.08) * CFrame.Angles(rad(-14), 0, rad(-7)), Art.Gold)
	b:lathe(
		{ Vector2.new(0, 0), Vector2.new(0.22, 0.02), Vector2.new(0.17, 0.12), Vector2.new(0, 0.15) },
		8,
		CFrame.new(0.34, 2.08, -0.76) * CFrame.Angles(rad(-90), 0, 0),
		Art.Gold
	)
	-- Pointed shoulder cape, cut like roof tiles.
	b:loft({
		folds(2.62, 1.3, 0.14, 8),
		folds(2.74, 1.26, 0.12, 8),
		folds(3.2, 0.92, 0.04, 8),
		folds(3.62, 0.46, 0, 8),
	}, { Art.Gold, h.dark, h.dark, h.cloth }, false, false)
	b:shade({ low = 0.62, high = 1.08, under = 0.35, grain = 0.03, tint = C(40, 60, 120) })
	return b
end

-- A porcelain face: calm brows, big glazed eyes, one gold repair.
local function mask(b: Builder, at: CFrame, w: number, stern: boolean)
	local white = C(255, 251, 242)
	b:blob(V3(1.12, 1.34, 0.56) * w, 2, at, white, function(d)
		return 1
			+ (if d.Y < -0.4 then -0.12 * (-d.Y - 0.4) else 0)
			+ (if d.Z < -0.7 and math.abs(d.X) < 0.18 then 0.06 else 0)
	end)
	for _, s in { -1, 1 } do
		b:blob(
			V3(0.25, if stern then 0.2 else 0.36, 0.12) * w,
			1,
			at * CFrame.new(0.24 * s * w, 0.06 * w, -0.245 * w),
			C(18, 26, 52)
		)
		b:blob(
			V3(0.08, 0.1, 0.06) * w,
			0,
			at * CFrame.new((0.24 * s + 0.05) * w, 0.14 * w, -0.302 * w),
			C(255, 255, 255)
		)
		b:tube(
			Mesh.curve({
				at * V3(0.1 * s * w, (if stern then 0.2 else 0.32) * w, -0.27 * w),
				at * V3(0.26 * s * w, (if stern then 0.36 else 0.39) * w, -0.25 * w),
				at * V3(0.42 * s * w, (if stern then 0.44 else 0.32) * w, -0.18 * w),
			}, 2),
			0.03 * w,
			4,
			C(31, 79, 168)
		)
		b:blob(V3(0.18, 0.12, 0.06) * w, 0, at * CFrame.new(0.36 * s * w, -0.2 * w, -0.215 * w), C(238, 120, 150))
	end
	b:blob(V3(0.18, 0.06, 0.06) * w, 0, at * CFrame.new(0, -0.32 * w, -0.255 * w), C(190, 60, 90))
	b:tube({
		at * V3(-0.16 * w, 0.64 * w, -0.1 * w),
		at * V3(-0.1 * w, 0.5 * w, -0.2 * w),
		at * V3(-0.2 * w, 0.42 * w, -0.23 * w),
		at * V3(-0.14 * w, 0.3 * w, -0.265 * w),
		at * V3(-0.08 * w, 0.24 * w, -0.28 * w),
	}, 0.022 * w, 3, Art.Gold)
end

local HATS: { (Builder, House) -> () } = {
	-- Astronomer: a tall bent cone with gold stars.
	function(b, h)
		local path = Mesh.curve({ V3(0, 0.36, 0.02), V3(0, 1.05, 0.1), V3(0.1, 1.75, 0.36), V3(0.34, 2.15, 0.86) }, 3)
		b:tube(path, function(t)
			return 0.78 * (1 - t) ^ 0.85 + 0.05
		end, 12, h.cloth)
		b:lathe(
			{ Vector2.new(0.7, 0.28), Vector2.new(1.62, 0.12), Vector2.new(1.66, 0.2), Vector2.new(0.74, 0.46) },
			18,
			CFrame.Angles(rad(-5), 0, 0),
			h.cloth
		)
		b:lathe(
			{ Vector2.new(0.76, 0.4), Vector2.new(0.84, 0.44), Vector2.new(0.78, 0.66), Vector2.new(0.68, 0.66) },
			14,
			nil,
			Art.Gold
		)
		b:blob(V3(0.26, 0.26, 0.26), 0, CFrame.new(0.36, 2.18, 0.92), Art.Gold)
	end,
	-- Gardener: a wide sun hat heaped with blossom.
	function(b, h)
		b:lathe(
			{
				Vector2.new(0.6, 0.2),
				Vector2.new(1.35, 0.14),
				Vector2.new(1.95, -0.08),
				Vector2.new(2, 0),
				Vector2.new(1.3, 0.28),
				Vector2.new(0.82, 0.44),
				Vector2.new(0.76, 0.78),
				Vector2.new(0.42, 1.02),
				Vector2.new(0, 1.06),
			},
			18,
			CFrame.Angles(rad(-7), 0, rad(3)),
			{ h.trim, h.trim, Art.Gold, h.trim, h.trim, h.cloth, h.trim, h.trim, h.trim }
		)
		for i = 0, 5 do
			local a = i / 6 * 2 * pi + 0.4
			b:blob(
				V3(0.5, 0.4, 0.5),
				0,
				CFrame.new(cos(a) * 0.9, 0.5, sin(a) * 0.9),
				if i % 2 == 0 then h.cloth else C(255, 150, 190)
			)
		end
	end,
	-- Tide keeper: a shell helm with a swept fin.
	function(b, h)
		b:lathe({
			Vector2.new(0.92, 0.05),
			Vector2.new(1.12, 0.12),
			Vector2.new(1.08, 0.3),
			Vector2.new(0.94, 0.62),
			Vector2.new(0.66, 0.96),
			Vector2.new(0.3, 1.14),
			Vector2.new(0, 1.18),
		}, 16, nil, { Art.Gold, Art.Gold, h.cloth, h.cloth, h.cloth, h.trim, h.trim })
		local fin = {
			Vector2.new(-0.9, -0.2),
			Vector2.new(0.5, -0.3),
			Vector2.new(1.3, 0.5),
			Vector2.new(1.5, 1.2),
			Vector2.new(0.5, 0.95),
			Vector2.new(-0.4, 0.6),
		}
		b:extrude(fin, 0.14, 0.05, CFrame.new(0, 0.92, 0.1) * CFrame.Angles(0, rad(-90), 0), h.trim)
		for _, s in { -1, 1 } do
			b:lathe(
				{ Vector2.new(0, 0), Vector2.new(0.36, 0.04), Vector2.new(0.24, 0.2), Vector2.new(0, 0.24) },
				10,
				CFrame.new(0.98 * s, 0.24, 0) * CFrame.Angles(0, 0, rad(-90 * s)),
				Art.Gold
			)
		end
	end,
	-- Kiln master: a stout chimney hat between two curled horns.
	function(b, h)
		b:lathe(
			{
				Vector2.new(0.86, 0.1),
				Vector2.new(1.12, 0.14),
				Vector2.new(1.08, 0.36),
				Vector2.new(0.82, 0.42),
				Vector2.new(0.74, 1),
				Vector2.new(0.92, 1.1),
				Vector2.new(0.94, 1.34),
				Vector2.new(0.66, 1.36),
				Vector2.new(0.56, 1.1),
				Vector2.new(0, 1.06),
			},
			14,
			nil,
			{ h.dark, h.cloth, h.cloth, h.cloth, h.cloth, Art.Gold, Art.Gold, h.dark, C(255, 122, 50), C(255, 190, 90) }
		)
		for _, s in { -1, 1 } do
			b:tube(
				Mesh.curve(
					{ V3(0.9 * s, 0.2, 0), V3(1.5 * s, 0.3, 0.1), V3(1.72 * s, 0.86, 0), V3(1.4 * s, 1.3, -0.24) },
					3
				),
				function(t)
					return 0.26 * (1 - t) + 0.05
				end,
				6,
				h.trim
			)
		end
	end,
}

local function head(i: number): Builder
	local h = HOUSES[i]
	local b = Mesh.new()
	b:blob(V3(1.36, 1.36, 1.3), 1, CFrame.new(0, 0, 0.06), h.dark)
	mask(b, CFrame.new(0, -0.06, -0.52), 1, false)
	b:add(
		(function()
			local hat = Mesh.new()
			HATS[i](hat, h)
			return hat
		end)(),
		CFrame.new(0, 0.32, 0.08)
	)
	b:shade({ low = 0.8, high = 1.06, under = 0.4, grain = 0.02, tint = C(40, 60, 120) })
	return b
end

-- A gauntlet: glazed cuff, gold rim, rounded fist with chunky fingers reaching forward (-Z).
local function gauntlet(trim: Color3): Builder
	local b = Mesh.new()
	local back = CFrame.Angles(rad(-90), 0, 0)
	b:lathe({
		Vector2.new(0.3, -0.95),
		Vector2.new(0.66, -0.92),
		Vector2.new(0.7, -0.78),
		Vector2.new(0.46, -0.42),
		Vector2.new(0.42, -0.1),
		Vector2.new(0.3, 0.05),
	}, 10, back, { Art.DeepCobalt, Art.Gold, Art.Gold, trim, trim, trim })
	b:blob(V3(0.98, 0.84, 1), 1, CFrame.new(0, 0, -0.2), Art.Porcelain)
	for i = -1, 1 do
		local x = i * 0.31
		b:tube(Mesh.curve({ V3(x, 0.1, -0.42), V3(x * 1.15, 0.12, -0.86), V3(x * 1.2, -0.14, -1.08) }, 2), function(t)
			return 0.18 - t * 0.05
		end, 6, Art.Porcelain)
	end
	b:tube(Mesh.curve({ V3(-0.4, 0, -0.1), V3(-0.66, 0, -0.42), V3(-0.52, -0.06, -0.72) }, 2), 0.15, 6, Art.Porcelain)
	b:lathe(
		{ Vector2.new(0.4, 0), Vector2.new(0.44, 0.08), Vector2.new(0.3, 0.16) },
		10,
		CFrame.new(0, 0.34, -0.14),
		Art.Gold
	)
	b:shade({ low = 0.78, high = 1.08, under = 0.3, grain = 0.02, tint = C(40, 60, 120) })
	return b
end

local function gem(): Builder
	local b = Mesh.new()
	b:lathe({
		Vector2.new(0, -0.34),
		Vector2.new(0.3, -0.05),
		Vector2.new(0.3, 0.1),
		Vector2.new(0.16, 0.3),
		Vector2.new(0, 0.36),
	}, 6, nil, C(255, 255, 255))
	b:shade({ low = 0.7, high = 1.15, under = 0.1, grain = 0 })
	return b
end

-- Weather giants: a cracked porcelain cuirass drifting over a whirl of its own shards.
local function giantBody(): Builder
	local b = Mesh.new()
	local shell = Art.Porcelain
	b:loft({
		folds(1.5, 0.42, 0.1, 6),
		folds(2, 0.86, 0.06, 6),
		folds(2.8, 1.5, 0.04, 6),
		folds(3.5, 1.62, 0.03, 6),
		folds(3.95, 1.1, 0, 6),
		folds(4.1, 0.6, 0, 6),
	}, { Art.Gold, shell, shell, shell, shell, Art.Gold })
	for _, s in { -1, 1 } do
		b:blob(
			V3(1.7, 1.3, 1.6),
			2,
			CFrame.new(1.75 * s, 3.7, 0) * CFrame.Angles(0, 0, rad(-18 * s)),
			shell,
			Mesh.rough(0.1, 2, 4)
		)
		b:lathe(
			{ Vector2.new(0.66, 0), Vector2.new(0.76, 0.1), Vector2.new(0.5, 0.2) },
			14,
			CFrame.new(1.95 * s, 4.16, 0) * CFrame.Angles(0, 0, rad(-18 * s)),
			Art.Gold
		)
		b:tube(Mesh.curve({ V3(1.9 * s, 4.3, 0.1), V3(2.3 * s, 4.9, 0.2), V3(2.25 * s, 5.5, 0) }, 4), function(t)
			return 0.24 * (1 - t) + 0.02
		end, 7, Art.Cobalt)
	end
	for i = 0, 4 do
		local a = -pi / 2 + (i - 2) * 0.42
		local r = 1.52
		b:tube({
			V3(cos(a) * (r + 0.05), 3.7 - math.abs(i - 2) * 0.1, sin(a) * r * 0.88),
			V3(cos(a + 0.1) * (r + 0.05), 3.3, sin(a + 0.1) * r * 0.88),
			V3(cos(a - 0.06) * (r - 0.02), 2.95, sin(a - 0.06) * r * 0.9),
			V3(cos(a + 0.08) * (r - 0.36), 2.4, sin(a + 0.08) * r * 0.72),
		}, 0.05, 5, Art.Gold)
	end
	b:lathe({
		Vector2.new(0, 0),
		Vector2.new(0.56, 0),
		Vector2.new(0.62, 0.16),
		Vector2.new(0.42, 0.24),
		Vector2.new(0, 0.24),
	}, 18, CFrame.new(0, 3.35, -1.36) * CFrame.Angles(rad(-86), 0, 0), Art.Gold)
	b:shade({ low = 0.62, high = 1.06, under = 0.4, grain = 0.05, tint = C(40, 60, 120) })
	return b
end
local function giantHead(): Builder
	local b = Mesh.new()
	b:blob(V3(1.7, 1.7, 1.5), 2, CFrame.new(0, 0, 0.2), Art.DeepCobalt)
	mask(b, CFrame.new(0, -0.05, -0.5), 1.35, true)
	for i = -2, 2 do
		local a = i * 0.42
		b:tube(
			Mesh.curve({
				V3(sin(a) * 0.8, cos(a) * 0.7, 0.05),
				V3(sin(a) * 1.35, cos(a) * 1.3, 0.1),
				V3(sin(a) * 1.7, cos(a) * (2.1 - math.abs(i) * 0.28), 0.32),
			}, 4),
			function(t)
				return 0.2 * (1 - t) + 0.02
			end,
			7,
			if i % 2 == 0 then Art.Gold else Art.Porcelain
		)
	end
	b:lathe(
		{ Vector2.new(0.86, 0), Vector2.new(0.98, 0.1), Vector2.new(0.86, 0.26) },
		18,
		CFrame.new(0, 0.5, 0.05),
		Art.Gold
	)
	b:shade({ low = 0.75, high = 1.06, under = 0.4, grain = 0.02, tint = C(40, 60, 120) })
	return b
end

-- A chip of glazed tile.
local function chip(seed: number): Builder
	local b = Mesh.new()
	local r = Random.new(seed)
	local pts = {}
	local n = 4 + seed % 2
	for i = 1, n do
		local a = i / n * 2 * pi + r:NextNumber(-0.3, 0.3)
		pts[i] = Vector2.new(cos(a), sin(a)) * r:NextNumber(0.35, 0.62)
	end
	b:extrude(pts, 0.18, 0.04, nil, C(255, 252, 244))
	return b
end

local function iceBlock(): Builder
	local b = Mesh.new()
	for i = 0, 6 do
		local a = i / 7 * 2 * pi
		local h = 3 + (i * 37 % 5) * 0.45
		b:lathe(
			{ Vector2.new(0.75, 0), Vector2.new(0.8, h * 0.6), Vector2.new(0.4, h * 0.88), Vector2.new(0, h) },
			5,
			CFrame.new(cos(a) * 1, -0.1, sin(a) * 1) * CFrame.Angles(sin(a) * 0.16, a, -cos(a) * 0.16),
			C(196, 238, 255)
		)
	end
	b:shade({ low = 0.75, high = 1.1, under = 0.1, grain = 0.06 })
	return b
end

-- Player costume pieces, sized for a two-stud-wide torso.
local function coat(h: House): Builder
	local b = Mesh.new()
	b:loft({
		folds(-1.95, 1.62, 0.15, 7, 0.22),
		folds(-1.72, 1.56, 0.14, 7, 0.2),
		folds(-1.6, 1.52, 0.13, 7, 0.18),
		folds(-1.0, 1.3, 0.09, 7, 0.08),
		folds(-0.55, 1.14, 0.03, 7),
		folds(0.2, 1.2, 0.01, 7),
		folds(0.8, 1.16, 0, 7),
		folds(1.02, 0.56, 0, 7),
	}, { h.trim, h.trim, Art.Gold, h.cloth, h.cloth, h.cloth, h.cloth, h.dark }, false, false)
	b:loft({
		folds(-1.95, 1.56, 0.15, 7, 0.22),
		folds(-0.55, 1.06, 0.03, 7),
	}, h.dark, false, true)
	b:lathe(
		{ Vector2.new(1.1, -0.74), Vector2.new(1.26, -0.66), Vector2.new(1.26, -0.38), Vector2.new(1.12, -0.3) },
		22,
		nil,
		h.trim
	)
	b:lathe(
		{ Vector2.new(0, 0), Vector2.new(0.32, 0.02), Vector2.new(0.24, 0.14), Vector2.new(0, 0.18) },
		14,
		CFrame.new(0, -0.52, 1.08) * CFrame.Angles(rad(90), 0, 0),
		Art.Gold
	)
	b:loft({
		folds(0.28, 1.74, 0.13, 8),
		folds(0.42, 1.7, 0.11, 8),
		folds(0.9, 1.2, 0.04, 8),
		folds(1.2, 0.6, 0, 8),
	}, { Art.Gold, h.trim, h.dark, h.cloth }, false, false)
	b:shade({ low = 0.66, high = 1.08, under = 0.35, grain = 0.03, tint = C(40, 60, 120) })
	return b
end
local function cape(h: House): Builder
	local b = Mesh.new()
	local rows = 5
	local cols = 6
	local grid: { { number } } = {}
	for back = 0, 1 do
		for r = 0, rows do
			local t = r / rows
			local row = {}
			for c = 0, cols do
				local u = c / cols * 2 - 1
				local w = 0.72 + t * 0.72
				local z = cos(u * 9) * 0.12 * t + t * t * 0.5 + (1 - u * u) * 0.18 + back * -0.06
				local y = -t * 3.1 - (if r == rows then (if c % 2 == 0 then 0.16 else -0.1) else 0)
				local col = if back == 1
					then h.dark
					elseif r >= rows - 1 then Art.Gold
					elseif r == rows - 2 then h.trim
					else h.cloth
				row[c + 1] = b:vert(V3(u * w, y, z), col)
			end
			grid[back * 10 + r + 1] = row
		end
		for r = 1, rows do
			local a, d = grid[back * 10 + r], grid[back * 10 + r + 1]
			for c = 1, cols do
				if back == 0 then
					b:quad(a[c], d[c], d[c + 1], a[c + 1])
				else
					b:quad(a[c + 1], d[c + 1], d[c], a[c])
				end
			end
		end
	end
	b:shade({ low = 0.72, high = 1.05, under = 0.1, grain = 0.02, tint = C(40, 60, 120) })
	return b
end

function Mages.build()
	local jobs: { [string]: () -> MeshPart? } = {}
	local plastic = Enum.Material.SmoothPlastic
	for i, h in HOUSES do
		jobs[`robe{i}`] = function()
			return robe(h):build({ smooth = 50, material = plastic })
		end
		jobs[`head{i}`] = function()
			return head(i):build({ smooth = 46, material = plastic, reflectance = 0.03, shadow = false })
		end
		jobs[`hand{i}`] = function()
			return gauntlet(h.cloth):build({ smooth = 50, material = plastic, reflectance = 0.05, shadow = false })
		end
	end
	jobs.gem = function()
		return gem():build({ smooth = 0, material = Enum.Material.Glass, reflectance = 0.15, shadow = false })
	end
	jobs.giantBody = function()
		return giantBody():build({ smooth = 48, material = plastic, reflectance = 0.04 })
	end
	jobs.giantHead = function()
		return giantHead():build({ smooth = 46, material = plastic, reflectance = 0.04, shadow = false })
	end
	jobs.ice = function()
		return iceBlock():build({ smooth = 0, material = Enum.Material.Glass, shadow = false })
	end
	for i = 1, 4 do
		jobs[`chip{i}`] = function()
			return chip(i):build({ smooth = 20, material = plastic, reflectance = 0.08, shadow = false })
		end
	end
	jobs.coat = function()
		return coat(HOUSES[1]):build({ smooth = 50, material = plastic })
	end
	jobs.cape = function()
		return cape({ cloth = C(214, 66, 132), trim = Art.Porcelain, dark = C(118, 26, 78) }):build({
			smooth = 60,
			material = plastic,
			shadow = false,
		})
	end
	jobs.hat = function()
		local b = Mesh.new()
		HATS[1](b, HOUSES[1])
		b:shade({ low = 0.8, high = 1.08, under = 0.4, grain = 0.02, tint = C(40, 60, 120) })
		return b:build({ smooth = 46, material = plastic })
	end
	for k, v in Mesh.all(jobs) do
		T[k] = v
	end
end
function Mages.template(name: string): MeshPart?
	return T[name]
end

-- Fragments ---------------------------------------------------------------------------------------------

type Bit = { part: MeshPart, vel: Vector3, spin: Vector3, born: number, life: number, floor: number, size: Vector3 }
local bits: { Bit } = {}
-- Tile chips that burst out, bounce once or twice and shrink away.
-- Spent chips are parked out of sight and thrown again.
local chipShelf: { [string]: { MeshPart } } = {}
function Mages.chips(at: Vector3, count: number, color: Color3, power: number, size: number?, floorY: number?)
	for _ = 1, math.min(count, 48 - #bits) do
		local name = `chip{math.random(1, 4)}`
		local t = T[name]
		if not t then
			return
		end
		local shelf = chipShelf[name]
		local p = shelf and table.remove(shelf) or t:Clone()
		p.Name = name
		local k = (size or 1) * (0.5 + math.random() * 0.8)
		p.Size = t.Size * k
		p.Color = if math.random() < 0.25 then Art.Gold else color
		p.CastShadow = false
		p.CanQuery = false
		p.Anchored = true
		p.CFrame = CFrame.new(at) * CFrame.Angles(math.random() * 6, math.random() * 6, 0)
		p.Parent = folder
		local a = math.random() * 2 * pi
		local out = power * (0.35 + math.random() * 0.75)
		table.insert(bits, {
			part = p,
			vel = V3(cos(a) * out, power * (0.5 + math.random() * 0.9), sin(a) * out),
			spin = V3(math.random(-12, 12), math.random(-12, 12), math.random(-12, 12)),
			born = os.clock(),
			life = 0.9 + math.random() * 0.7,
			floor = floorY or 0,
			size = p.Size,
		})
	end
end
local function stepBits(dt: number)
	for i = #bits, 1, -1 do
		local b = bits[i]
		local age = (os.clock() - b.born) / b.life
		if age >= 1 then
			b.part.CFrame = CFrame.new(0, -900, 0)
			local shelf = chipShelf[b.part.Name] or {}
			chipShelf[b.part.Name] = shelf
			table.insert(shelf, b.part)
			bits[i] = bits[#bits]
			bits[#bits] = nil
		else
			b.vel += V3(0, -95 * dt, 0)
			local cf = b.part.CFrame
			local p = cf.Position + b.vel * dt
			if p.Y < b.floor + 0.15 and b.vel.Y < 0 and p.Y > b.floor - 2 then
				p = V3(p.X, b.floor + 0.15, p.Z)
				b.vel = V3(b.vel.X * 0.5, -b.vel.Y * 0.35, b.vel.Z * 0.5)
				b.spin *= 0.5
			end
			local s = b.spin * dt
			b.part.CFrame = CFrame.new(p) * CFrame.Angles(s.X, s.Y, s.Z) * cf.Rotation
			if age > 0.7 then
				b.part.Size = b.size * ((1 - age) / 0.3)
			end
		end
	end
end

-- Nameplates --------------------------------------------------------------------------------------------

type Plate = {
	gui: BillboardGui,
	set: (number, boolean?) -> (),
	aura: ImageLabel,
	disc: ImageLabel,
	auraName: string,
	shownUntil: number,
	card: GuiObject,
	small: TextLabel,
	halo: UIStroke,
	scale: UIScale,
	name: string,
	seen: number,
	want: number,
	full: boolean,
}
local function nameplate(model: Model, root: BasePart, scale: number): Plate
	local g = Instance.new("BillboardGui")
	g.Name = "Plate"
	g.Adornee = root
	g.StudsOffsetWorldSpace = V3(0, 4.8 * scale, 0)
	g.LightInfluence = 0
	g.MaxDistance = 130
	g.ResetOnSpawn = false
	g.Enabled = false
	g.Parent = LocalPlayer:FindFirstChildOfClass("PlayerGui")
	local name = tostring(model:GetAttribute("DisplayName") or "")
	g.Size = UDim2.fromOffset(200, 60)
	local card = Theme.plate(g, "shard", UDim2.fromOffset(196, 56), UDim2.fromScale(0.5, 0.5), Vector2.new(0.5, 0.5))
	Theme.text(
		card,
		{
			text = name,
			size = 20,
			font = Theme.Bold,
			color = Theme.Ink,
			box = UDim2.new(1, -66, 0, 24),
			pos = UDim2.fromOffset(50, 6),
		} :: any
	)
	-- Everyone but the target gets only this: a name in the air, no card.
	local small = Theme.text(
		g,
		{
			name = "Small",
			text = name,
			size = 20,
			font = Theme.Bold,
			color = Theme.Ink,
			box = UDim2.fromScale(1, 1),
			align = Enum.TextXAlignment.Center,
			halo = true,
		} :: any
	)
	local zoom = Instance.new("UIScale")
	zoom.Parent = small
	local set = Theme.bar(card, UDim2.new(1, -66, 0, 14), UDim2.fromOffset(50, 32), Theme.Pink)
	local disc = Theme.image(g, "disc", UDim2.fromOffset(54, 54), UDim2.new(0, 26, 0.5, 0), nil, Vector2.new(0.5, 0.5))
	local aura = Theme.glyph(disc, "Fire", 34, UDim2.new(0.5, 0, 0.5, -1), nil, Vector2.new(0.5, 0.5))
	disc.Visible = false
	return {
		gui = g,
		set = set,
		aura = aura,
		disc = disc,
		auraName = "",
		shownUntil = 0,
		card = card,
		small = small,
		halo = small:FindFirstChildOfClass("UIStroke") :: UIStroke,
		scale = zoom,
		name = name,
		seen = 0,
		want = 0,
		full = false,
	}
end

-- Rigs --------------------------------------------------------------------------------------------------

type Hand = {
	part: MeshPart,
	gem: MeshPart,
	side: number,
	castAt: number,
	aim: Vector3,
	element: string,
	glow: ParticleEmitter?,
}
type Rig = {
	model: Model,
	root: BasePart,
	scale: number,
	house: number,
	boss: boolean,
	body: MeshPart,
	head: MeshPart,
	hands: { Hand },
	shadow: Part?,
	shadowDecal: Decal?,
	chips: { MeshPart },
	pos: Vector3,
	vel: Vector3,
	yaw: number,
	seed: number,
	hurtAt: number,
	hurtDir: Vector3,
	tumble: number,
	shown: boolean,
	bornAt: number,
	cheerAt: number,
	panicTill: number,
	plate: Plate?,
	trail: Trail?,
	ice: MeshPart?,
	flashed: boolean,
}
local rigs: { [Model]: Rig } = {}
local byId: { [string]: Rig } = {}

local GLOW = NumberSequence.new({
	NumberSequenceKeypoint.new(0, 0.55),
	NumberSequenceKeypoint.new(0.4, 0.4),
	NumberSequenceKeypoint.new(1, 0),
})
local function glow(parent: Instance, scale: number): ParticleEmitter
	local e = Instance.new("ParticleEmitter")
	e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	e.Size = GLOW
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(1, 1) })
	e.LightEmission = 0.5
	e.Lifetime = NumberRange.new(0.35, 0.7)
	e.Speed = NumberRange.new(0.4, 1.4 * scale)
	e.SpreadAngle = Vector2.new(180, 180)
	e.Rate = 7
	e.LockedToPart = false
	e.Parent = parent
	return e
end

local function put(template: string, color: Color3?, scale: number): MeshPart
	local p = T[template]:Clone()
	p.Size = T[template].Size * scale
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	if color then
		p.Color = color
	end
	p.Parent = folder
	return p
end
local function place(p: MeshPart, cf: CFrame, scale: number)
	p.CFrame = cf * CFrame.new(((p:GetAttribute("Offset") :: Vector3?) or Vector3.zero) * scale)
end

local function houseOf(model: Model): number
	local team = tonumber(model:GetAttribute("Team")) or 0
	if team == 1 then
		return 3
	elseif team == 2 then
		return 2
	end
	local id = tostring(model:GetAttribute("Combatant") or model.Name)
	return (tonumber(string.match(id, "%d+")) or #id) % #HOUSES + 1
end

local function addRig(model: Model)
	if rigs[model] or Players:GetPlayerFromCharacter(model) then
		return
	end
	local root = model:WaitForChild("HumanoidRootPart", 5)
	if not root or not root:IsA("BasePart") or rigs[model] or not model.Parent then
		return
	end
	local scale = tonumber(model:GetAttribute("Scale")) or 1
	local boss = model:GetAttribute("Boss") == true or scale > 1.5
	local house = houseOf(model)
	local tint: Color3? = nil
	if boss then
		tint = Art.Porcelain:Lerp(Art.element(tostring(model:GetAttribute("Left") or "")), 0.42)
	end
	local shadow = Scenery.shadow(root.CFrame, 3.6 * scale, 3.6 * scale, folder)
	local rig: Rig = {
		model = model,
		root = root,
		scale = scale,
		house = house,
		boss = boss,
		body = put(if boss then "giantBody" else `robe{house}`, tint, scale),
		head = put(if boss then "giantHead" else `head{house}`, tint, scale),
		hands = {},
		shadow = shadow,
		shadowDecal = if shadow then shadow:FindFirstChildOfClass("Decal") else nil,
		chips = {},
		pos = root.Position,
		vel = Vector3.zero,
		yaw = 0,
		seed = math.random() * 20,
		hurtAt = 0,
		hurtDir = Vector3.zero,
		tumble = 0,
		shown = true,
		bornAt = os.clock(),
		cheerAt = -10,
		panicTill = 0,
		plate = nil,
		trail = nil,
		ice = nil,
		flashed = false,
	}
	for i, side in { -1, 1 } do
		local h = put(`hand{if boss then 1 else house}`, tint, scale * (if boss then 1.35 else 1))
		local g = put("gem", nil, scale * (if boss then 1.6 else 1.1))
		rig.hands[i] = {
			part = h,
			gem = g,
			side = side,
			castAt = 0,
			aim = Vector3.zAxis,
			element = "",
			glow = if boss then glow(g, scale) else nil,
		}
	end
	if boss then
		for i = 1, 10 do
			rig.chips[i] = put(`chip{(i - 1) % 4 + 1}`, if i % 3 == 0 then Art.Gold else tint, scale * 0.9)
		end
	else
		local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
		a0.Position, a1.Position = V3(0, 0.9, 0), V3(0, -0.9, 0)
		a0.Parent, a1.Parent = rig.body, rig.body
		local tr = Instance.new("Trail")
		tr.Attachment0, tr.Attachment1 = a0, a1
		tr.Color = ColorSequence.new(HOUSES[house].cloth:Lerp(Color3.new(1, 1, 1), 0.5))
		tr.Transparency = NumberSequence.new(0.25, 1)
		tr.Lifetime = 0.45
		tr.LightEmission = 0.3
		tr.Enabled = false
		tr.Parent = rig.body
		rig.trail = tr
	end
	rig.plate = if boss then nil else nameplate(model, root, scale)
	rigs[model] = rig
	byId[tostring(model:GetAttribute("Combatant") or "")] = rig
end

local function dropRig(model: Model)
	local rig = rigs[model]
	if not rig then
		return
	end
	rigs[model] = nil
	for id, r in byId do
		if r == rig then
			byId[id] = nil
		end
	end
	rig.body:Destroy()
	rig.head:Destroy()
	for _, h in rig.hands do
		h.part:Destroy()
		h.gem:Destroy()
	end
	for _, c in rig.chips do
		c:Destroy()
	end
	if rig.shadow then
		rig.shadow:Destroy()
	end
	if rig.ice then
		rig.ice:Destroy()
	end
	if rig.plate then
		rig.plate.gui:Destroy()
	end
end

local function showRig(rig: Rig, on: boolean)
	if rig.shown == on then
		return
	end
	rig.shown = on
	local parts: { BasePart } = { rig.body, rig.head }
	for _, h in rig.hands do
		table.insert(parts, h.part)
		table.insert(parts, h.gem)
		if h.glow then
			h.glow.Enabled = on
		end
	end
	for _, c in rig.chips do
		table.insert(parts, c)
	end
	for _, p in parts do
		p.LocalTransparencyModifier = if on then 0 else 1
		p.Transparency = if on then 0 else 1
	end
	if rig.shadow then
		rig.shadow.Parent = if on then folder else nil
	end
	if on then
		rig.bornAt = os.clock()
	end
end

-- The cast curve: a short draw back, a hard thrust, then a loose recoil.
local function outCubic(k: number): number
	return 1 - (1 - k) ^ 3
end

local function thrust(age: number): number
	if age < 0 or age > 0.5 then
		return 0
	elseif age < 0.05 then
		return -0.35 * (age / 0.05)
	elseif age < 0.12 then
		return -0.35 + 1.35 * ((age - 0.05) / 0.07)
	end
	local k = (age - 0.12) / 0.38
	return (1 - k) ^ 2 * cos(k * 3)
end

local locked: Model? = nil
function Mages.setLocked(m: Model?)
	locked = m
end

local function stepRig(rig: Rig, t: number, dt: number, eye: Vector3)
	local m = rig.model
	local alive = m:GetAttribute("KO") ~= true and m:GetAttribute("Hidden") ~= true
	showRig(rig, alive)
	local s = rig.scale
	local goal = rig.root.Position
	local far = (goal - rig.pos).Magnitude
	local before = rig.pos
	if far > 30 or not alive then
		rig.pos = goal
	else
		rig.pos = rig.pos:Lerp(goal, 1 - math.exp(-dt * 16))
	end
	if not alive then
		if rig.plate then
			rig.plate.gui.Enabled = false
		end
		if rig.trail then
			rig.trail.Enabled = false
		end
		if rig.ice then
			rig.ice:Destroy()
			rig.ice = nil
		end
		return
	end
	if (rig.pos - eye).Magnitude > 280 then
		if rig.plate then
			rig.plate.want = 0
		end
		return
	end
	local v = if far > 30 then Vector3.zero else (rig.pos - before) / math.max(dt, 0.004)
	rig.vel = rig.vel:Lerp(v, 1 - math.exp(-dt * 8))
	local look = rig.root.CFrame.LookVector
	local want = math.atan2(-look.X, -look.Z)
	local turn = (want - rig.yaw + pi) % (2 * pi) - pi
	rig.yaw += turn * (1 - math.exp(-dt * 11))
	local base = CFrame.new(rig.pos - V3(0, 3 * s, 0)) * CFrame.Angles(0, rig.yaw, 0)
	local lv = base:VectorToObjectSpace(rig.vel)
	local speed = V3(lv.X, 0, lv.Z).Magnitude
	local air = math.abs(rig.vel.Y) > 14
	if rig.trail then
		rig.trail.Enabled = air
	end
	rig.tumble = if air then rig.tumble + dt * 13 else rig.tumble * math.exp(-dt * 12)
	if not air then
		rig.tumble = rig.tumble % (2 * pi)
	end

	local tt = t + rig.seed
	local bob = sin(tt * (if speed > 3 then 9 else 2.2)) * (if speed > 3 then 0.14 else 0.1) + 0.12
	local lean = math.clamp(speed / 16, 0, 1) * rad(16)
	local dir = if speed > 0.5 then V3(lv.X, 0, lv.Z).Unit else Vector3.zero
	local hurt = math.clamp(1 - (t - rig.hurtAt) / 0.35, 0, 1)
	local hd = base:VectorToObjectSpace(rig.hurtDir)
	local kick = hurt * hurt * rad(28)
	local cast = 0
	for _, h in rig.hands do
		cast = math.max(cast, thrust(t - h.castAt))
	end
	local grow = math.clamp((t - rig.bornAt) / 0.35, 0, 1)
	local pop = 1 + (1 - grow) * 0.5 * sin(grow * 9)
	local frozen = m:GetAttribute("Aura") == "Frozen"
	if frozen then
		bob = 0
		tt = rig.seed
	end
	-- A rival who lands a knockout spins and hops; one standing under a falling Catalyst throws its hands up.
	local since = t - rig.cheerAt
	local cheer = if since > 0 and since < 1.5 and not frozen then sin(since / 1.5 * pi) else 0
	local panic = if t < rig.panicTill and not frozen then 1 else 0
	local hop = math.abs(sin(since * 8)) * cheer * 1.5
	local twirl = if cheer > 0 then outCubic(math.min(1, since / 0.9)) * 2 * pi else 0
	local body = base
		* CFrame.new(sin(t * 46) * 0.09 * panic * s, (bob + hop) * s + (grow - 1) * 2.4 * s, 0)
		* CFrame.Angles(0, twirl, 0)
		* CFrame.new(0, 2.4 * s, 0)
		* CFrame.Angles(rig.tumble, 0, rig.tumble * 0.4)
		* CFrame.new(0, -2.4 * s, 0)
		* CFrame.Angles(
			dir.Z * lean - kick * hd.Z + cast * rad(-9),
			cast * rad(8),
			-dir.X * lean + kick * hd.X + sin(tt * 1.7) * rad(2)
		)
	place(rig.body, body, s)
	local neck = if rig.boss then 5.05 else 4.02
	local headCf = body
		* CFrame.new(0, (neck + sin(tt * 2.2 - 0.6) * 0.05 * pop) * s, 0)
		* CFrame.Angles(
			-dir.Z * lean * 0.7 + rad(3) + sin(tt * 1.3) * rad(3) + hurt * rad(16),
			sin(tt * 0.7) * rad(9),
			dir.X * lean * 0.6 + sin(tt * 1.1) * rad(4)
		)
	place(rig.head, headCf, s)

	for i, h in rig.hands do
		local el = tostring(m:GetAttribute(if i == 1 then "Left" else "Right") or "")
		if el ~= h.element then
			h.element = el
			h.gem.Color = Art.element(el)
			if h.glow then
				h.glow.Color = ColorSequence.new(Art.element(el))
			end
		end
		local k = thrust(t - h.castAt)
		local spread = if rig.boss then 2.75 else 1.55
		local float = sin(tt * 2.4 + i * 2) * 0.14
		local rest = body
			* CFrame.new(
				spread * h.side * s,
				((if rig.boss then 2.5 else 2.15) + float) * s,
				(-0.55 + sin(tt * 1.6 + i) * 0.12) * s
			)
			* CFrame.Angles(rad(14) + (if air then sin(t * 20 + i) * 0.9 else 0), rad(8) * h.side, rad(-10) * h.side)
		if math.abs(k) > 0.001 then
			local from = rest.Position
			local flat = V3(h.aim.X, 0, h.aim.Z)
			local d = if flat.Magnitude > 0.1 then flat.Unit else rig.root.CFrame.LookVector
			local reach = CFrame.lookAt(from + d * (2.1 * k * s) + V3(0, 0.7 * k * s, 0), from + d * 40 + V3(0, 4, 0))
			rest = rest:Lerp(reach, math.clamp(math.abs(k) * 1.4, 0, 1))
		end
		local up = math.max(math.min(1, cheer * 2.2), panic)
		if up > 0 then
			local wave = sin(t * (if panic > 0 then 30 else 13) + i * pi * panic) * (if panic > 0 then 0.35 else 0.2)
			local high = body
				* CFrame.new((1.75 + wave) * h.side * s, (5.4 + wave * 0.5) * s, -0.3 * s)
				* CFrame.Angles(0, 0, rad(-16) * h.side)
			rest = rest:Lerp(high, up * (1 - math.clamp(math.abs(k), 0, 1)))
		end
		local hs = s * (if rig.boss then 1.35 else 1)
		place(h.part, rest, hs)
		h.gem.CFrame = rest * CFrame.new(0, 0.62 * hs, -0.14 * hs) * CFrame.Angles(0, t * 1.6, 0)
	end
	for i, c in rig.chips do
		local a = tt * 1.5 + i / #rig.chips * 2 * pi
		local r = (1.1 + (i % 3) * 0.4) * s
		c.CFrame = base
			* CFrame.new(cos(a) * r, (0.5 + (i % 4) * 0.32 + sin(tt * 2 + i) * 0.14) * s, sin(a) * r)
			* CFrame.Angles(a, tt + i, i)
	end
	local sh = rig.shadow
	if sh then
		local ground = rig.pos.Y - 3 * s
		sh.CFrame = CFrame.new(rig.pos.X, 0.09 + (if ground > 20 then ground else 0), rig.pos.Z)
		local decal = rig.shadowDecal
		if decal then
			decal.Transparency = math.clamp((rig.pos.Y - 3 * s) / 22, 0, 1)
		end
	end

	-- A white-hot blink when struck.
	local flash = t - rig.hurtAt < 0.07
	if flash ~= rig.flashed then
		rig.flashed = flash
		local mat = if flash then Enum.Material.Neon else Enum.Material.SmoothPlastic
		rig.body.Material = mat
		rig.head.Material = mat
	end
	if frozen and not rig.ice then
		local ice = put("ice", Art.element("Frost"), s)
		ice.Transparency = 0.35
		place(ice, base, s)
		rig.ice = ice
	elseif not frozen and rig.ice then
		rig.ice:Destroy()
		rig.ice = nil
		Mages.chips(rig.pos, 8, Art.element("Frost"), 22, 1)
	end
	if rig.ice then
		place(rig.ice, base, s)
	end

	local p = rig.plate
	if p then
		local hp = (tonumber(m:GetAttribute("HP")) or 1) / math.max(1, tonumber(m:GetAttribute("MaxHP")) or 1)
		local aura = tostring(m:GetAttribute("Aura") or "")
		if aura ~= p.auraName then
			p.auraName = aura
			if aura ~= "" then
				Theme.setGlyph(p.aura, aura)
				p.aura.ImageColor3 = Theme.elementInk(aura)
				Motion.pop(p.disc, 0.4)
				p.shownUntil = t + 6
			end
		end
		-- The target wears the full card. Others show a bare name that shrinks and fades with distance.
		local away = (rig.pos - eye).Magnitude
		p.full = locked == m and away < 90
		p.want = if p.full then 1 elseif t < p.shownUntil then math.clamp((62 - away) / 24, 0, 1) else 0
		p.scale.Scale = math.clamp(1.12 - away / 160, 0.75, 1)
		if p.full then
			p.set(hp)
		end
	end
end

-- Names never sit on each other: the target first, then whoever is nearest; the rest wait until there is room.
type Seat = { p: Plate, away: number, at: Vector3, on: boolean }
local function sortPlates(eye: Vector3, dt: number)
	local cam = Workspace.CurrentCamera
	local list: { Seat } = {}
	for _, rig in rigs do
		local p = rig.plate
		if p and rig.shown and (p.want > 0 or p.seen > 0.01) then
			local at, on = cam:WorldToViewportPoint(rig.pos + V3(0, 4.8 * rig.scale, 0))
			table.insert(list, { p = p, away = if p.full then 0 else (rig.pos - eye).Magnitude, at = at, on = on })
		elseif p then
			p.gui.Enabled = false
		end
	end
	table.sort(list, function(a: Seat, b: Seat): boolean
		return a.away < b.away
	end)
	local taken: { { x: number, y: number, w: number, h: number } } = {}
	for _, e in list do
		local p = e.p
		local w = if p.full then 104 else (#p.name * 6.5 + 10) * p.scale.Scale
		local h = if p.full then 34 else 16
		-- The flasks own the bottom of the screen.
		local free = e.on and p.want > 0 and e.at.Y < cam.ViewportSize.Y * 0.66
		if free then
			for _, o in taken do
				if math.abs(o.x - e.at.X) < o.w + w and math.abs(o.y - e.at.Y) < o.h + h then
					free = false
					break
				end
			end
		end
		if free then
			table.insert(taken, { x = e.at.X, y = e.at.Y, w = w, h = h })
		end
		local goal = if free then p.want else 0
		p.seen += (goal - p.seen) * (1 - math.exp(-dt * 14))
		p.gui.Enabled = if p.full then free else p.seen > 0.03
		p.card.Visible = p.full
		p.disc.Visible = p.full and p.auraName ~= ""
		p.small.Visible = not p.full
		p.small.TextTransparency = 1 - p.seen
		p.halo.Transparency = 1 - p.seen * 0.9
	end
end

function Mages.position(id: string?): Vector3?
	if not id then
		return nil
	end
	local r = byId[id]
	if r then
		return r.pos
	end
	local uid = tonumber(string.match(id, "^p:(%-?%d+)"))
	local pl = if uid then Players:GetPlayerByUserId(uid) else nil
	local ch = if pl then pl.Character else nil
	local root = if ch then ch:FindFirstChild("HumanoidRootPart") else nil
	return if root and root:IsA("BasePart") then root.Position else nil
end

function Mages.hurt(id: string?, from: Vector3?)
	local r = if id then byId[id] else nil
	if r then
		r.hurtAt = os.clock()
		local d = if from then r.pos - from else -r.root.CFrame.LookVector
		r.hurtDir = if d.Magnitude > 0.1 then d.Unit else Vector3.zAxis
		if r.plate then
			r.plate.shownUntil = os.clock() + 4
		end
	end
end

function Mages.cheer(id: string?)
	local r = if id then byId[id] else nil
	if r and not r.boss then
		r.cheerAt = os.clock() + 0.25
	end
end

-- Everyone who stands under a falling Catalyst and is not on the caster's side.
function Mages.panic(at: Vector3, radius: number, seconds: number, by: string?, team: number?)
	for m, r in rigs do
		local own = tonumber(m:GetAttribute("Team")) or 0
		local away = V3(r.pos.X - at.X, 0, r.pos.Z - at.Z).Magnitude
		local friend = m:GetAttribute("Combatant") == by or (team ~= nil and team ~= 0 and own == team)
		if not r.boss and away < radius and not friend then
			r.panicTill = os.clock() + seconds
		end
	end
end

function Mages.shatter(id: string?, at: Vector3)
	local r = if id then byId[id] else nil
	local color = if r then HOUSES[r.house].cloth else Art.Porcelain
	Mages.chips(
		at,
		if r and r.boss then 40 else 14,
		color,
		if r and r.boss then 46 else 28,
		if r and r.boss then 2.6 else 1.2
	)
	Mages.chips(at + V3(0, 1, 0), 7, Art.Porcelain, 24, 1)
end

-- Costumes ----------------------------------------------------------------------------------------------

type Costume = {
	char: Model,
	root: BasePart?,
	player: Player,
	hands: { [string]: { gem: MeshPart, glow: ParticleEmitter, trail: Trail } },
	castAt: { [string]: number },
	cape: Weld?,
	capeRest: CFrame,
}
local costumes: { [Player]: Costume } = {}
local loadouts: { [Player]: { string } } = {}

local function paintHands(c: Costume)
	local list = loadouts[c.player] or { "Fire", "Frost" }
	for i, side in { "Left", "Right" } do
		local h = c.hands[side]
		if h then
			local col = Art.element(list[i] or list[1])
			h.gem.Color = col
			h.glow.Color = ColorSequence.new(col)
			h.trail.Color = ColorSequence.new(col)
		end
	end
end

local function dressPlayer(player: Player, char: Model)
	local hum = char:WaitForChild("Humanoid", 8)
	local torso = char:FindFirstChild("UpperTorso")
		or char:WaitForChild("Torso", 4)
		or char:FindFirstChild("UpperTorso")
	local headPart = char:WaitForChild("Head", 5)
	if not hum or not torso or not torso:IsA("BasePart") or not headPart or not headPart:IsA("BasePart") then
		return
	end
	while not T.coat do
		task.wait(0.1)
		if not char.Parent then
			return
		end
	end
	for _, a in char:GetChildren() do
		if a:IsA("Accessory") then
			local handle = a:FindFirstChild("Handle")
			if handle and handle:IsA("BasePart") then
				handle.LocalTransparencyModifier = 1
				handle.Transparency = 1
			end
		end
	end
	local k = torso.Size.X / 2
	local hrp = char:FindFirstChild("HumanoidRootPart")
	local c: Costume = {
		char = char,
		root = if hrp and hrp:IsA("BasePart") then hrp else nil,
		player = player,
		hands = {},
		castAt = { Left = 0, Right = 0 },
		cape = nil,
		capeRest = CFrame.identity,
	}
	Mesh.attach(T.coat, torso, CFrame.new(0, 0, 0), k * 0.98)
	local cp = Mesh.attach(T.cape, torso, CFrame.new(0, 0.86 * k, 0.94 * k) * CFrame.Angles(rad(8), 0, 0), k)
	c.cape = cp:FindFirstChildOfClass("Weld")
	c.capeRest = if c.cape then c.cape.C0 else CFrame.identity
	Mesh.attach(T.hat, headPart, CFrame.new(0, headPart.Size.Y * 0.24, 0.04), k * 0.92)
	for _, side in { "Left", "Right" } do
		local arm = char:FindFirstChild(side .. "Hand") or char:FindFirstChild(side .. " Arm")
		if arm and arm:IsA("BasePart") then
			local drop = if arm.Name == side .. "Hand" then 0 else -0.8
			-- Fingers point down the arm, so the cuff swallows the wrist.
			local at = CFrame.new(0, drop, 0)
				* CFrame.Angles(rad(-90), 0, 0)
				* CFrame.Angles(0, 0, if side == "Left" then rad(-90) else rad(90))
			Mesh.attach(T.hand1, arm, at, k * 1.02)
			local g = Mesh.attach(T.gem, arm, at * CFrame.new(0, 0.62 * k, -0.14 * k), k * 1.15)
			local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
			a0.Position, a1.Position = V3(0, 0.3, 0), V3(0, -0.3, 0)
			a0.Parent, a1.Parent = g, g
			local tr = Instance.new("Trail")
			tr.Attachment0, tr.Attachment1 = a0, a1
			tr.Lifetime = 0.35
			tr.Transparency = NumberSequence.new(0.35, 1)
			tr.LightEmission = 0.4
			tr.WidthScale = NumberSequence.new(1, 0)
			tr.Parent = g
			c.hands[side] = { gem = g, glow = glow(g, 1), trail = tr }
		end
	end
	costumes[player] = c
	paintHands(c)
end

function Mages.setLoadout(player: Player, list: { string })
	loadouts[player] = list
	local c = costumes[player]
	if c then
		paintHands(c)
	end
end

local function joint(char: Model, part: string, name: string): Motor6D?
	local p = char:FindFirstChild(part)
	local j = if p then p:FindFirstChild(name) else nil
	return if j and j:IsA("Motor6D") then j else nil
end
local function stepCostumes(t: number)
	for player, c in costumes do
		if not c.char.Parent then
			costumes[player] = nil
			continue
		end
		local root = c.root
		if root and root.Parent and c.cape then
			local v = root.CFrame:VectorToObjectSpace(root.AssemblyLinearVelocity)
			local lift = math.clamp(-v.Z / 18, -0.2, 1) * rad(38)
				+ math.clamp(-v.Y / 60, -0.4, 0.6)
				+ sin(t * 5) * rad(3)
			local w = c.cape
			w.C0 = c.capeRest:Lerp(
				CFrame.new(0, 0.86, 0.9) * CFrame.Angles(lift, 0, 0) * CFrame.new(0, -0.86, -0.9) * c.capeRest,
				1
			)
		end
		for _, side in { "Left", "Right" } do
			local k = thrust(t - c.castAt[side])
			if math.abs(k) > 0.001 then
				local sh = joint(c.char, side .. "UpperArm", side .. "Shoulder")
				local el = joint(c.char, side .. "LowerArm", side .. "Elbow")
				local w = math.clamp(math.abs(k) * 1.5, 0, 1)
				if sh then
					sh.Transform = sh.Transform:Lerp(
						CFrame.Angles(rad(if k > 0 then 96 else -30), 0, rad(if side == "Left" then 10 else -10)),
						w
					)
				end
				if el then
					el.Transform = el.Transform:Lerp(CFrame.Angles(rad(if k > 0 then 4 else 70), 0, 0), w)
				end
			end
		end
	end
end

-- Casting -----------------------------------------------------------------------------------------------

-- Plays the cast on whoever threw it and returns the point the magic leaves from.
function Mages.cast(id: string?, element: string, to: Vector3): Vector3?
	if not id then
		return nil
	end
	local now = os.clock()
	local r = byId[id]
	if r then
		for _, h in r.hands do
			if h.element == element or h == r.hands[#r.hands] then
				h.castAt = now
				h.aim = to - r.pos
				return h.gem.Position
			end
		end
	end
	local uid = tonumber(string.match(id, "^p:(%-?%d+)"))
	local pl = if uid then Players:GetPlayerByUserId(uid) else nil
	local c = if pl then costumes[pl] else nil
	if c and pl then
		local list = loadouts[pl] or { "Fire", "Frost" }
		local side = if table.find(list, element) == 2 then "Right" else "Left"
		c.castAt[side] = now
		local h = c.hands[side]
		return if h then h.gem.Position else nil
	end
	return nil
end

function Mages.start()
	folder = Instance.new("Folder")
	folder.Name = "Mages"
	folder.Parent = Workspace
	local function onPlayer(p: Player)
		local function dress(ch: Model)
			dressPlayer(p, ch)
		end
		p.CharacterAdded:Connect(dress)
		if p.Character then
			task.spawn(dress, p.Character)
		end
	end
	Players.PlayerAdded:Connect(onPlayer)
	for _, p in Players:GetPlayers() do
		onPlayer(p)
	end
	Players.PlayerRemoving:Connect(function(p)
		costumes[p] = nil
		loadouts[p] = nil
	end)
	Mages.build()
	CollectionService:GetInstanceAddedSignal("Combatant"):Connect(function(m)
		if m:IsA("Model") then
			addRig(m)
		end
	end)
	CollectionService:GetInstanceRemovedSignal("Combatant"):Connect(function(m)
		if m:IsA("Model") then
			dropRig(m)
		end
	end)
	for _, m in CollectionService:GetTagged("Combatant") do
		if m:IsA("Model") then
			task.spawn(addRig, m)
		end
	end
	local nextPlates = 0
	local plateDt = 0
	RunService.RenderStepped:Connect(function(dt)
		local cam = Workspace.CurrentCamera
		local eye = if cam then cam.CFrame.Position else Vector3.zero
		local t = os.clock()
		for _, rig in rigs do
			stepRig(rig, t, dt, eye)
		end
		plateDt += dt
		if t >= nextPlates then
			nextPlates = t + 0.05
			sortPlates(eye, plateDt)
			plateDt = 0
		end
		stepBits(dt)
	end)
	RunService.PreSimulation:Connect(function()
		stepCostumes(os.clock())
	end)
end

function Mages.freeAt(model: Model): Vector3?
	local r = rigs[model]
	return if r then r.pos else nil
end

return Mages
