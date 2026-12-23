-- The materials of the interface side by side, and Roblox's own fonts on our own label.
return function(Lab)
	local client = Lab.player:WaitForChild("PlayerScripts"):WaitForChild("Client", 20)
	local Sew = require(client:WaitForChild("Ui"):WaitForChild("Sew"))
	local Letters = require(client.Ui.Letters)
	task.wait(3)
	local gui = Instance.new("ScreenGui")
	gui.DisplayOrder = 50
	gui.IgnoreGuiInset = true
	gui.Parent = Lab.gui
	local back = Instance.new("Frame")
	back.Size = UDim2.fromScale(1, 1)
	back.BackgroundColor3 = Color3.fromRGB(150, 112, 120)
	back.Parent = gui
	local function put(piece, x, y, w)
		local l = Instance.new("ImageLabel")
		Sew.on(l, piece)
		l.Position = UDim2.fromOffset(x, y)
		l.Size = UDim2.fromOffset(w or piece.w, piece.h)
		l.Parent = back
		return l
	end
	local t0 = os.clock()
	local function took(what)
		Lab.log("PAINT", what, string.format("%.2f", os.clock() - t0))
		t0 = os.clock()
	end
	local label = Sew.label("cream", 58, Sew.cream, Sew.red)
	took("label")
	local threads = Sew.threads()
	took("threads")
	local fonts = {
		{ "Fondamento", "Regular" },
		{ "Merriweather", "Bold" },
		{ "JosefinSans", "Bold" },
		{ "GrenzeGotisch", "SemiBold" },
		{ "Balthazar", "Regular" },
		{ "Kalam", "Bold" },
		{ "FredokaOne", "Regular" },
		{ "PatrickHand", "Regular" },
		{ "Nunito", "Heavy" },
		{ "DenkOne", "Regular" },
		{ "Oswald", "Bold" },
		{ "AmaticSC", "Bold" },
	}
	for i, f in fonts do
		local x, y = 30 + ((i - 1) % 3) * 290, 70 + ((i - 1) // 3) * 92
		local l = put(label, x, y, 280)
		local t = Instance.new("TextLabel")
		t.BackgroundTransparency = 1
		t.Size = UDim2.new(1, -24, 1, -24)
		t.Position = UDim2.fromOffset(12, 11)
		t.FontFace = Font.new("rbxasset://fonts/families/" .. f[1] .. ".json", Enum.FontWeight[f[2]])
		t.TextSize = 33
		t.TextColor3 = Sew.night
		t.Text = "A sheep 1:30"
		t.Parent = l
		local o = Instance.new("ImageLabel")
		Sew.on(o, threads)
		o.ScaleType = Enum.ScaleType.Tile
		o.TileSize = UDim2.fromOffset(8, 17)
		o.Size = UDim2.new(1, -76, 1, -52)
		o.Position = UDim2.fromOffset(38, 26)
		o.Parent = l
		local n = Instance.new("TextLabel")
		n.BackgroundTransparency = 1
		n.TextSize = 14
		n.TextColor3 = Color3.new(1, 1, 1)
		n.Text = f[1]
		n.Position = UDim2.fromOffset(x + 140, y + 88)
		n.Parent = back
	end
	put(Sew.button("red", 56, Color3.fromRGB(196, 58, 52), Sew.cream), 930, 60)
	took("button")
	put(Sew.button("honey", 40, Color3.fromRGB(238, 170, 78), Sew.night), 1080, 76)
	put(Sew.button("wood", 28, Color3.fromRGB(150, 98, 62), Sew.cream), 1190, 90)
	t0 = os.clock()
	local strap = Sew.strap("sleep", {
		w = 330,
		h = 104,
		cloth = Color3.fromRGB(70, 92, 158),
		stripe = Color3.fromRGB(226, 226, 232),
		thread = Sew.cream,
		hole = Vector2.new(-108, 0),
	})
	took("strap")
	put(strap, 920, 210)
	put(
		Sew.strap(
			"patch",
			{ w = 300, h = 150, cloth = Color3.fromRGB(58, 60, 116), thread = Color3.fromRGB(196, 176, 240), round = 26 }
		),
		920,
		350
	)
	t0 = os.clock()
	local x = 960
	for ch in string.gmatch("1:30", ".") do
		local g = Letters.glyph(ch, 84)
		put(g, x, 380).ImageColor3 = Sew.cream
		x += g.w - 16
	end
	took("4 digits")
	x = 40
	for ch in string.gmatch("0123456789x:", ".") do
		local g = Letters.glyph(ch, 60)
		put(g, x, 470).ImageColor3 = Sew.cream
		x += g.w
	end
	x = 40
	for ch in string.gmatch("SettheAlarm", ".") do
		local g = Letters.glyph(ch, 90)
		put(g, x, 580).ImageColor3 = Color3.fromRGB(255, 214, 140)
		x += g.w - 14
	end
	took("letters")
	task.wait(1)
	Lab.shot("swatch")
	task.wait(1)
	Lab.finish()
end
