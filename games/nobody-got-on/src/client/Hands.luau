--!strict
--[[ Hands: walking, looking and doing. Roblox's own controls move you, so touch and gamepad work as players know them.
  Hands.add(spec) -> Usable      something you can use: { at = Vector3 or function, range, icon, act, ok = function? }
  Hands.target                   the one you look at now
  Hands.free(on)                 may you walk, look and use things. Hands.isFree()
  Hands.steer() -> -1 to 1       A and D, the stick, or the two thumb buttons
  Hands.onCord, Hands.onLeave    set once: Q, and E or Space at the wheel
  Hands.driving                  true at the wheel
  Hands.carry(item)              what you hold in front of you: "tea", "blanket", "lamp" or nil
  Hands.step(dt)                 once per frame, before the picture ]]
local ContextActionService = game:GetService("ContextActionService")
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")

local Make = require(script.Parent.Plain.Make)

local Hands = {}
Hands.FOV = 70
Hands.driving = false
Hands.onCord = function() end
Hands.onLeave = function() end
Hands.shake = 0
Hands.look = nil :: Vector3? -- turns my head there, whatever I want
Hands.pad = 0 -- the thumb buttons write here

export type Spec = {
	at: Vector3 | () -> Vector3?,
	range: number,
	icon: string | () -> string,
	act: () -> (),
	ok: (() -> boolean)?,
}
export type Usable = { on: (boolean) -> (), move: (Vector3) -> (), remove: () -> () }
type Entry = { spec: Spec, on: boolean, at: Vector3 }

local entries: { [Entry]: boolean } = {}
Hands.target = nil :: Entry?

function Hands.add(spec: Spec): Usable
	local e: Entry = { spec = spec, on = true, at = if typeof(spec.at) == "Vector3" then spec.at else Vector3.zero }
	entries[e] = true
	return {
		on = function(on)
			e.on = on
		end,
		move = function(at)
			e.at = at
			spec.at = at
		end,
		remove = function()
			entries[e] = nil
		end,
	}
end

local player = Players.LocalPlayer
local controls: any = nil
local free, held, gone = false, false, false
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
	UserInputService.MouseIconEnabled = not on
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

function Hands.root(): BasePart?
	local c = player.Character
	return c and c:FindFirstChild("HumanoidRootPart") :: BasePart?
end

local lastUse = 0
function Hands.use()
	if not free or gone or os.clock() - lastUse < 0.18 then
		return
	end
	lastUse = os.clock()
	if Hands.driving then
		Hands.onLeave()
	elseif Hands.target then
		(Hands.target :: Entry).spec.act()
	end
end
local function began(f: () -> ())
	return function(_: string, state: Enum.UserInputState): Enum.ContextActionResult
		if state == Enum.UserInputState.Begin and free and not gone then
			f()
			return Enum.ContextActionResult.Sink
		end
		return Enum.ContextActionResult.Pass
	end
end
ContextActionService:BindAction("Use", began(Hands.use), false, Enum.KeyCode.E, Enum.KeyCode.ButtonX)
ContextActionService:BindAction(
	"Cord",
	began(function()
		Hands.onCord()
	end),
	false,
	Enum.KeyCode.Q,
	Enum.KeyCode.ButtonY
)

function Hands.steer(): number
	local x = Hands.pad
	if UserInputService:IsKeyDown(Enum.KeyCode.A) then
		x -= 1
	end
	if UserInputService:IsKeyDown(Enum.KeyCode.D) then
		x += 1
	end
	for _, i in UserInputService:GetGamepadState(Enum.UserInputType.Gamepad1) do
		if i.KeyCode == Enum.KeyCode.Thumbstick1 and math.abs(i.Position.X) > 0.2 then
			x += i.Position.X
		end
	end
	return math.clamp(x, -1, 1)
end

-- ---------------------------------------------------------------- what you hold
local holding: Model? = nil
local item: string? = nil
local swing = 0
-- the cup and the lamp of the real passengers, when they are there (set by Main)
Hands.real = nil :: ((string) -> Model?)?
function Hands.model(what: string): Model
	local real = Hands.real and Hands.real(what)
	if real then
		return real
	end
	local m = Instance.new("Model")
	m.Name = "Held"
	local cf, v3 = CFrame.new, Vector3.new
	if what == "tea" then
		local cup = Make.post(m, 0.5, 0.62, cf(), "5C9C94")
		m.PrimaryPart = cup
		Make.post(m, 0.52, 0.5, cf(), "A4622B")
		Make.post(m, 0.06, 0.9, cf(0, -0.27, 0), "F4EFE2")
		local steam = Instance.new("ParticleEmitter")
		steam.Texture = "rbxasset://textures/particles/smoke_main.dds"
		steam.Rate = 6
		steam.Lifetime = NumberRange.new(0.8, 1.3)
		steam.Speed = NumberRange.new(0.6)
		steam.EmissionDirection = Enum.NormalId.Right
		steam.Size = NumberSequence.new(0.15, 0.5)
		steam.Transparency = NumberSequence.new(0.75, 1)
		steam.Parent = cup
	elseif what == "blanket" then
		-- a rolled one with two yellow bands. post(parent, length, diameter)
		m.PrimaryPart = Make.post(m, 1.35, 0.62, cf(), "E2604E")
		for _, y in { -0.42, 0.42 } do
			Make.post(m, 0.17, 0.65, cf(0, y, 0), "F2C25B")
		end
		for _, y in { -0.68, 0.68 } do
			Make.post(m, 0.02, 0.44, cf(0, y, 0), "FFE3B0")
			Make.post(m, 0.03, 0.26, cf(0, y, 0), "E2604E")
		end
	else
		local glow = Make.ball(m, v3(0.5, 0.66, 0.5), cf(), "FFD27A", { Material = Enum.Material.Neon })
		m.PrimaryPart = glow
		Make.post(m, 0.12, 0.6, cf(0, -0.38, 0), "3A2C2A")
		Make.post(m, 0.12, 0.5, cf(0, 0.38, 0), "3A2C2A")
		Make.light(glow, "FFC870", 14, 1.6)
	end
	return m
end
function Hands.carry(what: string?)
	item = what
	if holding then
		holding:Destroy()
		holding = nil
	end
	if what then
		local m = Hands.model(what)
		m.Parent = workspace.CurrentCamera
		holding = m
		swing = 1
	end
end
-- the picture is not where the head is: what I hold moves along with the picture
function Hands.shown(by: CFrame)
	if holding then
		holding:PivotTo(by * holding:GetPivot())
	end
end
function Hands.item(): string?
	return item
end

-- ---------------------------------------------------------------- every frame
local LEFT, RIGHT = Enum.KeyCode.Left, Enum.KeyCode.Right
local turning = 0
local lastAt: Vector3? = nil
local walkT = 0
function Hands.step(dt: number)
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
	elseif free then
		-- arrow keys turn your head, for people without a mouse at hand
		local want = (if UserInputService:IsKeyDown(LEFT) then 1 else 0)
			- (if UserInputService:IsKeyDown(RIGHT) then 1 else 0)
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
	local s = Hands.shake
	hum.CameraOffset = Vector3.new(
		math.cos(walkT) * 0.05 * k,
		math.abs(math.sin(walkT)) * 0.12 * k + math.sin(os.clock() * 38) * 0.22 * s,
		0
	)
	cam.FieldOfView = Hands.FOV

	-- what do I look at
	local best: Entry? = nil
	local score = 0.72 -- about 41 degrees
	local eye, look = cam.CFrame.Position, cam.CFrame.LookVector
	local feet = root.Position
	for e in entries do
		if e.on and free and not gone and not Hands.driving and (not e.spec.ok or e.spec.ok()) then
			local at = e.spec.at
			local p: Vector3? = if type(at) == "function" then at() else at
			if p then
				e.at = p
				local d = p - eye
				if ((p - feet) * Vector3.new(1, 0.4, 1)).Magnitude < e.spec.range then
					local s2 = d.Unit:Dot(look) + (if d.Magnitude < 3 then 0.15 else 0)
					if s2 > score then
						best, score = e, s2
					end
				end
			end
		end
	end
	Hands.target = best

	if holding then
		swing = math.max(0, swing - dt * 4)
		local x = math.cos(walkT) * 0.05 * k
		local base = cam.CFrame
			* CFrame.new(0.95 + x, -0.95 - swing * 0.6 - math.abs(math.sin(walkT)) * 0.05 * k, -1.9)
			* CFrame.Angles(0.1, -0.25, 0)
		-- the stand-in cup is a lying cylinder
		local lying = item == "tea" and not holding:GetAttribute("Upright")
		holding:PivotTo(base * (if lying then CFrame.Angles(0, 0, math.pi / 2) else CFrame.identity))
	end
end

return Hands
