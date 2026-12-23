--!strict
-- The rope swing: leap from the moving ship to a wreck's strongbox and ride the rope home.
-- The server owns the strongbox and the payout; this file owns the ride.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config)
local Rules = require(ReplicatedStorage.Shared.Sim.Swing)

local Art = require(script.Parent.Art)
local ChaseCam = require(script.Parent.ChaseCam)
local Fx = require(script.Parent.Fx)
local Input = require(script.Parent.Input)
local Mesh = require(script.Parent.Kit.Mesh)
local Motion = require(script.Parent.Kit.Motion)
local Screen = require(script.Parent.Kit.Screen)
local Sfx = require(script.Parent.Kit.Sfx)
local ShipCarry = require(script.Parent.ShipCarry)
local Sounds = require(script.Parent.Sounds)
local ThingArt = require(script.Parent.ThingArt)
local Look = require(script.Parent.ui.Look)
local Notes = require(script.Parent.ui.Notes)
local Prompts = require(script.Parent.ui.Prompts)

local Swing = {
	active = false,
	-- The captain has just leapt.
	onRide = function() end,
}

local V = Vector3.new
local C = Color3.fromRGB
local sin, cos, pi = math.sin, math.cos, math.pi
local R = Config.Swing
local TOTAL = Rules.total(R)

type Box = {
	part: BasePart,
	site: string,
	at: Vector3,
	body: MeshPart?,
	float: MeshPart?,
	bodyOff: Vector3,
	floatOff: Vector3,
	glow: ParticleEmitter?,
	held: boolean, -- somebody is swinging home with it
	here: boolean,
	lastShow: boolean?,
	lastHere: boolean?,
	rise: number,
	seed: number,
}

local boxes: { [string]: Box } = {}
local folder = Instance.new("Folder")
folder.Name = "CloudwrightStrongboxes"
local player = Players.LocalPlayer
local clock = 0
local FLOAT = 1.9

------------------------------------------------------------------ strongboxes on wrecks

local function offsetOf(p: Instance): Vector3
	return (p:GetAttribute("Offset") :: Vector3?) or Vector3.zero
end

local function addBox(part: BasePart)
	local site = part:GetAttribute("Site")
	if type(site) ~= "string" or boxes[site] then
		return
	end
	local box: Box = {
		part = part,
		site = site,
		at = (part:GetAttribute("StrongboxAt") :: Vector3?) or part.Position + V(0, 14, 0),
		body = nil,
		float = nil,
		bodyOff = Vector3.zero,
		floatOff = Vector3.zero,
		glow = nil,
		held = false,
		here = part:GetAttribute("Strongbox") == true,
		lastShow = nil,
		lastHere = nil,
		rise = 1,
		seed = #site * 1.7 + part.Position.X * 0.1,
	}
	part:GetAttributeChangedSignal("Strongbox"):Connect(function()
		box.here = part:GetAttribute("Strongbox") == true
	end)
	boxes[site] = box
	local bodyT, floatT = ThingArt.strongbox(), ThingArt.crateFloat()
	if not bodyT or not floatT then
		return
	end
	local b = Mesh.place(bodyT, CFrame.new(box.at), folder)
	box.bodyOff = offsetOf(bodyT)
	local f = Mesh.place(floatT, CFrame.new(box.at), folder, FLOAT)
	f.Color = C(226, 74, 58)
	f.CastShadow = false
	box.floatOff = offsetOf(floatT) * FLOAT
	local e = Instance.new("ParticleEmitter")
	e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	e.Color = ColorSequence.new(C(255, 226, 140))
	e.LightEmission = 0.8
	e.LightInfluence = 0
	e.Rate = 9
	e.Lifetime = NumberRange.new(0.8, 1.6)
	e.Speed = NumberRange.new(1, 3)
	e.SpreadAngle = Vector2.new(180, 180)
	e.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0),
		NumberSequenceKeypoint.new(0.3, 1.3),
		NumberSequenceKeypoint.new(1, 0),
	})
	e.Parent = b
	box.body, box.float, box.glow = b, f, e
end

local function stepBoxes(dt: number)
	local camera = Workspace.CurrentCamera
	local eye = if camera then camera.CFrame.Position else Vector3.zero
	local rangeSq = 700 * 700
	for _, box in boxes do
		local b, f = box.body, box.float
		if not b or not f then
			continue
		end
		local here = box.here
		box.rise = if here then math.min(1, box.rise + dt / 1.4) else 0
		local show = here or box.held
		if box.lastShow ~= show then
			box.lastShow = show
			b.Transparency = if show then 0 else 1
		end
		if box.lastHere ~= here then
			box.lastHere = here
			f.Transparency = if here then 0 else 1
			if box.glow then
				box.glow.Enabled = here
			end
		end
		if here then
			local dx, dy, dz = box.at.X - eye.X, box.at.Y - eye.Y, box.at.Z - eye.Z
			if dx * dx + dy * dy + dz * dz < rangeSq then
				local t = clock + box.seed
				local e = 1 - (1 - box.rise) ^ 3
				local at = CFrame.new(box.at + V(0, sin(t * 0.9) * 0.8 - (1 - e) * 26, 0))
					* CFrame.Angles(sin(t * 0.8) * 0.08, t * 0.25, cos(t * 0.6) * 0.08)
				b.CFrame = at * CFrame.new(box.bodyOff)
				f.CFrame = at * CFrame.new(0, -4.5, 0) * CFrame.new(box.floatOff)
			end
		end
	end
end

-- The strongbox you could swing to from where the ship is now.
local function reachable(): Box?
	local cf, stats = ShipCarry.read()
	if not cf or not stats or not ShipCarry.isPiloting() then
		return nil
	end
	local best, bestDSq = nil :: Box?, R.Reach * R.Reach
	local pos = cf.Position
	for _, box in boxes do
		if box.here and not box.held then
			local dx, dy, dz = box.at.X - pos.X, box.at.Y - pos.Y, box.at.Z - pos.Z
			local dSq = dx * dx + dy * dy + dz * dz
			if dSq < bestDSq then
				best, bestDSq = box, dSq
			end
		end
	end
	return best
end

------------------------------------------------------------------ the captain in the air

local function limb(character: Model, partName: string, joint: string): Motor6D?
	local part = character:FindFirstChild(partName)
	local m = if part then part:FindFirstChild(joint) else nil
	return if m and m:IsA("Motor6D") then m else nil
end

local function pose(character: Model, k: number, carrying: boolean)
	local kick = sin(k * pi)
	local function set(part: string, joint: string, cf: CFrame)
		local m = limb(character, part, joint)
		if m then
			m.Transform = cf
		end
	end
	set("RightUpperArm", "RightShoulder", CFrame.Angles(pi * 0.96, 0, 0.12))
	set("RightLowerArm", "RightElbow", CFrame.Angles(0.15, 0, 0))
	set(
		"LeftUpperArm",
		"LeftShoulder",
		if carrying then CFrame.Angles(1.1, 0, 0.35) else CFrame.Angles(0.5 + kick * 1.1, 0, -0.5)
	)
	set("LeftLowerArm", "LeftElbow", CFrame.Angles(if carrying then 0.9 else 0.3, 0, 0))
	set("RightUpperLeg", "RightHip", CFrame.Angles(0.2 + kick * 0.9, 0, 0))
	set("RightLowerLeg", "RightKnee", CFrame.Angles(-0.4 - kick * 0.7, 0, 0))
	set("LeftUpperLeg", "LeftHip", CFrame.Angles(-0.35 + kick * 0.7, 0, 0))
	set("LeftLowerLeg", "LeftKnee", CFrame.Angles(-0.7, 0, 0))
	set("UpperTorso", "Waist", CFrame.Angles(-0.12, 0.2 * kick, 0))
end

local function node(): (Part, Attachment)
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Transparency = 1
	p.Size = V(0.2, 0.2, 0.2)
	p.Parent = folder
	local a = Instance.new("Attachment")
	a.Parent = p
	return p, a
end

------------------------------------------------------------------ the landing ring

local ring: Frame
local target: Frame
local ringStroke: UIStroke
local ringKey: GuiObject
local ringHome: Frame

local function circle(parent: GuiObject, size: number, color: Color3, width: number): (Frame, UIStroke)
	local f = Instance.new("Frame")
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.Position = UDim2.fromScale(0.5, 0.5)
	f.Size = UDim2.fromOffset(size, size)
	f.BackgroundTransparency = 1
	f.Parent = parent
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(1, 0)
	corner.Parent = f
	local s = Instance.new("UIStroke")
	s.Color = color
	s.Thickness = width
	s.Parent = f
	return f, s
end

local function buildRing()
	local gui = Screen.layer("CloudwrightSwing", 7)
	ringHome = Look.box(gui, 260, 260, UDim2.fromScale(0.5, 0.74), Vector2.new(0.5, 0.5))
	ringHome.Name = "LandingRing"
	ringHome.Visible = false
	local back = circle(ringHome, 92, Art.Ink, 10)
	back.BackgroundColor3 = Art.Ink
	back.BackgroundTransparency = 0.55
	target = circle(ringHome, 92, Art.Gold, 6)
	ring, ringStroke = circle(ringHome, 240, Art.Cream, 5)
	ringKey = Look.key(ringHome, "G", 52, UDim2.fromScale(0.5, 0.5), Vector2.new(0.5, 0.5))
end

------------------------------------------------------------------ the ride

local pressed = false -- the player has let go (or missed) on this ride
local answered = true -- the server has been told how the landing went
local elapsed = 0
local ended = 0
local full = false
local Remotes = ReplicatedStorage:WaitForChild("Remotes", 10) :: Folder
local IntentRemote = Remotes:WaitForChild("Intent", 10) :: RemoteEvent

local function answer(clean: boolean)
	if not answered then
		answered = true
		IntentRemote:FireServer("swingLand", { clean = clean })
	end
end

-- A word lettered over the ring, there and gone.
local function shout(text: string, color: Color3)
	local word = Look.title(ringHome.Parent :: GuiObject, text, 56, color)
	word.AnchorPoint = Vector2.new(0.5, 0.5)
	word.Position = UDim2.fromScale(0.5, 0.6)
	word.Size = UDim2.fromOffset(520, 70)
	word.TextXAlignment = Enum.TextXAlignment.Center
	Look.rim(word, Art.Ink, 3)
	Motion.enter(word, 1.7, 5, 0.6)
	Motion.tween(word, 0.5, { Position = UDim2.fromScale(0.5, 0.54) })
	task.delay(0.9, function()
		Motion.tween(word, 0.25, { TextTransparency = 1 })
		task.wait(0.27)
		word:Destroy()
	end)
end

-- The strongbox drops off the rope and down the hatch.
local function stowBox(box: Box)
	local body = box.body
	if not body then
		box.held = false
		return
	end
	local from = body.CFrame
	local k = 0
	Fx.job(function(dt)
		k = math.min(1, k + dt / 0.38)
		local ship = ShipCarry.read()
		local goal = if ship then ship * CFrame.new(0, 1, 0) else from
		body.CFrame = from:Lerp(goal, k) + V(0, sin(k * pi) * 4, 0)
		if k < 1 then
			return true
		end
		Fx.puff(goal.Position, 2, 7)
		Fx.burst(
			goal.Position,
			{ color = Art.Gold, n = 22, size = 1.8, speed = 26, life = 0.7, light = 0.9, gravity = 30 }
		)
		Sfx.play("coin")
		Motion.shake(0.15)
		box.held = false
		return false
	end)
end

local function ride(box: Box)
	local character = player.Character
	local hrp = if character then character:FindFirstChild("HumanoidRootPart") else nil
	local humanoid = if character then character:FindFirstChildOfClass("Humanoid") else nil
	local camera = Workspace.CurrentCamera
	if not character or not hrp or not hrp:IsA("BasePart") or not humanoid or not camera then
		return
	end
	Swing.active = true
	Swing.onRide()
	Prompts.busy = true
	Input.swinging = true
	pressed, answered, elapsed = false, false, 0
	ShipCarry.suspended = true
	ChaseCam.paused = true
	camera.CameraType = Enum.CameraType.Scriptable
	local start = hrp.Position
	local shipAt, stats = ShipCarry.read()
	local startLocal = if shipAt then shipAt:PointToObjectSpace(start) else V(0, 4, 10)
	local deckLocal = V(0, 3.8, (if stats then stats.length else 24) / 2 - 2.8)
	local balloon = V(0, (if stats then stats.length else 24) * 0.55 + 6, 0)
	local pa, aa = node()
	local pb, ab = node()
	local rope = Fx.rope(aa, ab, 0.4)
	-- Which rail the player leaves by: the arc bows out past it, so hull and sails stay clear.
	local rail = if shipAt and shipAt:PointToObjectSpace(box.at).X < 0 then -1 else 1
	local function outward(): Vector3
		local cf = ShipCarry.read()
		return if cf then (cf.RightVector * V(1, 0, 1)).Unit * rail else V(1, 0, 0)
	end
	local function arc(a: Vector3, b: Vector3, bow: Vector3, e: number): Vector3
		return a * ((1 - e) * (1 - e)) + bow * (2 * e * (1 - e)) + b * (e * e)
	end
	local eye, look = camera.CFrame.Position, camera.CFrame.Position + camera.CFrame.LookVector * 40
	local t = 0
	local grabbed, landed, homeward = false, false, false
	local last = start
	local wind = Instance.new("Trail")
	local w0, w1 = Instance.new("Attachment"), Instance.new("Attachment")
	w0.Position, w1.Position = V(-0.9, -1, 0.4), V(0.9, -1, 0.4)
	w0.Parent, w1.Parent = hrp, hrp
	wind.Attachment0, wind.Attachment1 = w0, w1
	wind.Color = ColorSequence.new(Art.Cream)
	wind.Transparency = NumberSequence.new(0.45, 1)
	wind.Lifetime = 0.5
	wind.LightEmission = 0.3
	wind.Parent = hrp
	Sfx.play("grapple", { at = start })
	Sfx.play("leapOff")
	Motion.setFov(84, 0.45)
	Motion.shake(0.18)
	Sounds.excite(0.5)

	local function shipPoint(p: Vector3): Vector3
		local cf = ShipCarry.read()
		return if cf then cf:PointToWorldSpace(p) else start
	end

	local link: RBXScriptConnection
	local function finish()
		link:Disconnect()
		RunService:UnbindFromRenderStep("CloudwrightSwing")
		for _, d in { pa, pb, wind, w0, w1 } :: { Instance } do
			d:Destroy()
		end
		Input.swinging = false
		ShipCarry.suspended = false
		ChaseCam.settle()
		ChaseCam.paused = false
		Motion.setFov(66, 0.7)
		Swing.active = false
		Prompts.busy = false
		ended = os.clock()
	end

	link = RunService.PreSimulation:Connect(function(dt)
		if not hrp.Parent or humanoid.Health <= 0 then
			finish()
			box.held = false
			ringHome.Visible = false
			answer(false)
			return
		end
		t += math.min(dt, 0.1)
		elapsed = t
		local hold = box.at + (shipPoint(Vector3.zero) - box.at).Unit * 3.4 + V(0, -0.4, 0)
		local at: Vector3
		local anchor: Vector3
		local k: number
		if t < R.Out then
			k = t / R.Out
			local a = shipPoint(startLocal)
			local d = (hold - a).Magnitude
			at = arc(a, hold, a + outward() * 22 + V(0, 5, 0), Rules.ease(k)) - V(0, Rules.dip(d, k) * 0.7, 0)
			anchor = box.at + V(0, 16, 0)
		elseif t < R.Out + R.Grab then
			k = 0
			if not grabbed then
				grabbed = true
				box.held = true
				Sfx.play("wrench")
				Fx.burst(box.at, { color = Art.Gold, n = 26, size = 2, speed = 34, life = 0.7, light = 0.9 })
				Motion.shake(0.32)
				Motion.kickFov(-7)
			end
			at = hold + V(0, sin((t - R.Out) / R.Grab * pi) * 0.7, 0)
			anchor = box.at + V(0, 16, 0)
		else
			if not homeward then
				homeward = true
				Sfx.play("homeward")
				ringHome.Visible = true
				ringKey.Visible = not UserInputService.TouchEnabled
			end
			k = math.min(1, (t - R.Out - R.Grab) / R.Back)
			local deck = shipPoint(deckLocal)
			local d = (hold - deck).Magnitude
			at = arc(hold, deck, deck + outward() * 26 + V(0, 9, 0), Rules.ease(k)) - V(0, Rules.dip(d, k) * 0.7, 0)
			anchor = shipPoint(balloon)
		end
		local moved = at - last
		last = at
		local flat = V(moved.X, 0, moved.Z)
		local _, yaw = hrp.CFrame:ToOrientation()
		if flat.Magnitude > 0.02 then
			yaw = math.atan2(-flat.X, -flat.Z)
		end
		-- Lean back on the way down, legs lead on the way up.
		local lean = if t > R.Out and t < R.Out + R.Grab then 0 else (0.5 - k) * -0.9
		hrp.CFrame = CFrame.new(at) * CFrame.Angles(0, yaw, 0) * CFrame.Angles(lean, 0, 0)
		hrp.AssemblyLinearVelocity = Vector3.zero
		hrp.AssemblyAngularVelocity = Vector3.zero
		pose(character, if grabbed and not homeward then 0.4 else k, grabbed)
		local body = box.body
		if grabbed and body then
			body.CFrame = CFrame.new(at)
				* CFrame.Angles(0, yaw, 0)
				* CFrame.Angles(lean * 0.6, 0, sin(t * 7) * 0.08)
				* CFrame.new(0, -4.6, -0.6)
				* CFrame.new(box.bodyOff)
		end
		local hand = character:FindFirstChild("RightHand")
		pa.CFrame = CFrame.new(if hand and hand:IsA("BasePart") then hand.Position else at + V(0, 3, 0))
		pb.CFrame = CFrame.new(anchor)
		rope.CurveSize0 = 0

		if t >= TOTAL and not landed then
			landed = true
			Motion.shake(0.35)
			Sfx.play("stow", { at = at })
			Fx.puff(at - V(0, 2.6, 0), 2, 8)
			finish()
			stowBox(box)
			-- Letting go a beat late still counts.
			task.delay(R.CleanWindow, function()
				ringHome.Visible = false
				answer(false)
			end)
		end
	end)

	RunService:BindToRenderStep("CloudwrightSwing", Enum.RenderPriority.Camera.Value + 2, function(dt)
		local at = hrp.Position
		local ship = shipPoint(V(0, 4, 0))
		local flat = (box.at - ship) * V(1, 0, 1)
		local dir = if flat.Magnitude > 1 then flat.Unit else V(0, 0, -1)
		local out = outward()
		local wantEye: Vector3, wantLook: Vector3
		if t < R.Out + R.Grab * 0.5 then
			-- Over the shoulder, outboard of the rail.
			wantEye = at - dir * 13 + out * 9 + V(0, 6, 0)
			wantLook = at:Lerp(box.at, 0.45)
		else
			-- Turn round: the ship, the sky and whatever is rising behind it.
			wantEye = at + dir * 15 + out * 9 + V(0, 6.5, 0)
			wantLook = at:Lerp(ship, 0.4) + V(0, 4, 0)
		end
		local rate = 1 - math.exp(-dt * 7.5)
		eye = eye:Lerp(wantEye, rate)
		look = look:Lerp(wantLook, rate)
		local roll = sin(math.clamp(t / TOTAL, 0, 1) * 2 * pi) * 0.09
		camera.CFrame = CFrame.lookAt(eye, look) * CFrame.Angles(0, 0, roll)
		camera.Focus = CFrame.new(at)
		if ringHome.Visible then
			local left = (TOTAL - t) / R.Back
			local size = 92 + math.max(0, left) * 168
			ring.Size = UDim2.fromOffset(size, size)
			local hot = Rules.isClean(R, t)
			ringStroke.Color = if pressed then ringStroke.Color elseif hot then Art.Gold else Art.Cream
			ringStroke.Thickness = if hot then 9 else 5
		end
	end)
end

local function press()
	if ringHome.Visible and not pressed then
		pressed = true
		-- `elapsed` stops with the ride, so a late press is measured by the clock.
		local at = if Swing.active then elapsed else TOTAL + (os.clock() - ended)
		if Rules.isClean(R, at) then
			answer(true)
			ringStroke.Color = Art.Gold
			Motion.pop(target, 1.25)
			Sfx.play("clean")
			shout("Clean landing", Art.Gold)
		else
			ringStroke.Color = Art.Red
			Sfx.play("deny")
			shout("Too early", Art.Cream)
		end
		return
	end
	if Swing.active or Input.blocked or full or os.clock() - ended < 0.6 then
		return
	end
	local box = reachable()
	if box then
		IntentRemote:FireServer("swing", { site = box.site })
		ride(box)
	end
end

------------------------------------------------------------------ other captains' rides

-- Their character already moves over the network; add the rope and the box in their arms.
local function watch(payload: any)
	local box = boxes[tostring(payload.site)]
	local who = Players:GetPlayerByUserId(tonumber(payload.userId) or 0)
	local character = if who then who.Character else nil
	local hand = if character then character:FindFirstChild("RightHand") else nil
	if not box or not hand or not hand:IsA("BasePart") then
		return
	end
	local pa, aa = node()
	local pb, ab = node()
	Fx.rope(aa, ab, 0.4)
	Sfx.play("grapple", { at = hand.Position, vol = 0.5 })
	local t = 0
	Fx.job(function(dt)
		t += dt
		if t > TOTAL or not hand.Parent then
			pa:Destroy()
			pb:Destroy()
			box.held = false
			return false
		end
		local ship = ShipCarry.read(payload.shipId)
		pa.CFrame = hand.CFrame
		local out = t < R.Out + R.Grab
		pb.CFrame = CFrame.new(if out or not ship then box.at + V(0, 16, 0) else ship:PointToWorldSpace(V(0, 20, 0)))
		if t > R.Out then
			box.held = true
			if box.body then
				box.body.CFrame = hand.CFrame * CFrame.new(0, 8, 0) * CFrame.new(box.bodyOff)
			end
		end
		return true
	end)
end

------------------------------------------------------------------ start

function Swing.update(state: { [string]: any })
	full = (tonumber(state.holdCount) or 0) >= (tonumber(state.cargoMax) or 8)
end

function Swing.start()
	folder.Parent = Workspace
	buildRing()
	Prompts.swingTarget = function()
		local box = if Swing.active then nil else reachable()
		Input.canSwing((box ~= nil and not full) or Swing.active)
		return if box then box.at else nil
	end
	Input.onSwing = press
	Fx.onSwing = function(payload: any)
		local mine = tonumber(payload.userId) == player.UserId
		if payload.stage == "home" then
			if mine then
				Fx.onStow(payload)
				Notes.say(string.format("Strongbox aboard, worth %d gleam", tonumber(payload.value) or 0), Art.Gold)
			end
		elseif not mine then
			watch(payload)
		end
	end
	task.spawn(function()
		local world = Workspace:WaitForChild("World", 15)
		local list = world and world:WaitForChild("Wrecks", 15)
		if not list then
			return
		end
		for _, p in list:GetChildren() do
			if p:IsA("BasePart") then
				addBox(p)
				task.wait()
			end
		end
	end)
	RunService.PreRender:Connect(function(dt)
		clock += dt
		stepBoxes(dt)
	end)
end

return Swing
