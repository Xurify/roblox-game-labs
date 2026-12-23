--!strict
-- A turntable: the captain's real ship, built from the same meshes, posing inside a frame.
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local ShipArt = require(script.Parent.Parent.ShipArt)

local V = Vector3.new

export type Pose = { yaw: number, pitch: number, zoom: number, at: Vector3 }
export type View = {
	frame: ViewportFrame,
	set: (loadout: any, hull: number, sail: number, done: (() -> ())?) -> (),
	pose: (yaw: number, pitch: number, zoom: number, at: Vector3?) -> (),
	project: (at: Vector3) -> Vector2,
	size: () -> (number, number),
	kick: () -> (),
	live: boolean,
}

local ShipView = {}

function ShipView.new(parent: Instance, onStep: (() -> ())?): View
	local view = Instance.new("ViewportFrame")
	view.Name = "Turntable"
	view.BackgroundTransparency = 1
	view.Size = UDim2.fromScale(1, 1)
	view.Ambient = Color3.fromRGB(168, 158, 178)
	view.LightColor = Color3.fromRGB(255, 236, 208)
	view.LightDirection = V(-0.5, -0.9, -0.35)
	local world = Instance.new("WorldModel")
	world.Parent = view
	local cam = Instance.new("Camera")
	cam.FieldOfView = 22
	cam.Parent = view
	view.CurrentCamera = cam
	view.Parent = parent

	local rig: any = nil
	local token = 0
	local goal: Pose = { yaw = 35, pitch = 14, zoom = 1, at = V(0, 6, 0) }
	local now: Pose = { yaw = 95, pitch = 20, zoom = 0.8, at = V(0, 6, 0) }
	local drag, dragging, lastX = 0, false, 0
	local spin = 0
	local self: View

	local function stats(): (number, number)
		return if rig then rig.length else 34, if rig then rig.beam else 12
	end

	self = {
		frame = view,
		live = false,
		set = function(loadout, hull, sail, done)
			token += 1
			local mine = token
			task.spawn(function()
				local root = Instance.new("Part")
				root.Name = "Root"
				root.Size = V(1, 1, 1)
				root.Transparency = 1
				root.Anchored = true
				root.CFrame = CFrame.identity
				local ok, made = pcall(ShipArt.sculpt, loadout, hull, sail, root, true)
				if not ok or mine ~= token or not view.Parent then
					root:Destroy()
					return
				end
				local old = rig
				root.Parent = world
				rig = made
				if old then
					old.destroy()
					old.root:Destroy()
				end
				if done then
					done()
				end
			end)
		end,
		pose = function(yaw: number, pitch: number, zoom: number, at: Vector3?)
			goal = { yaw = yaw, pitch = pitch, zoom = zoom, at = at or V(0, 6, 0) }
			drag = 0
		end,
		project = function(at)
			local s = view.AbsoluteSize
			-- Cameras inside a viewport frame cannot project for us, so do the sum by hand.
			local rel = cam.CFrame:PointToObjectSpace(at)
			local half = math.tan(math.rad(cam.FieldOfView / 2))
			local depth = math.max(0.1, -rel.Z)
			return Vector2.new(0.5 * s.X + rel.X / depth / half * s.Y / 2, 0.5 * s.Y - rel.Y / depth / half * s.Y / 2)
		end,
		size = stats,
		kick = function()
			now.zoom *= 0.93
			spin += 26
		end,
	}

	view.InputBegan:Connect(function(input)
		if
			input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch
		then
			dragging, lastX = true, input.Position.X
		end
	end)
	local moved = UserInputService.InputChanged:Connect(function(input)
		if
			dragging
			and (
				input.UserInputType == Enum.UserInputType.MouseMovement
				or input.UserInputType == Enum.UserInputType.Touch
			)
		then
			drag -= (input.Position.X - lastX) * 0.4
			lastX = input.Position.X
		end
	end)
	local ended = UserInputService.InputEnded:Connect(function(input)
		if
			input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch
		then
			dragging = false
		end
	end)

	local t = 0
	local link = RunService.PreRender:Connect(function(dt)
		if not self.live or not rig or not view.Visible then
			return
		end
		t += dt
		local k = 1 - math.exp(-dt * 5)
		spin *= math.exp(-dt * 2.4)
		now.yaw += (goal.yaw + drag + spin + math.sin(t * 0.5) * 7 - now.yaw) * k
		now.pitch += (goal.pitch - now.pitch) * k
		now.zoom += (goal.zoom - now.zoom) * k
		now.at = now.at:Lerp(goal.at, k)
		local length = stats()
		local dist = length * 3.15 / now.zoom
		cam.CFrame = CFrame.new(now.at)
			* CFrame.Angles(0, math.rad(now.yaw), 0)
			* CFrame.Angles(-math.rad(now.pitch), 0, 0)
			* CFrame.new(0, 0, dist)
		ShipArt.animate(rig, t, dt, 0.25, math.sin(t * 0.7) * 0.4)
		if onStep then
			onStep()
		end
	end)
	view.Destroying:Once(function()
		link:Disconnect()
		moved:Disconnect()
		ended:Disconnect()
	end)
	return self :: any
end

return ShipView
