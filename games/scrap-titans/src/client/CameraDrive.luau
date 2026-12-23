--!strict
-- The pilot's eyes and hands: over-the-shoulder camera, garage orbit, scripted shots,
-- aim assist that picks a limb rather than a whole mech, and every input device.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Motion = require(script.Parent.Kit.Motion)
local Cockpit = require(script.Parent.Mech.Cockpit)
local Rig = require(script.Parent.Mech.Rig)
local Scene = require(script.Parent.Scene)

local CameraDrive = {}

export type Shot = (t: number) -> (CFrame, number?)
export type Target = { model: Model, part: BasePart, point: Vector3, dist: number }

local driveRemote: UnreliableRemoteEvent? = nil
local mode = "title"
local mechId: number? = nil
local garageFocus = Vector3.new(0, 6, 150)
local menuOpen = false

local yaw, pitch = 0, -0.12
local yawGoal: number? = nil
local dist = 30
local garageYaw, garagePitch, garageDist = 0.7, -0.22, 34
local shot: Shot? = nil
local shotStart = 0
local lastFocus = CFrame.new(0, 10, 104)
local blend = 1
local blendFrom = CFrame.identity

local keys: { [Enum.KeyCode]: boolean } = {}
local mouseFire, touchFire, padFire = false, false, false
local pendingBoost = false
local touchMove, padMove, padLook = Vector2.zero, Vector2.zero, Vector2.zero
local orbitDrag = false
local orbitTouch: InputObject? = nil
local lastTouch = Vector2.zero
local settle = Vector3.zero
local keyedAt, mouseAt = 0, 0 -- when the view was last turned with keys, a stick or a thumb, and with the mouse
local size = 1 -- of the machine you drive; the view follows it with a short swell

-- Two views of the same fight: over the shoulder, or from the pilot's seat. The server remembers the choice.
local inside = false
local seat = 0 -- 0 outside, 1 in the cockpit, and the swing between them
local outUntil = 0 -- a part just went on: look at yourself for a moment
local FOV_OUT, FOV_IN = 58, 80
CameraDrive.OnView = nil :: ((inside: boolean) -> ())?

CameraDrive.Target = nil :: Target?
CameraDrive.Firing = false
CameraDrive.OnGrab = nil :: (() -> ())?
CameraDrive.OnFirstMove = nil :: (() -> ())?
CameraDrive.Sensitivity = 1

local aimParams = RaycastParams.new()
aimParams.FilterType = Enum.RaycastFilterType.Exclude
aimParams.IgnoreWater = true
local wallParams = RaycastParams.new()
wallParams.FilterType = Enum.RaycastFilterType.Include
local mechsFolder: Instance? = nil
local mapFolder: Instance? = nil
local skipFolders: { [string]: Instance? } = {}
local SKIP_NAMES = { "ClientFx", "WorldFx", "Debris", "Scenery", "MechShells" }
local aimSkip: { Instance } = {}

local function getMechsFolder(): Instance?
	if not mechsFolder or not mechsFolder.Parent then
		mechsFolder = workspace:FindFirstChild("Mechs")
	end
	return mechsFolder
end

local function getMapFolder(): Instance?
	if not mapFolder or not mapFolder.Parent then
		mapFolder = workspace:FindFirstChild("Map")
		if mapFolder then
			wallParams.FilterDescendantsInstances = { mapFolder }
		end
	end
	return mapFolder
end

local function driving(): boolean
	return mode == "hub" or mode == "match" or mode == "raid" or mode == "range" or mode == "climb"
end
CameraDrive.driving = driving

local function locked(): boolean
	return (mode == "match" or mode == "raid" or mode == "range" or mode == "climb")
		and not menuOpen
		and shot == nil
		and UserInputService.MouseEnabled
end
CameraDrive.locked = locked

function CameraDrive.canSwitch(): boolean
	return mode == "climb"
end

function CameraDrive.cockpit(): boolean
	return inside and CameraDrive.canSwitch()
end

-- The view you left the game with.
function CameraDrive.setView(seated: boolean)
	inside = seated
end

function CameraDrive.switchView()
	if CameraDrive.canSwitch() then
		inside = not inside
		outUntil = 0
		if inside then
			Cockpit.boot()
		end
		if CameraDrive.OnView then
			CameraDrive.OnView(inside)
		end
	end
end

-- The view leaves the cockpit so you see the part go on and yourself grow.
function CameraDrive.lookAtMe(time: number)
	outUntil = os.clock() + time
end

function CameraDrive.shake(amount: number)
	Motion.shake(math.clamp(amount * 0.45, 0, 0.8))
end

-- A short physical dip of the view, used for footfalls and recoil.
function CameraDrive.nudge(v: Vector3)
	settle += v
end

function CameraDrive.mode(): string
	return mode
end

function CameraDrive.setMenu(open: boolean)
	menuOpen = open
	if open then
		mouseFire = false
	end
end

-- Runs a scripted camera. Pass nil to hand the view back with a short blend.
function CameraDrive.cine(fn: Shot?)
	if fn == nil and shot ~= nil then
		local cam = workspace.CurrentCamera
		if cam then
			blendFrom = cam.CFrame
			blend = 0
		end
	end
	shot = fn
	shotStart = os.clock()
end

function CameraDrive.face(dir: Vector3)
	if dir.X * dir.X + dir.Z * dir.Z > 0.01 then
		yaw = math.atan2(-dir.X, -dir.Z)
		pitch = -0.1
	end
end

function CameraDrive.setMode(newMode: string, newMechId: number?)
	local fresh = newMechId ~= mechId or newMode ~= mode
	mode = newMode
	mechId = newMechId
	if newMode == "garage" then
		garagePitch, garageYaw, garageDist = -0.16, 0.62, 30
	end
	if fresh and driving() then
		yawGoal = 1
		if CameraDrive.cockpit() then
			seat = 1
			Cockpit.boot()
		end
	end
	mouseFire, touchFire, padFire = false, false, false
end

function CameraDrive.setGarageFocus(pos: Vector3)
	garageFocus = pos + Vector3.new(0, 6.5, 0)
end

function CameraDrive.myMech(): Model?
	if mechId == nil then
		return nil
	end
	local folder = getMechsFolder()
	local m = folder and folder:FindFirstChild("Mech" .. tostring(mechId))
	return if m and m:IsA("Model") then m else nil
end
local myMech = CameraDrive.myMech

-- Props that stand between the camera and your machine, or around the camera.
local YARD = 144
local blocking: { [Instance]: boolean } = {}
local function clearView(from: Vector3, to: Vector3, dt: number)
	table.clear(blocking)
	local start = from
	if seat < 1 and getMapFolder() then
		local way = to - from
		-- From your machine outwards, so a prop that holds the camera itself is found too.
		for _ = 1, 3 do
			local hit = workspace:Spherecast(from, 2.5, way, wallParams)
			if hit == nil then
				break
			end
			if hit.Instance:GetAttribute("Kind") then
				blocking[hit.Instance] = true
			end
			local on = (hit.Position - from):Dot(way.Unit) + 9
			if on >= way.Magnitude then
				break
			end
			from += way.Unit * on
			way = to - from
		end
	end
	Scene.seeThrough(blocking, dt)
	Scene.seeTrees(start, if seat < 1 then to else start, dt)
end

local function coreOf(m: Model): BasePart?
	local c = m.PrimaryPart or m:FindFirstChild("Core")
	return if c and c:IsA("BasePart") then c else nil
end

local function assisted(): boolean
	return UserInputService.TouchEnabled and not UserInputService.MouseEnabled
		or padMove.Magnitude > 0.05
		or padLook.Magnitude > 0.05
		or padFire
end

function CameraDrive.aimScreen(): Vector2
	local cam = workspace.CurrentCamera
	local vp = if cam then cam.ViewportSize else Vector2.new(1600, 900)
	if locked() or assisted() or not UserInputService.MouseEnabled then
		return Vector2.new(vp.X * 0.5, vp.Y * 0.46)
	end
	return UserInputService:GetMouseLocation()
end

local function isFoe(m: Model, mine: Model): boolean
	if m:GetAttribute("Empty") then
		return false -- parked in the garage
	end
	local a, b = m:GetAttribute("Team"), mine:GetAttribute("Team")
	if m:GetAttribute("Dummy") == true then
		return true
	end
	return a ~= b or a == 0
end

-- The big arm is the point of the climb: a crosshair that is nearly on it is on it.
local function prizeNear(ray: Ray, mine: Model): Target?
	local mechs = getMechsFolder()
	if mode ~= "climb" or not mechs then
		return nil
	end
	local best: Target? = nil
	local bestDot = math.cos(math.rad(if assisted() then 9 else 3.2))
	for _, m in mechs:GetChildren() do
		if m:IsA("Model") and m ~= mine and m:GetAttribute("Climb") and isFoe(m, mine) then
			for _, p in m:GetChildren() do
				if p:IsA("BasePart") and p:GetAttribute("Socket") == "armR" then
					local d = p.Position - ray.Origin
					local dot = ray.Direction.Unit:Dot(d.Unit)
					if dot > bestDot and d.Magnitude < 460 then
						bestDot = dot
						best = { model = m, part = p, point = p.Position, dist = d.Magnitude }
					end
				end
			end
		end
	end
	return best
end

-- The limb closest to the crosshair, so aim assist never steals the choice of what to shoot off.
local function limbNear(ray: Ray, mine: Model): Target?
	local mechs = getMechsFolder()
	if not mechs then
		return nil
	end
	local origin, dir = ray.Origin, ray.Direction.Unit
	local cone = math.cos(math.rad(if assisted() then 9 else 4))
	local best: Target? = nil
	local bestDot = cone
	for _, m in mechs:GetChildren() do
		if m:IsA("Model") and m ~= mine and isFoe(m, mine) then
			local core = coreOf(m)
			if core then
				local to = core.Position - origin
				if to.Magnitude < 460 and dir:Dot(to.Unit) > 0.86 then
					for _, p in m:GetChildren() do
						if p:IsA("BasePart") and p:GetAttribute("Key") then
							local d = p.Position - origin
							local dot = dir:Dot(d.Unit)
							if dot > bestDot then
								bestDot = dot
								best = { model = m, part = p, point = p.Position, dist = d.Magnitude }
							end
						end
					end
				end
			end
		end
	end
	return best
end

local function aimPoint(cam: Camera, mine: Model): Vector3
	local s = CameraDrive.aimScreen()
	local ray = cam:ViewportPointToRay(s.X, s.Y)
	table.clear(aimSkip)
	table.insert(aimSkip, mine)
	for _, name in SKIP_NAMES do
		local f = skipFolders[name]
		if not f or not f.Parent then
			f = workspace:FindFirstChild(name)
			skipFolders[name] = f
		end
		if f then
			table.insert(aimSkip, f)
		end
	end
	aimParams.FilterDescendantsInstances = aimSkip
	-- Start level with the machine: an ally or a crate between it and the camera is not what you point at,
	-- and aiming at one turned the mech to face the camera.
	local dir = ray.Direction.Unit
	local core = coreOf(mine)
	local skipped = if core then math.max(0, (core.Position - ray.Origin):Dot(dir)) else 0
	local hit = workspace:Raycast(ray.Origin + dir * skipped, dir * 500, aimParams)
	local reach = if hit then hit.Distance + skipped else math.huge
	local prize = prizeNear(ray, mine)
	if prize and reach > prize.dist - 14 * size then
		CameraDrive.Target = prize
		return prize.point
	end
	if hit and hit.Instance:GetAttribute("Key") then
		local m = hit.Instance:FindFirstAncestorOfClass("Model")
		if m and isFoe(m, mine) then
			CameraDrive.Target = { model = m, part = hit.Instance :: BasePart, point = hit.Position, dist = reach }
			return hit.Position
		end
	end
	local near = limbNear(ray, mine)
	if near and reach > near.dist - 12 then
		CameraDrive.Target = near
		return near.point
	end
	CameraDrive.Target = nil
	return if hit then hit.Position else ray.Origin + ray.Direction * 320
end

-- Touch and on-screen buttons feed these.
function CameraDrive.touchStick(v: Vector2)
	touchMove = v
end
function CameraDrive.touchFire(on: boolean)
	touchFire = on
end
function CameraDrive.dash()
	pendingBoost = true
end

-- As far down as the view goes: low enough to aim at any mech beside you, with the skyline still in the frame.
local LOWEST = -0.42
local function look(dx: number, dy: number, k: number)
	if mode == "garage" then
		garageYaw -= dx * k * 1.2
		garagePitch = math.clamp(garagePitch - dy * k, -1.2, 0.05)
	else
		yaw -= dx * k * CameraDrive.Sensitivity
		local low, high = if seat > 0.5 then -0.7 else LOWEST, if seat > 0.5 then 0.8 else 0.42
		pitch = math.clamp(pitch - dy * k * 0.85 * CameraDrive.Sensitivity, low, high)
	end
end

-- The number pad steers the camera too, for arrows typed with num lock off.
local PAD: { [Enum.KeyCode]: Enum.KeyCode } = {
	[Enum.KeyCode.KeypadFour] = Enum.KeyCode.Left,
	[Enum.KeyCode.KeypadSix] = Enum.KeyCode.Right,
	[Enum.KeyCode.KeypadEight] = Enum.KeyCode.Up,
	[Enum.KeyCode.KeypadTwo] = Enum.KeyCode.Down,
}

local function grab()
	Cockpit.pull()
	if CameraDrive.OnGrab then
		CameraDrive.OnGrab()
	end
end
CameraDrive.grab = grab

local function onBegan(input: InputObject, taken: boolean)
	local t = input.UserInputType
	if t == Enum.UserInputType.Keyboard then
		if UserInputService:GetFocusedTextBox() then
			return
		end
		keys[PAD[input.KeyCode] or input.KeyCode] = true
		if input.KeyCode == Enum.KeyCode.LeftShift or input.KeyCode == Enum.KeyCode.Space then
			pendingBoost = driving()
		elseif input.KeyCode == Enum.KeyCode.E and driving() then
			grab()
		elseif input.KeyCode == Enum.KeyCode.V then
			CameraDrive.switchView()
		end
	elseif t == Enum.UserInputType.MouseButton1 then
		if (not taken or locked()) and driving() and shot == nil and not menuOpen then
			mouseFire = true
		end
	elseif t == Enum.UserInputType.MouseButton2 then
		orbitDrag = true
	elseif t == Enum.UserInputType.Touch then
		if not taken and orbitTouch == nil then
			orbitTouch = input
			lastTouch = Vector2.new(input.Position.X, input.Position.Y)
		end
	elseif t == Enum.UserInputType.Gamepad1 then
		if input.KeyCode == Enum.KeyCode.ButtonR2 then
			padFire = true
		elseif input.KeyCode == Enum.KeyCode.ButtonL2 or input.KeyCode == Enum.KeyCode.ButtonA then
			pendingBoost = driving() and GuiService.SelectedObject == nil
		elseif input.KeyCode == Enum.KeyCode.ButtonX and driving() then
			grab()
		elseif input.KeyCode == Enum.KeyCode.ButtonR3 then
			CameraDrive.switchView()
		end
	end
end

local function onEnded(input: InputObject)
	local t = input.UserInputType
	if t == Enum.UserInputType.Keyboard then
		keys[PAD[input.KeyCode] or input.KeyCode] = nil
	elseif t == Enum.UserInputType.MouseButton1 then
		mouseFire = false
	elseif t == Enum.UserInputType.MouseButton2 then
		orbitDrag = false
	elseif input == orbitTouch then
		orbitTouch = nil
	elseif t == Enum.UserInputType.Gamepad1 and input.KeyCode == Enum.KeyCode.ButtonR2 then
		padFire = false
	end
end

local function onChanged(input: InputObject)
	local t = input.UserInputType
	if t == Enum.UserInputType.MouseMovement and (orbitDrag or locked()) then
		look(input.Delta.X, input.Delta.Y, if locked() then 0.0042 else 0.006)
		mouseAt = os.clock()
	elseif input == orbitTouch then
		local cur = Vector2.new(input.Position.X, input.Position.Y)
		look(cur.X - lastTouch.X, cur.Y - lastTouch.Y, 0.0065)
		lastTouch = cur
	elseif t == Enum.UserInputType.MouseWheel then
		if mode == "garage" then
			garageDist = math.clamp(garageDist - input.Position.Z * 3, 20, 60)
		elseif not menuOpen then
			dist = math.clamp(dist - input.Position.Z * 2.5, 17, 44)
		end
	elseif t == Enum.UserInputType.Gamepad1 then
		local v = Vector2.new(input.Position.X, input.Position.Y)
		if v.Magnitude < 0.15 then
			v = Vector2.zero
		end
		if input.KeyCode == Enum.KeyCode.Thumbstick1 then
			padMove = Vector2.new(v.X, -v.Y)
		elseif input.KeyCode == Enum.KeyCode.Thumbstick2 then
			padLook = v
		end
	end
end

local function axis(a: Enum.KeyCode, b: Enum.KeyCode): number
	return (if keys[a] then 1 else 0) - (if keys[b] then 1 else 0)
end

local moved = false
local nextSend = 0
local function sendDrive(cam: Camera, mine: Model)
	local now = os.clock()
	local firing = (mouseFire or touchFire or padFire or keys[Enum.KeyCode.F] == true) and not menuOpen
	CameraDrive.Firing = firing
	if now < nextSend or not driveRemote then
		return
	end
	nextSend = now + 0.05
	local aim = aimPoint(cam, mine)
	Rig.Drive.aim = aim
	local x = math.clamp(axis(Enum.KeyCode.D, Enum.KeyCode.A) + touchMove.X + padMove.X, -1, 1)
	local z = math.clamp(axis(Enum.KeyCode.S, Enum.KeyCode.W) + touchMove.Y + padMove.Y, -1, 1)
	if UserInputService:GetFocusedTextBox() or menuOpen then
		x, z = 0, 0
	end
	if not moved and (x ~= 0 or z ~= 0) then
		moved = true
		if CameraDrive.OnFirstMove then
			CameraDrive.OnFirstMove()
		end
	end
	local world = CFrame.fromOrientation(0, yaw, 0):VectorToWorldSpace(Vector3.new(x, 0, z))
	Rig.Drive.walk = Vector2.new(x, -z)
	local boost = pendingBoost
	pendingBoost = false
	if boost then
		Cockpit.dash()
	end
	local r = driveRemote
	if r then
		r:FireServer(world.X, world.Z, aim, firing, boost)
	end
end

local lastFov = 0
local lastYaw, lastPitch = 0, 0

-- From the seat you are closer to him than the camera behind you is, so he slides past faster. With keys, a stick
-- or a thumb the view turns slower while the crosshair is on his big arm, and follows a part of its movement.
-- A mouse needs none of this and gets none.
local onArm: BasePart? = nil
local armYaw, armPitch = 0, 0
local DRAG, FOLLOW = 0.45, 0.6
local function steady(eye: Vector3): number
	local t = CameraDrive.Target
	local part = if t and t.part.Parent and t.part:GetAttribute("Socket") == "armR" then t.part else nil
	if seat < 0.5 or mode ~= "climb" or part == nil or mouseAt >= keyedAt then
		onArm = nil
		return 1
	end
	local d = part.Position - eye
	local toYaw, toPitch = math.atan2(-d.X, -d.Z), math.atan2(d.Y, math.sqrt(d.X * d.X + d.Z * d.Z))
	if onArm == part then
		local turn = (toYaw - armYaw + math.pi) % (2 * math.pi) - math.pi
		if math.abs(turn) < 0.1 then
			yaw += turn * FOLLOW
			pitch += (toPitch - armPitch) * FOLLOW
		end
	end
	onArm, armYaw, armPitch = part, toYaw, toPitch
	return DRAG
end
local function chase(cam: Camera, mine: Model, core: BasePart, dt: number)
	local cell = mine:GetAttribute("Cell")
	local want1 = if type(cell) == "number" then cell / 2 else 1
	if yawGoal then
		size = want1
	else
		size += (want1 - size) * (1 - math.exp(-dt * 4))
	end
	if yawGoal then
		-- First frame with a new body: look the way it faces.
		yawGoal = nil
		local f = core.CFrame.LookVector
		CameraDrive.face(f)
	end
	local keyX, keyY = axis(Enum.KeyCode.Left, Enum.KeyCode.Right), axis(Enum.KeyCode.Up, Enum.KeyCode.Down)
	if keyX ~= 0 or keyY ~= 0 or padLook.Magnitude > 0 or orbitTouch then
		keyedAt = os.clock()
	end
	local drag = steady(core.Position + Vector3.new(0, 2.7 * size, 0))
	yaw += keyX * dt * 1.7 * drag
	local low, high = if seat > 0.5 then -0.7 else LOWEST, if seat > 0.5 then 0.8 else 0.42
	pitch = math.clamp(pitch + keyY * dt * 0.9 * drag, low, high)
	if padLook.Magnitude > 0 then
		look(padLook.X, -padLook.Y, dt * 2.6 * drag)
	end
	-- How fast the view turns moves the right stick.
	local fast = 1 / math.max(dt, 1 / 240) / 2.4
	Rig.Drive.turn =
		Vector2.new((lastYaw - yaw) * fast, (pitch - lastPitch) * fast * 1.6):Min(Vector2.one):Max(-Vector2.one)
	Rig.Drive.fire = CameraDrive.Firing
	lastYaw, lastPitch = yaw, pitch
	local boss = mode == "raid"
	local rot = CFrame.fromOrientation(pitch, yaw, 0)
	local pivot = core.Position + Vector3.new(0, 4.4 * size, 0)
	lastFocus = CFrame.new(pivot)
	-- A little less than in step with your size, so a bigger you also fills more of the picture.
	local pull = size ^ 0.86
	local back = dist * pull + (if boss then 5 else 0)
	local side = rot:VectorToWorldSpace(Vector3.new(7.4 * pull, 0, 0))
	-- Looking down turns the head more than it lifts the camera, so the far side of the yard stays in the frame.
	local lift = CFrame.fromOrientation(if pitch < -0.1 then -0.1 + (pitch + 0.1) * 0.2 else pitch, yaw, 0)
	local want = lift:VectorToWorldSpace(Vector3.new(0, 1.6 * pull, back)) + side
	local pos = pivot + want
	pos = Vector3.new(pos.X, math.max(pos.Y, 1.6), pos.Z)
	if mode == "climb" then
		-- The scrap heaps start 150 studs out. With your back to the wall the view goes up instead of into them.
		local mid = Scene.Center
		local held = Vector3.new(
			math.clamp(pos.X, mid.X - YARD, mid.X + YARD),
			pos.Y,
			math.clamp(pos.Z, mid.Z - YARD, mid.Z + YARD)
		)
		pos = held + Vector3.new(0, (pos - held).Magnitude * 0.5, 0)
	end
	clearView(pivot, pos, dt)
	settle = settle:Lerp(Vector3.zero, math.clamp(dt * 9, 0, 1))
	local goal = CFrame.new(pos + settle) * rot
	local goIn = CameraDrive.cockpit() and os.clock() > outUntil
	if goIn or seat > 0 then
		seat = math.clamp(seat + (if goIn then dt else -dt) / 0.28, 0, 1)
	end
	local deep = seat * seat * (3 - 2 * seat)
	local rig = Rig.get(mechId)
	if rig then
		rig.inside = seat > 0.8
		rig.near = seat > 0.35
	end
	Motion.level = seat > 0.5
	Motion.shakeScale = if seat > 0.5 then 0.3 else 1
	local fov = FOV_OUT + (FOV_IN - FOV_OUT) * deep
	if math.abs(fov - lastFov) > 0.01 then
		lastFov = fov
		Motion.setFov(fov)
	end
	if seat > 0 then
		-- Eyes in the head: they rise as you grow. A slight sway with the step, never a roll.
		local eye = core.Position + Vector3.new(0, 2.7 * size + math.sin(os.clock() * 1.9) * 0.05 * size, 0)
		if rig then
			eye += Vector3.new(0, math.clamp(rig.bob * 0.12, -0.18, 0.18) * size, 0)
		end
		local inCf = CFrame.new(eye) * rot
		if rig and rig.inside and rig.wasInside then -- a frame later, when the outside of the machine is hidden
			Rig.seated(inCf)
			Cockpit.seated(eye, yaw, pitch, rig, dt)
		else
			Cockpit.leave()
		end
		if seat >= 1 then
			blend = 1
			cam.CFrame = inCf
			return
		end
		goal = goal:Lerp(inCf, deep)
		blend = 1
		cam.CFrame = goal
		return
	end
	Cockpit.leave()
	if blend < 1 and (blendFrom.Position - goal.Position).Magnitude > 400 then
		blend = 1 -- another place altogether: a glide would fly through everything in between
	end
	if blend < 1 then
		blend = math.min(1, blend + dt / 0.7)
		local e = 1 - (1 - blend) ^ 3
		cam.CFrame = blendFrom:Lerp(goal, e)
	else
		local k = 1 - math.exp(-dt * 24)
		local p = if (cam.CFrame.Position - goal.Position).Magnitude > 60
			then goal.Position
			else cam.CFrame.Position:Lerp(goal.Position, k)
		cam.CFrame = CFrame.new(p) * rot
	end
end

-- On foot in the garage: Roblox's own camera, which every player knows, starting low so the Mecha towers.
local walker: Model? = nil
local function afoot(cam: Camera)
	local me = Players.LocalPlayer
	local char = me.Character
	local hum = if char then char:FindFirstChildOfClass("Humanoid") else nil
	local root = if hum then hum.RootPart else nil
	if not (char and hum and root) then
		return
	end
	if walker ~= char or cam.CameraType ~= Enum.CameraType.Custom then
		walker = char
		me.CameraMaxZoomDistance, me.CameraMinZoomDistance = 8, 4
		local ahead = (root.CFrame.LookVector * Vector3.new(1, 0, 1)).Unit
		local eye = root.Position - ahead * 7
		cam.CFrame = CFrame.lookAt(eye, eye + ahead * 10 + Vector3.new(0, 2.2, 0))
		cam.CameraSubject = hum
		cam.CameraType = Enum.CameraType.Custom
		Motion.setFov(62, 0)
	end
end

function CameraDrive.init(remote: UnreliableRemoteEvent)
	Rig.OnFired = Cockpit.fired
	driveRemote = remote
	UserInputService.InputBegan:Connect(onBegan)
	UserInputService.InputEnded:Connect(onEnded)
	UserInputService.InputChanged:Connect(onChanged)
	UserInputService.WindowFocusReleased:Connect(function()
		table.clear(keys)
		mouseFire = false
		orbitDrag = false
	end)
	local lastBehavior: Enum.MouseBehavior? = nil
	local lastIcon: boolean? = nil
	RunService:BindToRenderStep("MechCamera", Enum.RenderPriority.Camera.Value, function(dt: number)
		local cam = workspace.CurrentCamera
		if not cam then
			return
		end
		if mode == "bay" and shot == nil then
			afoot(cam)
			lastBehavior, lastIcon = nil, nil
			return
		end
		if cam.CameraType ~= Enum.CameraType.Scriptable then
			cam.CameraType = Enum.CameraType.Scriptable
		end
		local hold = locked()
		local behavior = if hold
			then Enum.MouseBehavior.LockCenter
			elseif orbitDrag then Enum.MouseBehavior.LockCurrentPosition
			else Enum.MouseBehavior.Default
		if behavior ~= lastBehavior then
			lastBehavior = behavior
			UserInputService.MouseBehavior = behavior
		end
		local icon = not hold
		if icon ~= lastIcon then
			lastIcon = icon
			UserInputService.MouseIconEnabled = icon
		end
		if shot then
			lastFov, seat = 0, 0
			Cockpit.leave()
			Motion.level, Motion.shakeScale = false, 1
			local cf, fov = shot(os.clock() - shotStart)
			cam.CFrame = cf
			if fov then
				Motion.setFov(fov, 0)
			end
			CameraDrive.Target = nil
			CameraDrive.Firing = false
			return
		end
		if mode == "garage" then
			garageYaw += axis(Enum.KeyCode.Left, Enum.KeyCode.Right) * dt * 1.6
			local rot = CFrame.fromOrientation(garagePitch, garageYaw, 0)
			local eye = garageFocus + rot:VectorToWorldSpace(Vector3.new(0, 0, garageDist))
			eye = Vector3.new(eye.X, math.max(eye.Y, garageFocus.Y - 5), eye.Z)
			cam.CFrame = cam.CFrame:Lerp(CFrame.lookAt(eye, garageFocus), math.clamp(dt * 12, 0, 1))
			return
		end
		local mine = myMech()
		local core = mine and coreOf(mine)
		if not mine or not core then
			Cockpit.leave()
			CameraDrive.Target = nil
			CameraDrive.Firing = false
			-- Destroyed or between bodies: drift around the last place we stood.
			local t = os.clock() * 0.22
			local eye = lastFocus.Position + Vector3.new(math.cos(t) * 30, 13, math.sin(t) * 30)
			cam.CFrame = cam.CFrame:Lerp(CFrame.lookAt(eye, lastFocus.Position), math.clamp(dt * 2.5, 0, 1))
			return
		end
		chase(cam, mine, core, dt)
		sendDrive(cam, mine)
	end)
end

return CameraDrive
