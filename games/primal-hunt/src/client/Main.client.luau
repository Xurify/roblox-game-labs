--!strict
local RunService = game:GetService("RunService")
local Scene = require(script.Parent.World.Scene)
local Screen = require(script.Parent.Kit.Screen)
local Beast = require(script.Parent.Actors.Beast)

Screen.hideCore()
Scene.hideAvatars()
Scene.start()
local t0 = os.clock()
local herd: { any } = {}
for i, s in
	{
		{ "Thornmaw", 1 },
		{ "Thornmaw", 2 },
		{ "Thornmaw", 3 },
		{ "Gloomwing", 1 },
		{ "Gloomwing", 2 },
		{ "Gloomwing", 3 },
	}
do
	local b = Beast.new(s[1] :: string, s[2] :: number, workspace, Scene.ground)
	herd[i] = { b = b, x = ({ -20, 2, 34, -20, 2, 34 })[i], z = if i < 4 then 60 else 200 }
	print("beast", s[1], s[2], os.clock() - t0)
end
local t = 0
RunService.PreSimulation:Connect(function(dt)
	t += dt
	local parts, cfs = {}, {}
	for _, h in herd do
		local z = h.z
		local x = h.x
		h.b:step(dt, { pos = Vector3.new(x, Scene.ground(x, z), z), yaw = 0.45, speed = 0 }, parts, cfs)
	end
	workspace:BulkMoveTo(parts, cfs, Enum.BulkMoveMode.FireCFrameChanged)
end)
print("[Primal Hunt] client ready")
