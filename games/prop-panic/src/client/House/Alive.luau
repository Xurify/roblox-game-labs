--!strict
-- Alive: one frame loop for every small motion in the house (swaying, ticking, circling).
-- Each mover has a home position and is skipped while the camera is far away.
local RunService = game:GetService("RunService")

local Alive = {}

type Mover = { fn: (t: number, dt: number) -> (), home: Vector3, reach: number, gate: ((Vector3) -> boolean)? }
local movers: { [Mover]: boolean } = {}

function Alive.add(
	home: Vector3,
	reach: number,
	fn: (t: number, dt: number) -> (),
	gate: ((Vector3) -> boolean)?
): () -> ()
	local mover: Mover = { fn = fn, home = home, reach = reach, gate = gate }
	movers[mover] = true
	return function()
		movers[mover] = nil
	end
end

RunService:BindToRenderStep("PropPanicAlive", Enum.RenderPriority.Camera.Value - 10, function(dt)
	local camera = workspace.CurrentCamera
	if not camera then
		return
	end
	local eye = camera.CFrame.Position
	local t = os.clock()
	for mover in movers do
		if (mover.home - eye).Magnitude < mover.reach and (not mover.gate or mover.gate(eye)) then
			mover.fn(t, dt)
		end
	end
end)

return Alive
