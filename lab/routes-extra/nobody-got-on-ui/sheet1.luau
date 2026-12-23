-- every painted piece on one sheet
return function(Lab)
	local client = Lab.player:WaitForChild("PlayerScripts", 20):WaitForChild("Client", 20)
	local Canvas = require(client.Ui.Canvas)
	local Goods = require(client.Ui.Goods)
	local Shelf = require(client.Ui.Shelf)
	Canvas.slice = 0.2
	local gui = Instance.new("ScreenGui") gui.IgnoreGuiInset = true gui.DisplayOrder = 50 gui.Parent = Lab.gui
	local bg = Instance.new("Frame") bg.Size = UDim2.fromScale(1, 1) bg.BackgroundColor3 = Color3.fromHex("7A4A34") bg.Parent = gui
	local g = Instance.new("UIGradient") g.Color = ColorSequence.new(Color3.fromHex("C98A5C"), Color3.fromHex("2A2A5A")) g.Rotation = 60 g.Parent = bg
	local t = os.clock()
	Shelf.fill()
	while Goods.left() > 0 and os.clock() - t < 150 do task.wait() end
	local total = 0
	local s = {}
	for n, k in Goods.took do total += k table.insert(s, string.format("%s %.2f", n, k)) end
	table.sort(s)
	Lab.log("PAINT", string.format("%.1f s", total), table.concat(s, ", "))
	local function page(name, list, x0, y0, wrap)
		local holder = Instance.new("Frame") holder.Size = UDim2.fromScale(1, 1) holder.BackgroundTransparency = 1 holder.Parent = bg
		local x, y, row = 60, 10, 0
		for _, n in list do
			local z = Goods.size[n]
			if z then
				if x + z.X > 1600 then x, y, row = 20, y + row + 4, 0 end
				local l = Goods.image(holder, n, x + z.X / 2, y + z.Y / 2)
				if string.find(n, "home_") then l.ImageColor3 = Color3.fromHex("B4572B") end
				x += z.X + 6 row = math.max(row, z.Y)
			end
		end
		task.wait(0.5)
		Lab.shot(name)
		holder:Destroy()
	end
	local a = { "badge", "key", "round", "patch_cold", "patch_thirst", "patch_dark", "tag", "coin", "fare", "fare_home", "pay", "pay_gold", "pin" }
	for _, n in Shelf.DO do table.insert(a, "do_" .. n) end
	for _, n in Shelf.KINDS do table.insert(a, "home_" .. n) end
	page("1-small", a)
	local b = { "machine", "crank", "stamper", "stamp", "hole", "photo", "plate", "card", "rail", "knob", "bus" }
	page("2-big", b)
	page("3-long", { "long", "long_best", "long_lost" })
	page("4-stub", { "stub", "stub_best", "stub_lost", "flood" })
	local c = {}
	for _, n in Shelf.PARTS do table.insert(c, "chalk_" .. n .. "1") end
	page("5-chalk", c)
	Lab.finish()
end
