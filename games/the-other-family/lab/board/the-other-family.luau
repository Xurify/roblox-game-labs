-- Settings on the title and in a round, and how fast every way is when you press a key: three rounds in a row.
-- python lab/playtest.py the-other-family --routes games/the-other-family/lab/board --seconds 170 --out lab/out/board
return function(Lab)
	local client = Lab.player:WaitForChild("PlayerScripts"):WaitForChild("Client", 20)
	local Watch = require(client:WaitForChild("Watch", 20))
	local Settings = require(client.Ui.Settings)
	local ask = game:GetService("ReplicatedStorage"):WaitForChild("Remotes", 20):WaitForChild("Ask", 10)
	local function wait(want, max)
		local t = os.clock()
		while Watch.state ~= want and os.clock() - t < (max or 30) do
			task.wait()
		end
		Lab.log(Watch.state == want and "OK" or "NEVER", want, Watch.state, string.format("%.2f s", os.clock() - t))
	end
	local seen = {}
	local function beat(what, max)
		local t = os.clock()
		while os.clock() - t < (max or 12) do
			for _, b in Watch.beats do
				if b.what == what and not seen[b] then
					seen[b] = true
					return string.format("%s after %.2f s", what, os.clock() - t)
				end
			end
			task.wait()
		end
		return "NEVER " .. what
	end
	wait("title", 60)
	Lab.log(beat("title ready", 40))
	task.wait(1)
	Lab.key("P")
	task.wait(1.2)
	Lab.log("SETTINGS", Settings.open)
	Lab.key("Down")
	task.wait(0.3)
	Lab.key("Left")
	task.wait(0.3)
	Lab.key("Left")
	task.wait(0.6)
	Lab.shot("settings")
	Lab.audit("settings")
	Lab.click("Done")
	task.wait(0.6)
	Lab.log("SETTINGS", Settings.open)
	Lab.click("Play")
	for round = 1, 3 do
		if round > 1 then
			task.wait(0.25)
			Lab.key("E") -- a key makes the way faster
		end
		wait("play", 14)
		Lab.log(round, "round", Watch.family)
		task.wait(1.5)
		Lab.shot("round" .. round)
		if round == 1 then
			Lab.audit("play")
			Lab.key("P")
			task.wait(1)
			Lab.shot("settings-round")
			Lab.key("P")
			task.wait(0.4)
			Lab.log("SETTINGS", Settings.open)
		end
		ask:FireServer("test", "scarethem", 60 + round * 10)
		task.wait(1.5)
		ask:FireServer("test", "end", 1)
		wait("end", 10)
		if round > 1 then
			task.wait(0.5)
			Lab.key("E")
		end
		Lab.log(beat("again ready"))
		if round == 2 then
			task.wait(0.45)
			Lab.click("Again") -- straight from the garden, before the double picture
			Lab.log("again from the garden")
		else
			Lab.log(beat("stage"))
			task.wait(2)
			Lab.shot("picture" .. round)
			Lab.click("Again")
		end
	end
	wait("play", 14)
	Lab.log("DONE")
end
