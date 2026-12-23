--!strict
-- Salvage: what a voyage finds on the sand. Wrecks, crates under signal kites, flotsam barrels,
-- the homeward smoke and its ring of pennants, and the buried city.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Dress = require(script.Parent.Parent.Kit.Dress)
local Mesh = require(script.Parent.Parent.Kit.Mesh)
local Ink = require(script.Parent.Ink)
local Dunes = require(ReplicatedStorage.Shared.Sim.Dunes)

local Salvage = {}
local V, V2, C, K = Vector3.new, Vector2.new, Color3.fromRGB, Ink.C

type Mover = (t: number, dt: number, eye: Vector3) -> ()
local movers: { [Mover]: boolean } = {}
local templates: { [string]: MeshPart } = {}

local function moving(fn: Mover): () -> ()
	movers[fn] = true
	return function()
		movers[fn] = nil
	end
end

-- Meshes -----------------------------------------------------------------------------------------------
local function kite(a: Color3, c: Color3): () -> MeshPart?
	return function()
		local b = Mesh.new()
		local top, side, low = 4.4, 3.1, -5.2
		-- two cloth halves bent back along the spine
		for _, s in { -1, 1 } do
			local quads = {
				{ V(0, top, 0), V(s * side, 0.8, 1.1), V(0, 0.8, 0), a },
				{ V(0, 0.8, 0), V(s * side, 0.8, 1.1), V(0, low, 0), c },
			}
			for _, q in quads do
				local col = q[4] :: any
				local p0, p1, p2 = q[1] :: any, q[2] :: any, q[3] :: any
				local n = V(0, 0, 0.14)
				local i0, i1, i2 = b:vert(p0 - n, col), b:vert(p1 - n, col), b:vert(p2 - n, col)
				local j0, j1, j2 = b:vert(p0 + n, col), b:vert(p1 + n, col), b:vert(p2 + n, col)
				if s < 0 then
					b:tri(i0, i2, i1)
					b:tri(j0, j1, j2)
				else
					b:tri(i0, i1, i2)
					b:tri(j0, j2, j1)
				end
			end
		end
		Ink.pole(b, V(0, top + 0.3, 0.25), V(0, low - 0.3, 0.25), 0.16, 0.16, K.woodDark)
		Ink.pole(b, V(-side, 0.8, 1.2), V(0, 0.8, 0.2), 0.13, 0.13, K.woodDark)
		Ink.pole(b, V(side, 0.8, 1.2), V(0, 0.8, 0.2), 0.13, 0.13, K.woodDark)
		return Ink.done(b, { line = 0.2, low = 0.95, high = 1.04, name = "Kite" })
	end
end

local function ribbon(col: Color3): () -> MeshPart?
	return function()
		local b = Mesh.new()
		b:extrude(
			{ V2(-0.75, -0.55), V2(0, -0.12), V2(0.75, -0.55), V2(0.75, 0.55), V2(0, 0.12), V2(-0.75, 0.55) },
			0.16,
			0,
			nil,
			col
		)
		return Ink.done(b, { line = 0.13, low = 1, high = 1, name = "Ribbon" })
	end
end

local function crate(): MeshPart?
	local b = Mesh.new()
	Ink.crate(b, CFrame.new(0, 0, 0), V(5, 4.2, 5), K.woodPale)
	Ink.crate(b, CFrame.new(3.6, -1.1, 1.6) * CFrame.Angles(0, 0.5, 0.16), V(2.6, 2.2, 2.6), K.saffron)
	b:box(V(5.4, 0.5, 1.1), 0.1, CFrame.new(0, 2.1, 0), K.coral)
	b:box(V(1.1, 0.52, 5.4), 0.1, CFrame.new(0, 2.12, 0), K.coral)
	b:box(V(1.1, 4.2, 0.4), 0.1, CFrame.new(0, 0, -2.55), K.coral)
	b:box(V(1.1, 4.2, 0.4), 0.1, CFrame.new(0, 0, 2.55), K.coral)
	b:lathe(
		{ V2(0.01, 0.2), V2(0.8, 0.1), V2(0.8, -0.1), V2(0.01, -0.2) },
		10,
		CFrame.new(0, 1, -2.75) * CFrame.Angles(math.pi / 2, 0, 0),
		K.brass
	)
	return Ink.done(b, { line = 0.15, name = "Crate" })
end

local function flotsam(): MeshPart?
	local b = Mesh.new()
	Ink.barrel(b, CFrame.new(-1.2, -1.6, 0) * CFrame.Angles(0.1, 0, 0.16), 1.5, 3.6, K.teal)
	Ink.barrel(b, CFrame.new(3, -0.6, 1.2) * CFrame.Angles(math.pi / 2, 0.5, 0), 1.3, 3.2, K.saffron)
	Ink.crate(b, CFrame.new(0.6, -0.7, -2.4) * CFrame.Angles(0.1, 0.4, -0.1), V(2.4, 2, 2.4), K.woodPale)
	Ink.beam(b, V(-4.4, -1.4, -2.4), V(4.2, -0.9, 3.4), 0.9, 0.35, K.wood)
	return Ink.done(b, { line = 0.14, name = "Flotsam" })
end

-- Ribs, planks and a snapped mast standing out of the sand; the hull template lies among them.
local function bones(): MeshPart?
	local b = Mesh.new()
	for i = 0, 5 do
		local z = 3 + i * 4.4
		local tall = 13 - i * 1.4
		for _, s in { -1, 1 } do
			if not (i == 2 and s == 1) then
				b:tube(
					Mesh.curve({
						V(s * 1.5, -2, z),
						V(s * 8.5, 2, z + 0.4),
						V(s * 9.4, tall * 0.6, z + 0.8),
						V(s * (6.4 - i * 0.5), tall, z + 1.4),
					}, 5),
					function(t: number)
						return 0.85 - t * 0.5
					end,
					7,
					if i % 2 == 0 then K.woodDark else K.wood
				)
			end
		end
	end
	Ink.beam(b, V(0, -0.6, -4), V(0, 0.6, 29), 1.5, 1.8, K.woodDark)
	Ink.beam(b, V(-9.2, 4.6, 4), V(-8.4, 3.4, 22), 0.5, 1.7, K.wood)
	Ink.beam(b, V(9.2, 2.6, 5), V(8.7, 1.8, 17), 0.5, 1.7, K.woodPale)
	Ink.beam(b, V(-14, 0.2, 12), V(-19, 0.8, 24), 1.6, 0.4, K.woodPale)
	Ink.beam(b, V(14, 0.2, 2), V(21, 0.6, -5), 1.6, 0.4, K.wood)
	return Ink.done(b, { line = 0.22, name = "Bones" })
end

local function rag(): MeshPart?
	local b = Mesh.new()
	-- a torn sail draped off the fallen yard
	local cols, rows = 9, 6
	local id: { number } = {}
	for side = 0, 1 do
		for j = 0, rows do
			for i = 0, cols do
				local u, w = i / cols, j / rows
				local tear = if i % 3 == 1 then 0.62 elseif i % 3 == 2 then 0.86 else 1
				local x = (u - 0.5) * 17
				local y = -w * 10 * tear
				local z = math.sin(u * 7 + w * 2) * 0.7 + w * w * 2.4 + side * 0.18
				id[side * 1000 + j * 20 + i] = b:vert(V(x, y, z), if (i // 2) % 2 == 0 then K.coral else K.cream)
			end
		end
	end
	for j = 0, rows - 1 do
		for i = 0, cols - 1 do
			local function at(s: number, jj: number, ii: number): number
				return id[s * 1000 + jj * 20 + ii]
			end
			b:quad(at(0, j, i), at(0, j, i + 1), at(0, j + 1, i + 1), at(0, j + 1, i))
			b:quad(at(1, j, i), at(1, j + 1, i), at(1, j + 1, i + 1), at(1, j, i + 1))
		end
	end
	Ink.pole(b, V(-10, 0.2, 0), V(10, 0.2, 0), 0.5, 0.38, K.woodDark)
	return Ink.done(b, { line = 0.16, smooth = 60, name = "Rag" })
end

local function puff(c1: Color3): () -> MeshPart?
	return function()
		local b = Mesh.new()
		b:blob(V(5, 4.2, 5), 2, nil, c1)
		b:blob(V(3.4, 3, 3.4), 2, CFrame.new(3.6, 1.4, 1), c1)
		b:blob(V(3.2, 3.2, 3.2), 2, CFrame.new(-3.2, 1.8, -1.4), c1)
		b:blob(V(2.8, 2.6, 2.8), 2, CFrame.new(0.6, 3.2, -2.8), c1)
		return Ink.done(b, { line = 0.42, low = 0.72, high = 1.06, tint = K.teal, name = "Puff" })
	end
end

-- The signal tower: three crooked legs, a crow's nest and a fire bowl.
local function tower(): MeshPart?
	local b = Mesh.new()
	for i = 0, 2 do
		local a = i / 3 * math.pi * 2
		local p, q = V(math.cos(a) * 11, -3, math.sin(a) * 11), V(math.cos(a) * 2.6, 40, math.sin(a) * 2.6)
		Ink.pole(b, p, q, 1.3, 0.8, K.woodDark)
		local a2 = (i + 1) / 3 * math.pi * 2
		for j = 1, 3 do
			local t = j / 4
			local function on(ang: number, k: number): Vector3
				return V(math.cos(ang) * 11, -3, math.sin(ang) * 11):Lerp(
					V(math.cos(ang) * 2.6, 40, math.sin(ang) * 2.6),
					k
				)
			end
			Ink.beam(b, on(a, t), on(a2, t + 0.08), 0.7, 0.9, K.wood)
		end
	end
	b:lathe({ V2(0.01, 39), V2(6.6, 39), V2(7, 40.2), V2(0.01, 40.2) }, 12, nil, K.woodPale)
	b:lathe({ V2(0.01, 41), V2(2.4, 41), V2(5.4, 45), V2(4.6, 45), V2(0.01, 43) }, 14, nil, K.brass)
	b:lathe({ V2(0.01, 49), V2(1.4, 46.6), V2(3.8, 44.4), V2(0.01, 44) }, 9, nil, K.coral)
	b:lathe({ V2(0.01, 47.6), V2(1, 46), V2(2.4, 44.6), V2(0.01, 44.4) }, 9, CFrame.new(1.4, 0, 0.8), K.sun)
	Ink.bunting(b, V(math.cos(0) * 5, 30, 0), V(24, 1, 6), 3, 9, 1.8, { K.leaf, K.cream, K.saffron })
	Ink.bunting(b, V(-3, 30, 4), V(-18, 1, 18), 3, 9, 1.8, { K.leaf, K.cream, K.saffron })
	return Ink.done(b, { line = 0.24, name = "Tower" })
end

local function pennant(): MeshPart?
	local b = Mesh.new()
	Ink.pole(b, V(0, -3, 0), V(0, 13, 0), 0.42, 0.28, K.woodDark)
	b:extrude({ V2(0.2, 8.4), V2(7, 10.6), V2(0.2, 12.6) }, 0.24, 0, nil, K.leaf)
	b:extrude({ V2(0.2, 9.8), V2(3.2, 10.6), V2(0.2, 11.2) }, 0.4, 0, nil, K.cream)
	return Ink.done(b, { line = 0.2, low = 0.92, name = "Pennant" })
end

function Salvage.jobs(): { [string]: () -> MeshPart? }
	return {
		kite_sun = kite(K.saffron, K.coral),
		kite_sky = kite(K.sky, K.cream),
		ribbon_sun = ribbon(K.coral),
		ribbon_sky = ribbon(K.teal),
		crate = crate,
		flotsam = flotsam,
		bones = bones,
		rag = rag,
		puff = puff(C(116, 200, 150)),
		soot = puff(C(92, 58, 84)),
		flare = puff(C(255, 190, 70)),
		tower = tower,
		pennant = pennant,
	}
end

-- Placement --------------------------------------------------------------------------------------------
local function put(name: string, cf: CFrame, scale: number?): MeshPart?
	local t = templates[name]
	if not t then
		return nil
	end
	local p = Mesh.place(t, cf, workspace, scale)
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	return p
end

local function offset(name: string, k: number): CFrame
	local t = templates[name]
	local o = if t then t:GetAttribute("Offset") else nil
	return if typeof(o) == "Vector3" then CFrame.new(o * k) else CFrame.identity
end

local function ground(x: number, z: number): number
	return (Dunes.height(x, z))
end

-- A signal kite on a line: the "loot is here" sign you can read from the wheel.
local function fly(inst: Instance, keep: Dress.Keep)
	local base = inst :: BasePart
	Dress.hide(base)
	local sky = base.Color.B > base.Color.R
	local tag = if sky then "sky" else "sun"
	local foot = base.Position - V(0, 18, 0)
	local seed = (foot.X * 0.13 + foot.Z * 0.07) % 7
	local body = keep(put("kite_" .. tag, CFrame.new(foot + V(0, 30, 0)), 1.25))
	if not body then
		return
	end
	local tails: { MeshPart } = {}
	for i = 1, 4 do
		local r = keep(put("ribbon_" .. tag, CFrame.new(foot), 1.35 - i * 0.12))
		if r then
			table.insert(tails, r)
		end
	end
	local a0 = keep(Instance.new("Attachment")) :: Attachment
	a0.WorldPosition = foot
	a0.Parent = workspace.Terrain
	local a1 = keep(Instance.new("Attachment")) :: Attachment
	a1.Parent = workspace.Terrain
	local line = keep(Instance.new("Beam")) :: Beam
	line.Attachment0, line.Attachment1 = a0, a1
	line.Width0, line.Width1 = 0.26, 0.26
	line.Color = ColorSequence.new(K.ink)
	line.LightInfluence = 0
	line.Transparency = NumberSequence.new(0)
	line.FaceCamera = true
	line.Segments = 8
	line.Parent = body
	local bodyOff = offset("kite_" .. tag, 1.25)
	keep(moving(function(t, _dt, cam)
		if (foot - cam).Magnitude > 1400 then
			return
		end
		t += seed
		local at = foot + V(5 + math.sin(t * 0.9) * 2.6, 29 + math.sin(t * 1.4) * 1.5, 3 + math.cos(t * 0.7) * 2)
		local look = CFrame.lookAt(at, V(cam.X, at.Y + 6, cam.Z))
		local cf = look * CFrame.Angles(-0.2, math.sin(t * 0.8) * 0.3, math.sin(t * 1.7) * 0.16)
		body.CFrame = cf * bodyOff
		a1.WorldPosition = (cf * CFrame.new(0, -5.6, 0)).Position
		local prev = (cf * CFrame.new(0, -6.8, 0)).Position
		for i, r in tails do
			local sway = math.sin(t * 2.4 - i * 0.8) * 0.9
			prev += cf.RightVector * sway + V(0, -1.9, 0)
			r.CFrame = CFrame.lookAt(prev, V(cam.X, prev.Y, cam.Z))
				* CFrame.Angles(0, 0, math.sin(t * 2.4 - i * 0.8) * 0.5)
		end
	end))
end

local function box(name: string): (Instance, Dress.Keep) -> ()
	return function(inst, keep)
		local base = inst :: BasePart
		Dress.hide(base)
		local p = base.Position
		local turn = (p.X * 0.37 + p.Z * 0.21) % 6.28
		local y = ground(p.X, p.Z)
		keep(put(name, CFrame.new(p.X, y + 1.7, p.Z) * CFrame.Angles(0.1, turn, 0.08), 1.25))
	end
end

local function wreck(inst: Instance, keep: Dress.Keep)
	local base = inst :: BasePart
	Dress.hide(base)
	local p = base.Position
	local _, yaw = base.CFrame:ToOrientation()
	local y = ground(p.X, p.Z)
	local at = CFrame.new(p.X, y, p.Z) * CFrame.Angles(0, yaw, 0)
	local pale = C(214, 196, 196)
	local function old(piece: MeshPart?)
		if piece then
			piece.Color = pale
			keep(piece)
		end
	end
	old(put("hull_raider", at * CFrame.new(0, 2.6, -6) * CFrame.Angles(0.24, 0, 0.3), 1.1))
	keep(put("bones", at * CFrame.new(1, 0.4, 2) * CFrame.Angles(0, 0, 0.12)))
	old(put("mast", at * CFrame.new(-3, 2, -4) * CFrame.Angles(0.35, 0.2, 0.62), 0.74))
	keep(put("rag", at * CFrame.new(-12.5, 15.4, -8) * CFrame.Angles(0.1, 0.25, 0.5), 0.9))
	-- two dead legs, knees up
	for i, s in { -1, 1 } do
		local hip = at * CFrame.new(s * 9, 3, -10 + i * 9)
		old(put("femur_raider", hip * CFrame.Angles(0, s * 0.7, 0) * CFrame.Angles(0.9, 0, 0)))
	end
end

-- Thin smoke, dark and leaning: the line on the horizon that says something burned here.
local function smoke(at: Vector3, tall: number, kind: string, keep: Dress.Keep, owner: Instance?)
	local n = 26
	local tpl: MeshPart? = templates[kind]
	local size = if tpl then tpl.Size else Vector3.one
	local rawOff: any = if tpl then tpl:GetAttribute("Offset") else nil
	local off: Vector3 = if typeof(rawOff) == "Vector3" then rawOff else Vector3.zero
	local puffs: { BasePart } = {}
	local frames: { CFrame } = {}
	for idx = 1, n do
		if Mesh.calm and idx > 1 and idx % 6 == 1 then
			task.wait()
			if owner and not owner.Parent then
				return
			end
		end
		local p = keep(put(kind, CFrame.new(at)))
		if p then
			p.CastShadow = false
			table.insert(puffs, p)
			table.insert(frames, p.CFrame)
		end
	end
	local lastAt = 0
	keep(moving(function(t, _dt, eye)
		local dist = (at - eye).Magnitude
		if dist > 2200 then
			return
		end
		if dist > 700 and t - lastAt < 0.066 then
			return
		end
		lastAt = t
		for i, p in puffs do
			local u = (i / n + t * 0.03) % 1
			local k = (0.8 + u * 2.1) * math.min(1, u * 9) * math.clamp((1 - u) * 5, 0.02, 1)
			local spot = at + V(u * u * 90 + math.sin(u * 11 + t * 0.6) * 3, u * tall, math.cos(u * 8 + t * 0.4) * 4)
			-- never let a puff swallow the lens
			k *= math.clamp(((spot - eye).Magnitude - 34) / 40, 0.02, 1)
			p.Size = size * k
			frames[i] = CFrame.new(spot) * CFrame.Angles(0, i * 1.7 + t * 0.12, 0) * CFrame.new(off * k)
		end
		if #puffs > 0 then
			workspace:BulkMoveTo(puffs, frames, Enum.BulkMoveMode.FireCFrameChanged)
		end
	end))
end

-- Your own walker where it fell: your hull and your sail, legs folded, still smoking.
local function ownWreck(inst: Instance, keep: Dress.Keep)
	local base = inst :: BasePart
	Dress.hide(base)
	local p = base.Position
	local _, yaw = base.CFrame:ToOrientation()
	local side: number = if base:GetAttribute("Side") == -1 then -1 else 1
	local sailId = tostring(base:GetAttribute("Sail") or "sail_canvas")
	local at = CFrame.new(p.X, ground(p.X, p.Z), p.Z) * CFrame.Angles(0, yaw, 0)
	local body = at * CFrame.new(0, 3.2, 0) * CFrame.Angles(0.1, 0, side * 0.34)
	keep(put("hull_corsair", body))
	keep(put("mast", body * CFrame.new(0, 0.5, -4) * CFrame.Angles(0, 0, side * 0.12)))
	local cloth = if templates["sail_" .. sailId] then "sail_" .. sailId else "sail_sail_canvas"
	keep(
		put(
			cloth,
			body * CFrame.Angles(0, 0, side * 0.12) * CFrame.new(0, 21.4, -5.6) * CFrame.Angles(0.16, 0.12, 0),
			0.94
		)
	)
	keep(put("flag", body * CFrame.new(-side * 2.8, 25.6, -4) * CFrame.Angles(0, 0, side * 0.12), 0.9))
	for i, z in { -11, 1, 12 } do
		if Mesh.calm and i > 1 then
			task.wait()
			if not base.Parent then
				return
			end
		end
		for _, s in { -1, 1 } do
			-- the legs that were shot away lie flat; the others are still folded at the knee
			local shot = s == side
			local hip = at * CFrame.new(s * 9, if shot then 3 else 6, z)
			local out = hip * CFrame.Angles(0, -s * math.pi / 2 + s * (i - 2) * 0.5, 0)
			local lift = if shot then 0.12 else 0.95
			keep(put("femur_corsair", out * CFrame.Angles(lift, 0, 0)))
			local knee = out * CFrame.Angles(lift, 0, 0) * CFrame.new(0, 0, -13)
			local pos = knee.Position
			local dir = out.LookVector
			local down = if shot then 0.06 else 0.62
			local aim = CFrame.lookAt(pos, pos + dir * math.cos(down) - V(0, math.sin(down), 0))
			keep(put("tibia_corsair", aim))
		end
	end
	if Mesh.calm then
		task.wait()
		if not base.Parent then
			return
		end
	end
	smoke((body * CFrame.new(0, 6, 4)).Position, 260, "soot", keep, base)
end

-- A signal tower: the same frame as the way home, one saffron flag up, thin smoke.
local function signal(inst: Instance, keep: Dress.Keep)
	local base = inst :: BasePart
	Dress.hide(base)
	local x, z = base.Position.X, base.Position.Z
	local y = ground(x, z)
	keep(put("tower", CFrame.new(x, y, z), 0.9))
	keep(put("flag", CFrame.new(x, y + 50, z), 2.4))
	smoke(V(x, y + 42, z), 130, "flare", keep, base)
end

-- Homeward smoke: a tower, a tall column of green puffs, and pennants round the holding ground.
local function beacon(inst: Instance, keep: Dress.Keep)
	local base = inst :: BasePart
	Dress.hide(base)
	local rawSide: any = base:GetAttribute("Side")
	local side: Vector3 = if typeof(rawSide) == "Vector3" then rawSide else Vector3.zero
	local x, z = base.Position.X + side.X, base.Position.Z + side.Z
	local y = ground(x, z)
	keep(put("tower", CFrame.new(x, y, z), 1.15))
	local top = V(x, y + 54, z)
	local COUNT, TALL = 15, 250
	local tpl: MeshPart? = templates.puff
	local size = if tpl then tpl.Size else Vector3.one
	local rawOff: any = if tpl then tpl:GetAttribute("Offset") else nil
	local off: Vector3 = if typeof(rawOff) == "Vector3" then rawOff else Vector3.zero
	local puffs: { BasePart } = {}
	local frames: { CFrame } = {}
	for idx = 1, COUNT do
		if Mesh.calm and idx > 1 and idx % 5 == 1 then
			task.wait()
			if not base.Parent then
				return
			end
		end
		local p = keep(put("puff", CFrame.new(top)))
		if p then
			p.CastShadow = false
			table.insert(puffs, p)
			table.insert(frames, p.CFrame)
		end
	end
	local lastAt = 0
	keep(moving(function(t, _dt, eye)
		local dist = (top - eye).Magnitude
		if dist > 2400 then
			return
		end
		if dist > 700 and t - lastAt < 0.066 then
			return
		end
		lastAt = t
		for i, p in puffs do
			local u = (i / COUNT + t * 0.045) % 1
			local k = (0.7 + u * 2.9) * math.min(1, u * 9) * math.clamp((1 - u) * 6, 0.02, 1)
			local lean = u * u * 60
			local at = top + V(lean + math.sin(u * 9 + t * 0.5) * 3, u * TALL, math.cos(u * 7 + t * 0.4) * 3)
			p.Size = size * k
			frames[i] = CFrame.new(at) * CFrame.Angles(0, i * 1.7 + t * 0.12, 0) * CFrame.new(off * k)
		end
		if #puffs > 0 then
			workspace:BulkMoveTo(puffs, frames, Enum.BulkMoveMode.FireCFrameChanged)
		end
	end))
end

local function ring(inst: Instance, keep: Dress.Keep)
	local base = inst :: BasePart
	Dress.hide(base)
	local x, z = base.Position.X, base.Position.Z
	local r = base.Size.Y / 2
	local n = 28
	for i = 1, n do
		local a = i / n * math.pi * 2
		local px, pz = x + math.cos(a) * r, z + math.sin(a) * r
		keep(
			put(
				"pennant",
				CFrame.new(px, ground(px, pz), pz) * CFrame.Angles(0, i * 0.35, math.sin(i * 2.3) * 0.08),
				1.3
			)
		)
	end
end

function Salvage.start(t: { [string]: MeshPart })
	templates = t
	Dress.on("Shimmer", fly)
	Dress.on("Crate", box("crate"))
	Dress.on("Flotsam", box("flotsam"))
	Dress.on("Derelict", wreck)
	Dress.on("Beacon", beacon)
	Dress.on("HoldRing", ring)
	Dress.on("OwnWreck", ownWreck)
	Dress.on("SignalTower", signal)
	RunService.RenderStepped:Connect(function(dt)
		if next(movers) == nil then
			return
		end
		local cam = workspace.CurrentCamera
		if not cam then
			return
		end
		local eye = cam.CFrame.Position
		local now = os.clock()
		for fn in movers do
			fn(now, dt, eye)
		end
	end)
end

return Salvage
