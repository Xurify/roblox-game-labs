--!strict
-- Keeps the play camera on the player's side of walls and columns. The real colliders are invisible on
-- the client, and Roblox's own camera only stops at things it can see.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local GuiService = game:GetService("GuiService")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Motion = require(script.Parent.Kit.Motion)

local Lens = {}
local OPEN = 24 -- studs of clear floor ahead that count as a way out
local HANDS_OFF = 1.2 -- seconds after the player last turned the camera
local PAD = 0.5
local pulled: number? = nil
local hunter: Model? = nil
local hunted = false
local handled, thought = 0, 0
local swing: number? = nil
local NEAR = 9.5 -- studs: a wall closer than this eats the picture
local SIDE = 3.6
local felt = 0
local owed, tipping = 0, 0 -- how far the view has been tipped up to clear a staircase, and which way it is going
local aside, asideTo = 0, 0 -- studs to the right of where Roblox puts the camera
local close, closeTo = 1, 1 -- share of its distance to you
local fading: { [BasePart]: number } = {} -- posts on their way to this transparency
local columns: { BasePart } = {}
local arches: { BasePart } = {}
local lastFeelEye: Vector3? = nil
local lastFeelLook: Vector3? = nil
local lastFeelFocus: Vector3? = nil

UserInputService.InputChanged:Connect(function(input)
	local kind = input.UserInputType
	if
		(kind == Enum.UserInputType.MouseMovement and UserInputService.MouseBehavior ~= Enum.MouseBehavior.Default)
		or kind == Enum.UserInputType.Touch
		or (input.KeyCode == Enum.KeyCode.Thumbstick2 and input.Position.Magnitude > 0.2)
	then
		handled = os.clock()
	end
end)

-- Somebody is after you (or nobody any more): the lens widens, and looks for the way out.
function Lens.hunt(guard: Model?)
	hunter = guard
	if (guard ~= nil) ~= hunted then
		hunted = guard ~= nil
		swing = nil
		Motion.setFov(if hunted then 78 else 70, if hunted then 0.35 else 0.9)
	end
end

local function turn(from: number, to: number): number
	return (to - from + math.pi) % (2 * math.pi) - math.pi
end

-- In a chase, a view that ends at a wall turns to the longest open floor, away from the guard.
-- The player's own hand on the camera always wins.
local function wayOut(cam: Camera, root: BasePart, params: RaycastParams, dt: number)
	local now = os.clock()
	if not hunter or now - handled < HANDS_OFF or GuiService.ReducedMotionEnabled then
		swing = nil
		return
	end
	local pitch, yaw = cam.CFrame:ToEulerAnglesYXZ()
	if now - thought > 0.3 then
		thought = now
		local eye = root.Position + Vector3.new(0, 1.9, 0)
		local function clearance(a: number): number
			local hit = workspace:Raycast(eye, Vector3.new(-math.sin(a), 0, -math.cos(a)) * 60, params)
			return if hit then hit.Distance else 60
		end
		local ahead = clearance(yaw)
		if ahead >= OPEN then
			swing = nil
		elseif not swing or clearance(swing) < OPEN then
			local chaser = hunter:FindFirstChild("HumanoidRootPart")
			local away = if chaser and chaser:IsA("BasePart") then chaser.Position - eye else Vector3.zero
			local best, score = nil :: number?, ahead + 10
			for i = 1, 15 do
				local a = yaw + i * math.pi / 8
				local value = clearance(a) - math.abs(turn(yaw, a)) * 5
				if away.Magnitude > 1 and math.abs(turn(a, math.atan2(-away.X, -away.Z))) < 0.7 then
					value -= 30
				end
				if value > score then
					best, score = a, value
				end
			end
			swing = best
		end
	end
	if swing then
		local left = turn(yaw, swing)
		local step = math.clamp(left * (1 - math.exp(-dt * 4)), -2.4 * dt, 2.4 * dt)
		local level = pitch + (math.clamp(pitch, -0.3, 0.1) - pitch) * (1 - math.exp(-dt * 3))
		local focus = root.Position + Vector3.new(0, 1.9, 0)
		local far = (cam.CFrame.Position - focus).Magnitude
		local rotation = CFrame.fromEulerAnglesYXZ(level, yaw + step, 0)
		cam.CFrame = CFrame.new(focus - rotation.LookVector * far) * rotation
		if math.abs(left) < 0.06 then
			swing = nil
		end
	end
end

-- Five times a second the lens feels around itself. Steps that rise behind you would fill the picture: the
-- view tips over them, and gives the tilt back afterwards. A wall or a door frame at its elbow would take a
-- third of the picture: the lens steps aside, up to SIDE studs, or comes through the door behind you.
-- Turning the camera by hand keeps whatever tilt the player chose.
local function feel(look: CFrame, focus: Vector3, out: Vector3, eye: Vector3, params: RaycastParams)
	local lookVec = look.LookVector
	if
		lastFeelEye
		and lastFeelLook
		and lastFeelFocus
		and (eye - lastFeelEye).Magnitude < 0.15
		and (focus - lastFeelFocus).Magnitude < 0.15
		and (lookVec - lastFeelLook).Magnitude < 0.01
		and tipping == 0
	then
		return
	end
	lastFeelEye, lastFeelLook, lastFeelFocus = eye, lookVec, focus
	local function steps(v: Vector3): boolean
		local hit = workspace:Spherecast(focus, 1.3, v, params)
		return hit ~= nil
			and hit.Distance < v.Magnitude * 0.95
			and (hit.Normal.Y > 0.5 or hit.Instance.Name == "StairRamp")
	end
	if os.clock() - handled < HANDS_OFF then
		owed, tipping = 0, 0
	elseif steps(out) then
		tipping = if owed < 0.6 and look.LookVector.Y > -0.85 then 1 else 0
	elseif owed > 0 and not steps(CFrame.fromAxisAngle(look.RightVector, 0.12):VectorToWorldSpace(out)) then
		tipping = -1
	else
		tipping = 0
	end

	local right = look.RightVector
	local ahead = Vector3.new(0, 1, 0):Cross(right)
	local wide = math.tan(math.rad(workspace.CurrentCamera.FieldOfView / 2)) * 1.78
	local function lost(from: Vector3): number
		local sum = 0
		for i = -4, 4 do
			local x = i * 0.22
			local hit = workspace:Raycast(from, (ahead + right * (x * wide)).Unit * NEAR, params)
			if hit then
				sum += (2 - math.abs(x)) * (if hit.Distance < 7 then 1 else 0.5)
			end
		end
		return sum
	end
	local bestSide, bestNear, score = 0, 1, lost(eye)
	if score > 0 then
		local out1 = eye - focus
		for _, near in { 1, 0.68 } do
			local base = focus + out1 * near
			local reach = math.min(SIDE, out1.Magnitude * near * 0.3)
			for i = -2, 2 do
				local s = i / 2 * reach
				local to = base + right * s
				if
					(i ~= 0 or near < 1)
					and (i == 0 or not workspace:Raycast(base, right * (s + math.sign(s) * 0.7), params))
					and not workspace:Spherecast(focus, 0.7, to - focus, params)
				then
					-- Stay where you already are unless the other place is clearly better.
					local stay = math.abs(s - asideTo) < 0.3 and near == closeTo
					local value = lost(to) + math.abs(i) * 0.25 + (1 - near) * 3 - (if stay then 0.8 else 0)
					if value < score then
						bestSide, bestNear, score = s, near, value
					end
				end
			end
			if near == 1 and score < 0.5 then
				break
			end
		end
	end
	asideTo, closeTo = bestSide, bestNear
end

-- Columns and stair posts have no body the lens could bump into. One right beside the lens, or between the
-- lens and you, turns to tracing paper.
local function posts(eye: Vector3, me: Vector3)
	local line = (me - eye) * Vector3.new(1, 0, 1)
	local long = math.max(line.Magnitude, 0.1)
	local invLongSq = 1 / (long * long)
	for _, c in columns do
		if c.Parent then
			local cPos = c.Position
			local to = (cPos - eye) * Vector3.new(1, 0, 1)
			local r, tall = c.Size.X * 0.4, c.Size.Y / 2
			local want = 0
			if math.abs(eye.Y - cPos.Y) < tall + 2 then
				local reach = 2 + 4 * r
				want = math.clamp((reach - to.Magnitude) / 3, 0, 1)
			end
			local t = to:Dot(line) * invLongSq
			if t > 0 and t < 0.94 and (to - line * t).Magnitude < r + 0.9 then
				local y = eye.Y + (me.Y - eye.Y) * t - cPos.Y
				if y < tall + 1 and y > -tall - 3 then
					want = 1
				end
			end
			if want > 0 or c.LocalTransparencyModifier > 0 then
				fading[c] = want * 0.85
			end
		end
	end
	-- A door frame the lens is passing through would fill the picture.
	for _, a in arches do
		if a.Parent then
			local at = a.CFrame:PointToObjectSpace(eye)
			local off =
				math.max(math.abs(at.X) - a.Size.X / 2, math.abs(at.Y) - a.Size.Y / 2, math.abs(at.Z) - a.Size.Z / 2)
			local want = math.clamp((5 - off) / 2.5, 0, 1)
			if want > 0 or a.LocalTransparencyModifier > 0 then
				fading[a] = want * 0.9
			end
		end
	end
end

local function fade(dt: number)
	if next(fading) == nil then
		return
	end
	for c, want in fading do
		local now = c.LocalTransparencyModifier
		now += (want - now) * (1 - math.exp(-dt * 9))
		if math.abs(want - now) < 0.01 then
			now = want
			fading[c] = nil
		end
		c.LocalTransparencyModifier = now
	end
end

function Lens.install(world: Instance)
	local function rebuildColumns()
		table.clear(columns)
		table.clear(arches)
		for _, a in CollectionService:GetTagged("Arch") do
			if a:IsA("BasePart") then
				table.insert(arches, a)
			end
		end
		for _, c in CollectionService:GetTagged("Column") do
			if c:IsA("BasePart") then
				table.insert(columns, c)
			end
		end
	end
	rebuildColumns()
	CollectionService:GetInstanceAddedSignal("Column"):Connect(rebuildColumns)
	CollectionService:GetInstanceRemovedSignal("Column"):Connect(rebuildColumns)
	CollectionService:GetInstanceAddedSignal("Arch"):Connect(rebuildColumns)
	CollectionService:GetInstanceRemovedSignal("Arch"):Connect(rebuildColumns)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { world }
	params.RespectCanCollide = true
	RunService:BindToRenderStep("PlayLens", Enum.RenderPriority.Camera.Value + 1, function(dt)
		local cam = workspace.CurrentCamera
		local character = Players.LocalPlayer.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if not (cam and root and root:IsA("BasePart")) or cam.CameraType ~= Enum.CameraType.Custom then
			pulled = nil
			aside, asideTo, owed, tipping, close, closeTo = 0, 0, 0, 0, 1, 1
			return
		end
		wayOut(cam, root, params, dt)
		local focus = root.Position + Vector3.new(0, 1.9, 0)
		local out = cam.CFrame.Position - focus
		local far = out.Magnitude
		if far < 1.5 then
			return
		end
		local hit = workspace:Spherecast(focus, PAD, out, params)
		if tipping ~= 0 then
			local tip = if tipping > 0 then math.min(dt * 1.8, 0.6 - owed) else -math.min(dt * 0.7, owed)
			owed += tip
			local over = CFrame.fromAxisAngle(cam.CFrame.RightVector, -tip)
			out = over:VectorToWorldSpace(out)
			cam.CFrame = over * cam.CFrame.Rotation + (focus + out)
		end
		local want = if hit then math.max(1.5, hit.Distance) else far
		local now = pulled or far
		-- In at once, out gently, so passing a column does not make the view pump.
		now = if want < now then want else now + (want - now) * (1 - math.exp(-dt * 5))
		pulled = now
		local eye = focus + out.Unit * now
		if os.clock() - felt > 0.2 then
			felt = os.clock()
			feel(cam.CFrame, focus, out, eye, params)
			posts(cam.CFrame.Position + cam.CFrame.RightVector * aside, root.Position)
		end
		local ease = 1 - math.exp(-dt * 4)
		aside += (asideTo - aside) * ease
		close += (closeTo - close) * ease
		if now < far - 0.02 or math.abs(aside) > 0.01 or close < 0.99 then
			cam.CFrame = cam.CFrame.Rotation + (focus + out.Unit * now * close + cam.CFrame.RightVector * aside)
		end
		fade(dt)
	end)
end

return Lens
