--!strict
-- The garage: a hall inside the ribs of a sleeping giant (drawn in Home.luau). The sky comes in between them, every bay has a lamp,
-- a frame with its owner's name and best height, and a floor plate you can find your Mecha by.
local Players = game:GetService("Players")

local Art = require(script.Parent.Parent.Art)
local Dress = require(script.Parent.Parent.Kit.Dress)
local Mesh = require(script.Parent.Parent.Kit.Mesh)
local Home = require(script.Parent.Home)
local Valley = require(script.Parent.Valley)

local V, at, rot = Vector3.new, CFrame.new, CFrame.Angles
local WHITE = Color3.new(1, 1, 1)
local function rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end

-- The neon hoop round the stone: whose bay it is.
local function ring(): Mesh.Builder
	local b = Mesh.new()
	b:lathe(
		{ Vector2.new(9.1, 0), Vector2.new(9.1, 0.12), Vector2.new(8.6, 0.12), Vector2.new(8.6, 0) },
		36,
		CFrame.identity,
		WHITE
	)
	return b
end

local Hangar = {}

function Hangar.start(root: Instance, place: Valley.Set)
	local folder = Instance.new("Folder")
	folder.Name = "Hangar"
	folder.Parent = root
	local hoop: MeshPart? = ring():build({ smooth = 24, material = Enum.Material.Neon })

	Dress.on("ScrapHangar", function(inst, keep)
		local base = (inst :: BasePart).CFrame * at(0, -0.5, 0)
		local f = Instance.new("Folder")
		f.Parent = folder
		keep(f)
		for _, name in { "homeDeck", "homeRibs", "homeRibsGreen", "homeSails" } do
			place(name, base, f)
		end
		-- lanterns along the boardwalk, and grass and flowers where nobody walks
		local r = Random.new(3)
		for i = 0, 3 do
			for s = -1, 1, 2 do
				place("homeLight", base * at(s * 10.4, 1, 36 - i * 36) * rot(0, s * math.pi / 2, 0), f)
			end
		end
		for i = 0, 21 do
			local s = if i % 2 == 0 then 1 else -1
			local spot = base * at(s * r:NextNumber(41, 45), 0.8, -76 + i * 7.2) * rot(0, i * 1.7, 0)
			place(if i % 3 == 0 then "tuft" elseif i % 3 == 1 then "blooms" else "blooms2", spot, f, 0.8, nil, false)
		end
	end)

	Dress.on("ScrapBay", function(inst, keep)
		local pad = inst :: BasePart
		Dress.hide(pad)
		local base = pad.CFrame * at(0, 0.09, 0)
		local f = Instance.new("Folder")
		f.Parent = folder
		keep(f)
		place("homePlate", base, f)
		place("homeFrame", base, f)
		place("homeFrameGreen", base, f)
		place("homeSteps", base * at(3.6, 0, -6.4) * rot(0, 0.5, 0) * rot(0, math.pi, 0), f)
		local hood = place("homeLamp", base * at(0, 24, -3), f)
		if hood then
			local bulb = Instance.new("Part")
			bulb.Shape = Enum.PartType.Ball
			bulb.Size = V(3.1, 3.1, 3.1)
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
		local halo = if hoop then Mesh.place(hoop, base * at(0, 0.2, 0), f, 1) else nil

		local board = Instance.new("Part")
		board.Name = "Board"
		board.Size = V(12.6, 2.9, 0.1)
		board.CFrame = base * at(0, 19.6, 5.6)
		board.Color = Home.Wood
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
		label.TextColor3 = Home.Gold
		label.Parent = g
		local function write()
			local who, best = tostring(pad:GetAttribute("Who") or ""), tonumber(pad:GetAttribute("Best")) or 0
			local mine = who ~= "" and who == Players.LocalPlayer.DisplayName
			label.Text = if who == ""
				then `BAY {tostring(pad:GetAttribute("Bay"))}`
				elseif best > 0 then `{string.upper(who)}  {string.format("%.1f m", best)}`
				else string.upper(who)
			label.TextColor3 = if mine then Home.Gold elseif who == "" then rgb(214, 186, 146) else Home.Cream
			if halo then
				halo.Color = if mine then Art.Yellow elseif who == "" then rgb(150, 134, 104) else rgb(70, 190, 200)
			end
		end
		write()
		pad:GetAttributeChangedSignal("Who"):Connect(write)
		pad:GetAttributeChangedSignal("Best"):Connect(write)
	end)
end

return Hangar
