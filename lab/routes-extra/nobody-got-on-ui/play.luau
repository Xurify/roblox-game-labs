-- the whole interface in the real game, screen after screen, with the tester's commands. Real keys, real server.
return function(Lab)
	local RS = game:GetService("ReplicatedStorage")
	local cam = workspace.CurrentCamera
	local PART = (Lab.cfg and Lab.cfg.part) or "all"
	Lab.shot("00-loading")
	local client = Lab.player:WaitForChild("PlayerScripts", 20):WaitForChild("Client", 20)
	task.spawn(function() task.wait(2) Lab.shot("01-loading") task.wait(4) if not Lab.player:GetAttribute("Ready") then Lab.shot("02-loading") end end)
	local t0 = os.clock()
	while not Lab.player:GetAttribute("Ready") do task.wait(0.05) end
	Lab.log("ready after", tostring(Lab.player:GetAttribute("Loaded")), string.format("%.1f", os.clock() - t0), "phone", tostring(Lab.phone))
	local Hands, Hud, Ride = require(client.Hands), require(client.Hud), require(client.Ride)
	local Goods = require(client.Ui.Goods)
	local BusPlan = require(RS.Shared.BusPlan)
	local ask = RS.Remotes.Ask
	local function test(a, b) ask:FireServer("test", a, b) end
	local function key(k) print("LAB_CMD key " .. k .. " 0.07") end
	-- my head: stand somewhere and look somewhere
	local eye, at = nil, nil
	game:GetService("RunService"):BindToRenderStep("LabLook", Enum.RenderPriority.Camera.Value + 0, function()
		if at then
			local r = Lab.root()
			if r and eye and not Hands.driving then r.CFrame = CFrame.new(eye) r.AssemblyLinearVelocity = Vector3.zero end
			cam.CFrame = CFrame.lookAt(cam.CFrame.Position, at)
		end
	end)
	local function stand(p, look) eye, at = p, look end
	local Y = 3
	task.wait(1.2)
	Lab.shot("10-wake")
	local function painted(names) local t = os.clock() for _, n in names do Goods.hurry(n) end while os.clock() - t < 40 do local ok = true for _, n in names do if not Goods.has(n) then ok = false end end if ok then break end task.wait(0.1) end Lab.log("painted after", string.format("%.1f", os.clock() - t)) end
	painted({ "badge", "key", "do_wheel", "do_blanket", "do_tea", "do_lamp", "do_take", "do_off", "machine", "crank", "drum", "coin", "tag", "pin", "fare", "fare_home", "cog", "dot", "glint" })
	-- the title, seen from the camera of Moments (Shots.TITLE) and from my own
	local function shot(a) cam.CameraType = Enum.CameraType.Scriptable cam.CFrame = CFrame.lookAt(Vector3.new(a[1], a[2], a[3]), Vector3.new(a[4], a[5], a[6])) cam.FieldOfView = a[7] end
	painted({ "plate", "blind", "glint" })
	shot({ 6.4, 2.3, -40.5, 0.9, 5.7, -22, 56 })
	Hud.opening(function() Lab.log("play pressed") end)
	task.wait(0.6) Lab.shot("05-title") task.wait(2) Lab.shot("06-title")
	shot({ 5.4, 3.2, -37.5, 0.5, 6.6, -22, 52 }) task.wait(0.3) Lab.shot("07-title")
	shot({ -6, 3.4, -36, 0.3, 6.4, -22, 56 }) task.wait(0.3) Lab.shot("08-title")
	key("E") task.wait(0.1) Lab.shot("09-title") task.wait(0.5)
	cam.CameraType = Enum.CameraType.Custom
	task.spawn(function() local all = 0 local t = os.clock() while Goods.left() > 0 and os.clock() - t < 100 do task.wait(0.2) end for _, s in Goods.took do all += s end Lab.log("all painted after", string.format("%.1f, cpu %.1f", os.clock() - t0, all)) end)
	-- the depot: what can be bought
	test("coins", 500)
	stand(Vector3.new(0, Y, -14), Vector3.new(-0.9, 4.4, -20.6))
	task.wait(2.5) Lab.shot("11-tags")
	stand(Vector3.new(0, Y, -4), Vector3.new(0, 7.4, 6)) task.wait(1) Lab.shot("12-tags")
	-- the wheel
	stand(Vector3.new(-0.5, Y, -13), BusPlan.DRIVER.Position + Vector3.new(0, 1.7, -2))
	task.wait(0.12) for i = 1, 6 do Lab.shot("13-badge" .. i) end
	task.wait(0.8) Lab.shot("14-wheel")
	-- wall
	test("kinds") task.wait(1)
	stand(Vector3.new(-1.6, Y, -13.2), Vector3.new(-6.3, 5.3, -13.25)) task.wait(2) Lab.shot("15-map")
	stand(Vector3.new(-1.8, Y, 0.8), Vector3.new(-6.3, 5.6, 0.8)) task.wait(2) Lab.shot("16-photos")
	-- settings
	for _, p in workspace.World:GetChildren() do
		if string.sub(p.Name, 1, 6) == "Photo_" then
			local v = p:FindFirstChild("Picture", true)
			Lab.log(p.Name, "picture", tostring(v ~= nil), "parts", v and tostring(#v:GetDescendants()) or "-")
		end
	end
	key("P") task.wait(0.9) Lab.shot("17-settings") key("P") task.wait(0.5)
	-- the road, at the wheel, the fork (the very first night has none)
	test("night", 2) task.wait(3)
	test("leg", "town") for i = 1, 20 do task.wait(0.2) if Ride.phase() == "road" then break end end task.wait(0.5)
	stand(Vector3.new(-0.5, Y, -13), BusPlan.DRIVER.Position + Vector3.new(0, 1.7, -2)) task.wait(0.8)
	eye, at = nil, nil key("E")
	for i = 1, 20 do task.wait(0.2) if Hands.driving then break end end
	task.wait(1.2) Lab.shot("20-driving")
	test("fork")
	for i = 1, 40 do task.wait(0.25) if Ride.phase() == "fork" then break end end
	Lab.log("phase", Ride.phase(), "driving", tostring(Hands.driving))
	task.wait(0.9) Lab.shot("21-fork")
	print("LAB_CMD keydown A") task.wait(0.8) Lab.shot("22-fork-left") print("LAB_CMD keyup A") task.wait(0.2)
	print("LAB_CMD keydown D") task.wait(0.9) Lab.shot("23-fork-right") task.wait(1.5) Lab.shot("24-fork-taken") print("LAB_CMD keyup D")
	-- passengers who want something
	test("leg", "sea") task.wait(1.5)
	if Hands.driving then Hands.onLeave() end
	local want, who
	for i = 1, 160 do
		for _, f in Ride.now().figures do if f.want and f.seated then want, who = f.want, f end end
		if want then break end task.wait(0.15)
	end
	Lab.log("want", tostring(want), "driving", tostring(Hands.driving))
	if who then
		local c = BusPlan.seat(who.card.row, who.card.side)
		local near = Vector3.new(0, Y, c.Position.Z - 2.6)
		local head = c.Position + Vector3.new(0, 2.6, 0)
		stand(near, head)
		for i = 1, 5 do Lab.shot("30-patch" .. i) end
		task.wait(1.5) Lab.shot("31-patch")
		local item = ({ cold = "blanket", thirst = "tea", dark = "lamp" })[want]
		for n, it in { "tea", "blanket", "lamp" } do
			ask:FireServer("take", it)
			local p = ({ tea = BusPlan.TEA, blanket = BusPlan.BLANKETS, lamp = BusPlan.LAMP })[it].Position
			stand(Vector3.new(0, Y, p.Z + (if it == "lamp" then 2 else -4)), p + Vector3.new(0, 0.8, 0)) task.wait(0.7)
			if n == 1 then Lab.shot("32-take") end
			key("E") task.wait(0.7)
			stand(near, head) task.wait(0.8) Lab.shot("33-hold-" .. it)
		end
		if item ~= "lamp" then
			local p = ({ tea = BusPlan.TEA, blanket = BusPlan.BLANKETS })[item].Position
			stand(Vector3.new(0, Y, p.Z - 4), p + Vector3.new(0, 0.8, 0)) task.wait(0.6) key("E") task.wait(0.8) stand(near, head) task.wait(0.8)
		end
		Lab.shot("34-give") key("E") for i = 1, 6 do Lab.shot("35-give" .. i) end
	end
	-- the cord
	test("wrong") task.wait(2.5)
	key("Q") task.wait(0.25) Lab.shot("36-cord") task.wait(1.4)
	for _, f in Ride.now().figures do
		if f.seated then local c = BusPlan.seat(f.card.row, f.card.side) stand(Vector3.new(0, Y, c.Position.Z - 2.6), c.Position + Vector3.new(0, 2.4, 0)) break end
	end
	task.wait(1) Lab.shot("37-off")
	eye, at = nil, nil
	-- home: they pay, then the ticket
	test("home") stand(Vector3.new(-1.5, Y, -12), Vector3.new(6.5, 4, -16.5))
	for i = 1, 60 do task.wait(0.25) if Ride.phase() == "depot" or Ride.phase() == "home" then break end end
	Lab.log("phase", Ride.phase())
	for i = 1, 5 do task.wait(1.1) Lab.shot("40-pay" .. i) end
	for i = 1, 60 do task.wait(0.25) if Lab.gui.Hud:FindFirstChild("End") then break end end
	task.wait(1.2) Lab.shot("41-end") task.wait(4.5) Lab.shot("42-end")
	key("E") task.wait(0.12) Lab.shot("43-tear") task.wait(2.5) Lab.shot("44-again")
	stand(nil, nil)
	test("lose")
	for i = 1, 120 do task.wait(0.25) if Lab.gui.Hud:FindFirstChild("End") then break end end
	task.wait(5) Lab.shot("50-lost")
	Lab.finish()
end
