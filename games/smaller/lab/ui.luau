-- Interface and transitions, straight to each of them with the tester's shortcuts. Plan words, any order that makes sense:
--   title  open  play  hud  take  swell  caught  door  empty  late  again  menu  keep
--   film = sheets of twelve pictures     thumbs = the screen of a small phone
-- ROUTE=ui bash lab/go.sh ui "title play hud door again film" 90
return function(Lab)
	local want = {}
	for _, w in string.split("@PLAN@", " ") do
		want[w] = true
	end
	local PHONE = "@PHONE@" == "yes"
	local RS = game:GetService("ReplicatedStorage")
	local Run = game:GetService("RunService")
	local client = Lab.player:WaitForChild("PlayerScripts"):WaitForChild("Client", 20)
	local Watch = require(client:WaitForChild("Watch", 20))
	local Hud = require(client:WaitForChild("Ui", 20):WaitForChild("Hud", 20))
	local Moments = require(client:WaitForChild("Moments", 20):WaitForChild("Moments", 20))
	local Ask = RS:WaitForChild("Ask", 20)
	local function tester(...)
		Ask:FireServer("tester", ...)
	end
	local function shot(name)
		task.spawn(Lab.shot, name)
	end
	local function key(k)
		print("LAB_CMD key " .. k .. " 0.07")
	end
	-- twelve pictures over some seconds
	local function film(name, seconds)
		if want.film then
			for i = 1, 12 do
				task.spawn(Lab.shot, string.format("film-%s-%02d", name, i))
				task.wait(seconds / 12)
			end
		else
			task.wait(seconds)
		end
	end
	-- the camera, every frame. A jump is a step much longer than the speeds before and after it explain
	local track = {}
	Run:BindToRenderStep("LabTrack", Enum.RenderPriority.Last.Value, function(dt)
		local c = workspace.CurrentCamera
		table.insert(track, { dt = math.min(dt, 0.1), p = c.CFrame.Position, look = c.CFrame.LookVector, right = c.CFrame.RightVector, fov = c.FieldOfView })
	end)
	local function measure(name, from)
		local n, long, top, jump, jumpAt, turn, roll, fov, kick = #track, 0, 0, 0, 0, 0, 0, 0, 0
		local v = {}
		for i = from + 1, n do
			v[i] = (track[i].p - track[i - 1].p) / track[i].dt
			long += (track[i].p - track[i - 1].p).Magnitude
			top = math.max(top, v[i].Magnitude)
			local a = math.deg(math.acos(math.clamp(track[i].look:Dot(track[i - 1].look), -1, 1))) / track[i].dt
			turn = math.max(turn, a)
			roll = math.max(roll, math.deg(math.asin(math.clamp(math.abs(track[i].right.Y), 0, 1))))
			fov = math.max(fov, math.abs(track[i].fov - track[i - 1].fov) / track[i].dt)
		end
		for i = from + 2, n - 1 do
			local around = math.max(v[i - 1].Magnitude, v[i + 1].Magnitude, 4)
			local j = v[i].Magnitude / around
			if j > jump then
				jump, jumpAt = j, i - from
			end
			-- change of speed against the top speed of the ride
			kick = math.max(kick, (v[i] - v[i - 1]).Magnitude / math.max(top, 1))
		end
		Lab.log(
			"CAMERA",
			name,
			string.format(
				"%d frames, %.0f studs, top speed %.0f a second, longest step %.2f times its neighbours (frame %d), biggest change of speed between two frames %.0f %% of the top speed, turns at most %.0f degrees a second, roll %.2f, lens %.0f a second",
				n - from, long, top, jump, jumpAt, kick * 100, turn, roll, fov
			)
		)
	end
	local function during(name, seconds)
		local from = #track
		film(name, seconds)
		measure(name, from)
	end
	local function wait(state, max)
		local t = os.clock()
		while Watch.state ~= state and os.clock() - t < max do
			task.wait(0.03)
		end
		Lab.log(if Watch.state == state then "STATE" else "NEVER", state, string.format("%.1f s", os.clock() - t))
	end
	Lab.log("BOOT clock", string.format("%.1f", os.clock()))
	workspace:SetAttribute("Thumbs", want.thumbs) -- the layout of a real phone, buttons for thumbs and all
	if want.title then
		shot("0-dark")
		local t = os.clock()
		while Lab.player.PlayerGui:FindFirstChild("Cover") and os.clock() - t < 40 do
			task.wait(0.02)
		end
		Lab.log("dark for", string.format("%.1f s after the lab began", os.clock() - t))
		during("title", 4.4)
	end
	if want.open then
		-- the world is made: the matchbox slides open
		while not game:GetService("Lighting"):FindFirstChild("Mood") do
			task.wait()
		end
		during("open", 3.4)
	end
	while not Hud.titled do
		task.wait(0.1)
	end
	do
		local Make, Weave, n = require(client.Kit.Make), require(client.Kit.Weave), 0
		for _, s in Weave.took do
			n += s
		end
		Lab.log("MADE", Make.built, string.format("shapes, %.1f s with painting, open after %.1f s", n, os.clock()))
	end
	task.wait(1.2)
	shot("1-title")
	task.wait(1)
	for _, k in { "Return", "E", "E" } do
		if Watch.state ~= "play" then
			key(k == "Return" and "Enter" or k)
			local t = os.clock()
			while Watch.state ~= "play" and os.clock() - t < 3 do
				task.wait(0.02)
			end
		end
	end
	-- what the camera would fly through, on every ride, whoever built it
	if want.clear then
		local Rail = require(client.Moments.Rail)
		local Spots = require(client.Moments.Spots)
		local list = {}
		for _, o in workspace:FindFirstChild("World"):GetDescendants() do
			if o:IsA("BasePart") and o.Transparency < 0.95 and not o:FindFirstAncestor("Matchbox") then
				table.insert(list, { o = o, c = o.CFrame, s = o.Size / 2 + Vector3.new(0.3, 0.3, 0.3) })
			end
		end
		local C = workspace.CurrentCamera.CFrame
		local shelf = CFrame.lookAt(Vector3.new(112, 50, 78), Vector3.new(58, 34, 98))
		local rides = {
			{ "into", Spots.Into, C, shelf, 1.6 },
			{ "again", Spots.Back, CFrame.lookAt(Vector3.new(496, 12.4, 150), Spots.Town), shelf, 2.2 },
			{ "door", Spots.Through, CFrame.lookAt(Vector3.new(444, 2, 150), Spots.Gate), CFrame.lookAt(Vector3.new(496, 12.4, 150), Spots.Town), 1.9 },
		}
		for _, q in rides do
			local r = Rail.new(q[2], q[3], Vector3.zero, 60, q[5])
			local seen = {}
			repeat
				local at = r:step(1 / 30, q[4], 60).Position
				for _, l in list do
					local d = l.c:PointToObjectSpace(at)
					if math.abs(d.X) < l.s.X and math.abs(d.Y) < l.s.Y and math.abs(d.Z) < l.s.Z then
						local name = l.o:GetFullName():gsub("Workspace.World.", "")
						if not seen[name] and l.o.Size.Magnitude < 60 then
							seen[name] = true
							Lab.log("THROUGH", q[1], string.format("%.1f s", r.t), name, l.o.ClassName, tostring(l.o.Size), "at", tostring(at))
						end
					end
				end
			until r.done
		end
	end
	if want.play then
		during("play", 9)
	else
		task.wait(9)
	end
	task.wait(1)
	shot("2-start")
	task.wait(0.6)
	local evening = 1
	local function carry()
		if want.take and evening == 1 then
			evening = 2
			-- the way a player does it: walk to the shelf, take the thing
			print("LAB_CMD keydown W")
			local t = os.clock()
			while not (Watch.prompt and Watch.prompt.verb == "take") and os.clock() - t < 6 do
				task.wait(0.03)
			end
			print("LAB_CMD keyup W")
			while Watch.prompt and Watch.prompt.verb ~= "take" and os.clock() - t < 9 do
				key("E")
				task.wait(0.5)
			end
			task.wait(0.5)
			shot("3-shelf")
			task.wait(0.5)
			Lab.log("TAKE", Watch.prompt and Watch.prompt.verb or "nothing there")
			key("E")
			during("take", 3)
			task.wait(0.5)
			shot("3-taken")
		end
		tester("give")
		task.wait(0.4)
	end
	if want.hud then
		carry()
		shot("3-tags")
		task.wait(1.2)
		tester("prep", "points")
		task.wait(0.6)
		shot("3-tied")
		tester("size", 30)
		task.wait(1.5)
		shot("4-size30")
		tester("size", 9)
		task.wait(2)
		shot("4-size9")
		tester("size", 3)
		task.wait(3)
		shot("4-size3")
	end
	if want.swell then
		carry()
		tester("size", 21)
		task.wait(1)
		during("swell", 8)
	end
	if want.caught then
		carry()
		tester("size", 3)
		task.wait(3)
		Moments.caught()
		during("caught", 2.2)
	end
	if want.menu then
		key("P")
		task.wait(0.9)
		shot("5-menu")
		task.wait(0.4)
		key("P")
		task.wait(0.5)
	end
	local function home(with)
		if with then
			carry()
		end
		if want.keep then
			for _, p in { "drawers", "ruler", "biscuit" } do
				tester("prep", p)
			end
		end
		tester("size", 2)
		task.wait(0.8)
		tester("door")
		task.wait(1)
		if with then
			tester("give") -- the cat may have been there
		end
		task.wait(0.3)
		shot("6-door")
		local W = "W"
		print("LAB_CMD keydown " .. W)
		-- the view has to look at the door
		if Watch.eye then
			Watch.eye.yaw = -math.pi / 2
		end
		wait("town", 8)
		print("LAB_CMD keyup " .. W)
	end
	if want.door then
		home(true)
		during("door", 5.2)
		during("hoist", 4.2)
		wait("over", 8)
		during("box", 4.4)
		shot("7-end")
		task.wait(1.4)
		shot("7-end2")
	elseif want.empty then
		home(false)
		during("door", 5)
		wait("over", 8)
		during("box", 4.4)
		shot("7-empty")
		task.wait(0.8)
	elseif want.late then
		carry()
		tester("late")
		task.wait(1)
		shot("5-match")
		wait("town", 12)
		during("late", 7)
		wait("over", 8)
		task.wait(4)
		shot("7-late")
		task.wait(0.8)
	end
	if want.again then
		key("Enter")
		local t = os.clock()
		while Watch.state ~= "play" and os.clock() - t < 4 do
			task.wait(0.02)
		end
		during("again", 8)
		task.wait(1)
		shot("8-again")
		task.wait(1)
	end
	for _, b in Watch.beats do
		if b.what == "back" then
			Lab.log("BACK")
		end
	end
	Lab.log("DONE", PHONE)
end
