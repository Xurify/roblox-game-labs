--!strict
-- The garage: a hall inside the ribs of a dead titan. The sky comes in between them, every bay has a lamp,
-- a frame with its owner's name and best height, and a floor plate you can find your Mecha by.
local Players = game:GetService("Players")

local Art = require(script.Parent.Parent.Art)
local Dress = require(script.Parent.Parent.Kit.Dress)
local Mesh = require(script.Parent.Parent.Kit.Mesh)
local Shapes = require(script.Parent.Shapes)

type B = Mesh.Builder
local V, V2, at, rot = Vector3.new, Vector2.new, CFrame.new, CFrame.Angles
local slab, beam = Shapes.slab, Shapes.beam
local function rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end
local WHITE = Color3.new(1, 1, 1)
local STEEL, DARK, INK = rgb(118, 118, 134), rgb(58, 56, 68), rgb(28, 27, 36)
local BONE, RUST, RED = rgb(232, 220, 196), rgb(120, 58, 48), rgb(188, 52, 44)
local LONG = 156 -- of the deck
local RIBS = { -66, -44, -22, 0, 22, 44, 66 }

-- One side of a rib, from the ground to the spine.
local ARC = Mesh.curve({ V(43, -1, 0), V(47, 14, 0), V(43, 30, 0), V(29, 42, 0), V(8, 47, 0) }, 5)

local function ribs(): B
	local b = Mesh.new()
	for n, z in RIBS do
		for s = -1, 1, 2 do
			-- two of them broke off when it fell
			local stop = if n == 2 and s > 0 then 0.55 elseif n == 6 and s < 0 then 0.7 else 1
			local path: { Vector3 } = {}
			local tones: { Color3 } = {}
			for i, p in ARC do
				local t = (i - 1) / (#ARC - 1)
				if t > stop then
					break
				end
				table.insert(path, V(p.X * s, p.Y, z + math.sin(t * 2.4) * 2.5))
				table.insert(tones, if t < 0.2 then DARK elseif t > 0.42 and t < 0.54 then BONE else RED)
			end
			b:tube(path, function(t: number): number
				return 2.5 - 1.1 * t * stop
			end, 8, tones)
			b:box(V(7, 5, 7.5), 0.8, at(s * 43.5, 2, z), DARK)
			b:box(V(5.4, 2, 9), 0.5, at(s * 43.5, 5, z), STEEL)
			local knee = path[math.floor(#path * 0.36)]
			b:lathe(
				{ V2(3.2, -0.8), V2(3.4, 0), V2(3.2, 0.8), V2(0, 0.8) },
				10,
				at(knee) * rot(-math.pi / 2, 0, 0),
				RUST
			)
		end
	end
	-- the spine
	for z = -72, 72, 9 do
		b:box(V(9, 5.5, 6.6), 0.9, at(0, 48, z), if z % 18 == 0 then BONE else rgb(206, 194, 172))
		b:box(V(3, 5, 4), 0.5, at(0, 52, z) * rot(0.3, 0, 0), rgb(196, 182, 158))
	end
	beam(b, V(0, 47, -76), V(0, 47, 76), 3.4, DARK, 3.4)
	return b
end

-- Sun sails between the ribs, in the two paints of the titan.
local function sails(): B
	local b = Mesh.new()
	local function sail(z0: number, z1: number, s: number, from: number, to: number, c1: Color3, c2: Color3)
		local rows = 6
		for i = from, to - 1 do
			local p, q = ARC[i], ARC[i + 1]
			for r = 0, rows - 1 do
				local function spot(a: Vector3, t: number): Vector3
					local dip = math.sin(t * math.pi) * 2.6
					return V((a.X - dip * 0.35) * s, a.Y - dip, z0 + (z1 - z0) * t)
				end
				local a, c = spot(p, r / rows), spot(p, (r + 1) / rows)
				local d, e = spot(q, (r + 1) / rows), spot(q, r / rows)
				local tone = if r % 2 == 0 then c1 else c2
				local v = { b:vert(a, tone), b:vert(c, tone), b:vert(d, tone), b:vert(e, tone) }
				b:quad(v[1], v[2], v[3], v[4])
				local w = { b:vert(a, tone), b:vert(c, tone), b:vert(d, tone), b:vert(e, tone) }
				b:quad(w[4], w[3], w[2], w[1])
			end
		end
	end
	sail(-44, -22, -1, 11, 19, BONE, rgb(54, 96, 168))
	sail(0, 22, -1, 12, 21, BONE, rgb(214, 92, 44))
	sail(22, 44, 1, 10, 19, BONE, rgb(54, 96, 168))
	sail(-22, 0, 1, 13, 21, BONE, rgb(222, 168, 40))
	return b
end

local function deck(): B
	local b = Mesh.new()
	local tones = { rgb(92, 90, 104), rgb(84, 82, 96), rgb(100, 97, 110) }
	for ix = -2, 2 do
		for iz = -4, 4 do
			local c = tones[(ix * 5 + iz * 3) % 3 + 1]
			b:box(V(17.7, 0.5, 17), 0.12, at(ix * 17.9, 0.82, iz * 17.3), c)
		end
	end
	for s = -1, 1, 2 do
		-- the aisle, and the two edges
		slab(b, V(0.8, 0.04, LONG), at(s * 9, 1.1, 0), Art.Yellow)
		b:box(V(1.4, 1.6, LONG + 2), 0.2, at(s * 45.2, 0.7, 0), DARK)
		for i = -14, 14 do
			slab(b, V(0.3, 0.05, 2.4), at(s * 44.6, 1.52, i * 5.4) * rot(0, 0.5, 0), Art.Yellow)
		end
	end
	for i = 0, 5 do
		for s = -1, 1, 2 do
			slab(b, V(1.1, 0.04, 5), at(s * 1.5, 1.1, 48 - i * 20) * rot(0, -s * 0.72, 0), rgb(214, 208, 196))
		end
	end
	return b
end

-- What stands behind a Mecha. Origin on the floor under it, it faces -Z like its Mecha.
local function frame(): B
	local b = Mesh.new()
	for s = -1, 1, 2 do
		b:box(V(1.5, 17, 1.8), 0.2, at(s * 8, 8.5, 6.4), rgb(226, 168, 34))
		b:box(V(3, 1.2, 4), 0.3, at(s * 8, 0.6, 6.2), DARK)
		beam(b, V(s * 8, 11, 6), V(s * 4.6, 16, 6.2), 0.8, DARK)
		for i = 0, 4 do
			slab(b, V(1.56, 0.7, 1.86), at(s * 8, 2.6 + i * 1.5, 6.4) * rot(0, 0, 0.5), INK, 1)
		end
		-- hoses that feed it
		b:tube(
			Mesh.curve({ V(s * 6, 16, 6), V(s * 6.4, 11, 5.4), V(s * 4.4, 8, 5), V(s * 2.4, 7.4, 3.4) }, 5),
			0.26,
			6,
			DARK
		)
	end
	b:box(V(18.4, 1.5, 2), 0.25, at(0, 17, 6.4), rgb(226, 168, 34))
	b:box(V(13.4, 3.4, 0.7), 0.25, at(0, 19.6, 6), INK)
	-- a wall of drawers, and a bench with a vice
	for i = 0, 2 do
		b:box(V(4.2, 1.4, 2), 0.16, at(-4.6, 1 + i * 1.5, 7), if i == 1 then rgb(176, 48, 42) else rgb(196, 58, 48))
		slab(b, V(1.8, 0.2, 0.16), at(-4.6, 1.2 + i * 1.5, 5.94), BONE)
	end
	b:box(V(5, 0.4, 2.4), 0.1, at(4.4, 2.7, 7), rgb(150, 96, 62))
	for s = -1, 1, 2 do
		slab(b, V(0.4, 2.6, 2), at(4.4 + s * 2, 1.3, 7), DARK)
	end
	b:box(V(1.2, 0.9, 1), 0.16, at(5.2, 3.3, 6.8), STEEL)
	return b
end

local function plate(): B
	local b = Mesh.new()
	b:lathe({ V2(8.2, 0), V2(8.2, 0.24), V2(7.8, 0.34), V2(0, 0.34) }, 30, at(0, 0, 0), rgb(70, 68, 82))
	for i = 0, 29 do
		local a = i / 30 * math.pi * 2
		if i % 2 == 0 then
			slab(b, V(1.0, 0.05, 0.9), rot(0, a, 0) * at(0, 0.36, -7.2) * rot(0, 0.4, 0), Art.Yellow)
		end
	end
	return b
end

local function ring(): B
	local b = Mesh.new()
	b:lathe({ V2(9.1, 0), V2(9.1, 0.12), V2(8.6, 0.12), V2(8.6, 0) }, 36, at(0, 0, 0), WHITE)
	return b
end

local function lamp(): B
	local b = Mesh.new()
	b:lathe({ V2(0.6, 2.4), V2(0.9, 1.6), V2(2.6, 0), V2(2.8, -0.3), V2(2.5, -0.3) }, 16, at(0, 0, 0), rgb(48, 104, 96))
	slab(b, V(0.2, 26, 0.2), at(0, 15, 0), INK)
	return b
end

-- Steps up to the hatch.
local function steps(): B
	local b = Mesh.new()
	for i = 1, 3 do
		b:box(V(3, 0.24, 1.1), 0.06, at(0, i * 0.8, -i * 0.9), STEEL)
		slab(b, V(3.02, 0.12, 0.14), at(0, i * 0.8 + 0.08, -i * 0.9 + 0.54), Art.Yellow)
	end
	for s = -1, 1, 2 do
		beam(b, V(s * 1.5, 0.1, 0.2), V(s * 1.5, 2.5, -2.8), 0.24, DARK)
		beam(b, V(s * 1.5, 0, -3), V(s * 1.5, 4.4, -3), 0.2, DARK)
		beam(b, V(s * 1.5, 2.2, 0.2), V(s * 1.5, 4.4, -3), 0.2, Art.Yellow)
	end
	return b
end

local Hangar = {}

function Hangar.start(root: Instance)
	local folder = Instance.new("Folder")
	folder.Name = "Hangar"
	folder.Parent = root
	local T: { [string]: MeshPart } = {}
	local ready = false
	task.spawn(function()
		local function bake(draw: () -> B, reach: number?): () -> MeshPart?
			return function()
				local b = draw()
				b:shade({ low = 0.8, high = 1.05, under = 0.7, grain = 0.05 })
				return b:build({ smooth = reach or 24, material = Enum.Material.SmoothPlastic })
			end
		end
		T = Mesh.all({
			ribs = bake(ribs, 40),
			sails = bake(sails),
			deck = bake(deck),
			frame = bake(frame),
			plate = bake(plate),
			lamp = bake(lamp),
			steps = bake(steps),
			ring = function()
				return ring():build({ smooth = 24, material = Enum.Material.Neon })
			end,
		})
		ready = true
	end)
	local function put(name: string, cf: CFrame, into: Instance): MeshPart?
		while not ready do
			task.wait(0.1)
		end
		local t = T[name]
		return if t then Mesh.place(t, cf, into, 1) else nil
	end

	Dress.on("ScrapHangar", function(inst, keep)
		local base = (inst :: BasePart).CFrame * at(0, -0.5, 0)
		local f = Instance.new("Folder")
		f.Parent = folder
		keep(f)
		put("deck", base, f)
		put("ribs", base, f)
		put("sails", base, f)
	end)

	Dress.on("ScrapBay", function(inst, keep)
		local pad = inst :: BasePart
		Dress.hide(pad)
		local base = pad.CFrame * at(0, 0.09, 0)
		local f = Instance.new("Folder")
		f.Parent = folder
		keep(f)
		put("plate", base, f)
		put("frame", base, f)
		put("steps", base * at(3.6, 0, -6.4) * rot(0, 0.5, 0) * rot(0, math.pi, 0), f)
		local hood = put("lamp", base * at(0, 24, -3), f)
		if hood then
			local bulb = Instance.new("Part")
			bulb.Shape = Enum.PartType.Cylinder
			bulb.Size = V(0.3, 4.6, 4.6)
			bulb.CFrame = base * at(0, 23.8, -3) * rot(0, 0, math.pi / 2)
			bulb.Material = Enum.Material.Neon
			bulb.Color = rgb(255, 236, 196)
			bulb.Anchored, bulb.CastShadow = true, false
			bulb.CanCollide, bulb.CanQuery, bulb.CanTouch = false, false, false
			bulb.Parent = f
			local spot = Instance.new("SpotLight")
			spot.Face = Enum.NormalId.Left
			spot.Angle, spot.Range, spot.Brightness = 80, 34, 3.4
			spot.Color = rgb(255, 224, 178)
			spot.Shadows = false
			spot.Parent = bulb
		end
		local halo = put("ring", base * at(0, 0.2, 0), f)

		local board = Instance.new("Part")
		board.Name = "Board"
		board.Size = V(12.6, 2.9, 0.1)
		board.CFrame = base * at(0, 19.6, 5.6)
		board.Color = INK
		board.Anchored, board.CastShadow = true, false
		board.CanCollide, board.CanQuery, board.CanTouch = false, false, false
		board.Parent = f
		local g = Instance.new("SurfaceGui")
		g.Face = Enum.NormalId.Front
		g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		g.PixelsPerStud = 36
		g.LightInfluence = 0.2
		g.Parent = board
		local label = Instance.new("TextLabel")
		label.BackgroundTransparency = 1
		label.Size = UDim2.fromScale(0.94, 0.8)
		label.Position = UDim2.fromScale(0.03, 0.1)
		label.FontFace = Art.DisplayItalic
		label.TextScaled = true
		label.TextColor3 = Art.Yellow
		label.Parent = g
		local function write()
			local who, best = tostring(pad:GetAttribute("Who") or ""), tonumber(pad:GetAttribute("Best")) or 0
			local mine = who ~= "" and who == Players.LocalPlayer.DisplayName
			label.Text = if who == ""
				then `BAY {tostring(pad:GetAttribute("Bay"))}`
				elseif best > 0 then `{string.upper(who)}  {string.format("%.1f m", best)}`
				else string.upper(who)
			label.TextColor3 = if mine then Art.Yellow elseif who == "" then STEEL else WHITE
			if halo then
				halo.Color = if mine then Art.Yellow elseif who == "" then rgb(70, 68, 82) else rgb(70, 190, 230)
			end
		end
		write()
		pad:GetAttributeChangedSignal("Who"):Connect(write)
		pad:GetAttributeChangedSignal("Best"):Connect(write)
	end)
end

return Hangar
