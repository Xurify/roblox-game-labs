-- The moments that count, as strips of 12 frames, in a bit more than a minute: opening, a fright on you, a fright on them,
-- out of the house and back, the end, the replay of a fright that drives somebody out.
-- python lab/playtest.py the-other-family --routes games/the-other-family/lab/moments --seconds 130 --out lab/out/m
-- python games/the-other-family/lab/frames.py lab/out/m/the-other-family      makes one sheet for each moment
return function(Lab)
	local client = Lab.player:WaitForChild("PlayerScripts"):WaitForChild("Client", 20)
	local Watch = require(client:WaitForChild("Watch", 20))
	local ask = game:GetService("ReplicatedStorage"):WaitForChild("Remotes", 20):WaitForChild("Ask", 10)
	local function test(what, value)
		ask:FireServer("test", what, value)
	end
	local function burst(name, every)
		for i = 1, 12 do
			-- one at a time: two at once and the engine loses both
			local t, done = os.clock(), false
			task.spawn(function()
				Lab.shot(string.format("%s_%02d", name, i))
				done = true
			end)
			while os.clock() - t < every or (not done and os.clock() - t < 1.5) do
				task.wait()
			end
		end
	end
	local function wait(want, max)
		local t = os.clock()
		while Watch.state ~= want and os.clock() - t < (max or 30) do
			task.wait()
		end
		Lab.log(Watch.state == want and "OK" or "NEVER", want, Watch.state)
	end
	local function beat(what, max)
		local t = os.clock()
		while os.clock() - t < (max or 10) do
			for _, b in Watch.beats do
				if b.what == what then
					return true
				end
			end
			task.wait()
		end
		Lab.log("NEVER", what)
		return false
	end
	wait("title", 40)
	do -- the hand wipes the window first
		local t0 = os.clock()
		while not Lab.find("Play") and os.clock() - t0 < 60 do
			task.wait(0.1)
		end
		task.wait(1)
	end
	task.wait(3)
	for _ = 1, 6 do -- the lab's window may still change its size
		Lab.click("Play")
		task.wait(0.4)
		if Watch.state == "play" then
			break
		end
		task.wait(1)
	end
	burst("a-start", 0.5)
	task.wait(1)
	test("scareme", 85)
	burst("b-fright-on-you", 0.2)
	task.wait(3)
	test("scareme", 85)
	task.wait(3)
	test("scareme", 85)
	burst("c-out", 0.25)
	wait("play", 14)
	for _ = 1, 3 do
		test("scarethem", 85)
		task.wait(1.4)
	end
	task.wait(2)
	test("end", 2)
	wait("end", 10)
	burst("d-end", 0.5)
	beat("stage", 6)
	burst("e-replay", 0.4)
	beat("stage over", 8)
	Lab.log("DONE")
end
