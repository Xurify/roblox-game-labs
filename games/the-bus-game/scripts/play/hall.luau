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
	Ride.play()
	local t = os.clock()
	while not Hands.isFree() and os.clock() - t < 10 do
		task.wait(0.1)
	end
	task.wait(1)

	local go, far, eye = Vector3.zero, -math.huge, -math.huge
	local function past(p: Vector3): number
		return math.max(Hall.X0 - p.X, p.X - Hall.X1, Hall.Z0 - p.Z, p.Z - Hall.Z1)
	end
	Run:BindToRenderStep("HallTry", Enum.RenderPriority.Character.Value - 1, function()
		local r = root()
		local h = r and (r.Parent :: Instance):FindFirstChildOfClass("Humanoid")
		if r and h then
			h:Move(go, false)
			h.Jump = go.Magnitude > 0
			far = math.max(far, past(r.Position))
			eye = math.max(eye, past(workspace.CurrentCamera.CFrame.Position))
		end
	end)
	local tries = {}
	for x = -31, 39, 5 do
		table.insert(tries, { Vector3.new(x, 0, -47), Vector3.new(0, 0, -1), "front" })
		table.insert(tries, { Vector3.new(x, 0, 36), Vector3.new(0, 0, 1), "back" })
	end
	for z = -48, 38, 8 do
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
	local worst: { [string]: number } = {}
	for i, try in tries do
		local r = root() :: BasePart
		go, far = Vector3.zero, -math.huge
		r.AssemblyLinearVelocity = Vector3.zero;
		(player.Character :: Model):PivotTo(
			CFrame.lookAt(try[1] + Vector3.new(0, 1.7, 0), try[1] + Vector3.new(0, 1.7, 0) + try[2])
		)
		task.wait(0.1)
		go = try[2]
		task.wait(0.9)
		worst[try[3]] = math.max(worst[try[3]] or -math.huge, far)
		if i == 5 or i == 13 then
			Lab.shot("hall-gate-" .. i)
		end
	end
	go = Vector3.zero
	Run:UnbindFromRenderStep("HallTry")
	for side, w in worst do
		check("nobody gets through: " .. side, w < 0, string.format("%.2f studs to the wall at the closest", -w))
	end
	check("the eye stays inside too", eye < 0, string.format("%.2f studs to the wall at the closest", -eye))
	Lab.log("CHECK", "ok ", "tries", #tries)
	Lab.log("PLAYED", if bad == 0 then "checks all ok" else "checks bad " .. bad)
	Lab.shot("end")
	task.wait(1)
	print("LAB_CMD end")
end
