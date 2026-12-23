-- movements in slow motion, twelve pictures each: badge, patch, ticket printed, ticket torn off, settings card
return function(Lab)
	local client = Lab.player:WaitForChild("PlayerScripts", 20):WaitForChild("Client", 20)
	pcall(function() game:GetService("StarterGui"):SetCoreGuiEnabled(Enum.CoreGuiType.All, false) end)
	while not Lab.player:GetAttribute("Ready") do task.wait(0.05) end
	local Hud, HudEnd, Ride, Hands = require(client.Hud), require(client.HudEnd), require(client.Ride), require(client.Hands)
	local Goods, Move, Shelf = require(client.Ui.Goods), require(client.Ui.Move), require(client.Ui.Shelf)
	local Badge, Patch = require(client.Ui.Badge), require(client.Ui.Patch)
	local BusPlan = require(game.ReplicatedStorage.Shared.BusPlan)
	local ask = game.ReplicatedStorage.Remotes.Ask
	local cam = workspace.CurrentCamera
	while Goods.left() > 0 do task.wait(0.2) end
	local eye, at = nil, nil
	game:GetService("RunService"):BindToRenderStep("LabLook", Enum.RenderPriority.Camera.Value, function()
		if at then
			local r = Lab.root()
			if r and eye then r.CFrame = CFrame.new(eye) r.AssemblyLinearVelocity = Vector3.zero end
			cam.CFrame = CFrame.lookAt(cam.CFrame.Position, at)
		end
	end)
	-- every part asks for its own time, so it is stopped from picture to picture
	local running, clock = false, 0
	local function film(name, seconds, first)
		local step = seconds / 12
		for i = 1, 12 do
			Lab.shot(string.format("%s-%02d", name, i))
			Move.slow = 0.25 / step -- one shot waits a quarter of a second
		end
	end
	local pace = Badge.step
	Badge.step = function(dt, t) pace(dt / Move.slow, t) end
	-- badge
	eye, at = Vector3.new(0, 3, -13), Vector3.new(0, 5, 10) task.wait(1.5)
	Move.slow = 12
	at = BusPlan.DRIVER.Position + Vector3.new(0, 1.7, -2)
	film("a-badge", 0.42)
	Move.slow = 1
	-- a patch on a passenger
	ask:FireServer("test", "leg", "sea") task.wait(1.5)
	local who
	for i = 1, 200 do for _, f in Ride.now().figures do if f.want and f.seated then who = f end end if who then break end task.wait(0.15) end
	if who then
		local c = BusPlan.seat(who.card.row, who.card.side)
		eye, at = Vector3.new(c.X * 0.12, 3, c.Position.Z - 3), c.Position + Vector3.new(0, 3.4, 0) task.wait(1.2)
		local card = who.folk.card
		if card then
			local s = card:FindFirstChild("Stitches") if s then s:Destroy() end
			Move.slow = 5
			Patch.sew(card)
			film("b-patch", 0.75)
			Patch.undo(card)
			film("c-undo", 0.8)
			Move.slow = 1
		end
	end
	eye, at = Vector3.new(-1, 3, -8), Vector3.new(5, 4, -16)
	local riders = {}
	for i = 1, 7 do riders[i] = { id = i, kind = Shelf.KINDS[(i - 1) % 6 + 1], version = 1, pay = 5, row = 5 - (i - 1) // 2, side = i % 2 == 0 and "L" or "R" } end
	Move.slow = 5
	HudEnd.show({ won = true, people = 7, coins = 118, best = 6, isBest = true, mark = 8, riders = riders, right = 1, trail = {} }, function() end)
	task.wait(0.8)
	film("d-print", 2.6)
	Move.slow = 1 task.wait(4)
	Move.slow = 5
	require(client.Ui.Ticket).press()
	film("e-tear", 0.7)
	Move.slow = 1 task.wait(1)
	Move.slow = 5 Hud.settings.toggle(true) film("f-card", 0.6) Move.slow = 1
	Lab.finish()
end
