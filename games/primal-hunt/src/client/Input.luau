--!strict
-- Hands on the controls: aim, fire, leap, and every key the hunt listens to.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Client = script.Parent
local Cast = require(Client.Actors.Cast)
local Scene = require(Client.World.Scene)
local State = require(Client.State)
local View = require(Client.View.Camera)

local Key = Enum.KeyCode
local v3 = Vector3.new

local Input = {}
Input.firing = false
Input.target = nil :: string? -- who the shot will find
Input.targetAt = nil :: Vector3?
Input.sharp = false -- dead centre: the shot goes for the glowing crystals
Input.device = if UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled then "touch" else "keys" -- or "pad"
Input.locked = false -- a cinematic or a menu holds the controls

-- slot = place on the HUD and on the keyboard
export type Slot = { id: string, key: string, pad: string, name: string }
function Input.slots(): { Slot }
	if State.side == "monster" then
		local third = State.Config.Species[State.role].Ability3
		return {
			{ id = "Claw", key = "LMB", pad = "R2", name = "Claw" },
			{ id = "Breath", key = "RMB", pad = "L2", name = if State.role == "Gloomwing" then "Shriek" else "Breath" },
			{ id = "Pounce", key = "Q", pad = "X", name = "Pounce" },
			{ id = "Burrow", key = "R", pad = "Y", name = third },
			{ id = "Stealth", key = "C", pad = "B", name = "Prowl" },
		}
	end
	local list: { Slot } = {
		{ id = "Harpoon", key = "RMB", pad = "L2", name = "Harpoon" },
	}
	local mine = ({
		Snarer = { { "Dome", "Cage" } },
		Mender = { { "Heal", "Heal" } },
		Warden = { { "Shield", "Shield" }, { "Orbital", "Skyfall" } },
		Striker = { { "Guard", "Guard" } },
	} :: { [string]: { { string } } })[State.role] or {}
	for i, a in mine do
		table.insert(
			list,
			{ id = a[1], key = if i == 1 then "Q" else "E", pad = if i == 1 then "X" else "Y", name = a[2] }
		)
	end
	return list
end

local function here(p: Vector3): { x: number, z: number }
	return { x = p.X - Scene.origin.X, z = p.Z - Scene.origin.Z }
end

local aimParams = RaycastParams.new()
aimParams.FilterType = Enum.RaycastFilterType.Exclude
local aimDirty = true
local function markAimDirty()
	aimDirty = true
end
local function watchAimPlayer(p: Player)
	p.CharacterAdded:Connect(markAimDirty)
	p.CharacterRemoving:Connect(markAimDirty)
	if p.Character then
		aimDirty = true
	end
end
for _, p in Players:GetPlayers() do
	watchAimPlayer(p)
end
Players.PlayerAdded:Connect(watchAimPlayer)
Players.PlayerRemoving:Connect(markAimDirty)

function Input.aimPoint(reach: number?): Vector3
	local cam = (workspace.CurrentCamera :: Camera).CFrame
	local far = reach or 220
	if aimDirty then
		local skip: { Instance } = { Cast.folder }
		for _, p in Players:GetPlayers() do
			if p.Character then
				table.insert(skip, p.Character)
			end
		end
		aimParams.FilterDescendantsInstances = skip
		aimDirty = false
	end
	local hit = workspace:Raycast(cam.Position, cam.LookVector * far, aimParams)
	return if hit then hit.Position else cam.Position + cam.LookVector * far
end

-- Who is nearest the middle of the screen? Beasts first, then dinner.
local function seek()
	Input.target, Input.targetAt = nil, nil
	if State.place ~= "hunt" or State.side ~= "hunter" then
		return
	end
	local cam = (workspace.CurrentCamera :: Camera).CFrame
	local role = State.Config.Roles[State.role]
	local best = -1
	for id, t in Cast.tracks do
		if t.kind ~= "hunter" and t.rig and not t.info.dead then
			local at = if t.kind == "monster" then t.pos + v3(0, 1.6 + t.info.stage * 1.8, 0) else t.pos + v3(0, 1.8, 0)
			local to = at - cam.Position
			local dot = to.Unit:Dot(cam.LookVector)
			local away = (t.pos - Cast.feet).Magnitude
			local hidden = t.info.stealth or t.info.burrowed
			if away <= role.Range + 4 and not hidden then
				local score = dot + (if t.kind == "monster" then 0.05 else 0) - away * 0.0006
				if dot > (if t.kind == "monster" then 0.9 else 0.962) and score > best then
					best = score
					Input.sharp = dot > 0.985
					Input.target = id
					Input.targetAt = at
				end
			end
		end
	end
end

function Input.use(name: string)
	if State.place ~= "hunt" or Input.locked then
		return
	end
	local left = State.cooldown(name)
	if left > 0.15 then
		State.emit("refused", name)
		return
	end
	if name == "Stealth" then
		State.send("stealth")
		return
	end
	local body: { [string]: any } = { name = name }
	if State.side == "monster" then
		local look = View.look
		local flat = v3(look.X, 0, look.Z).Unit
		body.at = here(Cast.feet + flat * (if name == "Pounce" then 34 else 18))
	else
		body.target = Input.target
		local coil = State.threat(Cast.feet)
		if name == "Harpoon" and coil and Input.target ~= coil.id then
			-- The beast is in the air in a blink: a spear thrown roughly its way still counts.
			local t = Cast.tracks[coil.id]
			local cam = (workspace.CurrentCamera :: Camera).CFrame
			if t and (t.pos - cam.Position).Unit:Dot(cam.LookVector) > 0.7 then
				body.target = coil.id
			end
		end
		if name == "Dome" then
			body.at = here(Cast.feet)
		elseif name == "Orbital" then
			body.at = here(Input.targetAt or Input.aimPoint(90))
		end
	end
	State.send("ability", body)
	State.emit("used", name)
end

local function leap()
	local me = Players.LocalPlayer
	local char = me.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not hum then
		return
	end
	if State.place == "hunt" and State.side == "monster" then
		Input.use("Pounce")
	elseif State.place == "hunt" and hum.FloorMaterial == Enum.Material.Air then
		State.send("jet")
	end
end

local thumbJump = false
-- The phone's own jump button: hop, then hold to glide.
function Input.jump(down: boolean)
	thumbJump = down
	if not down or Input.locked then
		return
	end
	local char = Players.LocalPlayer.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if hum and hum.FloorMaterial ~= Enum.Material.Air then
		hum.Jump = true
	else
		leap()
	end
end

local function trigger(down: boolean)
	if Input.locked and down then
		return
	end
	if Input.firing == down then
		return
	end
	Input.firing = down
	State.emit("trigger", down)
	if State.place == "hunt" then
		if State.side == "monster" then
			State.send(if down then "attack" else "stopAttack")
		elseif not down then
			State.send("stopFire")
		end
	end
end
Input.trigger = trigger

local slotKeys: { [Enum.KeyCode]: string } = {
	[Key.Q] = "Q",
	[Key.E] = "E",
	[Key.R] = "R",
	[Key.C] = "C",
	[Key.LeftShift] = "C",
	[Key.ButtonX] = "X",
	[Key.ButtonY] = "Y",
	[Key.ButtonB] = "B",
	[Key.ButtonL2] = "L2",
}

local function press(input: InputObject, taken: boolean)
	local kind, code = input.UserInputType, input.KeyCode
	State.emit("any", input)
	if kind == Enum.UserInputType.Gamepad1 then
		Input.device = "pad"
	elseif kind == Enum.UserInputType.Touch then
		Input.device = "touch"
	elseif kind == Enum.UserInputType.Keyboard or kind == Enum.UserInputType.MouseButton1 then
		Input.device = "keys"
	end
	if code == Key.Tab or code == Key.M or code == Key.ButtonSelect then
		State.emit("menuKey")
		return
	elseif code == Key.F2 then
		State.emit("testerKey")
		return
	elseif code == Key.ButtonB and View.menu then
		State.emit("backKey")
		return
	end
	if taken or View.menu then
		return
	end
	if kind == Enum.UserInputType.MouseButton1 or code == Key.ButtonR2 then
		trigger(true)
		return
	elseif code == Key.Space or code == Key.ButtonA then
		leap()
		return
	end
	if State.place ~= "hunt" then
		if code == Key.E or code == Key.ButtonX then
			State.emit("interact")
		end
		return
	end
	if State.side == "monster" then
		if code == Key.E or code == Key.ButtonR1 then
			State.send("eat")
			return
		elseif code == Key.F or code == Key.DPadUp then
			State.send("evolve")
			return
		end
	end
	local tag = if kind == Enum.UserInputType.MouseButton2 then "RMB" else slotKeys[code]
	if tag then
		for _, s in Input.slots() do
			if s.key == tag or s.pad == tag then
				if s.id ~= "Claw" then
					Input.use(s.id)
				end
				return
			end
		end
	end
end

local function release(input: InputObject)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.KeyCode == Key.ButtonR2 then
		trigger(false)
	elseif input.KeyCode == Key.Thumbstick2 then
		View.stick = Vector2.zero
	end
end

function Input.start()
	UserInputService.InputBegan:Connect(press)
	UserInputService.InputEnded:Connect(release)
	UserInputService.InputChanged:Connect(function(input: InputObject)
		if input.KeyCode == Key.Thumbstick2 then
			local p = input.Position
			View.stick = if Vector2.new(p.X, p.Y).Magnitude > 0.16 then Vector2.new(p.X, p.Y) else Vector2.zero
		end
	end)
	-- A thumb on the right half of a phone turns the head.
	UserInputService.TouchMoved:Connect(function(input: InputObject, taken: boolean)
		if
			not taken
			and input.Position.X > (workspace.CurrentCamera :: Camera).ViewportSize.X * 0.42
			and not View.menu
		then
			View.yaw -= input.Delta.X * 0.0065
			View.pitch -= input.Delta.Y * 0.005
		end
	end)
	local clock = 0
	local seekClock = 0
	RunService.Heartbeat:Connect(function(dt: number)
		seekClock += dt
		if State.place ~= "hunt" or State.side ~= "hunter" then
			Input.target, Input.targetAt = nil, nil
			seekClock = 0.05
		elseif seekClock >= 0.05 then
			seekClock = 0
			seek()
		end
		local right = (if UserInputService:IsKeyDown(Key.Right) then 1 else 0)
			- (if UserInputService:IsKeyDown(Key.Left) then 1 else 0)
		local up = (if UserInputService:IsKeyDown(Key.PageUp) then 1 else 0)
			- (if UserInputService:IsKeyDown(Key.PageDown) then 1 else 0)
		View.keys = Vector2.new(right, up)
		if (View.menu or Input.locked) and Input.firing then
			trigger(false)
		end
		local hunting = State.place == "hunt" and State.side == "hunter"
		View.assist = if Input.targetAt
				and hunting
				and (Input.firing or Input.device ~= "keys")
			then Input.targetAt
			else nil
		Cast.view.combat = State.place == "hunt"
		Cast.view.aim = if Input.firing or Input.target then (Input.targetAt or Input.aimPoint()) else nil
		local held = UserInputService:IsKeyDown(Key.Space)
			or UserInputService:IsGamepadButtonDown(Enum.UserInputType.Gamepad1, Key.ButtonA)
			or thumbJump
		State.gliding = held and State.fuel > 1
		clock += dt
		if Input.firing and clock > 0.13 then
			clock = 0
			if State.place == "yard" then
				State.send("fire")
			elseif hunting then
				State.send("fire", { target = Input.target, aimCrystal = Input.sharp })
			end
		end
	end)
	GuiService.MenuOpened:Connect(function()
		trigger(false)
	end)
end

return Input
