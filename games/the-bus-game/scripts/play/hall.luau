-- Can a player get out of the workshop before the gate opens? Real keys held while everything loads and behind the title, then
-- running and jumping at every wall and every leaf of the gates. Started by scripts/ready.sh <name> [device or ""] hall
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
			h.Jump = go.Magnitude > 0
			far = math.max(far, past(r.Position))
			nowEye = math.max(nowEye, past(workspace.CurrentCamera.CFrame.Position))
		end
	end)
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
		for _, w in (workspace :: any).Solid:GetDescendants() do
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
	for i, try in tries do
		local r = root()
		if not free(try[1] + Vector3.new(0, 1.7, 0)) then
			continue
		elseif not r then
			lost += 1
			task.wait(1)
			continue
		end
		done += 1
		go, far, nowEye = Vector3.zero, -math.huge, -math.huge
		r.AssemblyLinearVelocity = Vector3.zero;
		(player.Character :: Model):PivotTo(
			CFrame.lookAt(try[1] + Vector3.new(0, 1.7, 0), try[1] + Vector3.new(0, 1.7, 0) + try[2])
		)
		task.wait(1.4) -- the picture glides after a body that was put somewhere; only then look at the eye
		nowEye = -math.huge
		go = try[2]
		task.wait(0.9)
		worst[try[3]] = math.max(worst[try[3]] or -math.huge, far)
		eye = math.max(eye, nowEye)
		top = math.max(top, r.Position.Y)
		if nowEye > -0.3 then
			local cam = workspace.CurrentCamera
			Lab.log("EYE", i, try[3], "body", r.Position, "eye", cam.CFrame.Position, cam.CameraType.Name, nowEye)
		end
		if i == 7 or i == 13 then
			Lab.shot("hall-gate-" .. i)
		end
	end
	go = Vector3.zero
	link:Disconnect()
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
		lost == 0 and done >= 15 and top < 9,
		done,
		"tries from free floor, body lost",
		lost,
		"highest",
		top
	)
	Lab.log("PLAYED", if bad == 0 then "checks all ok" else "checks bad " .. bad)
	Lab.shot("end")
	task.wait(1)
	print("LAB_CMD end")
end
