-- the same words on our own signs in Roblox's own letters
return function(Lab)
	local client = Lab.player:WaitForChild("PlayerScripts", 20):WaitForChild("Client", 20)
	local Canvas = require(client.Ui.Canvas)
	local Goods = require(client.Ui.Goods)
	local Shelf = require(client.Ui.Shelf)
	Canvas.slice = 0.2
	pcall(function() game:GetService("StarterGui"):SetCoreGuiEnabled(Enum.CoreGuiType.All, false) end)
	local gui = Instance.new("ScreenGui") gui.IgnoreGuiInset = true gui.DisplayOrder = 50 gui.Parent = Lab.gui
	local bg = Instance.new("Frame") bg.Size = UDim2.fromScale(1, 1) bg.BackgroundColor3 = Color3.fromHex("8A5A3C") bg.Parent = gui
	Shelf.fill()
	for _, n in { "long", "plate", "stub" } do Goods.hurry(n) end
	while not (Goods.has("long") and Goods.has("plate") and Goods.has("stub")) do task.wait() end
	local function text(p, f, s, size, x, y, w, col, ax)
		local l = Instance.new("TextLabel") l.BackgroundTransparency = 1 l.FontFace = f l.Text = s l.TextSize = size l.TextColor3 = Color3.fromHex(col)
		l.AnchorPoint = Vector2.new(0.5, 0.5) l.Position = UDim2.fromOffset(x, y) l.Size = UDim2.fromOffset(w, size * 1.3) l.Parent = p
		return l
	end
	local LIST = { "DenkOne", "JosefinSans", "Oswald", "HighwayGothic", "LuckiestGuy", "Balthazar", "Fondamento", "RomanAntique", "SpecialElite", "Guru" }
	for page = 0, 1 do
		local h = Instance.new("Frame") h.Size = UDim2.fromScale(1, 1) h.BackgroundTransparency = 1 h.Parent = bg
		for i = 1, 5 do
			local name = LIST[page * 5 + i]
			local f = Font.new("rbxasset://fonts/families/" .. name .. ".json", (name == "JosefinSans" or name == "Oswald") and Enum.FontWeight.Bold or Enum.FontWeight.Regular)
			local x = 20 + (i - 1) * 318 + 145
			text(h, Font.new("rbxasset://fonts/families/BuilderSans.json"), name, 20, x, 14, 300, "FFFFFF")
			local roll = Instance.new("Frame") roll.Size = UDim2.fromOffset(300, 90) roll.Position = UDim2.fromOffset(x - 150, 30) roll.BackgroundColor3 = Color3.fromHex("14111E") roll.Parent = h
			text(roll, f, "Nobody Got On", 44, 150, 48, 320, "F7E6BE")
			local t = Goods.image(h, "long", x, 300, Vector2.new(300, 390)) t.ImageRectSize = Vector2.new(554, 400)
			text(h, f, "6", 100, x - 70, 210, 200, "D34A38")
			text(h, f, "home", 60, x + 45, 224, 200, "2B2440")
			text(h, f, "Best 12", 40, x - 50, 300, 200, "2B2440")
			text(h, f, "+385", 40, x + 80, 300, 200, "2B2440")
			text(h, f, "1 2 3 4 5 6 7 8 9", 24, x, 350, 280, "2B2440")
			text(h, f, "Next stop  Depot", 34, x, 400, 300, "2B2440")
			local s = Goods.image(h, "stub", x, 560, Vector2.new(310, 92))
			text(h, f, "Again", 48, x, 560, 280, "FFF1D2")
			local p = Goods.image(h, "plate", x, 660, Vector2.new(300, 96))
			text(h, f, "Play", 44, x + 1, 657, 280, "FFE9B0")
			text(h, f, "Play", 44, x, 655, 280, "4A2A16")
			-- bigger than 100
			local big = text(h, f, "6", 100, 0, 0, 100, "FFF1D2") local sc = Instance.new("UIScale") sc.Scale = 1.7 sc.Parent = big big.Position = UDim2.fromOffset(x, 760)
		end
		task.wait(1.5)
		Lab.shot("fonts" .. page + 1)
		h:Destroy()
	end
	Lab.finish()
end
