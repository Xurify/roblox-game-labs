--!strict
-- Client entry: raises the curtain, builds the interface, and wires remotes and input together.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local CollectionService = game:GetService("CollectionService")
local StarterGui = game:GetService("StarterGui")
local UserInputService = game:GetService("UserInputService")

local Client = script.Parent
local Screen = require(Client:WaitForChild("Kit", 10).Screen)
-- a flat page of sky from the very first frame, until the painted cover is ready
local sheet = Screen.layer("FirstPage", 59, true)
local flat = Instance.new("Frame")
flat.Size = UDim2.fromScale(1, 1)
flat.BorderSizePixel = 0
flat.BackgroundColor3 = Color3.fromRGB(96, 208, 200)
flat.Parent = sheet
Screen.hideCore()
Screen.closeChat()
task.spawn(function()
	for _ = 1, 20 do
		if pcall(StarterGui.SetCoreGuiEnabled, StarterGui, Enum.CoreGuiType.PlayerList, false) then
			break
		end
		task.wait(0.25)
	end
end)

local _shared = ReplicatedStorage:WaitForChild("Shared", 10)
local Config = require(ReplicatedStorage.Shared.Config)
local Remotes = ReplicatedStorage:WaitForChild("Remotes", 10) :: Folder
local Intent = Remotes:WaitForChild("Intent", 10) :: RemoteEvent
local State = Remotes:WaitForChild("State", 10) :: RemoteEvent
local FxRemote = Remotes:WaitForChild("Fx", 10) :: RemoteEvent
local Announce = Remotes:WaitForChild("Announce", 10) :: RemoteEvent
local Zip = Remotes:WaitForChild("Zip", 10) :: RemoteEvent
local TesterRemote = Remotes:WaitForChild("Tester", 10) :: RemoteEvent

local Audio = require(Client.Audio)
local Fx = require(Client.Fx)
local Helm = require(Client.Helm)
local Motion = require(Client.Kit.Motion)
local Sfx = require(Client.Kit.Sfx)
local TesterUi = require(Client.TesterUi)
local Theme = require(Client.Theme)
local Desert = require(Client.Look.Desert)
local Chalk = require(Client.Look.Chalk)
local Scene = require(Client.Look.Scene)
local Walkers = require(Client.Look.Walkers)
local Caption = require(Client.Ui.Caption)
local Haul = require(Client.Ui.Haul)
local Menu = require(Client.Ui.Menu)
local PortHud = require(Client.Ui.PortHud)
local Prompt = require(Client.Ui.Prompt)
local Title = require(Client.Ui.Title)
local VoyageHud = require(Client.Ui.VoyageHud)

local player = Players.LocalPlayer

local latest: any = nil
local sailing = false
local curtain = true
local launching = 0

local function send(action: string, payload: any?)
	Intent:FireServer(action, payload)
end

Theme.start()
Title.raise()
sheet:Destroy()
task.spawn(function()
	Fx.start(Scene.start(Fx.jobs()))
end)

local function setSail()
	if sailing or os.clock() - launching < 2 then
		return
	end
	launching = os.clock()
	Menu.close()
	send("sail", nil)
end

local portCanvas = Theme.canvas("Port", 10)
local seaCanvas = Theme.canvas("Voyage", 11)
local wordCanvas = Theme.canvas("Captions", 20)
local menuCanvas = Theme.canvas("Menu", 30, true)
local haulCanvas = Theme.canvas("Haul", 40, true)
PortHud.create(portCanvas, setSail, function()
	Menu.toggle("log")
end)
VoyageHud.create(seaCanvas, {
	send = function(action: string, payload: any?)
		if action == "strike" then
			Helm.strike()
		else
			send(action, payload)
		end
	end,
	setSteer = Helm.steer,
	fire = function()
		Helm.fire()
	end,
	grapple = function()
		send("grapple", nil)
	end,
	helm = Helm.toggle,
})
Caption.create(wordCanvas)
Menu.create(menuCanvas, send)
Haul.create(haulCanvas, setSail)
PortHud.show(false)
VoyageHud.show(false)
local toggleTester: () -> () = function() end
if RunService:IsStudio() then
	toggleTester = TesterUi.create(Theme.canvas("Tester", 70), TesterRemote)
end
Prompt.start()
Helm.start(send)
Audio.start()

local function dress()
	local busy = Menu.current ~= nil or Haul.open
	PortHud.show(not curtain and not sailing and not busy)
	VoyageHud.show(not curtain and sailing and not busy)
	Prompt.hide(busy or curtain or (sailing and Helm.on))
	Helm.blocked = busy
end
Helm.changed = dress
Menu.onOpen = function()
	dress()
end

local guided = 0
local shootTill: number? = nil
-- Back in port the view starts where the title left it: over the captain's shoulder, down the harbour.
local function ashore()
	task.spawn(function()
		local till = os.clock() + 2
		while os.clock() < till do
			local char = player.Character
			local root = char and char:FindFirstChild("HumanoidRootPart")
			if root and root:IsA("BasePart") and math.abs(root.Position.X) < 200 then
				task.wait(0.1)
				local h = root.CFrame
				workspace.CurrentCamera.CFrame =
					CFrame.lookAt((h * CFrame.new(0, 5.4, 13)).Position, (h * CFrame.new(0, 4.6, -30)).Position)
				return
			end
			task.wait()
		end
	end)
end
local indoors = false
local function launch()
	Helm.sail(true)
	local own = Walkers.own()
	if own then
		Walkers.rear(own, 1.1)
	end
	Motion.kickFov(14)
	Sfx.play("cast_off")
	guided = 1
	task.delay(1.2, function()
		if sailing then
			Caption.guide("Steer the walker", { "W", "A", "S", "D" })
		end
	end)
end

-- Where the next SET SAIL puts you down.
local function landfall(n: any): Vector3?
	local sector = (Config.Sectors :: { [string]: any })[tostring(n.sector)]
	if not sector then
		return nil
	end
	local x, z = tonumber(n.x) or 0, tonumber(n.z) or 180 - sector.size / 2
	return Vector3.new(sector.center.x + x, 0, sector.center.z + z)
end

State.OnClientEvent:Connect(function(s: any)
	if typeof(s) ~= "table" then
		return
	end
	latest = s
	Chalk.write(s.loop)
	local v = s.voyage
	Desert.hold = if v then nil else landfall(s.loop.next)
	Walkers.ownId = tonumber(v and v.shipId or s.shipId) or 0
	Helm.level = tonumber(s.renown and s.renown.level) or 1
	Helm.breachLevel = Config.Renown.BreachLevel
	Helm.range = tonumber(s.stats and s.stats.cannonRange) or 176
	PortHud.update(s)
	Menu.update(s)
	if v then
		local barrels = tonumber(s.stats and s.stats.barrels) or 1
		VoyageHud.update(v, math.floor(2 + barrels))
	end
	if (v ~= nil) ~= sailing then
		sailing = v ~= nil
		Menu.close()
		if sailing then
			launch()
		else
			Helm.sail(false)
			VoyageHud.stormy = false
			Caption.guide(nil)
			ashore()
		end
		dress()
	end
end)

FxRemote.OnClientEvent:Connect(function(kind: string, data: any)
	if typeof(data) ~= "table" then
		return
	end
	if kind == "toast" then
		Caption.note(tostring(data.text or ""), data.tone)
	elseif kind == "panel" and typeof(data.name) == "string" then
		if not Haul.open and not curtain then
			Menu.open(data.name)
		end
	elseif kind == "haul" then
		if data.outcome == "extracted" then
			Haul.home()
		end
		task.delay(if data.outcome == "extracted" then 1.5 else 0.6, function()
			Menu.close()
			Haul.show(data)
			dress()
		end)
	elseif kind == "rival" then
		Caption.duel(tostring(data.name), tonumber(data.them) or 0, tonumber(data.you) or 0, data.sunk == true)
	elseif kind == "reclaim" then
		Caption.shout("MINE AGAIN!", Theme.C.saffron, 1.6, true)
		-- the word has the screen first; on a phone the two would share the same corner
		task.delay(
			1.7,
			Caption.note,
			string.format("%s of cargo back in the hold", Theme.number(data.value or 0)),
			"gold",
			"crate"
		)
		Sfx.play("reclaim")
	elseif kind == "levelup" then
		Haul.level(data)
	else
		Fx.handle(kind, data)
	end
end)

Announce.OnClientEvent:Connect(function(data: any)
	if typeof(data) == "table" and typeof(data.text) == "string" then
		Caption.news(data.text, data.tone)
	end
end)

Zip.OnClientEvent:Connect(function(data: any)
	if typeof(data) ~= "table" then
		return
	end
	local home = data.shipId == Walkers.ownId
	Helm.set(false)
	Fx.zipToShip(data)
	if home then
		task.delay((tonumber(data.duration) or 0.45) + 0.1, Helm.set, true)
	end
end)

-- input
local KC = Enum.KeyCode
UserInputService.InputBegan:Connect(function(io: InputObject, used: boolean)
	local k = io.KeyCode
	if k == KC.F2 and RunService:IsStudio() then
		toggleTester()
		return
	end
	if curtain or UserInputService:GetFocusedTextBox() then
		return
	end
	if k == KC.Tab or k == KC.ButtonSelect then
		if not Haul.open then
			Menu.toggle("log")
		end
		return
	end
	if k == KC.Escape or k == KC.ButtonB then
		if Menu.current then
			Menu.close()
			return
		elseif Haul.open then
			Haul.close()
			return
		end
	end
	if Haul.open and (k == KC.F or k == KC.ButtonA) then
		Haul.again()
		return
	end
	if Menu.current or Haul.open then
		return
	end
	if VoyageHud.offering() and (k == KC.One or k == KC.DPadLeft) then
		VoyageHud.choose(true)
		return
	elseif VoyageHud.offering() and (k == KC.Two or k == KC.DPadRight) then
		VoyageHud.choose(false)
		return
	end
	if not sailing then
		if k == KC.F or k == KC.ButtonY then
			setSail()
		elseif k == KC.C and not used then
			send("emote", nil)
		end
		return
	end
	if io.UserInputType == Enum.UserInputType.MouseButton1 then
		if used then
			return
		end
		if Helm.on then
			Helm.fire(true)
		else
			Helm.strike()
		end
	elseif k == KC.F or k == KC.Space or k == KC.ButtonR2 then
		if Helm.on or k ~= KC.Space then
			Helm.fire()
		end
	elseif k == KC.Q or k == KC.ButtonX then
		Helm.strike()
	elseif k == KC.G or k == KC.ButtonL2 then
		send("grapple", nil)
	elseif k == KC.B then
		send("breach", nil)
	elseif k == KC.E or k == KC.ButtonA then
		send("salvage", nil)
	elseif k == KC.H then
		send("autopilot", nil)
	elseif k == KC.R or k == KC.ButtonY then
		Helm.toggle()
	elseif k == KC.C then
		send("emote", nil)
	end
end)

-- tension, wind and the opening lessons
local acc = 0
local lastBusy: boolean? = nil
local wasAshore = false
RunService.Heartbeat:Connect(function(dt: number)
	acc += dt
	if acc < 0.4 then
		return
	end
	acc = 0
	local busy = Menu.current ~= nil or Haul.open
	if busy ~= lastBusy then
		lastBusy = busy
		dress()
	end
	if not sailing then
		if not wasAshore then
			wasAshore = true
			Audio.mood(0)
			Audio.wind(0.1, 0.55)
			Audio.storm(0, false)
		end
		return
	end
	wasAshore = false
	Audio.mood(if Helm.foes > 0 then 2 else 1)
	local own = Walkers.own()
	local speed = if own then own.vel.Magnitude else 0
	Audio.wind(0.12 + speed * 0.004, 0.55 + speed * 0.006, speed)
	local voy = latest and latest.voyage
	local stormIn = if voy and voy.storm then 0 else tonumber(voy and voy.stormIn)
	local hall = voy ~= nil and voy.inVault == true
	if hall ~= indoors then
		indoors = hall
		Sfx.place(if hall then "hall" else "canyon")
	end
	Audio.storm(if stormIn then math.clamp(1 - stormIn / 60, 0, 1) else 0, stormIn == 0)
	local moved = UserInputService:IsKeyDown(KC.W)
		or UserInputService:IsKeyDown(KC.A)
		or UserInputService:IsKeyDown(KC.D)
	-- one instruction at a time: once there is something to haul in, that is the next thing to do
	if guided == 1 and (moved or Helm.foes > 0 or VoyageHud.asks("haul")) then
		guided = 2
		Caption.guide(nil)
	end
	if guided == 2 and Helm.foes > 0 then
		guided = 3
		Caption.guide("Point at the raider and fire the broadside", { "LMB" })
		shootTill = os.clock() + 7
	end
	if shootTill and (Helm.foes == 0 or os.clock() > shootTill) then
		shootTill = nil
		Caption.guide(nil)
	end
end)

task.spawn(function()
	while true do
		task.wait(0.1)
		local own = sailing and Walkers.own()
		if own then
			local pos = own.last.Position
			Desert.part(pos)
			local hulk = CollectionService:GetTagged("OwnWreck")[1]
			Audio.hum(if hulk and hulk:IsA("BasePart") then (hulk.Position - pos).Magnitude else nil)
		end
	end
end)

-- Ashore the captain stands a little left, so the harbour is the picture and not the back of a coat.
local shoulder = 4.2
RunService:BindToRenderStep("Shoulder", Enum.RenderPriority.Camera.Value + 1, function(dt)
	local cam = workspace.CurrentCamera
	if curtain or cam.CameraType ~= Enum.CameraType.Custom then
		return
	end
	local want = if sailing then 2 else 4.2
	shoulder += (want - shoulder) * math.min(1, dt * 4)
	cam.CFrame *= CFrame.new(shoulder, shoulder * 0.2, 0)
end)

-- What happened while you were gone: one line, once a visit, and only when the cover is off.
local greeted = 0
local function greet()
	local s = latest
	if curtain or not s or s.visit == greeted then
		return
	end
	greeted = s.visit
	if s.back then
		Caption.news(s.back)
	end
	if s.today and s.loop.known then
		Caption.note(
			string.format(
				"Day %d ashore: +%d scrap%s",
				s.today.day,
				s.today.scrap,
				if s.today.charm then " and a Mirage Charm" else ""
			),
			"gold",
			"scrap"
		)
	end
end
State.OnClientEvent:Connect(greet)

-- curtain
local function home(): CFrame
	local char = player.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	if hrp and hrp:IsA("BasePart") then
		return hrp.CFrame
	end
	return CFrame.lookAt(Vector3.new(86, 4, 2), Vector3.new(200, 4, 2))
end
Title.run(function()
	return Scene.ready and latest ~= nil and player.Character ~= nil
end, function(): (string, boolean)
	local n = latest.loop.next
	local line = if n.kind == "wreck"
		then string.format(
			"Your wreck: %s of cargo, about %d m %s",
			Theme.number(n.value),
			math.round(n.away / 50) * 50,
			n.bearing
		)
		else "Raid, haul, get home rich"
	return line, latest.loop.known == true
end, function(t: number): CFrame
	local h = home()
	local e = math.clamp(t / 3, 0, 1)
	e = 1 - (1 - e) ^ 3
	local from = CFrame.lookAt((h * CFrame.new(-46, 30, 44)).Position, (h * CFrame.new(6, 22, -160)).Position)
	local to = CFrame.lookAt((h * CFrame.new(4.2, 6.4, 13)).Position, (h * CFrame.new(4.2, 5.9, -30)).Position)
	return from:Lerp(to, e)
end, function(what: string)
	if what == "sail" then
		setSail()
		local t0 = os.clock()
		while not sailing and os.clock() - t0 < 2.5 do
			task.wait()
		end
		curtain = false
		dress()
	end
end, function()
	curtain = false
	workspace.CurrentCamera.CameraType = Enum.CameraType.Custom
	Motion.setFov(70, 0.2)
	dress()
	greet()
end)

print(string.format("[%s] client ready %s", Config.Title, Config.Build))
