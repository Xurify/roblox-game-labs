--!strict
-- Client entry point: binds remotes, soft lock-on targeting, touch/PC/gamepad input,
-- auto-deploy countdown on first session, game feel FX, and Studio Tester Panel.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared", 10)
local Config = require(Shared:WaitForChild("Config", 10))
local Remotes = assert(ReplicatedStorage:WaitForChild("Remotes", 10), "Missing Remotes")
local ActionRemote = assert(Remotes:WaitForChild("Action", 10), "Missing Action") :: RemoteEvent
local PushRemote = assert(Remotes:WaitForChild("Push", 10), "Missing Push") :: RemoteEvent
local SnapshotRemote = assert(Remotes:WaitForChild("Snapshot", 10), "Missing Snapshot") :: UnreliableRemoteEvent

local Theme = require(script.Parent:WaitForChild("Theme", 10))
local Fx = require(script.Parent:WaitForChild("Fx", 10))
local Hud = require(script.Parent:WaitForChild("Hud", 10))
local TesterPanel = require(script.Parent:WaitForChild("TesterPanel", 10))

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui", 10) :: PlayerGui

local mode = "lodge" -- "lodge" | "active" | "results"
local mySide = "hunter"
local myRole = "Striker"
local firing = false
local lastSnap: any = nil
local autoDeployLeft: number? = nil
local autoDeployCancelled = false
local autoDeployStarted = false

local function send(payload: any)
	ActionRemote:FireServer(payload)
end

local testerHandle: TesterPanel.Handle? = nil

local hud = Hud.create(playerGui, {
	send = send,
	onFireDown = function()
		firing = true
		if mode ~= "active" then
			send({ action = "fire" })
		elseif mySide == "monster" then
			send({ action = "attack" })
		end
	end,
	onFireUp = function()
		firing = false
		if mode == "active" then
			send({ action = if mySide == "monster" then "stopAttack" else "stopFire" })
		end
	end,
	onJet = function()
		if mySide == "monster" then
			send({ action = "eat" })
		else
			send({ action = "jet" })
		end
	end,
	onAbility = function(name: string)
		if mySide == "monster" then
			local m = lastSnap and lastSnap.monsters and lastSnap.monsters[1]
			if name == "Burrow" and m and m.canEvolve then
				send({ action = "evolve" })
				return
			end
			local cam = workspace.CurrentCamera
			local char = player.Character
			local hrp = char and char:FindFirstChild("HumanoidRootPart")
			if name == "Pounce" and cam and hrp and hrp:IsA("BasePart") then
				local look = cam.CFrame.LookVector
				local flat = Vector3.new(look.X, 0, look.Z)
				if flat.Magnitude > 0.05 then
					flat = flat.Unit
				end
				local origin = Config.Arena.Origin
				local target = hrp.Position + flat * 32
				send({
					action = "ability",
					name = "Pounce",
					at = { x = target.X - origin.x, z = target.Z - origin.z },
				})
				return
			end
		end
		send({ action = "ability", name = name })
	end,
	onToggleTester = function()
		if testerHandle then
			testerHandle.toggle()
		end
	end,
	onCancelAutoDeploy = function()
		autoDeployCancelled = true
		autoDeployLeft = nil
	end,
})

testerHandle = TesterPanel.create(hud.gui, send)

local function arenaWorld(x: number, z: number, y: number?): Vector3
	return Vector3.new(Config.Arena.Origin.x + x, Config.Arena.Origin.y + (y or 4), Config.Arena.Origin.z + z)
end

-- Soft lock-on: picks the nearest monster inside camera cone (crystals win ties!).
local function pickTarget(): (string?, boolean, Vector2?, string?)
	local snap = lastSnap
	local cam = workspace.CurrentCamera
	local char = player.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	if snap == nil or cam == nil or hrp == nil or not hrp:IsA("BasePart") then
		return nil, false, nil, nil
	end
	local bestId: string? = nil
	local bestScore = -1
	local bestScreen: Vector2? = nil
	local bestLabel: string? = nil
	local aimCrystal = false
	for _, m in snap.monsters or {} do
		if not m.burrowed and not m.stealth then
			local worldPos = arenaWorld(m.x, m.z, 5)
			local delta = worldPos - hrp.Position
			local dist = delta.Magnitude
			if dist <= Config.Hunter.LockRange then
				local dot = cam.CFrame.LookVector:Dot(delta.Unit)
				if dot >= Config.Hunter.FireCone or dist < 24 then
					local score = dot * 100 - dist * 0.4
					if score > bestScore then
						bestScore = score
						bestId = m.id
						aimCrystal = (m.stage >= 3 and m.crystals > 0)
						local v, onScreen = cam:WorldToViewportPoint(worldPos)
						if onScreen then
							bestScreen = Vector2.new(v.X, v.Y)
						end
						bestLabel = if aimCrystal then "CRYSTAL LOCK" else string.upper(m.species)
					end
				end
			end
		end
	end
	return bestId, aimCrystal, bestScreen, bestLabel
end

PushRemote.OnClientEvent:Connect(function(msg: any)
	if type(msg) ~= "table" then
		return
	end
	local kind = msg.kind
	if kind == "profile" then
		hud.updateProfile(msg)
		-- H1: First session auto-deploys after 3 s (cancelable!) so action starts within 10 s
		if not autoDeployStarted and mode == "lodge" and (msg.matches or 0) == 0 then
			autoDeployStarted = true
			autoDeployLeft = Config.Match.DeployCountdown
		end
	elseif kind == "joinedMatch" then
		autoDeployLeft = nil
		mode = "active"
		mySide = msg.side or "hunter"
		myRole = msg.role or "Striker"
		hud.setMode("active", mySide, myRole)
		hud.showAnnouncement(
			string.format("DEPLOYED AS %s%s", string.upper(myRole), if msg.bloodMoon then " • BLOOD MOON" else ""),
			Theme.Amber
		)
	elseif kind == "returnedToLodge" then
		mode = "lodge"
		firing = false
		lastSnap = nil
		hud.setMode("lodge")
		hud.setReticle(nil)
	elseif kind == "results" then
		mode = "results"
		firing = false
		hud.setReticle(nil)
		hud.showResults(msg)
	elseif kind == "toast" then
		hud.showToast(tostring(msg.text), Theme.toColor3(msg.color))
	elseif kind == "announce" then
		hud.showAnnouncement(tostring(msg.text), Theme.toColor3(msg.color))
	elseif kind == "jetApproved" then
		Fx.jetBurst(tonumber(msg.power) or Config.Hunter.JetPower)
	elseif kind == "dummyHit" then
		Fx.cameraKick(1.6, 0.06)
		local world = workspace:FindFirstChild("PrimalHuntWorld")
		local lodge = world and world:FindFirstChild("EmberwoodLodge")
		local dummy = lodge and lodge:FindFirstChild("PracticeDummy")
		local body = dummy and dummy:FindFirstChild("Body")
		local char = player.Character
		local hrp = char and char:FindFirstChild("HumanoidRootPart")
		if body and body:IsA("BasePart") then
			Fx.popup(body.Position, "-" .. tostring(msg.damage or 18), Theme.Gold)
			if hrp and hrp:IsA("BasePart") then
				Fx.spawnTracer(hrp.Position, body.Position, Theme.Amber)
			end
		end
	elseif kind == "fx" and msg.ev then
		local ev = msg.ev
		if ev.kind == "crystal" then
			Fx.cameraKick(4.5, 0.12)
		elseif ev.kind == "orbitalHit" or ev.kind == "pounce" then
			Fx.cameraKick(3.2, 0.09)
		end
	end
end)

SnapshotRemote.OnClientEvent:Connect(function(snap: any)
	lastSnap = snap
	if mode == "active" then
		hud.updateSnapshot(snap, player.UserId, mySide, myRole, nil)
	end
end)

-- Keyboard & Gamepad controls
UserInputService.InputBegan:Connect(function(input, processed)
	if input.KeyCode == Enum.KeyCode.F2 then
		if testerHandle then
			testerHandle.toggle()
		end
		return
	end
	if processed then
		return
	end
	if
		input.UserInputType == Enum.UserInputType.MouseButton1
		or input.KeyCode == Enum.KeyCode.F
		or input.KeyCode == Enum.KeyCode.ButtonR2
	then
		firing = true
		if mode ~= "active" then
			send({ action = "fire" })
		elseif mySide == "monster" then
			send({ action = "attack" })
		end
	elseif input.KeyCode == Enum.KeyCode.LeftShift or input.KeyCode == Enum.KeyCode.ButtonL2 then
		if mySide == "monster" then
			send({ action = "eat" })
		else
			send({ action = "jet" })
		end
	elseif input.KeyCode == Enum.KeyCode.Q or input.KeyCode == Enum.KeyCode.ButtonX then
		if mySide == "monster" then
			send({ action = "ability", name = "Pounce" })
		elseif myRole == "Snarer" then
			send({ action = "ability", name = "Dome" })
		elseif myRole == "Mender" then
			send({ action = "ability", name = "Heal" })
		elseif myRole == "Warden" then
			send({ action = "ability", name = "Shield" })
		else
			send({ action = "ability", name = "Guard" })
		end
	elseif input.KeyCode == Enum.KeyCode.E or input.KeyCode == Enum.KeyCode.ButtonY then
		if mySide == "monster" then
			send({ action = "ability", name = "Breath" })
		elseif myRole == "Warden" then
			send({ action = "ability", name = "Orbital" })
		end
	elseif input.KeyCode == Enum.KeyCode.R or input.KeyCode == Enum.KeyCode.ButtonB then
		if mySide == "monster" then
			local m = lastSnap and lastSnap.monsters and lastSnap.monsters[1]
			if m and m.canEvolve then
				send({ action = "evolve" })
			else
				send({ action = "ability", name = "Burrow" })
			end
		end
	end
end)

UserInputService.InputEnded:Connect(function(input)
	if
		input.UserInputType == Enum.UserInputType.MouseButton1
		or input.KeyCode == Enum.KeyCode.F
		or input.KeyCode == Enum.KeyCode.ButtonR2
	then
		firing = false
		if mode == "active" then
			send({ action = if mySide == "monster" then "stopAttack" else "stopFire" })
		end
	end
end)

local fireAccum = 0
RunService.Heartbeat:Connect(function(dt: number)
	if autoDeployLeft ~= nil and not autoDeployCancelled and mode == "lodge" then
		autoDeployLeft = (autoDeployLeft :: number) - dt
		hud.setAutoDeploy(autoDeployLeft)
		if (autoDeployLeft :: number) <= 0 then
			autoDeployLeft = nil
			hud.setAutoDeploy(nil)
			send({ action = "deploy" })
		end
	elseif autoDeployCancelled then
		hud.setAutoDeploy(nil)
	end

	if mode ~= "active" or mySide ~= "hunter" then
		hud.setReticle(nil)
		return
	end

	local targetId, aimCrystal, screenPos, label = pickTarget()
	hud.setReticle(screenPos, label, if aimCrystal then Theme.Teal else Theme.Gold)

	if firing then
		fireAccum += dt
		if fireAccum >= 0.14 then
			fireAccum = 0
			send({ action = "fire", target = targetId, aimCrystal = aimCrystal })
			if targetId and lastSnap then
				local char = player.Character
				local hrp = char and char:FindFirstChild("HumanoidRootPart")
				for _, m in lastSnap.monsters or {} do
					if m.id == targetId and hrp and hrp:IsA("BasePart") then
						Fx.spawnTracer(
							hrp.Position,
							arenaWorld(m.x, m.z, 5),
							if aimCrystal then Theme.Teal else Theme.Amber
						)
						Fx.cameraKick(0.8, 0.04)
					end
				end
			end
		end
	end
end)

send({ action = "sync" })
print(string.format("[%s] client ready %s", Config.Title, Config.Build))
