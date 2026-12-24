-- one minute: title, photographs, what I hold, in the real game
return function(Lab)
	local cam = workspace.CurrentCamera
	local client = Lab.player:WaitForChild("PlayerScripts", 20):WaitForChild("Client", 20)
	while not Lab.player:GetAttribute("Ready") do task.wait(0.05) end
	local Hands, Hud = require(client.Hands), require(client.Hud)
	local Goods = require(client.Ui.Goods)
	local BusPlan = require(game.ReplicatedStorage.Shared.BusPlan)
	local ask = game.ReplicatedStorage.Remotes.Ask
	local eye, at = nil, nil
	game:GetService("RunService"):BindToRenderStep("LabLook", Enum.RenderPriority.Camera.Value, function()
		if at then
			local r = Lab.root()
			if r and eye then r.CFrame = CFrame.new(eye) r.AssemblyLinearVelocity = Vector3.zero end
			cam.CFrame = CFrame.lookAt(cam.CFrame.Position, at)
		end
	end)
	for _, n in { "plate", "blind", "glint", "key" } do Goods.wait(n) end
	local function shot(a) cam.CameraType = Enum.CameraType.Scriptable cam.CFrame = CFrame.lookAt(Vector3.new(a[1], a[2], a[3]), Vector3.new(a[4], a[5], a[6])) cam.FieldOfView = a[7] end
	shot({ 6.4, 2.3, -40.5, 0.9, 5.7, -22, 56 })
	Hud.opening(function() end)
	task.wait(3.2) Lab.shot("1-title")
	shot({ 4.7, 3.3, -36.8, 0.3, 6.9, -22, 56 }) task.wait(0.4) Lab.shot("2-title")
	Hud.opening(nil) task.wait(0.4)
	cam.CameraType = Enum.CameraType.Custom
	while Goods.left() > 0 do task.wait(0.2) end
	local t = os.clock()
	while not Lab.player:GetAttribute("Loaded") and os.clock() - t < 40 do task.wait(0.2) end
	Lab.log("loaded", tostring(Lab.player:GetAttribute("Loaded")))
	local y = 3
	eye, at = Vector3.new(0, y, 1), Vector3.new(4, 5, 8)
	for _, it in { "tea", "blanket", "lamp" } do
		Hands.carry(it) task.wait(1.1) Lab.shot("3-" .. it)
	end
	at = Vector3.new(-4, 4.6, 6) Hands.carry("tea") task.wait(1.1) Lab.shot("4-tea-other")
	Hands.carry(nil)
	-- photographs
	ask:FireServer("test", "kinds") task.wait(1)
	eye, at = Vector3.new(-1.8, y, 0.8), Vector3.new(-6.3, 5.6, 0.8) task.wait(3) Lab.shot("5-photo")
	at = Vector3.new(-6.3, 5.3, -13.25) eye = Vector3.new(-1.6, y, -13.2) task.wait(1.5) Lab.shot("6-map")
	-- the ticket: won, best, lost
	eye, at = Vector3.new(0, y, -9), Vector3.new(0, 5, 10)
	local HudEnd = require(client.HudEnd)
	local KINDS = { "hare", "moth", "lantern", "matchbox", "paper", "snowman" }
	local function riders(n) local l = {} for i = 1, n do l[i] = { id = i, kind = KINDS[(i - 1) % 6 + 1], version = if i == 3 then 2 else 1, pay = 5, row = 5 - (i - 1) // 2, side = if i % 2 == 0 then "L" else "R" } end return l end
	local trail = { { id = 99, row = 5, side = "R" }, { id = 99, row = 4, side = "L" }, { id = 99, row = 3, side = "L" }, { id = 99, row = 2, side = "R" } }
	Hud.coins(382, true)
	for i, c in {
		{ "won", { won = true, people = 4, coins = 36, best = 6, isBest = false, mark = 7, riders = riders(4), trail = trail, right = 1 } },
		{ "best", { won = true, people = 7, coins = 118, best = 6, isBest = true, mark = 8, riders = riders(7), trail = trail, right = 1 } },
		{ "lost", { won = false, people = 0, coins = 0, best = 7, isBest = false, mark = 8, riders = {}, right = 0, lost = { id = 99 }, trail = trail } },
	} do
		HudEnd.show(c[2], function() end) task.wait(6) Lab.shot("7-" .. c[1]) HudEnd.hide() task.wait(0.4)
	end
	Lab.finish()
end
