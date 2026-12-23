--!strict
-- The weapons are the stars: one sculpted, oversize part per blueprint cell. The same templates
-- dress the server's plain weapon boxes, fill the forge bench and render the part drawers.
-- Every template is centred on its cell: +Y runs up the haft, +X is the striking side.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage.Shared.Config)
local Kit = script.Parent.Parent.Kit
local Dress = require(Kit.Dress)
local Mesh = require(Kit.Mesh)
local Palette = require(script.Parent.Palette)
local Shapes = require(script.Parent.Shapes)
local P = Palette.C

local V2, V3, CF, ANG = Vector2.new, Vector3.new, CFrame.new, CFrame.Angles
local cos, sin, pi = math.cos, math.sin, math.pi
local Metal, Smooth, Neon = Enum.Material.Metal, Enum.Material.SmoothPlastic, Enum.Material.Neon

local WeaponArt = {}
local CELL = Config.Grid.Cell :: number
local W = Color3.new(1, 1, 1)
local G1 = Color3.fromRGB(214, 214, 222)

-- part id -> { metal (tinted by the material), trim (own colours), hot (neon) }
local T: { [string]: MeshPart } = {}
WeaponArt.templates = T
WeaponArt.ready = false

local function lay(axis: string): CFrame -- lathes run up +Y; "x" lays them along +X
	return if axis == "x" then ANG(0, 0, -pi / 2) else CFrame.identity
end

local jobs: { [string]: () -> MeshPart? } = {}

jobs.handle_trim = function()
	local b = Mesh.new()
	b:lathe({ V2(0.17, -0.62), V2(0.2, -0.3), V2(0.2, 0.3), V2(0.17, 0.62) }, 10, nil, P.WoodDark)
	-- dyed leather grip with one crossing thong
	b:lathe({ V2(0.2, -0.3), V2(0.235, -0.27), V2(0.25, 0), V2(0.235, 0.27), V2(0.2, 0.3) }, 12, nil, P.TealDark)
	for i = -1, 1 do
		b:lathe({
			V2(0.235, i * 0.17 - 0.03),
			V2(0.268, i * 0.17 - 0.015),
			V2(0.268, i * 0.17 + 0.015),
			V2(0.235, i * 0.17 + 0.03),
		}, 12, ANG(0.34, 0, 0.1), P.Leather)
	end
	for _, y in { -0.52, 0.52 } do
		b:lathe(
			{ V2(0.18, y - 0.09), V2(0.26, y - 0.06), V2(0.26, y + 0.06), V2(0.18, y + 0.09) },
			12,
			nil,
			Color3.fromRGB(150, 160, 190)
		)
	end
	return b:build({ smooth = 40, material = Smooth })
end

jobs.pommel_trim = function()
	local b = Mesh.new()
	b:lathe(
		{ V2(0, -0.42), V2(0.24, -0.34), V2(0.36, -0.14), V2(0.24, 0.06), V2(0.2, 0.12) },
		8,
		nil,
		{ P.Brass, P.Brass, P.Molten, P.Brass, P.Brass }
	)
	return b:build({ smooth = 25, material = Metal })
end

jobs.hammer_metal = function()
	local b = Mesh.new()
	local x = lay("x")
	local function face(s: number)
		b:lathe({
			V2(0.62, s * 0.34),
			V2(0.62, s * 0.46),
			V2(0.92, s * 0.62),
			V2(0.98, s * 0.7),
			V2(0.98, s * 1.12),
			V2(0.86, s * 1.24),
			V2(0, s * 1.27),
		}, 8, x * ANG(0, pi / 8, 0), { G1, G1, W, W, W, G1, W })
	end
	face(1)
	-- the far face mirrors the near one, wound the other way
	b:lathe({
		V2(0, -1.02),
		V2(0.76, -1),
		V2(0.86, -0.9),
		V2(0.86, -0.62),
		V2(0.62, -0.46),
		V2(0.62, -0.34),
	}, 8, x * ANG(0, pi / 8, 0), { W, G1, W, W, G1, G1 })
	return b:build({ smooth = 24, material = Metal, reflectance = 0.05 })
end
jobs.hammer_trim = function()
	local b = Mesh.new()
	b:box(V3(0.86, 1.5, 1.36), 0.16, nil, P.Brass)
	b:box(V3(0.62, 1.72, 0.9), 0.14, nil, P.IronDark)
	for _, sy in { 1, -1 } do
		for _, sx in { 1, -1 } do
			for _, sz in { 1, -1 } do
				Shapes.rivet(
					b,
					CF(sx * 0.27, sy * 0.5, sz * 0.69) * ANG(if sz > 0 then pi / 2 else -pi / 2, 0, 0),
					0.1,
					P.IronDark
				)
			end
		end
	end
	return b:build({ smooth = 24, material = Metal })
end
jobs.hammer_hot = function() -- a molten star set in the band
	local b = Mesh.new()
	local pts: { Vector2 } = {}
	for i = 0, 7 do
		local a = i / 8 * pi * 2
		local r = if i % 2 == 0 then 0.36 else 0.15
		table.insert(pts, V2(cos(a) * r, sin(a) * r))
	end
	b:extrude(pts, 1.44, 0.03, nil, P.Ember)
	return b:build({ smooth = 20, material = Neon })
end

jobs.rocket_metal = function()
	local b = Mesh.new()
	b:lathe(
		{ V2(0.3, -0.92), V2(0.5, -0.78), V2(0.52, -0.66), V2(0.3, -0.52), V2(0.28, -0.4) },
		10,
		lay("x"),
		{ G1, W, W, G1, G1 }
	)
	return b:build({ smooth = 30, material = Metal })
end
jobs.rocket_trim = function()
	local b = Mesh.new()
	local red, bone = Color3.fromRGB(222, 72, 44), P.Bone
	b:lathe({
		V2(0.3, -0.46),
		V2(0.52, -0.3),
		V2(0.6, -0.02),
		V2(0.6, 0.02),
		V2(0.58, 0.2),
		V2(0.58, 0.22),
		V2(0.44, 0.5),
		V2(0.2, 0.72),
		V2(0, 0.78),
	}, 12, lay("x"), { red, red, red, bone, bone, red, red, red, red })
	for i = 0, 3 do
		local a = i / 4 * pi * 2 + pi / 4
		b:extrude(
			{ V2(-0.95, 0.72), V2(-0.62, 0.36), V2(-0.05, 0.4), V2(-0.32, 0.86), V2(-0.78, 1) },
			0.13,
			0.03,
			ANG(a, 0, 0),
			P.Teal
		)
	end
	b:lathe({ V2(0.6, -0.1), V2(0.66, -0.07), V2(0.66, 0.0), V2(0.6, 0.03) }, 12, lay("x") * CF(0, -0.12, 0), P.Brass)
	return b:build({ smooth = 32, material = Smooth, reflectance = 0.05 })
end
jobs.rocket_hot = function()
	local b = Mesh.new()
	b:lathe({ V2(0, -0.86), V2(0.4, -0.8), V2(0.3, -0.6), V2(0, -0.58) }, 10, lay("x"), P.Molten)
	return b:build({ smooth = 30, material = Neon })
end

jobs.blade_metal = function()
	local b = Mesh.new()
	-- a broad bearded axe bit; the cutting edge is lofted thin
	local n = 9
	local rings = {}
	for i = 0, n do
		local t = i / n
		local y = -0.92 + 1.9 * t
		local edge = 0.62 + 0.42 * sin(t * pi) + 0.1 * t
		local back = 0.12 - 0.3 * sin(t * pi)
		table.insert(rings, {
			V3(edge, y, 0),
			V3((edge + back) / 2, y, -0.15),
			V3(back, y, -0.13),
			V3(back, y, 0.13),
			V3((edge + back) / 2, y, 0.15),
		})
	end
	b:loft(rings, { G1, W, W, G1 }, true, true)
	return b:build({ smooth = 22, material = Metal, reflectance = 0.08 })
end
jobs.blade_trim = function()
	local b = Mesh.new()
	b:box(V3(0.62, 1.3, 0.5), 0.12, CF(-0.08, 0, 0), P.TealDark)
	b:box(V3(0.68, 0.22, 0.58), 0.08, CF(-0.08, 0.46, 0), P.Brass)
	b:box(V3(0.68, 0.22, 0.58), 0.08, CF(-0.08, -0.46, 0), P.Brass)
	return b:build({ smooth = 24, material = Metal })
end

jobs.spring_metal = function()
	local b = Mesh.new()
	local path = {}
	for i = 0, 44 do
		local t = i / 44
		local a = t * pi * 2 * 4
		table.insert(path, V3(cos(a) * 0.4, -0.42 + 0.84 * t, sin(a) * 0.4))
	end
	b:tube(path, 0.1, 6, Color3.fromRGB(255, 210, 110))
	return b:build({ smooth = 50, material = Metal })
end
jobs.spring_trim = function()
	local b = Mesh.new()
	for _, s in { 1, -1 } do
		b:lathe(
			{ V2(0.3, s * 0.5 - 0.12), V2(0.56, s * 0.5 - 0.08), V2(0.56, s * 0.5 + 0.08), V2(0.3, s * 0.5 + 0.12) },
			10,
			nil,
			P.Teal
		)
	end
	b:lathe({ V2(0.14, -0.5), V2(0.14, 0.5) }, 8, nil, P.IronDark)
	return b:build({ smooth = 24, material = Metal })
end

jobs.chain_metal = function()
	local b = Mesh.new()
	Shapes.link(b, 0.62, 0.9, 0.13, CF(0, 0.28, 0), W)
	Shapes.link(b, 0.62, 0.9, 0.13, CF(0, -0.3, 0) * ANG(0, pi / 2, 0), G1)
	return b:build({ smooth = 45, material = Metal })
end

jobs.magnet_trim = function()
	local b = Mesh.new()
	local red = Color3.fromRGB(206, 44, 48)
	local path = {}
	for i = 0, 12 do
		local a = pi / 2 + i / 12 * pi
		table.insert(path, V3(cos(a) * 0.44 - 0.05, sin(a) * 0.44, 0))
	end
	table.insert(path, 1, V3(0.4, 0.44, 0))
	table.insert(path, V3(0.4, -0.44, 0))
	b:tube(path, 0.23, 8, red)
	for _, s in { 1, -1 } do
		b:lathe(
			{ V2(0.24, 0), V2(0.26, 0.03), V2(0.26, 0.4), V2(0, 0.42) },
			8,
			CF(0.38, s * 0.44, 0) * lay("x"),
			P.Bone
		)
	end
	b:box(V3(0.4, 1.3, 0.34), 0.08, CF(-0.5, 0, 0), P.IronDark)
	return b:build({ smooth = 40, material = Smooth, reflectance = 0.06 })
end
jobs.magnet_hot = function()
	local b = Mesh.new()
	for _, s in { 1, -1 } do
		b:blob(V3(0.2, 0.3, 0.3), 1, CF(0.86, s * 0.44, 0), Color3.fromRGB(255, 80, 90))
	end
	return b:build({ smooth = 60, material = Neon })
end

jobs.coil_trim = function()
	local b = Mesh.new()
	b:lathe({ V2(0.42, -0.6), V2(0.5, -0.5), V2(0.42, -0.36), V2(0.2, -0.32), V2(0.2, 0.4) }, 10, nil, P.IronDark)
	local path = {}
	for i = 0, 60 do
		local t = i / 60
		local a = t * pi * 2 * 6
		table.insert(path, V3(cos(a) * 0.32, -0.32 + 0.66 * t, sin(a) * 0.32))
	end
	b:tube(path, 0.06, 5, Color3.fromRGB(230, 130, 70))
	b:lathe({ V2(0.24, 0.36), V2(0.44, 0.42), V2(0.44, 0.52), V2(0.24, 0.58) }, 10, nil, P.Brass)
	return b:build({ smooth = 40, material = Metal })
end
jobs.coil_hot = function()
	local b = Mesh.new()
	b:blob(V3(0.62, 0.62, 0.62), 2, CF(0, 0.74, 0), Color3.fromRGB(70, 190, 255))
	return b:build({ smooth = 80, material = Neon })
end

local function hoop(b: any, r: number, tube: number, cf: CFrame, color: Color3)
	local path = {}
	for i = 0, 24 do
		local a = i / 24 * pi * 2
		table.insert(path, cf * V3(cos(a) * r, sin(a) * r, 0))
	end
	b:tube(path, tube, 6, color)
end
jobs.gyro_trim = function()
	local b = Mesh.new()
	hoop(b, 0.7, 0.09, CFrame.identity, P.Brass)
	hoop(b, 0.56, 0.08, ANG(0, pi / 2, 0), P.IronPale)
	b:lathe({ V2(0.1, -0.7), V2(0.1, 0.7) }, 8, nil, P.IronDark)
	return b:build({ smooth = 50, material = Metal })
end
jobs.gyro_hot = function()
	local b = Mesh.new()
	b:lathe(
		{ V2(0, -0.12), V2(0.42, -0.08), V2(0.46, 0), V2(0.42, 0.08), V2(0, 0.12) },
		14,
		nil,
		Color3.fromRGB(150, 86, 255)
	)
	return b:build({ smooth = 30, material = Neon })
end

jobs.collar_hot = function() -- the freshly forged joint between two cells (axis +Y)
	local b = Mesh.new()
	b:lathe({ V2(0.3, -0.12), V2(0.4, -0.06), V2(0.4, 0.06), V2(0.3, 0.12) }, 10, nil, W)
	return b:build({ smooth = 30, material = Neon })
end

local LAYERS = { "metal", "trim", "hot" }

function WeaponArt.load()
	for name, job in Mesh.all(jobs) do
		T[name] = job
	end
	WeaponArt.ready = true
end

function WeaponArt.wait(secs: number?): boolean
	local t0 = os.clock()
	while not WeaponArt.ready and os.clock() - t0 < (secs or 15) do
		task.wait(0.05)
	end
	return WeaponArt.ready
end

export type Look = { material: string?, mutation: string?, skin: string? }

local function rgb(t: any): Color3
	return Color3.fromRGB(t[1], t[2], t[3])
end

local MUTE: { [string]: Color3 } = {
	volcanic = Color3.fromRGB(255, 84, 20),
	voidforged = Color3.fromRGB(150, 80, 255),
	starforged = Color3.fromRGB(255, 246, 190),
}
WeaponArt.MutationColor = MUTE

function WeaponArt.metal(look: Look?): Color3
	local l: Look = look or {}
	local skin = if l.skin then Config.Skins[l.skin] else nil
	if skin then
		return rgb(skin.color)
	end
	local id = l.material or "iron"
	if id == "iron" then
		return Color3.fromRGB(128, 146, 184)
	end
	local m = Config.Materials[id]
	return if m then rgb(m.color) else Color3.fromRGB(150, 146, 162)
end

local function tint(p: MeshPart, layer: string, id: string, look: Look?)
	if layer == "metal" and id ~= "spring" then
		p.Color = WeaponArt.metal(look)
	elseif layer == "hot" and look and look.mutation and MUTE[look.mutation] then
		p.Color = MUTE[look.mutation]
	end
end

-- Loose model of one part, or of a whole blueprint, for the forge bench and the drawers.
function WeaponArt.part(id: string, look: Look?): Model
	local m = Instance.new("Model")
	m.Name = id
	for _, layer in LAYERS do
		local t = T[id .. "_" .. layer]
		if t then
			local p = Mesh.place(t, CFrame.identity, m)
			tint(p, layer, id, look)
		end
	end
	return m
end

function WeaponArt.whole(parts: { any }, look: Look?): Model
	local m = Instance.new("Model")
	m.Name = "Whole"
	local lowest: any = nil
	for _, pl in parts do
		if pl.x == 0 and (not lowest or pl.y < lowest.y) then
			lowest = pl
		end
		for _, layer in LAYERS do
			local t = T[pl.p .. "_" .. layer]
			if t then
				local p = Mesh.place(t, CF(pl.x * CELL, pl.y * CELL, 0), m)
				p.Name = pl.p
				tint(p, layer, pl.p, look)
			end
		end
	end
	local cap = T.pommel_trim :: MeshPart?
	if lowest and cap then
		Mesh.place(cap, CF(0, lowest.y * CELL - 0.66, 0), m)
	end
	return m
end

---------------------------------------------------------------------------------------------------- live weapons

local spinners: { [BasePart]: { weld: Weld, base: CFrame } } = {}

local function dressPart(base: BasePart, look: Look, keep: (any) -> any, fresh: boolean)
	local id = base.Name
	base.Transparency = 1
	local owner = base:FindFirstAncestorOfClass("Model")
	local k = if owner then owner:GetScale() else 1
	for _, d in base:GetChildren() do
		if d:IsA("ParticleEmitter") then
			d.Enabled = false
		end
	end
	for _, layer in LAYERS do
		local t = T[id .. "_" .. layer]
		if t then
			local p: MeshPart = Mesh.attach(t, base, CFrame.identity, 1.12 * k)
			do
				tint(p, layer, id, look)
				p.CastShadow = layer ~= "hot"
				keep(p)
				if id == "gyro" and layer == "hot" then
					local w = p:FindFirstChildWhichIsA("Weld")
					if w then
						spinners[p] = { weld = w, base = w.C0 }
						keep(function()
							spinners[p] = nil
						end)
					end
				end
			end
		end
	end
	local col = T.collar_hot
	if fresh and col and id ~= "handle" and base:FindFirstChildWhichIsA("Weld") then
		local w = base:FindFirstChildWhichIsA("Weld") :: Weld
		local dir = -w.C0.Position
		if dir.Magnitude > 0.1 then
			local axis = dir.Unit
			local cf = if math.abs(axis.Y) > 0.9
				then CF(axis * CELL * k / 2)
				else CF(axis * CELL * k / 2) * ANG(0, 0, pi / 2)
			local c = Mesh.attach(col, base, cf, 1.12 * k) :: any
			if c then
				keep(c)
				c.Color = Color3.fromRGB(255, 190, 90)
				TweenService:Create(
					c,
					TweenInfo.new(9, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
					{ Color = Color3.fromRGB(70, 22, 10) }
				):Play()
			end
		end
	end
end

function WeaponArt.start()
	Dress.on("AnvilWeapon", function(inst: Instance, keep)
		if not WeaponArt.wait(20) then
			return
		end
		local look: Look = {
			material = inst:GetAttribute("Material") :: any,
			mutation = inst:GetAttribute("Mutation") :: any,
			skin = inst:GetAttribute("Skin") :: any,
		}
		local seen: { [Instance]: boolean } = {}
		local fresh = inst:GetAttribute("Fresh") == true
		local function on(d: Instance)
			if seen[d] or not d:IsA("BasePart") or d:IsA("MeshPart") then
				return
			end
			seen[d] = true
			if d.Name == "Nozzle" then
				d.Transparency = 1
				return
			end
			dressPart(d, look, keep, fresh)
			local constraint = d:FindFirstChildWhichIsA("SpringConstraint") :: any
			if constraint then
				constraint.Visible = false
			end
			local rope = d:FindFirstChildWhichIsA("RopeConstraint") :: any
			if rope then
				rope.Thickness = 0.24
				rope.Color = BrickColor.new("Black")
			end
		end
		keep(inst.ChildAdded:Connect(function(c)
			task.defer(on, c)
		end))
		for _, c in inst:GetChildren() do
			on(c)
		end
		-- the haft's end cap
		local grip = (inst :: Model).PrimaryPart
		local cap = T.pommel_trim :: MeshPart?
		if grip and cap then
			keep(Mesh.attach(cap, grip, CF(0, -0.68, 0), 1.12))
		end
	end)
	RunService.RenderStepped:Connect(function()
		if next(spinners) == nil then
			return
		end
		local t = os.clock()
		for _, s in spinners do
			s.weld.C0 = s.base * ANG(sin(t * 2) * 0.5, t * 9, 0)
		end
	end)
end

return WeaponArt
