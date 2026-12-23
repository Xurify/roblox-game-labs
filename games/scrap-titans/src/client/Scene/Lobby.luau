--!strict
-- The square in front of the garage: two gates to walk through, the board with the tallest Mecha, and a pole
-- that shows how tall every foe is, so you can stand next to it and be impressed.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Defs = require(ReplicatedStorage.Shared.Defs)
local Rules = require(ReplicatedStorage.Shared.Sim.Climb)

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
local STEEL, DARK, INK = rgb(118, 118, 134), rgb(58, 56, 68), rgb(28, 27, 36)
local BONE = rgb(232, 220, 196)
local WHITE = Color3.new(1, 1, 1)

local Lobby = {}
Lobby.OnGate = nil :: ((string) -> ())?

local function paving(): B
	local b = Mesh.new()
	for ix = -3, 3 do
		for iz = -3, 3 do
			local far = math.max(math.abs(ix), math.abs(iz))
			local c = if (ix + iz) % 2 == 0 then rgb(104, 101, 112) else rgb(95, 92, 104)
			b:box(V(14.6, 0.5, 11.8), 0.14, at(ix * 14.8, 0.8, iz * 12), if far == 3 then rgb(80, 78, 92) else c)
		end
	end
	-- a round plate in the middle, where people gather
	b:lathe({ V2(15, 1.02), V2(15, 1.2), V2(14.4, 1.28), V2(0, 1.28) }, 40, at(0, 0, 0), rgb(72, 70, 84))
	for i = 0, 39 do
		if i % 2 == 0 then
			slab(b, V(1.5, 0.05, 0.6), rot(0, i / 40 * math.pi * 2, 0) * at(0, 1.3, -13.6), Art.Yellow)
		end
	end
	for i = 0, 7 do
		slab(b, V(0.35, 0.05, 6), rot(0, i / 8 * math.pi * 2, 0) * at(0, 1.3, -7.6), BONE)
	end
	return b
end

local function arch(): B
	local b = Mesh.new()
	for s = -1, 1, 2 do
		b:box(V(3, 15, 4), 0.4, at(s * 8.6, 7.6, 0), DARK)
		b:box(V(3.4, 1.4, 4.6), 0.3, at(s * 8.6, 0.8, 0), STEEL)
		b:box(V(1.2, 10, 4.3), 0.2, at(s * 8.6, 7.4, 0), rgb(226, 168, 34))
		for i = 0, 5 do
			slab(b, V(1.24, 0.8, 4.34), at(s * 8.6, 3.4 + i * 1.6, 0) * rot(0.5, 0, 0), INK)
		end
		beam(b, V(s * 8.6, 14, 0), V(s * 4, 17.6, 0), 1.4, STEEL, 3)
	end
	b:box(V(20.4, 4.8, 2.6), 0.5, at(0, 18, 0), INK)
	b:box(V(21, 0.9, 3.2), 0.24, at(0, 15.4, 0), STEEL)
	b:box(V(21, 0.7, 3.2), 0.24, at(0, 20.7, 0), STEEL)
	return b
end

local function boardFrame(): B
	local b = Mesh.new()
	b:box(V(27, 19, 1.4), 0.4, at(0, 0, 0.5), DARK)
	for s = -1, 1, 2 do
		b:box(V(1.6, 21, 2.4), 0.3, at(s * 13.4, 0, 0), rgb(226, 168, 34))
		beam(b, V(s * 10, -9, 1), V(s * 10, 6, 1.6), 1, STEEL)
	end
	b:box(V(28.6, 1.4, 2.6), 0.3, at(0, 9.6, 0), STEEL)
	return b
end

local function polePiece(): B
	local b = Mesh.new()
	b:box(V(1.5, 44, 1.5), 0.2, at(0, 0, 0), BONE)
	for m = 0, 43 do
		slab(b, V(if m % 5 == 0 then 1.4 else 0.8, 0.14, 1.56), at(if m % 5 == 0 then 0 else -0.3, -22 + m, 0), INK)
	end
	b:box(V(5, 1.4, 5), 0.3, at(0, -21.6, 0), DARK)
	return b
end

local function sign(face: BasePart, side: Enum.NormalId, ppu: number): SurfaceGui
	local g = Instance.new("SurfaceGui")
	g.Face = side
	g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	g.PixelsPerStud = ppu
	g.LightInfluence = 0.1
	g.Parent = face
	return g
end
local function text(parent: Instance, s: string, font: Font, color: Color3, pos: UDim2, size: UDim2): TextLabel
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Text, t.FontFace, t.TextColor3 = s, font, color
	t.TextScaled = true
	t.Position, t.Size = pos, size
	t.Parent = parent
	return t
end
local function pane(cf: CFrame, size: Vector3, color: Color3, into: Instance): Part
	local p = Instance.new("Part")
	p.Size, p.CFrame, p.Color = size, cf, color
	p.Anchored, p.CastShadow = true, false
	p.CanCollide, p.CanQuery, p.CanTouch = false, false, false
	p.Material = Enum.Material.SmoothPlastic
	p.Parent = into
	return p
end

local gates: { [BasePart]: string } = {}

function Lobby.start(root: Instance)
	local folder = Instance.new("Folder")
	folder.Name = "Lobby"
	folder.Parent = root
	local T: { [string]: MeshPart } = {}
	local ready = Instance.new("BindableEvent")
	local isReady = false
	task.spawn(function()
		local draws: { [string]: () -> B } = { paving = paving, arch = arch, board = boardFrame, pole = polePiece }
		local jobs: { [string]: () -> MeshPart? } = {}
		for name, draw in draws do
			jobs[name] = function()
				local b = draw()
				b:shade({ low = 0.82, high = 1.05, under = 0.7, grain = 0.05 })
				return b:build({ smooth = 24, material = Enum.Material.SmoothPlastic })
			end
		end
		T = Mesh.all(jobs)
		isReady = true
		ready:Fire()
	end)
	local function put(name: string, cf: CFrame, into: Instance)
		if not isReady then
			ready.Event:Wait()
		end
		local t = T[name]
		if t then
			Mesh.place(t, cf, into, 1)
		end
	end
	local function bag(keep: Dress.Keep): Folder
		local f = Instance.new("Folder")
		f.Parent = folder
		keep(f)
		return f
	end

	Dress.on("ScrapSquare", function(inst, keep)
		put("paving", (inst :: BasePart).CFrame * at(0, -0.5, 0), bag(keep))
	end)

	Dress.on("ScrapGate", function(inst, keep)
		local pad = inst :: BasePart
		Dress.hide(pad)
		local f = bag(keep)
		gates[pad] = tostring(pad:GetAttribute("Go"))
		local base = pad.CFrame
		put("arch", base, f)
		local tone = if gates[pad] == "test" then rgb(70, 214, 190) else Art.Red
		local glow = pane(base * at(0, 0.2, 0), V(14, 0.12, 3), tone, f)
		glow.Material = Enum.Material.Neon
		local veil = pane(base * at(0, 7.6, 0), V(14.2, 14.6, 0.1), tone, f)
		veil.Material = Enum.Material.Neon
		veil.Transparency = 0.82
		for _, s in { -1, 1 } do
			local face = pane(base * at(0, 18, s * 1.36), V(19, 4.2, 0.06), INK, f)
			local g = sign(face, if s > 0 then Enum.NormalId.Back else Enum.NormalId.Front, 30)
			text(
				g,
				tostring(pad:GetAttribute("Label")),
				Art.DisplayItalic,
				Art.Yellow,
				UDim2.fromScale(0.04, 0.04),
				UDim2.fromScale(0.92, 0.6)
			)
			text(
				g,
				tostring(pad:GetAttribute("Line")),
				Art.Display,
				WHITE,
				UDim2.fromScale(0.04, 0.66),
				UDim2.fromScale(0.92, 0.28)
			)
		end
	end)

	Dress.on("ScrapTallest", function(inst, keep)
		local wall = inst :: BasePart
		Dress.hide(wall)
		local f = bag(keep)
		put("board", wall.CFrame * rot(0, math.pi, 0), f)
		local face = pane(wall.CFrame * at(0, 0, 0.3), V(24.6, 17, 0.1), rgb(20, 34, 74), f)
		local g = sign(face, Enum.NormalId.Back, 26)
		text(g, "TALLEST MECHA", Art.DisplayItalic, Art.Yellow, UDim2.fromScale(0.05, 0.02), UDim2.fromScale(0.9, 0.15))
		local rows: { { TextLabel } } = {}
		for i = 1, 8 do
			local y = 0.19 + (i - 1) * 0.098
			local size = UDim2.fromScale(0.1, 0.08)
			local n =
				text(g, tostring(i), Art.Display, if i <= 3 then Art.Yellow else BONE, UDim2.fromScale(0.04, y), size)
			local who = text(g, "", Art.Display, WHITE, UDim2.fromScale(0.16, y), UDim2.fromScale(0.54, 0.08))
			local tall = text(g, "", Art.Display, Art.Yellow, UDim2.fromScale(0.72, y), UDim2.fromScale(0.24, 0.08))
			who.TextXAlignment, tall.TextXAlignment = Enum.TextXAlignment.Left, Enum.TextXAlignment.Right
			rows[i] = { n, who, tall }
		end
		local none = text(
			g,
			"Nobody yet. Be the first!",
			Art.Display,
			BONE,
			UDim2.fromScale(0.1, 0.45),
			UDim2.fromScale(0.8, 0.1)
		)
		local map = workspace:WaitForChild("Map", 10)
		local function write()
			local raw = if map then tostring(map:GetAttribute("Tallest") or "") else ""
			local lines = if raw == "" then {} else string.split(raw, "\n")
			none.Visible = #lines == 0
			for i, row in rows do
				local cells = string.split(lines[i] or "|", "|")
				row[1].Visible = lines[i] ~= nil
				row[2].Text, row[3].Text = cells[1] or "", cells[2] or ""
				row[2].TextColor3 = if cells[1] == Players.LocalPlayer.DisplayName then Art.Yellow else WHITE
			end
		end
		write()
		if map then
			map:GetAttributeChangedSignal("Tallest"):Connect(write)
		end
	end)

	Dress.on("ScrapPole", function(inst, keep)
		local p = inst :: BasePart
		Dress.hide(p)
		local f = bag(keep)
		put("pole", p.CFrame, f)
		local foot = p.CFrame * at(0, -p.Size.Y / 2, 0)
		local function mark(height: number, label: string, tone: Color3)
			local flag = pane(foot * at(6.4, height, 0) * rot(0, 0.5, 0), V(10.4, 1.9, 0.3), tone, f)
			local g = sign(flag, Enum.NormalId.Back, 40)
			text(g, label, Art.DisplayItalic, INK, UDim2.fromScale(0.04, 0.08), UDim2.fromScale(0.92, 0.84))
		end
		mark(Rules.Start, `YOU  {Rules.Start} m`, Art.Yellow)
		for rung = 1, Rules.Rungs do
			local foe = Rules.foe(rung, 0, 0.5)
			local paint = Defs.paint(foe.paint)
			local tone = if paint then Defs.color(paint.color):Lerp(WHITE, 0.25) else Art.Red
			mark(foe.height, `{foe.name}  {math.floor(foe.height + 0.5)} m`, tone)
		end
	end)

	-- Standing in a gate for a moment takes you there.
	local since, inside = 0, nil :: BasePart?
	RunService.Heartbeat:Connect(function()
		local char = Players.LocalPlayer.Character
		local body = if char then char.PrimaryPart else nil
		local found: BasePart? = nil
		if body then
			for pad in gates do
				local q = pad.CFrame:PointToObjectSpace(body.Position)
				if math.abs(q.X) < 7 and math.abs(q.Z) < 2.4 and math.abs(q.Y) < 12 then
					found = pad
				end
			end
		end
		if found ~= inside then
			inside, since = found, os.clock()
		elseif found and since > 0 and os.clock() - since > 0.15 then
			since = 0
			local cb = Lobby.OnGate
			if cb then
				cb(gates[found])
			end
		end
	end)
end

return Lobby
