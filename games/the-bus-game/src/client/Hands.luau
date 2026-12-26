--!strict
--[[ Hands: walking, looking and doing. Roblox's own controls move you, so touch and gamepad work as players know them. All other
keys, sticks and thumb buttons are InputActions (Roblox's Input Action System): one action, many ways to press it.
  Hands.add(spec) -> Usable      something you can use: { at = Vector3 or function, range, icon, act, ok?, rim?,
                                 hold = function(on)? (it takes time: true on press, false on release),
                                 alt = { icon, act }? (the second thing: Q, Y, or the small thumb button) }
  Hands.target                   the one you look at now
  Hands.free(on), isFree()       may you walk, look and use things
  Hands.steer() -> -1 to 1, Hands.slow() -> boolean     the wheel and the one pedal (S, left trigger)
  Hands.driving                  true at the wheel
  Hands.curled                   true while I am a ball on the floor: no hands, low eyes
  Hands.onLeave, onHorn, onPoint, onSing   set once: get up from the wheel, sound the horn, a paw where I look, sing (hold)
  Hands.key(target?) -> string   what to press for the first and the second thing, as this player sees it
  Hands.step(dt)                 once per frame, before the picture ]]
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared", 20)
local Cursor = require(script.Parent.Cursor)
local BusPlan = require(Shared:WaitForChild("BusPlan", 20) :: any) :: any
local Reach = require(Shared:WaitForChild("Sim", 20):WaitForChild("Reach", 20) :: any) :: any
local Aim = require(Shared.Sim:WaitForChild("Aim", 20) :: any) :: any
local Thumbs = require(Shared.Sim:WaitForChild("Thumbs", 20) :: any) :: any

local Hands = {}
Hands.FOV = 70
Hands.EYE = 0.45 -- so far above Roblox's own eyes: your animal looks from 4.9 studs
Hands.driving = false
Hands.curled = false
Hands.onCord = function() end
Hands.sunk = { depth = 0, till = 0, now = 0 } -- how far my eyes are down: on the floor after a brake, in the Lost and Found box
Hands.onLeave = function() end
Hands.onHorn = function() end
Hands.onPoint = function(_: Vector3) end
Hands.onUse = function() end
Hands.onSing = function(_: boolean) end
Hands.shown = function(_: CFrame) end -- Moments tells where the picture is
Hands.outside = 0 -- 0 to 1: the picture shows the bus from outside, not what I see (Moments)
Hands.shake = 0
Hands.calm = false -- somebody asked for less movement: the head stays level when I walk or the bus hits something
Hands.look = nil :: Vector3? -- turns my head there, whatever I want
Hands.pad = 0
Hands.working = false -- a button is held on something
Hands.leaning = false -- my head is down at the control panel (Panel/Lean): the use button brings it back up
Hands.onLeanBack = function() end
Hands.doorOpen = true
Hands.wideDoor = false

export type Spec = {
	at: Vector3 | () -> Vector3?,
	range: number,
	icon: string | () -> string,
	act: () -> (),
	hold: ((boolean) -> ())?,
	alt: { icon: string, act: () -> () }?,
	ok: (() -> boolean)?,
	rim: (Instance | () -> Instance?)?,
	near: number?, -- counts as so much closer to where you look: what matters more wins
	straight: boolean?, -- it lies behind others: looked right at it comes first, from the side last
	idle: boolean?, -- can always be done and nobody needs it now: work that waits wins unless you look straight at this
	body: (() -> Vector3?)?, -- the head of somebody the prompt is about: only while you can see them
	goes: string?, -- a kind of work that goes on by itself as long as the key stays down, also when the tool or the handle changes
	curled: boolean?, -- also while I am a ball on the floor
	note: string?, -- stands behind the words: a price, how much is left
	wheel: boolean?, -- in reach from the driver's seat, too, for whoever looks straight at it
	anywhere: boolean?, -- needs no place (drink, sing): only when there is nothing else in front of you
}
export type Usable = { on: (boolean) -> (), move: (Vector3) -> (), note: (string?) -> (), remove: () -> () }
export type Entry = {
	spec: Spec,
	on: boolean,
	at: Vector3,
	dot: number,
	dist: number,
	near: number,
	idle: boolean,
	straight: boolean,
}

local entries: { [Entry]: boolean } = {}
local clear: (Vector3, Vector3) -> boolean
Hands.target = nil :: Entry?
Hands.hurry = 0 -- no prompts until then

local player = Players.LocalPlayer
local controls: any = nil
local free, held, gone = false, false, false
local holding: Entry? = nil
local down: string? = nil -- the kind of work the key went down for; "" for nothing yet, "-" for something that is only a press

local function letGo()
	local e = holding
	holding = nil
	if e and e.spec.hold then
		e.spec.hold(false)
	end
end
Hands.letGo = letGo

function Hands.add(spec: Spec): Usable
	local e: Entry = {
		spec = spec,
		on = true,
		at = if typeof(spec.at) == "Vector3" then spec.at else Vector3.zero,
		dot = 0,
		dist = 0,
		near = spec.near or 0,
		idle = spec.idle == true,
		straight = spec.straight == true,
	}
	entries[e] = true
	return {
		on = function(on)
			e.on = on
		end,
		move = function(at)
			e.at = at
			spec.at = at
		end,
		note = function(text)
			spec.note = text
		end,
		remove = function()
			entries[e] = nil
			if holding == e then
				holding = nil
			end
			if Hands.target == e then
				Hands.target = nil
			end
		end,
	}
end

local function apply()
	if controls then
		if free and not held and not gone then
			controls:Enable()
		else
			controls:Disable()
		end
	end
end
task.spawn(function()
	local scripts = player:WaitForChild("PlayerScripts", 20)
	local module = scripts and scripts:WaitForChild("PlayerModule", 20)
	if module then
		local ok, c = pcall(function()
			return (require :: any)(module):GetControls()
		end)
		if ok then
			controls = c
			apply()
		end
	end
end)
function Hands.free(on: boolean)
	free = on
	apply()
	Cursor.need("start", not on)
end
function Hands.isFree(): boolean
	return free
end
function Hands.hold(on: boolean)
	held = on
	apply()
end
-- a moment has the picture (Moments): no walking and no using until it gives it back
function Hands.away(on: boolean)
	gone = on
	apply()
end
function Hands.sink(depth: number, seconds: number)
	Hands.sunk.depth, Hands.sunk.till = depth, os.clock() + seconds
end
function Hands.isAway(): boolean
	return gone or held
end
function Hands.root(): BasePart?
	local c = player.Character
	return c and c:FindFirstChild("HumanoidRootPart") :: BasePart?
end

-- ---------------------------------------------------------------- keys, sticks, thumbs
local context = Instance.new("InputContext")
context.Name = "Bus"
context.Priority = 1500
local function action(name: string, keys: { Enum.KeyCode }, kind: Enum.InputActionType?): InputAction
	local a = Instance.new("InputAction")
	a.Name = name
	a.Type = kind or Enum.InputActionType.Bool
	for _, key in keys do
		local b = Instance.new("InputBinding")
		b.KeyCode = key
		b.Parent = a
	end
	a.Parent = context
	return a
end
local K = Enum.KeyCode
local actions = {
	use = action("Use", { K.E, K.ButtonX, K.MouseLeftButton }),
	alt = action("Alt", { K.Q, K.ButtonY }),
	horn = action("Horn", { K.F, K.ButtonB }),
	point = action("Point", { K.R, K.ButtonR3, K.MouseMiddleButton }),
	sing = action("Sing", { K.G, K.DPadUp }),
	left = action("Left", { K.A }),
	right = action("Right", { K.D }),
	slow = action("Slow", { K.S, K.ButtonL2 }),
	stick = action("Stick", { K.Thumbstick1 }, Enum.InputActionType.Direction2D),
	turnLeft = action("TurnLeft", { K.Left }),
	turnRight = action("TurnRight", { K.Right }),
}
context.Parent = player:WaitForChild("PlayerScripts")

local function on(a: InputAction): boolean
	return a:GetState() == true
end

local lastUse = 0
function Hands.use()
	local aim = Hands.target
	if not free or gone or os.clock() - lastUse < 0.18 or Hands.curled and not (aim and aim.spec.curled) then
		return
	end
	if Hands.leaning then
		-- a click means a switch there, not this
		if not UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton1) then
			lastUse = os.clock()
			Hands.onLeanBack()
		end
		return
	end
	if Hands.driving and aim and aim.spec.wheel then
		lastUse = os.clock()
		Hands.onUse()
		aim.spec.act()
		return
	end
	-- the mouse button never gets you up from the wheel
	if Hands.driving and UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton1) then
		return
	end
	lastUse = os.clock()
	if Hands.driving then
		Hands.onLeave()
		return
	end
	local e = Hands.target
	if e then
		Hands.onUse()
		if e.spec.hold then
			holding = e
			e.spec.hold(true)
		else
			e.spec.act()
		end
	end
end
-- the server did not take it (still too far away): try again while the key stays down
function Hands.refused(goes: string?): boolean
	if goes and holding and holding.spec.goes == goes then
		holding, lastUse = nil, os.clock()
		return true
	end
	return false
end
function Hands.second()
	local e = Hands.target
	if free and not gone and not Hands.leaning and e and e.spec.alt and (not Hands.driving or e.spec.wheel) then
		Hands.onUse()
		e.spec.alt.act()
	end
end
actions.use.Pressed:Connect(function()
	local e = Hands.target
	down = if e then e.spec.goes or "-" else ""
	Hands.use()
end)
actions.use.Released:Connect(function()
	down = nil
	letGo()
end)
actions.alt.Pressed:Connect(Hands.second)
actions.horn.Pressed:Connect(function()
	if free then
		Hands.onHorn()
	end
end)
actions.point.Pressed:Connect(function()
	local cam = workspace.CurrentCamera
	if free and not gone then
		Hands.onPoint(cam.CFrame.LookVector)
	end
end)

local singing = false
local function sing(on_: boolean)
	if on_ ~= singing and (not on_ or (free and not gone and not Hands.curled and not Hands.leaning)) then
		singing = on_
		Hands.onSing(on_)
	end
end
actions.sing.Pressed:Connect(function()
	sing(true)
end)
actions.sing.Released:Connect(function()
	sing(false)
end)

function Hands.steer(): number
	local x = Hands.pad + (if on(actions.right) then 1 else 0) - (if on(actions.left) then 1 else 0)
	local stick = actions.stick:GetState()
	if typeof(stick) == "Vector2" and math.abs(stick.X) > 0.2 then
		x += stick.X
	end
	return math.clamp(x, -1, 1)
end
function Hands.slow(): boolean
	return on(actions.slow)
end
function Hands.key(): (string, string)
	local input = UserInputService.PreferredInput
	if input == Enum.PreferredInput.Gamepad then
		return "X", "Y"
	elseif input == Enum.PreferredInput.Touch then
		return "", ""
	end
	return "E", "Q"
end

-- thumbs: only there while somebody plays with a finger, at least 64 pixels
local pads: { [string]: TextButton } = {}
local padGui: ScreenGui? = nil
local function thumbs()
	local gui = Instance.new("ScreenGui")
	gui.Name = "Thumbs"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 3
	gui.Parent = player:WaitForChild("PlayerGui")
	padGui = gui
	for _, p in Thumbs.PADS do
		local b = Instance.new("TextButton")
		b.Name = p[1]
		b.Text = p[2]
		b.AnchorPoint = Vector2.new(0.5, 0.5)
		b.Size = UDim2.fromOffset(p[5], p[5])
		b.Position = UDim2.new(if p[3] < 0 then 1 else 0, p[3], 1, -p[4])
		b.BackgroundColor3 = Color3.fromHex("1F4E5F")
		b.BackgroundTransparency = 0.15
		b.TextColor3 = Color3.fromHex("F7EBD0")
		b.TextSize = 24
		b.FontFace = Font.fromEnum(Enum.Font.FredokaOne)
		b.AutoButtonColor = true
		Instance.new("UICorner", b).CornerRadius = UDim.new(0.5, 0)
		local rim = Instance.new("UIStroke")
		rim.Thickness, rim.Color = 3, Color3.fromHex("F7EBD0")
		rim.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		rim.Parent = b
		b.Parent = gui
		pads[p[1]] = b
		if p[1] == "leave" then
			b.Activated:Connect(Hands.use)
		else
			local bind = Instance.new("InputBinding")
			bind.UIButton = b
			bind.Parent = (actions :: any)[p[1]]
		end
	end
end
local function showThumbs()
	local touch = UserInputService.PreferredInput == Enum.PreferredInput.Touch
		and free
		and not gone
		and Hands.outside < 0.5
	if touch and not padGui then
		thumbs()
	end
	local gui = padGui
	if not gui then
		return
	end
	gui.Enabled = touch
	local target = Hands.target
	if touch then
		local now = {
			driving = Hands.driving,
			leaning = Hands.leaning,
			target = target ~= nil,
			alt = target ~= nil and target.spec.alt ~= nil,
			down = down ~= nil,
		}
		for _, p in Thumbs.PADS do
			pads[p[1]].Visible = Thumbs.shown(p[1], p[6], now)
		end
	end
end
Hands.pads = pads

-- ---------------------------------------------------------------- every frame
-- nobody reaches through the wall, floor, roof or closed door of the bus
function clear(from: Vector3, to: Vector3): boolean
	return Reach.clear(BusPlan, from, to, Hands.doorOpen, Hands.wideDoor)
end
Hands.clear = clear
-- the head or the chest is in the picture, and no wall of the bus stands before it
local function seen(cam: Camera, head: Vector3): boolean
	local at, size = cam.CFrame, cam.ViewportSize
	for _, p in { head, head - Vector3.new(0, 1.4, 0) } do
		if
			Aim.shows(at.Position, at.LookVector, cam.FieldOfView, size.X / math.max(size.Y, 1), p)
			and clear(at.Position, p)
		then
			return true
		end
	end
	return false
end
local around: { Entry } = {}
local turning = 0
local lastAt: Vector3? = nil
local walkT = 0
function Hands.step(dt: number)
	showThumbs()
	local cam = workspace.CurrentCamera
	local c = player.Character
	local hum = c and c:FindFirstChildOfClass("Humanoid")
	local root = Hands.root()
	if not hum or not root or cam.CameraType ~= Enum.CameraType.Custom then
		Hands.target = nil
		return
	end
	if Hands.look then
		local at = cam.CFrame.Position
		cam.CFrame = cam.CFrame:Lerp(CFrame.lookAt(at, Hands.look), 1 - math.exp(-dt * 7))
	elseif free and not Hands.leaning then
		-- arrow keys turn your head, for people without a mouse at hand
		local want = (if on(actions.turnLeft) then 1 else 0) - (if on(actions.turnRight) then 1 else 0)
		turning += (want * 2.4 - turning) * math.min(1, dt * 14)
		if math.abs(turning) > 0.01 then
			local pitch, yaw = cam.CFrame:ToOrientation()
			cam.CFrame = CFrame.new(cam.CFrame.Position) * CFrame.fromOrientation(pitch, yaw + turning * dt, 0)
		end
	end
	-- a head that moves a little with every step, and with every bump
	local moved = if lastAt then ((root.Position - lastAt) * Vector3.new(1, 0, 1)).Magnitude else 0
	lastAt = root.Position
	if moved < 3 then
		walkT += moved / 3.6 * math.pi
	end
	local k = math.clamp(moved / math.max(dt, 1e-3) / 14, 0, 1)
	Hands.shake = math.max(0, Hands.shake - dt * 2.5)
	local s = if Hands.calm then 0 else Hands.shake
	if Hands.calm then
		k = 0
	end
	-- down fast, up again slowly
	local sunk = Hands.sunk
	local deep = if os.clock() < sunk.till then sunk.depth else 0
	sunk.now += (deep - sunk.now) * (1 - math.exp(-dt * (if deep > 0 then 16 else 6)))
	hum.CameraOffset = Vector3.new(
		math.cos(walkT) * 0.05 * k,
		(if Hands.curled then -2.7 else Hands.EYE)
			+ math.abs(math.sin(walkT)) * 0.12 * k
			+ math.sin(os.clock() * 38) * 0.22 * s
			- sunk.now,
		0
	)
	cam.FieldOfView = Hands.FOV

	-- what do I look at
	table.clear(around)
	local eye, look = cam.CFrame.Position, cam.CFrame.LookVector
	local feet = root.Position
	local canUse = free and not gone and not Hands.leaning
	local anywhere: Entry? = nil
	for e in entries do
		if Hands.driving and not e.spec.wheel then
			continue
		end
		if e.on and canUse and (not Hands.curled or e.spec.curled) and (not e.spec.ok or e.spec.ok()) then
			if e.spec.anywhere then
				anywhere = e
				e.at = eye + look * 3
				continue
			end
			local at = e.spec.at
			local p: Vector3? = if type(at) == "function" then at() else at
			if p then
				e.at = p
				local d = p - eye
				local bodyFeet = feet - Vector3.new(0, 2.8, 0)
				if
					((p - feet) * Vector3.new(1, 0.4, 1)).Magnitude < e.spec.range
					and clear(eye, p)
					and Reach.canReach(BusPlan, bodyFeet, p, Hands.doorOpen, Hands.wideDoor)
				then
					local body = e.spec.body
					local head = if body then body() else nil
					local dot = d.Unit:Dot(look)
					-- whoever drives looks at the road: only a look straight at it counts, or E would never get them up again
					local straight = not Hands.driving or dot + (if d.Magnitude < 3 then 0.15 else 0) > 0.94
					if straight and (not body or head and seen(cam, head)) then
						e.dot, e.dist = dot, d.Magnitude
						table.insert(around, e)
					end
				end
			end
		end
	end
	local best: Entry? = Aim.pick(around, Hands.target)
	-- what you began to do goes on while you look about, as long as you hold it
	if anywhere and (not best or holding == anywhere) then
		best = anywhere
	end
	if os.clock() < Hands.hurry then
		best = nil
	end
	Hands.target = best
	Hands.working = holding ~= nil
	if holding and holding ~= best then
		letGo()
	end
	local goes = best and best.spec.goes
	if goes and not holding and down and (down == "" or down == goes) and os.clock() - lastUse > 0.35 then
		down = goes
		Hands.use()
	end
end

return Hands
