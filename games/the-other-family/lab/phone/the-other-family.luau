-- On a simulated phone: every button by touch, and whether everything can be read. Dragging the thumb cannot be simulated.
-- python lab/playtest.py the-other-family --routes games/the-other-family/lab/phone --device iphone_14 --seconds 100 --out lab/out/phone
return function(Lab)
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
					Lab.log("BEAT", b.what, b.detail == nil and "" or tostring(b.detail))
				end
			end
			task.wait(0.05)
		end
	end)
	local function size(name)
		local o = Lab.find(name)
		if o then
			Lab.log("SIZE", name, o.AbsoluteSize.X // 1, o.AbsoluteSize.Y // 1)
		else
			Lab.log("NOT THERE", name)
		end
	end
	wait("title", 40)
	do -- the hand wipes the window first
		local t0 = os.clock()
		while not Lab.find("Play") and os.clock() - t0 < 60 do
			task.wait(0.1)
		end
		task.wait(1)
	end
	while workspace.CurrentCamera.ViewportSize.X < 400 do
		task.wait(0.2)
	end
	task.wait(1.5)
	Lab.log("SCREEN", workspace.CurrentCamera.ViewportSize)
	shot("p0-title")
	size("Play")
	Lab.click("Settings")
	task.wait(1)
	shot("p0-settings")
	size("Done")
	size("Sound")
	Lab.audit("settings")
	task.wait(1)
	Lab.click("Done")
	task.wait(0.6)
	task.wait(0.5)
	Lab.click("Play")
	wait("play")
	for _ = 1, 100 do -- you fly in first
		if Lab.find("UseButton") then
			break
		end
		task.wait(0.1)
	end
	task.wait(1)
	size("UseButton")
	size("LightButton")
	shot("p1-play")
	Lab.audit("play")
	task.wait(0.5)
	Lab.click("UseButton")
	task.wait(0.4)
	shot("p2-used")
	task.wait(3)
	Lab.click("LightButton")
	task.wait(0.6)
	Lab.log("LANTERN", tostring(Watch.lantern))
	shot("p3-dark")
	Lab.click("LightButton")
	task.wait(0.6)
	local v = workspace.CurrentCamera.ViewportSize
	Lab.clickAt(v.X * 0.2, v.Y * 0.7, 1.2)
	shot("p4-thumb")
	task.wait(1.5)
	Lab.click("F2")
	task.wait(0.5)
	shot("p5-panel")
	Lab.click("Frighten me")
	task.wait(0.6)
	shot("p6-scared")
	Lab.click("End the round in 5 s")
	Lab.click("F2")
	wait("end", 14)
	task.wait(4.5)
	shot("p7-end")
	Lab.audit("end")
	size("Again")
	task.wait(9)
	shot("p8-replay")
	task.wait(6)
	Lab.click("Again")
	wait("play", 10)
	task.wait(4)
	shot("p9-again")
	task.wait(1)
	Lab.log("DONE")
end
