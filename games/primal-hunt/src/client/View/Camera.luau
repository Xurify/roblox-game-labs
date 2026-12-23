--!strict
-- Over the shoulder, a step behind, always pointed at the trouble. Cinematics borrow it and hand it back.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Client = script.Parent.Parent
local Cast = require(Client.Actors.Cast)
local State = require(Client.State)
local Motion = require(Client.Kit.Motion)

local v3 = Vector3.new
local exp, rad = math.exp, math.rad

local View = {}

View.yaw = 0
View.pitch = -0.1
View.locked = false -- mouse captured for aiming
View.menu = false -- a screen is open: the cursor belongs to it
View.assist = nil :: Vector3? -- soft pull toward a target
View.stick = Vector2.zero
View.keys = Vector2.zero
View.look = Vector3.zAxis
View.ready = false

type Shot = { t: number, time: number, path: (number) -> CFrame, fov: number?, out: number, done: (() -> ())? }
local shot: Shot? = nil
local blend = 1 -- 1 = fully in play
local blendTime = 0.7
local held = CFrame.identity
View.subject = nil :: Vector3? -- what the film is about; trunks in front of it turn to smoke
local pivot = Vector3.zero
local dist = 12
local height = 5
local side = 2.4

local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Exclude
params.RespectCanCollide = true

-- Play a path of camera frames, then glide back to the player.
function View.film(time: number, path: (number) -> CFrame, fov: number?, out: number?, done: (() -> ())?)
	shot = { t = 0, time = time, path = path, fov = fov, out = out or 0.8, done = done }
	if fov then
		Motion.setFov(fov, 0.01)
	end
end

function View.filming(): boolean
	return shot ~= nil
end

function View.cut()
	local s = shot
	if s then
		s.t = s.time
	end
end

function View.face(yaw: number, pitch: number?)
	View.yaw = yaw
	View.pitch = pitch or -0.1
end

function View.snap()
	pivot = Cast.feet + v3(0, height, 0)
end

-- Look at something in the lodge and stay there until told otherwise.
local rest: CFrame? = nil
function View.hold(at: CFrame?)
	if at == nil and rest ~= nil then
		blend = 0
		blendTime = 0.65
	end
	rest = at
end

local function frame(): (number, number, number, number)
	-- distance, pivot height, shoulder, field of view
	if State.place == "yard" then
		return 11, 5.4, 1.6, 66
	end
	if State.side == "monster" then
		local m = State.mine()
		local stage = (m and m.stage) or 1
		return ({ 17, 26, 42 })[stage], ({ 6.5, 10.5, 18 })[stage], 0, 72
	end
	return 10.5, 5.6, 2.7, 72
end

-- Trunks, stumps and boulders turn to smoke when they are in the way (Cast.unveil), so they may shorten the
-- arm only a little. Land, logs and walls still stop the lens, which then climbs instead of closing in.
local SMOKE = { Tree = true, Stump = true, Rock = true }
local seeThrough: { Instance } = {}
local function smoke(): { Instance }
	if #seeThrough == 0 then
		local world = workspace:FindFirstChild("PrimalHuntWorld")
		local props = world and world:FindFirstChild("Colliders")
		for _, part in if props then props:GetChildren() else {} do
			if SMOKE[part.Name] then
				table.insert(seeThrough, part)
			end
		end
	end
	return seeThrough
end

-- A beast close by needs more room in the picture: how much further back, and how much wider.
local crowd = 0
local crowded = false
local function crowding(dt: number): number
	local want = 0
	if State.side ~= "monster" and State.place ~= "yard" then
		local near = 999
		local size = 1
		for _, t in Cast.monsters do
			local gap = (t.pos - Cast.feet).Magnitude - 4 * (t.info.stage or 1)
			if gap < near then
				near = gap
				size = t.info.stage or 1
			end
		end
		crowded = near < (if crowded then 34 else 26)
		if crowded then
			want = 2 + 1.6 * size
		end
	else
		crowded = false
	end
	crowd += (want - crowd) * (1 - exp(-dt * 2.2))
	return crowd
end

local filterDirty = true
local function markFilterDirty()
	filterDirty = true
end
local function watchPlayer(p: Player)
	p.CharacterAdded:Connect(markFilterDirty)
	p.CharacterRemoving:Connect(markFilterDirty)
	if p.Character then
		filterDirty = true
	end
end
for _, p in Players:GetPlayers() do
	watchPlayer(p)
end
Players.PlayerAdded:Connect(watchPlayer)
Players.PlayerRemoving:Connect(markFilterDirty)

local climb = 0
local reach = 12 -- snaps in when something is behind us, eases back out
function View.goal(): CFrame
	local rot = CFrame.Angles(0, View.yaw, 0) * CFrame.Angles(View.pitch, 0, 0)
	local want = rot:VectorToWorldSpace(v3(side, 0, 0))
	local at = pivot
	local hit = workspace:Spherecast(at, 0.7, want, params)
	at += if hit then want.Unit * math.max(0, hit.Distance - 0.1) else want
	local back = rot:VectorToWorldSpace(v3(0, 0, dist))
	hit = workspace:Spherecast(at, 0.7, back, params)
	local d = if hit then math.max(2.2, hit.Distance) else dist
	-- Stop just before a trunk when that costs little; otherwise go through it and let it fade.
	local step = back.Unit
	local least = dist * 0.8
	local far = least
	while far < d do
		if Cast.solid(at + step * far, 0.9) then
			d = math.max(least, far - 0.7)
			break
		end
		far += 0.7
	end
	local short = if State.place == "yard" then 0 else math.max(0, 7 - d)
	climb += (short * 0.7 - climb) * 0.15
	if climb > 0.05 then
		-- Something hard is right behind: look over the shoulder from above it.
		local up = v3(0, climb, 0)
		local roof = workspace:Spherecast(at, 0.7, up, params)
		at += if roof then up.Unit * math.max(0, roof.Distance - 0.1) else up
	end
	reach = if d < reach then d else reach + (d - reach) * 0.12
	return CFrame.new(at + step * reach) * rot
end

local lastFov = 0
local shownDist = 12
function View.step(dt: number)
	local cam = workspace.CurrentCamera :: Camera
	if cam.CameraType ~= Enum.CameraType.Scriptable then
		cam.CameraType = Enum.CameraType.Scriptable
	end
	if filterDirty or #seeThrough == 0 then
		local trunks = smoke()
		if filterDirty or #trunks > 0 then
			local list: { Instance } = {}
			for _, p in Players:GetPlayers() do
				if p.Character then
					table.insert(list, p.Character)
				end
			end
			table.insert(list, Cast.folder)
			table.move(trunks, 1, #trunks, #list + 1, list)
			params.FilterDescendantsInstances = list
			filterDirty = false
		end
	end

	local wantLock = View.locked and not View.menu and shot == nil and UserInputService.MouseEnabled
	local drag = not wantLock
		and not View.menu
		and UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton2)
	local wantBehavior = if wantLock
		then Enum.MouseBehavior.LockCenter
		elseif drag then Enum.MouseBehavior.LockCurrentPosition
		else Enum.MouseBehavior.Default
	if UserInputService.MouseBehavior ~= wantBehavior then
		UserInputService.MouseBehavior = wantBehavior
	end
	local wantIcon = not wantLock
	if UserInputService.MouseIconEnabled ~= wantIcon then
		UserInputService.MouseIconEnabled = wantIcon
	end
	if wantLock or drag then
		local d = UserInputService:GetMouseDelta()
		View.yaw -= d.X * 0.0042
		View.pitch -= d.Y * 0.0036
	end
	View.yaw -= (View.stick.X * 2.9 + View.keys.X * 2.1) * dt
	View.pitch += (View.stick.Y * 1.8 + View.keys.Y * 1.3) * dt
	local assist = View.assist
	if assist and shot == nil then
		local to = assist - cam.CFrame.Position
		local wantYaw = math.atan2(-to.X, -to.Z)
		local wantPitch = math.atan2(to.Y, math.sqrt(to.X * to.X + to.Z * to.Z))
		local off = (wantYaw - View.yaw + math.pi) % (2 * math.pi) - math.pi
		local k = 1 - exp(-dt * 2.6)
		View.yaw += off * k
		View.pitch += (wantPitch - View.pitch) * k * 0.8
	end
	View.pitch =
		math.clamp(View.pitch, rad(if State.side ~= "monster" and State.place ~= "yard" then -36 else -62), rad(48))

	local d, h, s, fov = frame()
	local ease = 1 - exp(-dt * 4)
	local room = crowding(dt)
	if crowded and State.side ~= "monster" then
		fov += 5
	end
	d += room
	h += room * 0.3
	shownDist += (d - shownDist) * ease
	height += (h - height) * ease
	side += (s - side) * ease
	-- Looking up brings the camera in low, looking down lifts it away.
	dist = shownDist * (1 - math.max(0, View.pitch) * 0.45)
	local goal = Cast.feet + v3(0, height + Cast.air, 0)
	if (goal - pivot).Magnitude > 60 then
		pivot = goal
	end
	local flat = 1 - exp(-dt * 16)
	local lift = 1 - exp(-dt * 9)
	pivot = v3(
		pivot.X + (goal.X - pivot.X) * flat,
		pivot.Y + (goal.Y - pivot.Y) * lift,
		pivot.Z + (goal.Z - pivot.Z) * flat
	)

	local play = View.goal()
	local film = shot
	if film then
		film.t += dt
		local k = math.clamp(film.t / film.time, 0, 1)
		held = film.path(k)
		cam.CFrame = held
		lastFov = film.fov or lastFov
		if film.t >= film.time then
			shot = nil
			blend = 0
			blendTime = film.out
			if film.done then
				task.spawn(film.done)
			end
		end
	elseif rest then
		local k = 1 - exp(-dt * 5)
		held = cam.CFrame:Lerp(rest, k)
		cam.CFrame = held
		if lastFov ~= 58 then
			lastFov = 58
			Motion.setFov(58, 0.6)
		end
	else
		if blend < 1 then
			blend = math.min(1, blend + dt / math.max(blendTime, 0.01))
			local k = blend * blend * (3 - 2 * blend)
			cam.CFrame = held:Lerp(play, k)
		else
			cam.CFrame = play
		end
		if lastFov ~= fov then
			lastFov = fov
			Motion.setFov(fov, 0.6)
		end
	end
	View.look = cam.CFrame.LookVector
	Cast.veil(cam.CFrame.Position)
	local eye = cam.CFrame.Position
	Cast.unveil(
		eye,
		if film then View.subject or eye + View.look * 18 elseif rest then eye else pivot,
		dt,
		film ~= nil and View.subject ~= nil
	)
end

function View.start()
	RunService:BindToRenderStep("PrimalView", Enum.RenderPriority.Camera.Value, function(dt: number)
		if not View.ready then
			return
		end
		Cast.view.yaw = View.yaw
		Cast.step(dt)
		View.step(dt)
	end)
end

return View
