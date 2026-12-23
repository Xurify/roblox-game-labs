--!strict
-- Cine: camera moves for the few moments worth taking control for, with a soft hand-back to the player.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Layout = require(game:GetService("ReplicatedStorage").Shared.Layout)

local Cine = {}
export type Shot = (t: number) -> (CFrame, number)

local shot: Shot? = nil
local began = 0
local length = 0
local finish: (() -> ())? = nil
local back = 0 -- seconds left of the hand-back
local BACK = 0.9
local fromCF = CFrame.new()
local fromFov = 70
Cine.active = false

-- Where the ordinary camera would sit: behind and a little above the player.
local function rest(): CFrame?
	local char = Players.LocalPlayer.Character
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return nil
	end
	local look = (root.CFrame.LookVector * Vector3.new(1, 0, 1)).Unit
	local focus = root.Position + Vector3.new(0, 2, 0)
	local dir = (look - Vector3.new(0, 0.24, 0)).Unit
	return CFrame.lookAt(focus - dir * 11.5, focus)
end

-- The carriage walls are dressed by the client, so the ordinary camera would float straight through them.
-- Keep it in the room the player is in: this carriage, the gangway between two, or the platform side.
local lo, hi = Vector3.new(-300, 0, -300), Vector3.new(300, 90, 300)
local settled = false
local stillFor = 0
local anchor = Vector3.zero -- where they last stood
local round: number? = nil -- the heading the view is coming right round to
local F = Layout.FloorY
local function room(at: Vector3): (Vector3, Vector3)
	if at.Z > Layout.HalfWidth + 0.8 then
		return Vector3.new(-300, F + 0.8, Layout.HalfWidth + 1.4), Vector3.new(300, 90, 300)
	end
	if at.X < Layout.CabFrontX - 1 or at.X > Layout.carX(5) + 24 then
		return Vector3.new(-300, 0, -300), Vector3.new(300, 90, 300)
	end
	local car = math.clamp(math.floor(at.X / Layout.CarPitch + 3.5), 1, 5)
	local mid = Layout.carX(car)
	local half = Layout.CarLength / 2 - 0.7
	local off = at.X - mid
	local x0, x1 = mid - half, mid + half
	if car == 1 then
		x0 += 4.5 -- the firebox and its glow
	end
	-- between two carriages the view may pass through the doorway, but only by keeping inside its frame
	local side = Layout.HalfWidth - 0.8
	local lane = Layout.EndDoorWidth / 2 - 0.5
	local through = math.abs(at.Z) < lane and math.abs(off) > half - 1.5
	if through then
		side = lane
	end
	if through and off < 0 and car > 1 then
		x0 = mid - Layout.CarPitch + 2
	elseif through and off > 0 then
		x1 = mid + Layout.CarPitch - 2
	end
	return Vector3.new(x0, F + 0.8, -side), Vector3.new(x1, F + 7.3, side)
end
local function keep(cf: CFrame, focus: Vector3, dt: number): CFrame
	local a, b = room(focus)
	local k = if settled then 1 - math.exp(-dt * 9) else 1
	settled = true
	-- leaning on a wall jitters, so still means not leaving a small circle
	if (focus - anchor).Magnitude > 1.2 then
		anchor = focus
		stillFor = 0
	else
		stillFor += dt
	end
	lo, hi = lo:Lerp(a, k), hi:Lerp(b, k)
	local d = cf.Position - focus
	local reach = 1
	if math.abs(d.X) > 0.001 then
		local edgeX = if d.X > 0 then hi.X else lo.X
		reach = math.min(reach, math.max(0.12, (edgeX - focus.X) / d.X))
	end
	if math.abs(d.Y) > 0.001 then
		local edgeY = if d.Y > 0 then hi.Y else lo.Y
		reach = math.min(reach, math.max(0.12, (edgeY - focus.Y) / d.Y))
	end
	if math.abs(d.Z) > 0.001 then
		local edgeZ = if d.Z > 0 then hi.Z else lo.Z
		reach = math.min(reach, math.max(0.12, (edgeZ - focus.Z) / d.Z))
	end
	-- indoors the view also keeps an arm's length off the side walls, so a clock or a door never fills it
	local lane = if focus.Z < Layout.HalfWidth + 0.8 then Layout.HalfWidth - 2.7 else 1e4
	local at = focus + d * math.min(reach, 1)
	local eye =
		Vector3.new(at.X, at.Y, if focus.Z < Layout.HalfWidth + 0.8 then math.clamp(at.Z, -lane, lane) else at.Z)
	local out = cf.Rotation + eye
	if
		focus.Z >= Layout.HalfWidth + 0.8
		or UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton2)
		or reach >= 0.55 and not round
	then
		round = nil
		return out
	end
	-- backed against a wall there is nothing to see: ease round to look along the carriage, unless they are looking
	local look = cf.LookVector
	local yaw = math.atan2(-look.X, -look.Z)
	local want = if look.X >= 0 then -math.pi / 2 else math.pi / 2
	-- pinned against an end wall and going nowhere: come right round to the side with room, and finish the turn even
	-- if they step off half way
	local space = if want < 0 then focus.X - lo.X else hi.X - focus.X
	local other = if want < 0 then hi.X - focus.X else focus.X - lo.X
	if not round and space < 4.5 and other > space + 3 and stillFor > 0.35 then
		round = -want
	end
	local turn = ((round or want) - yaw + math.pi) % (2 * math.pi) - math.pi
	local speed = if round then 3.4 else 1.6
	if round and math.abs(turn) < 0.4 then
		round = nil
	end
	local step = math.clamp(turn, -speed * dt, speed * dt)
	return CFrame.new(focus) * CFrame.Angles(0, step, 0) * CFrame.new(-focus) * out
end
local function focusOf(): Vector3?
	local char = Players.LocalPlayer.Character
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	return if root then root.Position + Vector3.new(0, 1.9, 0) else nil
end

-- Swings the ordinary camera round behind the player, for when they have just been set down somewhere new.
function Cine.behind()
	local cam = Workspace.CurrentCamera
	local goal = rest()
	if cam and goal and not Cine.active then
		cam.CFrame = goal
		settled = false
	end
end

function Cine.play(fn: Shot, seconds: number, done: (() -> ())?)
	shot = fn
	began = os.clock()
	length = seconds
	finish = done
	back = 0
	Cine.active = true
end
function Cine.stop()
	if shot then
		shot = nil
		back = BACK
		local d = finish
		finish = nil
		if d then
			task.spawn(d)
		end
	end
end

RunService:BindToRenderStep("Cine", Enum.RenderPriority.Camera.Value + 2, function(dt)
	local cam = Workspace.CurrentCamera
	if not cam then
		return
	end
	local focus = focusOf()
	if not Cine.active then
		if focus and cam.CameraType == Enum.CameraType.Custom then
			cam.CFrame = keep(cam.CFrame, focus, dt)
		end
		return
	end
	local fn = shot
	if fn then
		cam.CameraType = Enum.CameraType.Scriptable
		local t = os.clock() - began
		local cf, fov = fn(t)
		cam.CFrame = cf
		cam.FieldOfView = fov
		fromCF, fromFov = cf, fov
		if t >= length then
			Cine.stop()
		end
		return
	end
	back -= dt
	local goal = rest() or fromCF
	if focus then
		goal = keep(goal, focus, dt)
	end
	local k = math.clamp(1 - back / BACK, 0, 1)
	k = k * k * (3 - 2 * k)
	cam.CFrame = fromCF:Lerp(goal, k)
	cam.FieldOfView = fromFov + (70 - fromFov) * k
	if back <= 0 then
		Cine.active = false
		cam.CFrame = goal
		cam.FieldOfView = 70
		cam.CameraType = Enum.CameraType.Custom
	end
end)

return Cine
