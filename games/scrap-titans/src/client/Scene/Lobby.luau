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
local Home = require(script.Parent.Home)
local Valley = require(script.Parent.Valley)

local V, at, rot = Vector3.new, CFrame.new, CFrame.Angles
local function rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end
local WHITE = Color3.new(1, 1, 1)

local Lobby = {}
Lobby.OnGate = nil :: ((string) -> ())?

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

function Lobby.start(root: Instance, place: Valley.Set)
	local folder = Instance.new("Folder")
	folder.Name = "Lobby"
	folder.Parent = root
	local function bag(keep: Dress.Keep): Folder
		local f = Instance.new("Folder")
		f.Parent = folder
		keep(f)
		return f
	end

	Dress.on("ScrapSquare", function(inst, keep)
		local base, f = (inst :: BasePart).CFrame * at(0, -0.5, 0), bag(keep)
		place("homePaving", base, f)
		for _, c in { { -30, 34 }, { 30, 34 }, { -47, 6 }, { 47, 6 } } do
			place("homeLight", base * at(c[1], 0.9, c[2]) * rot(0, math.atan2(c[1], c[2]), 0), f)
		end
		local r = Random.new(5)
		for i = 0, 27 do
			local s = if i % 2 == 0 then 1 else -1
			local spot = if i < 16
				then at(s * r:NextNumber(48, 52), 0.8, -38 + i * 5)
				else at(-40 + (i - 16) * 7.2, 0.8, s * r:NextNumber(38, 41))
			local name = if i % 3 == 0 then "tuft" elseif i % 3 == 1 then "blooms" else "blooms2"
			place(name, base * spot * rot(0, i * 1.7, 0), f, 0.85, nil, false)
		end
	end)

	Dress.on("ScrapGate", function(inst, keep)
		local pad = inst :: BasePart
		Dress.hide(pad)
		local f = bag(keep)
		gates[pad] = tostring(pad:GetAttribute("Go"))
		local base = pad.CFrame
		for _, name in { "homeGate", "homeGateWood", "homeGateGreen" } do
			place(name, base, f)
		end
		local tone = if gates[pad] == "test" then rgb(70, 214, 190) else Art.Red
		local glow = pane(base * at(0, 0.2, 0), V(14, 0.12, 3), tone, f)
		glow.Material = Enum.Material.Neon
		local veil = pane(base * at(0, 7.6, 0), V(14.2, 14.6, 0.1), tone, f)
		veil.Material = Enum.Material.Neon
		veil.Transparency = 0.82
		for _, s in { -1, 1 } do
			local face = pane(base * at(0, 18, s * 1.36), V(19, 4.2, 0.06), Home.Wood, f)
			local g = sign(face, if s > 0 then Enum.NormalId.Back else Enum.NormalId.Front, 30)
			text(
				g,
				tostring(pad:GetAttribute("Label")),
				Art.DisplayItalic,
				Home.Gold,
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
		place("homeBoard", wall.CFrame * rot(0, math.pi, 0), f)
		place("homeBoardGreen", wall.CFrame * rot(0, math.pi, 0), f)
		local face = pane(wall.CFrame * at(0, 0, 0.3), V(24.6, 17, 0.1), Home.Slate, f)
		local g = sign(face, Enum.NormalId.Back, 26)
		text(g, "TALLEST MECHA", Art.DisplayItalic, Home.Gold, UDim2.fromScale(0.05, 0.02), UDim2.fromScale(0.9, 0.15))
		local rows: { { TextLabel } } = {}
		for i = 1, 8 do
			local y = 0.19 + (i - 1) * 0.098
			local size = UDim2.fromScale(0.1, 0.08)
			local n = text(
				g,
				tostring(i),
				Art.Display,
				if i <= 3 then Home.Gold else Home.Cream,
				UDim2.fromScale(0.04, y),
				size
			)
			local who = text(g, "", Art.Display, WHITE, UDim2.fromScale(0.16, y), UDim2.fromScale(0.54, 0.08))
			local tall = text(g, "", Art.Display, Home.Gold, UDim2.fromScale(0.72, y), UDim2.fromScale(0.24, 0.08))
			who.TextXAlignment, tall.TextXAlignment = Enum.TextXAlignment.Left, Enum.TextXAlignment.Right
			rows[i] = { n, who, tall }
		end
		local none = text(
			g,
			"Nobody yet. Be the first!",
			Art.Display,
			Home.Cream,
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
				row[2].TextColor3 = if cells[1] == Players.LocalPlayer.DisplayName then Home.Gold else WHITE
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
		place("homePole", p.CFrame, f)
		local foot = p.CFrame * at(0, -p.Size.Y / 2, 0)
		local function mark(height: number, label: string, tone: Color3)
			local flag = pane(foot * at(6.4, height, 0) * rot(0, 0.5, 0), V(10.4, 1.9, 0.3), tone, f)
			local g = sign(flag, Enum.NormalId.Back, 40)
			text(g, label, Art.DisplayItalic, Home.Ink, UDim2.fromScale(0.04, 0.08), UDim2.fromScale(0.92, 0.84))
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
