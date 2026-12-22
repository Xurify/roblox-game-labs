--!strict
local RunService = game:GetService("RunService")
local Scene = require(script.Parent.World.Scene)
local Screen = require(script.Parent.Kit.Screen)
local Beast = require(script.Parent.Actors.Beast)
local Hunter = require(script.Parent.Actors.Hunter)

Screen.hideCore()
Scene.hideAvatars()
Scene.start()
local t0 = os.clock()
local crew = {}
for i, role in { "Snarer", "Mender", "Warden", "Striker" } do
	crew[i] = Hunter.new(role, workspace, Scene.ground)
end
print("hunters", os.clock() - t0)
local beast = Beast.new("Thornmaw", 1, workspace, Scene.ground)
local t = 0
RunService.PreSimulation:Connect(function(dt)
	t += dt
	local parts, cfs = {}, {}
	for i, h in crew do
		local x, z = -9 + i * 3.6, 62
		h:step(dt, {
			pos = Vector3.new(x, Scene.ground(x, z), z),
			yaw = 0.3,
			aim = if i > 2 then Vector3.new(-20, 6, 30) else nil,
		}, parts, cfs)
	end
	for i, h in crew do
		if i == 0 then
			print(h)
		end
	end
	local a = t * 0.9
	local x, z = math.cos(a) * 16, 40 + math.sin(a) * 9
	beast:step(dt, {
		pos = Vector3.new(x, Scene.ground(x, z), z),
		yaw = math.atan2(math.sin(a) * 16, -math.cos(a) * 9),
		speed = 14,
	}, parts, cfs)
	workspace:BulkMoveTo(parts, cfs, Enum.BulkMoveMode.FireCFrameChanged)
end)
task.wait(3)
for _, q in
	{
		Vector2.new(0, 62),
		Vector2.new(5, 62),
		Vector2.new(0, 40),
		Vector2.new(20, 50),
		Vector2.new(0, 200),
		Vector2.new(30, 400),
	}
do
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Include
	rp.FilterDescendantsInstances = { workspace.Terrain }
	local hit = workspace:Raycast(Vector3.new(q.X, 60, q.Y), Vector3.new(0, -120, 0), rp)
	print("GND", q, Scene.ground(q.X, q.Y), hit and hit.Position.Y)
end
print("[Primal Hunt] client ready")
