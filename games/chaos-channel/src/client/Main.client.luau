--!strict
-- Client entry point: raises the curtain, builds the set and routes server messages.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")

local Shared = ReplicatedStorage:WaitForChild("Shared", 10) :: Folder
local _ = Shared:WaitForChild("Config", 10)
local Config = require(ReplicatedStorage.Shared.Config)
local Remotes = ReplicatedStorage:WaitForChild("Remotes", 10) :: Folder
local Intent = Remotes:WaitForChild("Intent", 10) :: RemoteEvent
local Sync = Remotes:WaitForChild("Sync", 10) :: RemoteEvent

local Cast = require(script.Parent.Cast.Cast)
local Coach = require(script.Parent.Coach)
local Controls = require(script.Parent.Controls)
local DirectorView = require(script.Parent.DirectorView)
local Fx = require(script.Parent.Fx)
local Hud = require(script.Parent.Hud)
local Live = require(script.Parent.Live.Live)
local Mood = require(script.Parent.Set.Mood)
local Panels = require(script.Parent.Panels)
local Prompts = require(script.Parent.Prompts)
local Replay = require(script.Parent.Replay)
local Results = require(script.Parent.Results)
local Reveal = require(script.Parent.Reveal)
local Screen = require(script.Parent.Kit.Screen)
local Sets = require(script.Parent.Set.Sets)
local Sfx = require(script.Parent.Kit.Sfx)
local Show = require(script.Parent.Set.Show)
local Sound = require(script.Parent.Sound)
local Tester = require(script.Parent.Tester)
local Title = require(script.Parent.Title)
local Ui = require(script.Parent.Ui)

local player = Players.LocalPlayer

Screen.hideCore()
Screen.closeChat()
pcall(function()
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, false)
end)

local function send(action: string, payload: any?)
	Intent:FireServer(action, payload or {})
end

Fx.init()
Hud.init(send, Panels.open)
Controls.init(send)
Panels.init(send)
Prompts.init(Panels.open)
DirectorView.init(send)
Results.init()
Replay.init()
Reveal.init(send)
Coach.init()
Tester.init(send)

local started = false
local function startBand()
	if started then
		return
	end
	started = true
	Sound.band()
	Sound.heat(0)
	player:SetAttribute("Playing", true)
end

local built = false
Mood.init()
task.spawn(function()
	Title.run(function()
		return built
	end, startBand)
end)
task.spawn(function()
	Sets.build()
	Cast.start(Sets.templates)
	Show.build()
	Live.start(Sets.templates)
	Mood.paintSky()
	Ui.prepare()
	Fx.prepare()
	built = true
	player:SetAttribute("SetReady", true)
end)
RunService.Heartbeat:Connect(function()
	local cam = workspace.CurrentCamera
	if cam then
		local at = cam.CFrame.Position
		Mood.set(if at.Z > 450 then "Backlot" elseif at.X > 450 then "Marsh" else "Hub")
	end
end)

local function flag(name: string): boolean
	return player:GetAttribute(name) == true
end

-- Trunks won mid-show wait until the player is back in the studio.
local trunks: { any } = {}
local function openTrunks()
	if flag("InMatch") then
		return
	end
	for _, d in trunks do
		Reveal.show(d)
	end
	table.clear(trunks)
end

local function syncRole()
	local inMatch, isDir = flag("InMatch"), flag("IsDirector")
	Hud.setRole(inMatch, isDir)
	Controls.setActive(inMatch and not isDir and not flag("Eliminated"))
	DirectorView.setActive(isDir, nil)
	if inMatch or isDir then
		Panels.close()
		Results.close()
	end
	if inMatch and not isDir then
		-- under the ON AIR wipe: point the lens where the contestant is looking
		task.delay(0.2, Title.settle, true)
	end
	openTrunks()
end
for _, name in { "InMatch", "IsDirector", "Eliminated" } do
	player:GetAttributeChangedSignal(name):Connect(syncRole)
end

Hud.onPhase = function(phase: string)
	if phase == "live" then
		Sfx.play("onair")
		local m = Hud.match()
		Fx.wipe("ON AIR", `Episode {m.episode or 1}, {m.arena or "Sunset Backlot"}`, "microphone", 1.1)
	else
		Sound.heat(0)
	end
end

local knocks = 0
local on: { [string]: (any) -> () } = {
	profile = function(d)
		Hud.updateProfile(d)
		Panels.updateProfile(d)
		Results.updateProfile(d)
		Coach.updateProfile(d)
	end,
	match = function(d)
		Hud.updateMatch(d)
		Show.match(d)
		Live.match(d)
		if d.phase == "live" then
			Sound.heat(if d.alive <= 3 then 3 elseif d.alive <= 6 then 2 else 1)
		end
		if flag("IsDirector") and d.arenaCenter then
			DirectorView.setActive(true, d.arenaCenter)
		end
	end,
	hud = function(d)
		if d.kills > knocks then
			Fx.knockout(d.kills)
			Hud.cheer(900)
		end
		knocks = d.kills
		Hud.updateCombat(d)
	end,
	director = DirectorView.update,
	directorEvent = Fx.disaster,
	knockout = function(d)
		Replay.knockout(d)
		-- the player's own exit gets rolled back straight away, unless it ended the show
		if d.model == player.Character then
			task.delay(0.45, function()
				if Replay.ready() and Hud.match().phase == "live" then
					Replay.play()
					Title.settle()
				end
			end)
		end
	end,
	results = function(d)
		Results.show(d, function(): number
			return Hud.match().timeLeft or 0
		end)
	end,
	swing = function(d)
		Cast.swing(d.model)
	end,
	toast = function(d)
		Fx.toast(d.text, d.color)
	end,
	announce = function(d)
		Fx.announce(d.text, d.color)
	end,
	hit = function(d)
		Fx.hit(d)
		if not d.taken then
			Hud.cheer(60)
		end
	end,
	lootPop = function(d)
		if typeof(d.pos) == "Vector3" then
			Fx.loot(d)
			Sfx.play("trunk", { at = d.pos })
		end
	end,
	crate = function(d)
		table.insert(trunks, d)
		openTrunks()
	end,
	levelUp = function(d)
		Fx.announce(`You reached fame level {d.level}`, "gold")
		Sfx.play("fanfare")
	end,
	trade = Panels.updateTrade,
	tradeInvite = function(d)
		Coach.call(d.from, d.userId, send)
	end,
}
Sync.OnClientEvent:Connect(function(kind: string, data: any)
	local fn = on[kind]
	if fn then
		fn(data)
	end
end)

syncRole()
send("requestProfile", {})

print(string.format("[%s] client ready (%s)", Config.Title, Config.Build))
