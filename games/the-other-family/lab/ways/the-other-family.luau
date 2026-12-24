-- Every way from one state to the next as strips of 12 pictures, and the numbers of the camera: is there a jump?
-- python lab/playtest.py the-other-family --routes games/the-other-family/lab/ways --seconds 200 --out lab/out/w
-- python games/the-other-family/lab/frames.py lab/out/w/the-other-family      one sheet for each way
local PARTS = "abcdefghi" -- take letters out to see only some of them
return function(Lab)
	local client = Lab.player:WaitForChild("PlayerScripts"):WaitForChild("Client", 20)
	local Watch = require(client:WaitForChild("Watch", 20))
	local ask = game:GetService("ReplicatedStorage"):WaitForChild("Remotes", 20):WaitForChild("Ask", 10)
	Watch.trace = {}
	Watch.slow = 0.22
	local parts = PARTS
	local function test(what, value)
		ask:FireServer("test", what, value)
	end
	-- the biggest surprise of the camera: how far it is from where its last speed would have brought it
	local function report(name)
		local t = Watch.trace
		Watch.trace = {}
		local far, fast, push, turn, roll, n, shifts = 0, 0, 0, 0, 0, 0, 0
		local size, at = 1, 0 -- the big frame is 13 times the small one
		local last, lastV = nil, nil
		for _, f in t do
			if f.shift then
				size = if f.shift > 1 then 1 else 13
				break
			end
		end
		for _, f in t do
			if f.shift then
				shifts += 1
				size = if f.shift > 1 then 13 else 1
				last, lastV = nil, nil
			else
				n += 1
				local p = Vector3.new(f.p[1], f.p[2], f.p[3])
				roll = math.max(roll, math.abs(math.deg(f.roll)))
				if last and f.dt > 0.002 then
					local v = (p - last.p) / f.dt
					local w = Vector2.new(f.p[4] - last.yaw, f.p[5] - last.pitch) / f.dt
					fast = math.max(fast, v.Magnitude / size)
					if lastV then
						local miss = (v - lastV.v).Magnitude * f.dt / size
						at = if miss > far then f.dt else at
						far = math.max(far, miss)
						push = math.max(push, (v - lastV.v).Magnitude / f.dt)
						turn = math.max(turn, math.deg((w - lastV.w).Magnitude * f.dt))
					end
					lastV = { v = v, w = w }
				end
				last = { p = p, yaw = f.p[4], pitch = f.p[5] }
			end
		end
		Lab.log(
			string.format(
				"CAMERA %-12s frames %3d  fastest %5.1f studs/s  biggest surprise %.2f studs (in a frame of %.2f s), %.1f deg  roll %.1f deg  same-picture shifts %d",
				name,
				n,
				fast,
				far,
				at,
				turn,
				roll,
				shifts
			)
		)
	end
	local function burst(name, every, count)
		for i = 1, count or 12 do
			local t, done = os.clock(), false
			local tag = Lab.gui:FindFirstChild("Name")
			if tag and tag.Enabled then
				Lab.log("TAG", i, tag.AbsolutePosition, tag.AbsoluteSize)
			end
			task.spawn(function()
				Lab.shot(string.format("%s_%02d", name, i))
				done = true
			end)
			while os.clock() - t < every or (not done and os.clock() - t < 1.5) do
				task.wait()
			end
		end
		report(name)
	end
	local function normal()
		Watch.slow = 1
	end
	local function slow()
		Watch.slow = 0.22
	end
	local function wait(want, max)
		local t = os.clock()
		while Watch.state ~= want and os.clock() - t < (max or 30) do
			task.wait()
		end
		Lab.log(Watch.state == want and "OK" or "NEVER", want, Watch.state)
	end
	local seen = {}
	local function beat(what, max)
		local t = os.clock()
		while os.clock() - t < (max or 10) do
			for _, b in Watch.beats do
				if b.what == what and not seen[b] then
					seen[b] = true
					return b
				end
			end
			task.wait()
		end
		Lab.log("NEVER", what)
		return nil
	end
	wait("title", 60)
	local painted = beat("painted", 60)
	Lab.log("painted after", painted and painted.detail)
	burst("a-window", 0.3, 18)
	normal()
	beat("title ready", 10)
	task.wait(1.2)
	Lab.shot("title")
	report("title")
	slow()
	for _ = 1, 5 do
		Lab.click("Play")
		task.wait(0.3)
		if Watch.state == "play" then
			break
		end
		task.wait(0.8)
	end
	burst("b-enter", 0.3)
	normal()
	task.wait(2)
	Lab.shot("play")
	report("play")
	if parts:find("c") then
		slow()
		test("scareme", 85)
		burst("c-fright", 0.12)
		normal()
		task.wait(3.6)
		Lab.key("Q")
		task.wait(0.6)
		slow()
		Lab.key("Q")
		burst("d-dark", 0.12, 12)
		normal()
		Lab.key("Q")
	end
	if parts:find("e") then
		local function flee()
			for _ = 1, 5 do
				Watch.trace = {}
				test("scareme", 85)
				if beat("out", 2.4) then
					return
				end
				task.wait(1.2)
			end
		end
		flee()
		Watch.slow = 0.4
		burst("e-out", 0.1, 12)
		normal()
		beat("back", 12)
		task.wait(3)
		-- once more, for the picture of the garden and the way in
		flee()
		task.wait(4.5)
		Lab.shot("outside")
		beat("back", 12)
		slow()
		Watch.trace = {}
		burst("f-back", 0.1, 12)
		normal()
	end
	for _ = 1, 3 do
		test("scarethem", 85)
		task.wait(0.55)
		Lab.shot("number")
		task.wait(0.8)
	end
	task.wait(1)
	Watch.trace = {}
	test("end", 2)
	wait("end", 10)
	Watch.slow = 0.36
	burst("g-end", 0.1, 30)
	normal()
	beat("stage", 14)
	Watch.trace = {}
	task.wait(2.6)
	Lab.shot("frame")
	beat("stage over", 14)
	Lab.shot("frame-still")
	Watch.trace = {}
	slow()
	Lab.click("Again")
	burst("i-again", 0.1, 21)
	normal()
	Lab.log("DONE")
end
