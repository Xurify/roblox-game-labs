-- Real-pain speed benchmark route: from Play to the first stop.
-- Records (a) time to Ready, Title, and first controllable frame,
-- (b) one screenshot per second of the first 60 s (when SHOTS = true),
-- (c) drives from workshop out onto the first road to the first stop.
local SHOTS = true --SHOTS
return function(Lab)
	local RS = game:GetService("ReplicatedStorage")
	local Players = game:GetService("Players")
	local me = Players.LocalPlayer
	local began = os.clock()
	local function elapsed()
		return os.clock() - began
	end

	local readyAt, titleAt, ctrlAt, outsideAt = nil, nil, nil, nil
	local stopShots = false

	-- Picture every second of the first 60 s
	if SHOTS then
		task.spawn(function()
			for sec = 0, 59 do
				if stopShots then
					break
				end
				local target = began + sec
				local waitFor = target - os.clock()
				if waitFor > 0 then
					task.wait(waitFor)
				end
				Lab.log("SHOT_SEC", sec, string.format("%.2f", elapsed()))
				Lab.shot(string.format("sec_%02d", sec))
			end
		end)
	end

	-- Poll Ready and Outside
	task.spawn(function()
		while not outsideAt and elapsed() < 90 do
			if not readyAt and me:GetAttribute("Ready") then
				readyAt = elapsed()
				Lab.log("BENCH_READY", string.format("%.3f", readyAt))
			end
			if not outsideAt and me:GetAttribute("Outside") ~= nil then
				outsideAt = elapsed()
				Lab.log("BENCH_OUTSIDE", string.format("%.3f", outsideAt), "attr=" .. tostring(me:GetAttribute("Outside")))
			end
			task.wait(0.02)
		end
	end)

	-- Wait for Ready (up to 70 s)
	while not me:GetAttribute("Ready") and elapsed() < 70 do
		task.wait(0.05)
	end
	if not readyAt then
		readyAt = elapsed()
		Lab.log("BENCH_READY", string.format("%.3f", readyAt))
	end

	local client = me:WaitForChild("PlayerScripts", 20):WaitForChild("Client", 20)
	local Ride = require(client:WaitForChild("Ride", 20))
	local Hands = require(client:WaitForChild("Hands", 20))
	local gui = me:WaitForChild("PlayerGui", 20)

	-- Wait for Title Go button
	while not titleAt and elapsed() < 75 do
		local go = gui:FindFirstChild("Go", true)
		if go and go:IsA("GuiButton") and Lab.shown(go) then
			titleAt = elapsed()
			Lab.log("BENCH_TITLE", string.format("%.3f", titleAt))
			break
		end
		task.wait(0.05)
	end

	-- Press Play (click Go or press E) as soon as title appears
	local pressed = false
	for _ = 1, 20 do
		if Ride.playing then
			break
		end
		local go = gui:FindFirstChild("Go", true)
		if go and go:IsA("GuiButton") and Lab.shown(go) then
			if not pressed then
				pressed = true
				Lab.log("BENCH_PLAY_CLICK", string.format("%.3f", elapsed()))
			end
			Lab.click(go)
		else
			print("LAB_CMD key E 0.07")
		end
		task.wait(0.25)
	end

	-- First controllable frame: Ride.playing and Hands.isFree()
	while not ctrlAt and elapsed() < 80 do
		if Ride.playing and Hands.isFree() then
			ctrlAt = elapsed()
			Lab.log("BENCH_CONTROLLABLE", string.format("%.3f", ctrlAt))
			break
		end
		task.wait(0.02)
	end

	Lab.log(
		"BENCH_SUMMARY",
		"ready=" .. string.format("%.3f", readyAt or -1),
		"title=" .. string.format("%.3f", titleAt or -1),
		"ctrl=" .. string.format("%.3f", ctrlAt or -1),
		"outside=" .. string.format("%.3f", outsideAt or -1)
	)

	-- Now play from workshop to first stop using real keys
	local BusPlan = require(RS:WaitForChild("Shared", 20).BusPlan)
	local ask = RS:WaitForChild("Remotes", 20).Ask
	ask:FireServer("test", "first")
	local cam = workspace.CurrentCamera
	local down = {}
	local function hold(k, on)
		if (down[k] or false) ~= on then
			down[k] = on
			print("LAB_CMD " .. (on and "keydown " or "keyup ") .. k)
		end
	end
	local function freeKeys()
		for k in down do
			hold(k, false)
		end
	end
	local function here()
		local r = Lab.root()
		return r and r.Position or Vector3.zero
	end
	local function face(at)
		local eye = cam.CFrame.Position
		local want = CFrame.lookAt(eye, at)
		cam.CFrame = cam.CFrame:Lerp(want, 0.45)
		return cam.CFrame.LookVector:Dot(want.LookVector)
	end
	local function go(to, near)
		local p = here()
		local d = Vector3.new(to.X - p.X, 0, to.Z - p.Z)
		if d.Magnitude < (near or 2.2) then
			hold("W", false)
			return true
		end
		local ok = face(Vector3.new(to.X, cam.CFrame.Position.Y - 0.5, to.Z))
		hold("W", ok > 0.9)
		return false
	end

	-- Drive to first stop or until 95 s
	local reachedStop = false
	local driveStart = os.clock()
	local lastE = 0
	while not reachedStop and os.clock() - driveStart < 75 do
		task.wait(0.05)
		local st = Ride.now()
		if not st or not st.state then
			continue
		end
		local phase = st.state.phase
		if phase == "stop" then
			reachedStop = true
			freeKeys()
			Lab.log("BENCH_FIRST_STOP", string.format("%.2f", elapsed()), "leg=" .. tostring(st.state.leg))
			break
		elseif phase == "workshop" then
			local target = BusPlan.DRIVER.Position + Vector3.new(0, 2, -2)
			if go(target, 5.5) then
				face(target)
				if os.clock() - lastE > 0.8 then
					lastE = os.clock()
					print("LAB_CMD key E 0.07")
				end
			end
		elseif phase == "road" then
			local x = st.x or 0
			hold("A", x > 0.14)
			hold("D", x < -0.14)
			face(Vector3.new(-3.6, 4.2, -60))
		end
	end
	freeKeys()
	if SHOTS then
		-- Wait until at least 60 s so the 60s picture strip completes if requested
		while elapsed() < 61 do
			task.wait(0.25)
		end
	end
	stopShots = true
	Lab.log("BENCH_DONE", string.format("%.2f", elapsed()), "stop=" .. tostring(reachedStop))
end
