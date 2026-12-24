-- Goes through the tester panel with real clicks: be frightened, frighten, everybody outside, new things, rejoin.
return function(Lab)
	local RS = game:GetService("ReplicatedStorage")
	local client = Lab.player:WaitForChild("PlayerScripts"):WaitForChild("Client", 20)
	local Watch = require(client:WaitForChild("Watch", 20))
	local function shot(name)
		task.spawn(Lab.shot, name)
	end
	local function wait(want, max)
		local t = os.clock()
		while Watch.state ~= want and os.clock() - t < (max or 30) do
			task.wait(0.05)
		end
		Lab.log(Watch.state == want and "OK" or "NEVER", want, Watch.state)
		return Watch.state == want
	end
	local function box()
		return Lab.player.PlayerGui:WaitForChild("Tester", 10):WaitForChild("Box", 10)
	end
	local function test(name)
		local b = box()
		if not b.Visible then
			print("LAB_CMD key F2 0.07")
			task.wait(0.5)
		end
		local row = b:FindFirstChild(name)
		if not row then
			Lab.log("NO BUTTON", name)
			return
		end
		b.CanvasPosition =
			Vector2.new(0, math.max(0, row.AbsolutePosition.Y - b.AbsolutePosition.Y + b.CanvasPosition.Y - 200))
		task.wait(0.3)
		Lab.click(name)
		task.wait(0.3)
	end
	local list, seen = nil, 0
	task.spawn(function()
		while true do
			if Watch.beats ~= list then
				list, seen = Watch.beats, 0
			end
			while seen < #list do
				seen += 1
				local b = list[seen]
				if b.what ~= "creak" then
					Lab.log("BEAT", b.what, b.detail == nil and "" or tostring(b.detail), Watch.cell, Watch.left // 1)
				end
			end
			task.wait(0.05)
		end
	end)
	wait("title", 40)
	do -- the hand wipes the window first
		local t0 = os.clock()
		while not Lab.find("Play") and os.clock() - t0 < 60 do
			task.wait(0.1)
		end
		task.wait(1)
	end
	while workspace.CurrentCamera.ViewportSize.X < 400 do
		task.wait(0.2) -- the window of the lab needs a moment
	end
	task.wait(1.5)
	Lab.click("Play")
	wait("play")
	task.wait(1)
	test("Frighten me")
	task.wait(0.05)
	shot("t1-frightened")
	task.wait(1)
	shot("t2-panel")
	task.wait(5)
	test("Frighten one of them")
	shot("t3-got")
	task.wait(3)
	test("Frighten me")
	task.wait(5)
	test("Frighten me")
	wait("out", 6)
	task.wait(1.2)
	shot("t4-outside")
	wait("play", 14)
	test("All of them outside")
	wait("end", 6)
	task.wait(5)
	shot("t5-allout")
	task.wait(9)
	shot("t6-stage")
	task.wait(8)
	test("6 rounds played (jack-in-the-box)")
	wait("title", 6)
	task.wait(1)
	shot("t7-title")
	test("Level 8 from the next round")
	test("Leave and come back")
	task.wait(1)
	print("LAB_CMD key F2 0.07")
	task.wait(0.5)
	Lab.click("Play")
	wait("play")
	task.wait(1.5)
	shot("t8-round")
	local world = Watch.world
	Lab.log("music", world.props.music.model.Parent ~= nil, "jack", world.props.jack.model.Parent ~= nil)
	test("End the round in 5 s")
	wait("end", 12)
	task.wait(4)
	shot("t9-end")
	test("Forget everything")
	wait("title", 6)
	task.wait(1)
	shot("t10-new")
	Lab.log("DONE")
end
