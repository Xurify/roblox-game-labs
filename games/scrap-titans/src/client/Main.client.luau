--!strict
-- Client entry point: dresses the world, opens the box, and routes server news to the right screen.
-- The server stays authoritative; everything here sends intents.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

-- Wait for Shared and Remotes with timeouts before requiring modules (no infinite yields).
ReplicatedStorage:WaitForChild("Shared", 10)
local Remotes = ReplicatedStorage:WaitForChild("Remotes", 10) :: Instance
local Config = require(ReplicatedStorage.Shared.Config)
local driveRemote = Remotes:WaitForChild("Drive", 10) :: UnreliableRemoteEvent
local actionRemote = Remotes:WaitForChild("Action", 10) :: RemoteEvent
local testerRemote = Remotes:WaitForChild("Tester", 10) :: RemoteEvent
local syncRemote = Remotes:WaitForChild("Sync", 10) :: RemoteEvent
local fxRemote = Remotes:WaitForChild("Fx", 10) :: RemoteEvent
local noticeRemote = Remotes:WaitForChild("Notice", 10) :: RemoteEvent

local Audio = require(script.Parent.Audio)
local Bay = require(script.Parent.Ui.Bay)
local Box = require(script.Parent.Ui.Box)
local CameraDrive = require(script.Parent.CameraDrive)
local Fx = require(script.Parent.Fx)
local Garage = require(script.Parent.Ui.Garage)
local Hub = require(script.Parent.Ui.Hub)
local Hud = require(script.Parent.Ui.Hud)
local Menu = require(script.Parent.Ui.Menu)
local News = require(script.Parent.Ui.News)
local ClimbEnd = require(script.Parent.Ui.ClimbEnd)
local ClimbHud = require(script.Parent.Ui.ClimbHud)
local Lobby = require(script.Parent.Scene.Lobby)
local Pick = require(script.Parent.Ui.Pick)
local Proving = require(script.Parent.Ui.Proving)
local Results = require(script.Parent.Ui.Results)
local Hero = require(script.Parent.Mech.Hero)
local Cockpit = require(script.Parent.Mech.Cockpit)
local Rig = require(script.Parent.Mech.Rig)
local Bail = require(script.Parent.Mech.Bail)
local Scene = require(script.Parent.Scene)
local Screen = require(script.Parent.Kit.Screen)
local Tester = require(script.Parent.Ui.Tester)
local Title = require(script.Parent.Ui.Title)

local player = Players.LocalPlayer

local function sendAction(action: string, payload: { [string]: any }?)
	actionRemote:FireServer(action, payload)
end

Screen.hideCore()
Screen.chat(false)
Audio.start()
Audio.intensity(0.2)
Title.init()
CameraDrive.cine(Title.view)
task.spawn(Scene.start)
task.spawn(Rig.start)
Fx.init()
CameraDrive.init(driveRemote)
CameraDrive.OnGrab = function()
	sendAction("grab")
end
CameraDrive.OnView = function(inside: boolean)
	sendAction("view", { inside = inside })
end
ClimbHud.OnLeave = function()
	sendAction("bay")
end
ClimbHud.OnTold = function()
	sendAction("told")
end
News.init()
News.quiet(true)
Hud.init()
ClimbHud.init()
Hub.init(sendAction)
Hero.start()
Menu.init(sendAction)
Garage.init(sendAction)
Bay.init(sendAction)
Proving.init(sendAction)
Lobby.OnGate = Bay.gate
Tester.init(testerRemote)

local mode = "none"
local pending: { [string]: any }? = nil
local results: { [string]: any }? = nil
local ending: { [string]: any }? = nil
local welcome: { [string]: any }? = nil
local center = Vector3.zero

-- A slow pass around the emptied arena while the results card is up.
local function lap(t: number): (CFrame, number?)
	local a = t * 0.05 + 0.6
	return CFrame.lookAt(center + Vector3.new(math.sin(a) * 112, 34, math.cos(a) * 112), center + Vector3.new(0, 16, 0)),
		58
end

local function enter(payload: { [string]: any })
	local new = tostring(payload.mode or "hub")
	local was = mode
	mode = new
	local mechId = if type(payload.mech) == "number" then payload.mech :: number else nil
	local function swap()
		if payload.mode ~= mode then
			return
		end
		Menu.close(true)
		if new ~= "results" then
			Results.hide()
		end
		if new ~= "hub" then
			News.put()
		end
		if new ~= "climbend" then
			ClimbEnd.hide()
		end
		Pick.hide()
		Screen.chat(new == "hub" or new == "bay")
		Screen.players(new == "bay")
		Fx.Solo = new == "climb"
		ClimbHud.show(new == "climb")
		Bay.show(new == "bay")
		Proving.show(new == "climb" and payload.test == true)
		CameraDrive.cine(nil)
		CameraDrive.setMode(new, mechId)
		player:SetAttribute("Team", payload.team)
		if typeof(payload.at) == "Vector3" then
			center = payload.at :: Vector3
			Scene.setCenter(center)
		end
		Garage.show(new == "garage")
		Hud.setMode(new, if type(payload.rival) == "string" then payload.rival else nil)
		Hub.setMech(mechId)
		Hub.show(new == "hub")
		Hub.purse(new == "hub" or new == "results" or new == "garage")
		if new == "results" then
			News.hush()
		end
		News.quiet(new ~= "hub" and new ~= "garage" and new ~= "range")
		if new == "climbend" then
			News.hush()
			CameraDrive.cine(lap)
			if ending then
				ClimbEnd.show(ending, sendAction)
				ending = nil
			end
		elseif new == "results" then
			CameraDrive.cine(lap)
			if results then
				Results.show(results, sendAction)
				results = nil
			end
		end
		Audio.mode(new == "match" or new == "raid" or new == "climb")
		Audio.intensity(
			if new == "climb"
				then 0.4
				elseif new == "match" or new == "raid" then 0.55
				elseif new == "results" then 0.3
				else 0.2
		)
		if new == "hub" and welcome then
			News.welcome(welcome, sendAction)
			welcome = nil
		end
	end
	if new == "climb" or new == "bay" then
		-- The wipe stays shut until your Mecha stands in the yard, so the view never opens on nothing.
		task.spawn(Title.wipe, function()
			local from = os.clock()
			local folder = workspace:FindFirstChild("Mechs")
			if new == "climb" then
				task.spawn(Cockpit.prepare)
			end
			while os.clock() - from < 1.5 and not (Rig.get(mechId) and folder) do
				task.wait()
			end
			swap()
		end)
	elseif was == new or was == "none" or new == "results" or new == "climbend" then
		swap()
	else
		task.spawn(Title.wipe, swap)
	end
end

fxRemote.OnClientEvent:Connect(function(batch: any)
	Fx.handleBatch(batch)
end)

noticeRemote.OnClientEvent:Connect(function(kind: any, text: any)
	if type(kind) == "string" and type(text) == "string" then
		News.push(kind, text)
	end
end)

syncRemote.OnClientEvent:Connect(function(topic: any, data: any)
	if type(topic) ~= "string" or type(data) ~= "table" then
		return
	end
	local payload = data :: { [string]: any }
	if topic == "mode" then
		if Title.Done then
			enter(payload)
		else
			pending = payload
		end
	elseif topic == "profile" then
		Hub.updateProfile(payload)
		Menu.updateProfile(payload)
		Garage.updateProfile(payload)
		Hud.setRookie(payload.rookie == true or (tonumber(payload.matches) or 0) < 2)
		Tester.updateProfile(payload)
	elseif topic == "builder" then
		Garage.update(payload)
		if typeof(payload.padPos) == "Vector3" then
			CameraDrive.setGarageFocus(payload.padPos :: Vector3)
			Scene.moveBench(payload.padPos :: Vector3)
		end
	elseif topic == "bay" then
		Bay.update(payload)
	elseif topic == "proving" then
		Proving.update(payload)
		if tonumber(payload.height) then
			ClimbHud.tall(payload.height :: number)
		end
	elseif topic == "climb" then
		ClimbHud.update(payload)
		local mine = CameraDrive.myMech()
		local rig = if mine then Rig.get(mine:GetAttribute("Id") :: number?) else nil
		if payload.event == "wreck" and rig then
			task.delay(0.3, Rig.act, rig, if payload.last then "cheer" else "fist")
		elseif payload.event == "lost" then
			task.spawn(Bail.run)
		end
	elseif topic == "climbend" then
		ending = payload
	elseif topic == "match" then
		Hud.updateMatch(payload)
	elseif topic == "raid" then
		Hud.updateRaid(payload)
	elseif topic == "telemetry" then
		Hud.updateTelemetry(payload)
	elseif topic == "results" then
		if mode == "results" and Title.Done then
			Results.show(payload, sendAction)
		else
			results = payload
		end
	elseif topic == "refit" then
		Results.refit(payload)
		News.refit(payload)
	elseif topic == "welcome" then
		if mode == "hub" and Title.Done then
			News.welcome(payload, sendAction)
		else
			welcome = payload
		end
	end
end)

Menu.OnOpen = function(on: boolean)
	News.lift(on)
	if on then
		News.put()
	end
	Hub.tuck(on)
end
Menu.OnNewKit = function()
	Menu.close(true)
	Hub.show(false)
	local function done()
		Pick.hide()
		CameraDrive.cine(nil)
		if mode == "hub" then
			Hub.show(true)
		end
	end
	Pick.show(function(id: string)
		sendAction("loadStarter", { id = id })
		task.delay(0.45, function()
			task.spawn(Title.wipe, done)
		end)
	end, done)
end

Hub.OnMenu = function()
	if mode == "hub" then
		Menu.toggle()
	end
end

UserInputService.InputBegan:Connect(function(io: InputObject, typed: boolean)
	if typed and io.KeyCode ~= Enum.KeyCode.Tab then
		return
	end
	local k = io.KeyCode
	if not Title.Done or UserInputService:GetFocusedTextBox() then
		return
	end
	if k == Enum.KeyCode.Tab or k == Enum.KeyCode.ButtonSelect then
		if mode == "hub" then
			Menu.toggle()
		end
	elseif k == Enum.KeyCode.B or k == Enum.KeyCode.ButtonY then
		if mode == "hub" or mode == "garage" or mode == "range" then
			sendAction("battle")
		end
	elseif k == Enum.KeyCode.G then
		if mode == "hub" or mode == "results" or mode == "range" then
			sendAction("garage")
		end
	elseif k == Enum.KeyCode.H then
		if mode == "garage" or mode == "range" then
			sendAction("hub")
		elseif mode == "hub" then
			sendAction("bay")
		end
	end
end)

-- The music leans in with the fight; the machine you fought in is remembered for the results card.
local acc, engineAt = 0, 0
RunService.Heartbeat:Connect(function(dt: number)
	acc += dt
	engineAt += dt
	if engineAt > 0.12 and (mode == "match" or mode == "raid" or mode == "climb") then
		engineAt = 0
		local m = CameraDrive.myMech()
		local id = if m then m:GetAttribute("Id") :: number? else nil
		local rig = if id then Rig.get(id) else nil
		local hp = if m then m:GetAttribute("Health") :: number? else nil
		Audio.engine(if rig then rig.vel.Magnitude else 0, if m then hp or 1 else 0)
	end
	if acc < 0.5 then
		return
	end
	acc = 0
	if mode == "match" or mode == "raid" then
		Audio.intensity(math.clamp(0.42 + Fx.Heat * 0.58, 0, 1))
		local m = CameraDrive.myMech()
		Results.remember(if m then m:GetAttribute("Id") :: number? else nil)
	end
end)

-- Ask server for an immediate snapshot in case client initialized after PlayerAdded.
sendAction("requestSync", nil)
print(string.format("[%s] client ready %s", Config.Title, Config.Build))

task.spawn(function()
	-- The yard gets the machine first; panels are painted while the title holds.
	task.spawn(function()
		local from = os.clock()
		while not Scene.Ready and os.clock() - from < 9 do
			task.wait()
		end
		Box.preload()
	end)
	Title.play(function()
		local p = pending
		pending = nil
		if p then
			enter(p)
		else
			sendAction("bay")
		end
	end)
end)
