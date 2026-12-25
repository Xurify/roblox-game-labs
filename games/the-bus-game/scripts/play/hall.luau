-- Can a player get out of the workshop before the gate opens? Real keys held while everything loads and behind the title, then
-- running and jumping at every wall and every leaf of the gates. Started by scripts/ready.sh <name> [device or ""] hall
local PART, PARTS = 1, 1 -- ready.sh shares the walls among several Studios
return function(Lab)
	local player = Lab.player
	local Run = game:GetService("RunService")
	local function root(): BasePart?
		local c = player.Character
		return c and c:FindFirstChild("HumanoidRootPart")
	end
	local bad = 0
	local function check(name, ok, ...)
		bad += if ok then 0 else 1
		Lab.log("CHECK", if ok then "ok " else "BAD", name, ...)
	end
	local function flat(p: Vector3): Vector3
		return Vector3.new(p.X, 0, p.Z)
	end
	-- the keys are down from the first moment there is a body
	while not root() do
		task.wait(0.05)
	end
	task.wait(0.5)
	local first = flat((root() :: BasePart).Position)
	local moved, from = 0, os.clock()
	local before = { 0, 0 }
	print("LAB_CMD keydown W")
	while os.clock() - from < 60 and before[2] < 4 do
		local dt = task.wait()
		local r = root()
		before[if player:GetAttribute("Ready") then 2 else 1] += dt
		if r then
			moved = math.max(moved, (flat(r.Position) - first).Magnitude)
		end
	end
	print("LAB_CMD keyup W")
	check(
		"keys do nothing before Play",
		moved < 1,
		string.format("moved %.2f studs, W held %.1f s loading and %.1f s at the title", moved, before[1], before[2])
	)

	local client = player:WaitForChild("PlayerScripts", 20):WaitForChild("Client", 20)
	local Ride, Hands = require(client.Ride), require(client.Hands)
	local Solid = require(client.Solid)
	local Hall = require(client.Places.Workshop.Hall)
	check("the walls stand before Play", Solid.bounds() == Solid.EDGE.workshop, tostring(Solid.bounds()))
	local gui = player.PlayerGui
	local t = os.clock()
	while not Ride.playing and os.clock() - t < 15 do
		local b = gui:FindFirstChild("Go", true)
		if b then
			Lab.click(b)
		end
		task.wait(0.8)
	end
	while not Hands.isFree() and os.clock() - t < 10 do
		task.wait(0.1)
	end
	task.wait(1)

	-- without a picture the click on Play never lands and the shelves are not there: such a run proves nothing
	local drawn = workspace.CurrentCamera.ViewportSize.X > 100
	check("Play was pressed and something is drawn", Ride.playing and not Ride.viewing and drawn)

	-- the hall is carved while you already stand in it; its boxes come with it
	local solid = (workspace :: any).Solid
	local function boxes(): { BasePart }
		local list = {}
		for _, w in solid:GetDescendants() do
			if w:IsA("BasePart") and w.Size.Y < 40 then -- the edge itself is 60 high
				table.insert(list, w)
			end
		end
		return list
	end
	t = os.clock()
	while #boxes() < 10 and os.clock() - t < 40 do
		task.wait(0.5)
	end
	check("the shelves stand", #boxes() >= 10, #boxes(), "boxes")

	local go, far, eye, nowEye = Vector3.zero, -math.huge, -math.huge, -math.huge
	local function past(p: Vector3): number
		return math.max(Hall.X0 - p.X, p.X - Hall.X1, Hall.Z0 - p.Z, p.Z - Hall.Z1)
	end
	local steps = 0
	local link = Run.PreSimulation:Connect(function() -- after the player's own controls, and also when nothing is drawn
		steps += 1
		local r = root()
		local h = r and (r.Parent :: Instance):FindFirstChildOfClass("Humanoid")
		if r and h then
			h:Move(go, false)
			far = math.max(far, past(r.Position))
			nowEye = math.max(nowEye, past(workspace.CurrentCamera.CFrame.Position))
		end
	end)
	-- jumping is the real space bar
	local function jump(on: boolean)
		print("LAB_CMD " .. (if on then "keydown" else "keyup") .. " Space")
	end
	-- put down and wait until the picture has glided after the body
	local function put(r: BasePart, at: CFrame)
		go = Vector3.zero
		r.AssemblyLinearVelocity = Vector3.zero;
		(player.Character :: Model):PivotTo(at)
		local began, still = os.clock(), 0 -- the picture passes the body while it glides: only 0.4 s close to it counts
		repeat
			local dt = task.wait()
			local d = workspace.CurrentCamera.CFrame.Position - r.Position
			still = if flat(d).Magnitude < 1.2 then still + dt else 0
		until still > 0.4 or os.clock() - began > 4
		nowEye = -math.huge
	end
	local tries = {}
	for x = -31, 39, 7 do
		table.insert(tries, { Vector3.new(x, 0, -47), Vector3.new(0, 0, -1), "front" })
		table.insert(tries, { Vector3.new(x, 0, 36), Vector3.new(0, 0, 1), "back" })
	end
	for z = -48, 38, 14 do
		table.insert(tries, { Vector3.new(-26, 0, z), Vector3.new(-1, 0, 0), "left" })
		table.insert(tries, { Vector3.new(34, 0, z), Vector3.new(1, 0, 0), "right" })
	end
	for _, corner in { { -30, -50, -1, -1 }, { 38, -50, 1, -1 }, { -30, 39, -1, 1 }, { 38, 39, 1, 1 } } do
		table.insert(tries, {
			Vector3.new(corner[1], 0, corner[2]),
			Vector3.new(corner[3], 0, corner[4]).Unit,
			"corner",
		})
	end
	-- only from free floor: a body put into a shelf is thrown out of it, which no player can do
	local function free(p: Vector3): boolean
		for _, w in solid:GetDescendants() do
			if w:IsA("BasePart") then
				local o, z = w.CFrame:PointToObjectSpace(p), w.Size / 2 + Vector3.new(1.6, 2.4, 1.6)
				if math.abs(o.X) < z.X and math.abs(o.Y) < z.Y and math.abs(o.Z) < z.Z then
					return false
				end
			end
		end
		return true
	end
	local done, lost, top = 0, 0, 0
	local worst: { [string]: number } = {}
	local skipped, thrown = 0, 0
	for i, try in tries do
		if i % PARTS ~= PART % PARTS then
			continue
		end
		local r = root()
		if not free(try[1] + Vector3.new(0, 1.7, 0)) then
			skipped += 1
			continue
		elseif not r then
			lost += 1
			task.wait(1)
			continue
		end
		done += 1
		far = -math.huge
		put(r, CFrame.lookAt(try[1] + Vector3.new(0, 1.7, 0), try[1] + Vector3.new(0, 1.7, 0) + try[2]))
		-- a body that is not where it was put was pushed out of something: the script did that, not a player
		local moved3 = r.Position - (try[1] + Vector3.new(0, 1.7, 0))
		if moved3.Magnitude > 1.5 then
			thrown += 1
			done -= 1
			Lab.log("THROWN by being put there", i, try[3], "put", try[1], "found at", r.Position)
			continue
		end
		go = try[2]
		jump(true)
		local began, peak = os.clock(), 0
		while os.clock() - began < 0.9 do
			task.wait()
			if r.Position.Y > peak then
				peak = r.Position.Y
			end
		end
		if peak > 10 then
			Lab.log("HIGH", i, try[3], "from", try[1], "peak", peak, "now", r.Position, r.AssemblyLinearVelocity)
		end
		jump(false)
		worst[try[3]] = math.max(worst[try[3]] or -math.huge, far)
		eye = math.max(eye, nowEye)
		top = math.max(top, peak)
		if nowEye > -0.3 then
			local cam = workspace.CurrentCamera
			Lab.log("EYE", i, try[3], "body", r.Position, "eye", cam.CFrame.Position, cam.CameraType.Name, nowEye)
		end
		if done % 5 == 1 then
			Lab.shot("hall-" .. i .. "-" .. try[3])
		end
	end
	go, far = Vector3.zero, -math.huge
	-- as a player does it: only from the ways that are always free, then on foot, jumping all the time, wherever that leads
	-- standing on a shelf is 16 high; from the nose of the bus a jump ends at 10
	local walks, walkTop, walkFar, n = 0, 0, -math.huge, 0
	for _, from in { { 13.4, -30 }, { -6, -29 }, { -6, -37 }, { 9, -37 }, { 12.6, -8 }, { 12.6, 24 } } do
		for turn = 0, 7 do
			n += 1
			local r = root()
			if n % PARTS ~= PART % PARTS or not r then
				continue
			end
			put(r, CFrame.new(from[1], 1.7, from[2]))
			far = -math.huge
			local a = turn * math.pi / 4 + n * 0.13
			go = Vector3.new(math.sin(a), 0, math.cos(a))
			local began, peak, where = os.clock(), 0, r.Position
			local tap, down = 0, false
			if turn % 2 == 0 then
				jump(true) -- held; the others tap as fast as they can
			end
			while os.clock() - began < 2.4 do
				task.wait()
				if turn % 2 == 1 and os.clock() - tap > 0.07 then
					tap, down = os.clock(), not down
					jump(down)
				end
				if r.Position.Y > peak then
					peak, where = r.Position.Y, r.Position
				end
			end
			jump(false)
			if nowEye > -0.3 then
				Lab.log("EYE on foot", n, "body", r.Position, "eye", workspace.CurrentCamera.CFrame.Position, nowEye)
			end
			eye = math.max(eye, nowEye)
			walks += 1
			walkTop, walkFar = math.max(walkTop, peak), math.max(walkFar, far)
			if peak > 10 then
				Lab.log("HIGH on foot", n, "from", from[1], from[2], "way", go, "peak at", where, "now", r.Position)
			end
		end
	end
	check(
		"on foot nobody gets out or up",
		walks * PARTS >= 40 and walkFar < 0 and walkTop > 4 and walkTop < 12,
		walks,
		"runs, highest",
		walkTop,
		"closest to the wall",
		-walkFar
	)
	go, far = Vector3.zero, -math.huge
	-- people once jumped 10 studs instead of 3 and landed on the boxes of the shelves (14 high). Nobody gets up there now; the
	-- edge is 60 high all the same, so run at it from the top as well
	local shelf: BasePart? = nil
	for _, w in boxes() do
		local up = w.Position.Y + w.Size.Y / 2
		if
			up > 13
			and up < 15
			and w.Size.X > 2
			and w.Size.Z > 2
			and past(w.Position) < -3
			and (not shelf or w.Position.Z > shelf.Position.Z)
		then
			shelf = w
		end
	end
	local r = root()
	if r and shelf then
		r.AssemblyLinearVelocity = Vector3.zero;
		(player.Character :: Model):PivotTo(CFrame.new(shelf.Position.X, 1.7, shelf.Position.Z))
		task.wait(1.5)
		local high = r.Position
		Lab.log("SHELF box top", shelf.Position.Y + shelf.Size.Y / 2, "body put inside, now at", high);
		(player.Character :: Model):PivotTo(
			CFrame.new(shelf.Position.X, shelf.Position.Y + shelf.Size.Y / 2 + 3, shelf.Position.Z)
		)
		for _, way in { Vector3.zAxis, -Vector3.xAxis, Vector3.xAxis } do
			go = way
			task.wait(1.2)
		end
		check("not even from the top of a shelf", far < 0 and far > -30, string.format("%.2f studs left", -far))
		go = Vector3.zero
	end
	go = Vector3.zero
	for side, w in worst do
		check(
			"nobody gets through: " .. side,
			w < 0 and w > -30,
			string.format("%.2f studs to the wall at the closest", -w)
		)
	end
	check(
		"the eye stays inside too",
		eye < 0 and eye > -30,
		string.format("%.2f studs to the wall at the closest", -eye)
	)
	check(
		"every try counted",
		lost == 0 and done * PARTS >= 15 and top < 12,
		done,
		"tries from free floor, body lost",
		lost,
		"highest",
		top,
		"spots inside something, not tried",
		skipped,
		"thrown by the script",
		thrown
	)
	link:Disconnect()
	Lab.log("PLAYED", if bad == 0 then "checks all ok" else "checks bad " .. bad)
	Lab.shot("end")
	task.wait(1)
	print("LAB_CMD end")
end
