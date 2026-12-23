-- the long ticket: a night won, a new best, a lost night. Pictures while it prints and when it is done
return function(Lab)
	local client = Lab.player:WaitForChild("PlayerScripts", 20):WaitForChild("Client", 20)
	local Canvas = require(client.Ui.Canvas)
	local Goods = require(client.Ui.Goods)
	local Shelf = require(client.Ui.Shelf)
	local Ticket = require(client.Ui.Ticket)
	local Machine = require(client.Ui.Machine)
	local Move = require(client.Ui.Move)
	Canvas.slice = 0.2
	pcall(function() game:GetService("StarterGui"):SetCoreGuiEnabled(Enum.CoreGuiType.All, false) end)
	local gui = Instance.new("ScreenGui") gui.IgnoreGuiInset = true gui.DisplayOrder = 50 gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling gui.Parent = Lab.gui
	local bg = Instance.new("Frame") bg.Size = UDim2.fromScale(1, 1) bg.BackgroundColor3 = Color3.new(1, 1, 1) bg.ZIndex = 0 bg.Parent = gui
	local g = Instance.new("UIGradient") g.Color = ColorSequence.new(Color3.fromHex("E0A066"), Color3.fromHex("5A2E2A")) g.Rotation = 75 g.Parent = bg
	Shelf.fill()
	local all = { "machine", "crank", "drum", "bus", "strand", "hole", "speck", "stamp", "stamper", "coin", "key", "dot", "pay", "pay_gold", "long", "stub", "long_best", "stub_best", "long_lost", "stub_lost", "flood" }
	for _, k in Shelf.KINDS do table.insert(all, "home_" .. k) end
	for i = #all, 1, -1 do Goods.hurry(all[i]) end
	local t = os.clock()
	while true do local n = 0 for _, k in all do if not Goods.has(k) then n += 1 end end if n == 0 then break end task.wait() end
	Lab.log("painted", string.format("%.1f", os.clock() - t))
	Move.fit()
	Machine.build(gui)
	Machine.set(148)
	Machine.show("corner")
	task.wait(0.8)
	local v = workspace.CurrentCamera.ViewportSize
	Machine.take(v * Vector2.new(0.45, 0.5), 8)
	task.wait(0.35) Machine.take(v * Vector2.new(0.52, 0.52), 24, 12)
	task.wait(0.4) Lab.shot("0-pay")
	task.wait(1.6)
	local trail = { { id = 9, row = 5, side = "R" }, { id = 9, row = 4, side = "R" }, { id = 9, row = 3, side = "L" }, { id = 9, row = 2, side = "R" } }
	local function riders(n) local l = {} for i = 1, n do table.insert(l, { id = i, kind = Shelf.KINDS[(i - 1) % 6 + 1], version = 1, pay = 5, row = 5 - (i - 1) // 2, side = i % 2 == 0 and "L" or "R" }) end return l end
	local cases = {
		{ "won", { won = true, people = 4, coins = 36, best = 6, isBest = false, mark = 7, riders = riders(4), trail = trail, right = 1 } },
		{ "best", { won = true, people = 7, coins = 118, best = 6, isBest = true, mark = 8, riders = riders(7), trail = trail, right = 1 } },
		{ "lost", { won = false, people = 0, coins = 0, best = 7, isBest = false, mark = 8, riders = {}, right = 0, lost = { id = 9 }, trail = { trail[1], trail[2], trail[3], trail[4], { id = 9, row = 1, side = "L" } } } },
	}
	for i, c in cases do
		Ticket.show(gui, c[2], function() Lab.log("again", c[1]) end)
		task.wait(0.55)
		if i == 1 then Lab.shot(i .. "a-" .. c[1]) end
		task.wait(5)
		Lab.shot(i .. "b-" .. c[1])
		if i == 3 then break end
		Ticket.press()
		task.wait(0.1)
		if i == 1 then Lab.shot(i .. "c-tear") end
		task.wait(1.5)
	end
	Lab.finish()
end
