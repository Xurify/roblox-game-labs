--!strict
-- The name of the game on a board over the porch, on two crooked posts, with a lamp on each. Board.new() -> board:show(on)
local Config = require(game:GetService("ReplicatedStorage").Shared.Config)
local Drift = require(script.Parent.Drift)
local Make = require(script.Parent.Parent.Look.Make)
local Ui = require(script.Parent.Parent.Ui)
local World = require(script.Parent.Parent.Look.World)

local Board = {}
local V, C, A = Vector3.new, CFrame.new, CFrame.Angles
local WIDE, TALL, Z = 44, 8.6, -15.2

function Board.new()
	local folder = Instance.new("Folder")
	folder.Name = "Board"
	local o = World.Origin
	local wood, iron = Color3.fromRGB(92, 58, 36), Color3.fromRGB(46, 40, 44)
	for _, side in { -1, 1 } do
		local x = 43 + side * 17.5
		local lean = A(0, 0, side * 0.035)
		Make.part(folder, V(1.1, 21, 1.1), C(o + V(x, 7.6, Z + 0.9)) * lean, wood, Enum.Material.Wood)
		Make.part(folder, V(1.7, 0.7, 1.7), C(o + V(x - side * 0.36, 18.3, Z + 0.9)) * lean, wood, Enum.Material.Wood)
		-- a lamp on an iron arm shines on the board
		Make.part(folder, V(0.2, 0.2, 3.4), C(o + V(x, 17.6, Z - 1)), iron, Enum.Material.Metal)
		Make.part(folder, V(1.15, 0.16, 1.15), C(o + V(x, 17.45, Z - 2.5)), iron, Enum.Material.Metal)
		Make.part(folder, V(1, 0.14, 1), C(o + V(x, 16.1, Z - 2.5)), iron, Enum.Material.Metal)
		for _, sx in { -1, 1 } do
			for _, sz in { -1, 1 } do
				Make.part(
					folder,
					V(0.11, 1.3, 0.11),
					C(o + V(x + sx * 0.43, 16.77, Z - 2.5 + sz * 0.43)),
					iron,
					Enum.Material.Metal
				)
			end
		end
		local glow = Make.part(
			folder,
			V(0.4, 0.75, 0.4),
			C(o + V(x, 16.6, Z - 2.5)),
			if side < 0 then Color3.fromRGB(255, 190, 110) else Color3.fromRGB(180, 215, 255),
			Enum.Material.Neon
		)
		local l = Instance.new("PointLight")
		l.Color, l.Range, l.Brightness = glow.Color, 26, 1.6
		l.Parent = glow
	end
	local plank = Make.part(
		folder,
		V(WIDE - 1, TALL - 1.2, 0.5),
		C(o + V(43, 13.9, Z + 0.1)) * A(0, 0, -0.012),
		wood,
		Enum.Material.Wood
	)
	plank.Name = "Plank"
	-- it has snowed on one half of it, and leaves lie on the other
	local rng = Random.new(8)
	for i = 0, 26 do -- lumps of different size that lie into each other
		local d = (0.55 + 0.95 * math.min(1, i / 7) * math.min(1, (28 - i) / 5)) * rng:NextNumber(0.75, 1.2)
		local x = 44.4 + i * 0.74
		local p = Make.part(
			folder,
			V(d * rng:NextNumber(1.1, 1.5), d, d * 0.9),
			C(o + V(x, 18.05 - (x - 43) * 0.012 + d * 0.08, Z + rng:NextNumber(-0.05, 0.15)))
				* A(0, rng:NextNumber(-0.3, 0.3), rng:NextNumber(-0.2, 0.2)),
			Color3.fromRGB(236, 244, 255),
			Enum.Material.Sand
		)
		local round = Instance.new("SpecialMesh")
		round.MeshType = Enum.MeshType.Sphere
		round.Parent = p
		p.Name = "Snow"
	end
	for _ = 1, 46 do
		local s = rng:NextNumber(0.5, 0.95)
		local x = 42.5 - rng:NextNumber() ^ 0.8 * 20.5
		Make.part(
			folder,
			V(s, 0.05, s * 0.7),
			C(o + V(x, 18.15 + rng:NextNumber(0, 0.4) + (43 - x) * 0.012, Z + rng:NextNumber(-0.35, 0.3)))
				* A(rng:NextNumber(-0.7, 0.7), rng:NextNumber(0, 6), rng:NextNumber(-0.7, 0.7)),
			Drift.Leaves[rng:NextInteger(1, #Drift.Leaves)],
			Enum.Material.Fabric
		)
	end
	-- and round the feet of the posts
	for i = 1, 3 do
		local d = 7.5 - i * 1.7
		Make.part(
			folder,
			V(d, d, d),
			C(o + V(60.5 + (i - 2) * 2.4, -1.5 - d * 0.3, Z + 0.4 - i * 0.5)),
			Color3.fromRGB(232, 241, 255),
			Enum.Material.Sand,
			Enum.PartType.Ball
		).Name =
			"Snow"
	end
	for _ = 1, 70 do
		local s, a, r = rng:NextNumber(0.5, 1), rng:NextNumber(0, 6.28), rng:NextNumber() * 4
		Make.part(
			folder,
			V(s, 0.05, s * 0.7),
			C(
				o
					+ V(
						25.5 + math.cos(a) * r,
						-1.4 + rng:NextNumber(0, 1.3) * (1 - r / 4),
						Z + 0.4 + math.sin(a) * r * 0.6
					)
			) * A(rng:NextNumber(-0.5, 0.5), a, rng:NextNumber(-0.5, 0.5)),
			Drift.Leaves[rng:NextInteger(1, #Drift.Leaves)],
			Enum.Material.Fabric
		)
	end
	local face = Make.part(folder, V(WIDE, TALL, 0.02), C(o + V(43, 13.9, Z - 0.17)) * A(0, 0, -0.012), wood)
	face.Transparency, face.CastShadow = 1, false
	local g = Instance.new("SurfaceGui")
	g.Face = Enum.NormalId.Front
	g.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	g.CanvasSize = Vector2.new(1540, 301)
	g.LightInfluence = 0
	g.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	g.Parent = face
	Ui.picture(g, "board", { Size = UDim2.fromScale(1, 1) })
	-- every letter by itself, none of them quite straight
	local size = 232
	local x = 0
	local letters: { { TextLabel | any } } = {}
	local ask = Instance.new("GetTextBoundsParams")
	ask.Font, ask.Size, ask.Width = Ui.Font, 99, 10000
	for i = 1, #Config.Title do
		local ch = Config.Title:sub(i, i)
		ask.Text = ch
		local ok, b = pcall(function()
			return game:GetService("TextService"):GetTextBoundsAsync(ask).X
		end)
		local w = if ch == " " then size * 0.2 elseif ok then b * size / 99 else size * 0.42
		if ch ~= " " then
			table.insert(letters, { ch, x + w / 2, i })
		end
		x += w + 3
	end
	local fit = math.min(1, 1400 / x)
	for _, l in letters do
		local i = l[3]
		local at = UDim2.new(0.5, (l[2] - x / 2) * fit, 0.5, -6 + math.sin(i * 2.4) * 6)
		local turn = math.sin(i * 1.7) * 3.4
		local below = Ui.text(g, l[1], 99, {
			Position = at + UDim2.fromOffset(4, 9),
			Rotation = turn,
			TextColor3 = Color3.fromRGB(24, 10, 16),
			ZIndex = 2,
		})
		Ui.make("UIScale", { Scale = size * fit / 99 }, below);
		(below:FindFirstChildOfClass("UIStroke") :: UIStroke).Transparency = 1
		local top =
			Ui.text(g, l[1], 99, { Position = at, Rotation = turn, ZIndex = 3, TextColor3 = Color3.new(1, 1, 1) })
		Ui.make("UIScale", { Scale = size * fit / 99 }, top)
		local s = top:FindFirstChildOfClass("UIStroke") :: UIStroke
		s.Thickness, s.Transparency = 3, 0.1
		-- autumn on the side of the leaves, winter on the other
		local w = l[2] / x
		local warm, cool = Color3.fromRGB(246, 176, 84), Color3.fromRGB(150, 198, 240)
		Ui.make("UIGradient", {
			Rotation = 90,
			Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 246, 222)),
				ColorSequenceKeypoint.new(0.45, Color3.fromRGB(255, 238, 204)),
				ColorSequenceKeypoint.new(1, cool:Lerp(warm, math.clamp(w * 1.8 - 0.4, 0, 1))),
			}),
		}, top)
	end
	local parts: { BasePart }, home: { CFrame }, to: { CFrame } = {}, {}, {}
	for _, d in folder:GetDescendants() do
		if d:IsA("BasePart") then
			table.insert(parts, d)
			table.insert(home, d.CFrame)
		end
	end
	local foot = C(o + V(43, -1.3, Z + 0.9))
	local self = {}
	function self.show(on: boolean)
		folder.Parent = if on then workspace else nil
	end
	-- like a page of a pop-up book: 0 stands, 1 lies flat in the garden, towards you
	function self.fold(a: number)
		local move = foot * A(-a * math.pi / 2, 0, 0) * foot:Inverse()
		for i, h in home do
			to[i] = move * h
		end
		workspace:BulkMoveTo(parts, to, Enum.BulkMoveMode.FireCFrameChanged)
	end
	return self
end

return Board
