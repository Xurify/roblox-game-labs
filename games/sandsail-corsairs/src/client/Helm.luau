--!strict
-- Helm: the sailing seat. Third-person camera on the walker's shoulder, broadside framing when a foe closes in,
-- pointer aiming, and the walker under your hands. R steps away from the wheel to walk the deck.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Client = script.Parent
local Motion = require(Client.Kit.Motion)
local Sfx = require(Client.Kit.Sfx)
local Corsairs = require(Client.Look.Corsairs)
local Walkers = require(Client.Look.Walkers)
local Caption = require(Client.Ui.Caption)
local Plate = require(Client.Ui.Plate)
local VoyageHud = require(Client.Ui.VoyageHud)

local Helm = {}
Helm.on = false
Helm.changed = function() end
Helm.blocked = false -- a page is open
Helm.foes = 0
Helm.level = 1 -- renown, unlocks the pod
Helm.breachLevel = 3
Helm.range = 240

local me = Players.LocalPlayer
local V, CN, CA = Vector3.new, CFrame.new, CFrame.Angles
local FLAT = V(1, 0, 1)

local send: (string, any?) -> ()
local sailing = false
local yaw, pitch, dist, back = 0, -0.2, 58, 58
local manual = 0 -- seconds the player's own camera angle is respected
local offset = 0
local steerPad = Vector2.zero
local look = Vector2.zero
local stick = Vector2.zero
local target: Model? = nil
local shipPos = Vector3.zero
local aim = V(0, 0, -1)
local reach = 160
local drag = false
local focus: Vector3? = nil
local sent, stillSteering = 0, false
local idle, slack = 0, false -- seconds without a push; casting off has its own sound, so the first one is quiet
local away = 0
local boarders, warned = 0, false
local launchedAt = 0
local side, pan = 1, 0 -- which flank the battle camera stands on, and how far it looks past our own hull
local fallen: BasePart? = nil -- the last walker we were fighting, while it goes down
local fallenAt = -10
local under = false -- it went down beneath our own feet
local lameTold, lameShown = 0, false
local foe: Model? = nil
local foeAt: Vector3? = nil

local function controls(on: boolean)
	local scripts = me:FindFirstChild("PlayerScripts")
	local mod = scripts and scripts:FindFirstChild("PlayerModule")
	if mod and mod:IsA("ModuleScript") then
		local ok, c = pcall(function()
			return (require(mod) :: any):GetControls()
		end)
		if ok and c then
			if on then
				c:Enable()
			else
				c:Disable()
			end
		end
	end
end

local function wrap(a: number): number
	return math.atan2(math.sin(a), math.cos(a))
end

function Helm.set(on: boolean)
	if on == Helm.on then
		return
	end
	if on and not (sailing and Walkers.own()) then
		return
	end
	Helm.on = on
	controls(not on)
	local char = me.Character
	if char then
		char:SetAttribute("Riding", on)
	end
	local cam = workspace.CurrentCamera
	if on then
		focus = nil
		manual = 0
		offset = 0
	else
		cam.CameraType = Enum.CameraType.Custom
		Motion.setFov(70, 0.3)
		UserInputService.MouseBehavior = Enum.MouseBehavior.Default
	end
	VoyageHud.action("helm", not on)
	Helm.changed()
end

function Helm.toggle()
	Helm.set(not Helm.on)
end

function Helm.sail(on: boolean)
	if on == sailing then
		return
	end
	sailing = on
	launchedAt = os.clock()
	if not on then
		Helm.set(false)
		target = nil
		Helm.foes = 0
		Plate.step(nil, false)
	end
end

function Helm.steer(th: number, st: number)
	steerPad = Vector2.new(st, th)
end

-- The key fires at whoever is closest when nothing is under the reticle; the mouse button goes where it points.
function Helm.fire(free: boolean?)
	local dir, far = aim, reach
	if not target and not free and foeAt then
		local rel = (foeAt - shipPos) * FLAT
		if rel.Magnitude > 1 and rel.Magnitude < Helm.range then
			dir, far = rel.Unit, rel.Magnitude
		end
	end
	send("fire", { dir = dir, reach = far })
end

function Helm.strike()
	Corsairs.slash(me)
	send("strike", nil)
end

local function touching(): boolean
	return UserInputService:GetLastInputType() == Enum.UserInputType.Touch
end

local function padding(): boolean
	return string.find(UserInputService:GetLastInputType().Name, "Gamepad") ~= nil
end

function Helm.start(fire: (string, any?) -> ())
	send = fire
	UserInputService.InputChanged:Connect(function(io, used)
		if io.UserInputType == Enum.UserInputType.MouseMovement and drag then
			offset -= io.Delta.X * 0.006
			pitch = math.clamp(pitch - io.Delta.Y * 0.004, -0.75, 0.05)
			manual = 3
		elseif io.UserInputType == Enum.UserInputType.MouseWheel and Helm.on and not used then
			dist = math.clamp(dist - io.Position.Z * 6, 34, 96)
		elseif io.UserInputType == Enum.UserInputType.Touch and Helm.on and not used then
			offset -= io.Delta.X * 0.007
			pitch = math.clamp(pitch - io.Delta.Y * 0.004, -0.75, 0.05)
			manual = 3
		elseif io.KeyCode == Enum.KeyCode.Thumbstick1 then
			stick = if io.Position.Magnitude > 0.18 then Vector2.new(-io.Position.X, io.Position.Y) else Vector2.zero
		elseif io.KeyCode == Enum.KeyCode.Thumbstick2 then
			look = if io.Position.Magnitude > 0.18 then Vector2.new(io.Position.X, io.Position.Y) else Vector2.zero
		end
	end)
	UserInputService.InputBegan:Connect(function(io)
		if io.UserInputType == Enum.UserInputType.MouseButton2 and Helm.on then
			drag = true
			UserInputService.MouseBehavior = Enum.MouseBehavior.LockCurrentPosition
		end
	end)
	UserInputService.InputEnded:Connect(function(io)
		if io.UserInputType == Enum.UserInputType.MouseButton2 and drag then
			drag = false
			UserInputService.MouseBehavior = Enum.MouseBehavior.Default
		end
	end)

	local terrainRay = RaycastParams.new()
	terrainRay.FilterType = Enum.RaycastFilterType.Include
	terrainRay.FilterDescendantsInstances = { workspace.Terrain }
	local scanAt = 0
	local cachedClosest: Model? = nil
	local cachedCloseD = 1e9
	local cachedChar: Model? = nil
	local cachedHrp: BasePart? = nil
	local cachedHum: Humanoid? = nil
	local cachedRigModel: Model? = nil
	local cachedDeck: BasePart? = nil

	RunService:BindToRenderStep("Helm", Enum.RenderPriority.Camera.Value - 1, function(dt)
		local rig = Walkers.own()
		if not sailing or not rig or not rig.model then
			return
		end
		local cam = workspace.CurrentCamera
		local char = me.Character
		if char ~= cachedChar then
			cachedChar = char
			local h = char and char:FindFirstChild("HumanoidRootPart")
			cachedHrp = if h and h:IsA("BasePart") then h else nil
			cachedHum = if char then char:FindFirstChildOfClass("Humanoid") else nil
		end
		if rig.model ~= cachedRigModel then
			cachedRigModel = rig.model
			local d = rig.model:FindFirstChild("Deck")
			cachedDeck = if d and d:IsA("BasePart") then d else nil
		end
		local hrp, hum, deck = cachedHrp, cachedHum, cachedDeck
		if not cam or not hrp or not hrp.Parent or not hum or not deck or not deck.Parent then
			cachedChar = nil
			cachedRigModel = nil
			return
		end
		local now = os.clock()
		local body = rig.body
		shipPos = body.Position
		local lv = body.LookVector
		local heading = math.atan2(-lv.X, -lv.Z)
		local aboard = (hrp.Position - shipPos).Magnitude < 42
		-- sent down to the buried city: let go of the wheel
		if Helm.on and hrp.Position.Y < shipPos.Y - 200 then
			Helm.set(false)
			return
		end
		-- take the wheel as soon as the walker is under us
		if not Helm.on and now - launchedAt < 6 and aboard and rig.mine and not hrp.Anchored then
			Helm.set(true)
		end

		-- Throttle world/tag scans (ships, boarders, crates, figures) to 10 Hz.
		if now >= scanAt then
			scanAt = now + 0.1
			local best: Model?, bestScore = nil, 1e9
			local closest: Model?, closeD = nil, 1e9
			local n = 0
			local ships = workspace:FindFirstChild("Ships")
			local eyes = if Helm.on then aim else (cam.CFrame.LookVector * FLAT).Unit
			if ships then
				for _, m in ships:GetChildren() do
					if
						m:IsA("Model")
						and m ~= rig.model
						and m:GetAttribute("Team") ~= "corsair"
						and not m:GetAttribute("Sinking")
					then
						local d = m:FindFirstChild("Deck")
						if d and d:IsA("BasePart") then
							local rel = (d.Position - shipPos) * FLAT
							local far = rel.Magnitude
							if far < 320 and m:GetAttribute("Team") == "raider" then
								n += 1
							end
							if far < closeD then
								closest, closeD = m, far
							end
							if far < Helm.range + 10 and far > 1 then
								local dot = rel.Unit:Dot(eyes)
								if dot > 0.8 and far * (2 - dot) < bestScore then
									best, bestScore = m, far * (2 - dot)
								end
							end
						end
					end
				end
			end
			Helm.foes = n
			target = best
			cachedClosest = closest
			cachedCloseD = closeD
			-- hold on a walker as its legs go
			if
				foe
				and foe ~= closest
				and foe.Parent
				and foe:GetAttribute("Sinking")
				and foe:GetAttribute("Team") == "raider"
			then
				local d = foe:FindFirstChild("Deck")
				if d and d:IsA("BasePart") and (d.Position - shipPos).Magnitude < 260 then
					fallen, fallenAt = d, now
					under = (d.Position - shipPos).Magnitude < 42
				end
			end
			foe = closest
			foeAt = nil
			local cd = closest and closest:FindFirstChild("Deck")
			if cd and cd:IsA("BasePart") and closest and closest:GetAttribute("Team") == "raider" then
				foeAt = cd.Position
			end

			-- boarders pull you off the wheel, and give it back when they are gone
			boarders = 0
			for _, f in deck:GetChildren() do
				if f:GetAttribute("Team") == "raider" and not f:GetAttribute("Dead") then
					boarders += 1
				end
			end

			-- prompts
			local crate = false
			for _, tag in { "Crate", "Flotsam" } do
				for _, c in CollectionService:GetTagged(tag) do
					if
						c:IsA("BasePart")
						and c:IsDescendantOf(workspace)
						and (c.Position - deck.Position).Magnitude < 93
					then
						crate = true
						break
					end
				end
				if crate then
					break
				end
			end
			VoyageHud.action("haul", crate and aboard)
			VoyageHud.action("grapple", closeD < 78 and aboard)
			VoyageHud.action("breach", Helm.level >= Helm.breachLevel and closeD < 110 and aboard)
			local melee = boarders > 0
			if not aboard then
				for _, f in CollectionService:GetTagged("Figure") do
					local r = f:FindFirstChild("Root")
					local team = f:GetAttribute("Team")
					if
						(team == "raider" or team == "guardian")
						and r
						and r:IsA("BasePart")
						and (r.Position - hrp.Position).Magnitude < 40
					then
						melee = true
						break
					end
				end
			end
			VoyageHud.action("strike", melee and not Helm.on)
			VoyageHud.action("helm", not Helm.on and boarders == 0)
			if boarders > 0 then
				warned = true
				Caption.guide("Boarders! Slash them off the deck", { "LMB" })
			elseif warned then
				warned = false
				Caption.guide(nil)
			end

			-- one line for the first few: what a crawling raider is for
			local ripe = foeAt ~= nil and closeD < 220 and closest ~= nil and closest:GetAttribute("Lame") == true
			if ripe ~= lameShown and boarders == 0 then
				lameShown = ripe
				if ripe and lameTold < 3 then
					lameTold += 1
					Caption.guide("It can barely crawl. Walk over it for double plunder!", { "W" })
				else
					Caption.guide(nil)
				end
			end
		end
		local closest, closeD = cachedClosest, cachedCloseD
		if boarders > 0 and Helm.on then
			Helm.set(false)
			away = 1
		elseif boarders > 0 then
			away = 1
		elseif away > 0 and aboard then
			away -= dt
			if away <= 0 and not hrp.Anchored then
				Helm.set(true)
			end
		end

		-- steering
		local th, st = steerPad.Y + stick.Y, steerPad.X + stick.X
		if Helm.on and not UserInputService:GetFocusedTextBox() then
			local function down(k: Enum.KeyCode): boolean
				return UserInputService:IsKeyDown(k)
			end
			if down(Enum.KeyCode.W) or down(Enum.KeyCode.Up) then
				th += 1
			end
			if down(Enum.KeyCode.S) or down(Enum.KeyCode.Down) then
				th -= 0.4
			end
			if down(Enum.KeyCode.A) or down(Enum.KeyCode.Left) then
				st += 1
			end
			if down(Enum.KeyCode.D) or down(Enum.KeyCode.Right) then
				st -= 1
			end
		end
		if st ~= 0 and th == 0 then
			th = 0.7 -- turning keeps the legs moving
		end
		-- taking the wheel fills the canvas: heard once per push, not on every tap
		idle = if math.abs(th) > 0.5 then 0 else idle + dt
		if idle > 1.5 then
			slack = true
		elseif idle == 0 and slack then
			slack = false
			Sfx.play("sail")
		end
		sent += dt
		if sent > 0.09 then
			sent = 0
			if th ~= 0 or st ~= 0 then
				stillSteering = true
				send("steer", { throttle = math.clamp(th, -0.4, 1), steer = math.clamp(st, -1, 1) })
			elseif stillSteering then
				stillSteering = false
			end
		end

		if Helm.on then
			hrp.CFrame = body * CN(0, deck.Size.Y / 2 + hum.HipHeight + hrp.Size.Y / 2, rig.spec.l / 2 - 8.6)
			hrp.AssemblyLinearVelocity = Vector3.zero
			hrp.AssemblyAngularVelocity = Vector3.zero

			-- camera
			if look.Magnitude > 0 then
				offset -= look.X * dt * 2.4
				pitch = math.clamp(pitch + look.Y * dt * 1.4, -0.75, 0.05)
				manual = 2.5
			end
			manual = math.max(0, manual - dt)
			local wantOffset, wantPitch, wantDist, wantPan = 0.42 * side, -0.2, dist, 0.06 * side
			local near = closest and closest:FindFirstChild("Deck")
			if near and near:IsA("BasePart") and closeD < 270 then
				-- stand on the far side so both hulls share the frame
				local rel = near.Position - shipPos
				local bearing = wrap(math.atan2(-rel.X, -rel.Z) - heading)
				local s = if bearing >= 0 then 1 else -1
				if s ~= side and math.abs(bearing) > 0.4 and math.abs(bearing) < 2.7 then
					side = s
				end
				wantOffset = wrap(bearing - side * 0.62)
				wantPan = side * 0.27
				wantPitch = -0.2
				wantDist = dist - 4 + math.clamp(closeD - 90, 0, 60) * 0.12
			end
			local dying = fallen and fallen.Parent and now - fallenAt < (if under then 2 else 3.6)
			if dying and under then
				-- off the quarter and above the bones: our hull climbing over theirs
				wantOffset, wantPan, wantPitch, wantDist = side * 0.8, 0, -0.24, 62
			elseif dying then
				-- side on to the pair of them: the winner and the one folding up
				local rel = (fallen :: BasePart).Position - shipPos
				local across = wrap(math.atan2(-rel.X, -rel.Z) - heading)
				local a, b = wrap(across + 1.15 - offset), wrap(across - 1.15 - offset)
				wantOffset = offset + (if math.abs(a) < math.abs(b) then a else b)
				wantPan, wantPitch, wantDist = 0, -0.2, 44 + math.min(rel.Magnitude, 220) * 0.52
			end
			if manual <= 0 then
				offset += wrap(wantOffset - offset) * math.min(1, dt * (if dying then 3.4 else 2.2))
				pitch += (wantPitch - pitch) * math.min(1, dt * 2)
			end
			pan += (wantPan - pan) * math.min(1, dt * 2)
			back += (wantDist - back) * math.min(1, dt * 3)
			local goal = heading + offset
			if not focus then
				yaw = goal
				focus = shipPos
			end
			yaw += wrap(goal - yaw) * math.min(1, dt * 7)
			local f0 = focus :: Vector3
			-- swing over to the falling walker, then ease home
			local since = now - fallenAt
			if dying and fallen and not under then
				f0 = f0:Lerp(shipPos:Lerp(fallen.Position, 0.52), 1 - math.exp(-dt * 7))
			else
				f0 = f0:Lerp(shipPos, 1 - math.exp(-dt * math.clamp((since - 3.6) * 4 + 2, 3, 14)))
			end
			focus = f0
			local rot = CA(0, yaw, 0) * CA(pitch, 0, 0)
			local at = f0 + V(0, 11, 0)
			local pos = at - rot.LookVector * back
			local hit = workspace:Raycast(pos + V(0, 60, 0), V(0, -90, 0), terrainRay)
			if hit and pos.Y < hit.Position.Y + 5 then
				pos = V(pos.X, hit.Position.Y + 5, pos.Z)
			end
			cam.CameraType = Enum.CameraType.Scriptable
			cam.CFrame = CN(pos) * CA(0, yaw + pan, 0) * CA(pitch, 0, 0)
			cam.Focus = CN(at)

			-- aim
			local best2 = target and target:FindFirstChild("Deck")
			if touching() or padding() then
				local d = cam.CFrame.LookVector * FLAT
				aim = d.Unit
				reach = 170
				if best2 and best2:IsA("BasePart") then
					local rel = (best2.Position - shipPos) * FLAT
					aim, reach = rel.Unit, rel.Magnitude
				end
			else
				local m = UserInputService:GetMouseLocation()
				local r = cam:ViewportPointToRay(m.X, m.Y)
				local y = shipPos.Y - 2
				local k = if r.Direction.Y < -0.01 then (y - r.Origin.Y) / r.Direction.Y else 400
				local p = r.Origin + r.Direction * math.clamp(k, 10, 600)
				local rel = (p - shipPos) * FLAT
				if rel.Magnitude > 4 then
					aim = rel.Unit
					reach = math.clamp(rel.Magnitude, 40, Helm.range)
				end
				if best2 and best2:IsA("BasePart") then
					reach = ((best2.Position - shipPos) * FLAT).Magnitude
				end
			end
		end
		local c = cam.CFrame.LookVector
		Plate.step(if foeAt and closeD < 260 then (target or closest) else nil, target ~= nil)
		VoyageHud.step({
			ship = rig.model,
			pos = shipPos,
			yaw = math.atan2(-c.X, -c.Z),
			aiming = Helm.on and not Helm.blocked,
			target = target,
		})
	end)
end

return Helm
