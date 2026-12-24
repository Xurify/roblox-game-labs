--!strict
-- Client entry point: hides the build behind the title, then wires remotes, HUD, menu and world.
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

ReplicatedStorage:WaitForChild("Shared", 10)
local Config = require(ReplicatedStorage.Shared.Config)
local Remotes = ReplicatedStorage:WaitForChild("Remotes", 10) :: Instance

local CastRemote = Remotes:WaitForChild("Cast", 10) :: RemoteEvent
local DashRemote = Remotes:WaitForChild("Dash", 10) :: RemoteEvent
local RequestRemote = Remotes:WaitForChild("Request", 10) :: RemoteEvent
local TesterRemote = Remotes:WaitForChild("Tester", 10) :: RemoteEvent
local StateRemote = Remotes:WaitForChild("State", 10) :: RemoteEvent
local FxRemote = Remotes:WaitForChild("Fx", 10) :: RemoteEvent
local NotifyRemote = Remotes:WaitForChild("Notify", 10) :: RemoteEvent
local MatchRemote = Remotes:WaitForChild("Match", 10) :: RemoteEvent

local Audio = require(script.Parent.Audio)
local Controls = require(script.Parent.Controls)
local FX = require(script.Parent.FX)
local Ground = require(script.Parent.Ground)
local HUD = require(script.Parent.HUD)
local Mages = require(script.Parent.Mages)
local Mesh = require(script.Parent.Kit.Mesh)
local OneSpark = require(script.Parent.OneSpark)
local Sfx = require(script.Parent.Kit.Sfx)
local Screen = require(script.Parent.Kit.Screen)
local Slates = require(script.Parent.Slates)
local Paint = require(script.Parent.Kit.Paint)
local Panels = require(script.Parent.Panels)
local Prompts = require(script.Parent.Prompts)
local Scenery = require(script.Parent.Scenery)
local TesterPanel = require(script.Parent.TesterPanel)
local Theme = require(script.Parent.Theme)
local Title = require(script.Parent.Title)
local arrived = require(script.Parent.Arrived)

local LocalPlayer = Players.LocalPlayer
local began = os.clock()

-- Everything that arrives while the world is still being built is kept and replayed.
local ready = false
local state: any, match: any = nil, nil
local notes: { any } = {}

local runsBefore: number? = nil -- One Spark runs finished before this visit
local function useState(s: any)
	HUD.setState(s)
	Panels.setState(s)
	TesterPanel.setState(s)
	OneSpark.setState(s)
	if type(s.spark) == "table" then
		runsBefore = runsBefore or s.spark.runs
		Slates.sparkNext = s.spark.runs == runsBefore
	end
	if type(s.loadout) == "table" then
		Controls.setLoadout(s.loadout)
		Mages.setLoadout(LocalPlayer, s.loadout)
	end
end

StateRemote.OnClientEvent:Connect(function(s: any)
	if type(s) == "table" then
		state = s
		if ready then
			useState(s)
		end
	end
end)
FxRemote.OnClientEvent:Connect(function(payload: any)
	if ready then
		FX.handle(payload)
	end
end)
NotifyRemote.OnClientEvent:Connect(function(payload: any)
	if type(payload) ~= "table" then
		return
	end
	if payload.kind == "spark" or payload.kind == "spark_run" or payload.kind == "spark_watch" then
		OneSpark.notify(payload)
	elseif payload.kind == "felled" then
		Slates.felled(payload)
	elseif payload.kind == "result" then
		if ready then
			Slates.result(payload)
		end
	elseif payload.kind == "bank" and payload.text ~= "entering a match" then
		if ready then
			Slates.bank(payload)
		end
	elseif ready and not Title.playing then
		if payload.kind == "bank" then
			payload = { text = `Banked {payload.shards} shards` }
		end
		HUD.notify(payload)
	elseif #notes < 6 then
		table.insert(notes, payload)
	end
end)
MatchRemote.OnClientEvent:Connect(function(payload: any)
	if type(payload) == "table" then
		local before = if match then match.kind else "none"
		match = payload
		if payload.kind ~= before and (payload.kind == "ranked" or payload.kind == "raid") then
			Sfx.play("start")
			Audio.place(if payload.kind == "raid" then "canyon" else "open")
		elseif payload.kind == "none" and before == "raid" then
			Audio.place("open")
		end
		if payload.kind == "none" then
			Slates.closeResult()
		end
		if ready then
			HUD.setMatch(payload)
		end
	end
end)

-- Carried into a match: the camera turns with the mage, so the first thing in view is the opponent.
do
	local was: Vector3? = nil
	local jumped = 0
	local nextCheck = 0
	RunService.RenderStepped:Connect(function()
		local now = os.clock()
		if now < nextCheck then
			return
		end
		nextCheck = now + 0.1
		local character = Players.LocalPlayer.Character
		local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
		if not (root and root:IsA("BasePart")) then
			was = nil
			return
		end
		local p = root.Position
		local kind = if match then match.kind else "none"
		local cam = Workspace.CurrentCamera
		if was and (p - was).Magnitude > 60 then
			jumped = now
		end
		-- The news of the match can arrive just after the jump.
		if
			now - jumped < 1.5
			and (kind == "ranked" or kind == "raid")
			and cam
			and cam.CameraType == Enum.CameraType.Custom
		then
			jumped = 0
			local head = p + Vector3.new(0, 2, 0)
			cam.CFrame = CFrame.lookAt(head - root.CFrame.LookVector * 11.6 + Vector3.new(0, 5, 0), head)
		end
		was = p
	end)
end

Controls.isModalOpen = function(): boolean
	return Title.playing or Panels.isOpen() or OneSpark.active
end
Controls.onTogglePanel = function(tab: string)
	if not Title.playing then
		Panels.toggle(tab)
	end
end
Controls.onToggleTester = function()
	TesterPanel.toggle()
end
HUD.onOpen = function(tab: string?, sub: string?)
	Panels.open(tab, sub)
end
HUD.onLeaveMatch = function()
	RequestRemote:FireServer("leave_match", {})
end
Slates.sail = function()
	Panels.open("isles")
end
Slates.request = function(kind: string, args: { [string]: any })
	RequestRemote:FireServer(kind, args)
end
Panels.onVisible = function(on: boolean)
	HUD.setVisible(not on and not OneSpark.active)
	Screen.chat(not on and not OneSpark.active)
end
OneSpark.blocked = function(): boolean
	return Title.playing
end
OneSpark.onActive = function(on: boolean)
	HUD.setVisible(not on and not Panels.isOpen())
	Screen.chat(not on and not Panels.isOpen())
end
FX.onReaction = HUD.reaction
FX.onGrand = HUD.grand
HUD.onGuide = FX.guide
HUD.menuHeader = Panels.header
FX.onBank = function(at: Vector3)
	local cam = Workspace.CurrentCamera
	local p = cam:WorldToViewportPoint(at)
	HUD.fly(Vector2.new(p.X, p.Y), 7)
end
ProximityPromptService.PromptTriggered:Connect(function(prompt: ProximityPrompt)
	local name = prompt.Name
	if name == "Merchant" then
		Panels.open("haven", "merchant")
	elseif name == "Relic Forge" then
		Panels.open("haven", "forge")
	elseif name == "Relic Exchange" then
		Panels.open("exchange")
	elseif name == "Archipelago" then
		Panels.open("isles")
	end
end)

-- The view rides above the hat, so what the player aims at is never behind it.
local function raise(char: Model)
	local hum = char:WaitForChild("Humanoid", 10)
	if hum and hum:IsA("Humanoid") then
		hum.CameraOffset = Vector3.new(0, 1.7, 0)
	end
end
LocalPlayer.CharacterAdded:Connect(raise)
if LocalPlayer.Character then
	task.spawn(raise, LocalPlayer.Character)
end

Title.show()
-- The three sculpting jobs share the frame budget; the name fills in as they finish.
local parts = { 0, 0, 0, 0 }
local function report()
	Title.progress(math.min(1, parts[1] * 0.5 + parts[2] * 0.15 + parts[3] * 0.1 + parts[4] * 0.25))
end
task.spawn(Theme.load, function(k: number)
	parts[4] = k
	report()
end)
task.spawn(Title.letters)
task.spawn(function()
	Mages.start()
	parts[2] = 1
	report()
end)
task.spawn(function()
	FX.start()
	Ground.start()
	parts[3] = 1
	report()
end)
task.spawn(Scenery.start, function(k: number)
	parts[1] = k
	report()
end)
HUD.init()
Slates.init()
Panels.init(RequestRemote)
TesterPanel.init(TesterRemote)
Prompts.start()
-- Never hand over control until the battle ground, nearby scenery, ground covers and UI plates exist.
while ((not Scenery.groundReady or parts[3] < 1 or parts[4] < 1) and os.clock() - began < 90) or not arrived() do
	task.wait()
end
-- Wait briefly for far islands too when loading is quick; on slow machines they finish in sliced chunks.
while parts[1] < 1 and os.clock() - began < 28 do
	task.wait()
end
OneSpark.start(RequestRemote)
ready = true
if state then
	useState(state)
end
if match then
	HUD.setMatch(match)
end
Paint.pace = 0.004
Mesh.pace = 0.003
Controls.start(CastRemote, DashRemote)
Audio.start()
RequestRemote:FireServer("sync", {})
print(`[{Config.Title}] client ready {Config.Build}`)
Title.open(Scenery.groundReady)
Scenery.live = true
-- The first lesson is on the goal plate before the HUD slides in.
for _, n in notes do
	if n.kind == "hint" then
		HUD.notify(n)
	end
end
HUD.arrive()
task.wait(0.8)
for _, n in notes do
	if n.kind ~= "hint" then
		HUD.notify(n)
		task.wait(0.4)
	end
end
