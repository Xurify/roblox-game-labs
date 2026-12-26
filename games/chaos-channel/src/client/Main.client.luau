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
local Lens = require(script.Parent.Lens)
local Live = require(script.Parent.Live.Live)
local Mesh = require(script.Parent.Kit.Mesh)
local Mood = require(script.Parent.Set.Mood)
local NextTime = require(script.Parent.NextTime)
local P = require(script.Parent.Palette)
local Panels = require(script.Parent.Panels)
local Previously = require(script.Parent.Previously)
local Prompts = require(script.Parent.Prompts)
local Replay = require(script.Parent.Replay)
local Results = require(script.Parent.Results)
local Camera2 = require(script.Parent.Camera2)
local Reveal = require(script.Parent.Reveal)
local Screen = require(script.Parent.Kit.Screen)
local Sets = require(script.Parent.Set.Sets)
local Sfx = require(script.Parent.Kit.Sfx)
local Show = require(script.Parent.Set.Show)
local Sound = require(script.Parent.Sound)
local Tester = require(script.Parent.Tester)
local Timber = require(script.Parent.Set.Timber)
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
NextTime.init(send)
Hud.init(send, Panels.open)
Controls.init(send)
Panels.init(send)
Prompts.init(Panels.open)
DirectorView.init(send)
Results.init()
Replay.init()
Reveal.init(send)
Results.send = send
Coach.init()
Lens.init()
-- Nothing is announced over the title, and no banner lands on an open menu.
Fx.hush(true)
Fx.covered = function()
	return Panels.isOpen() or player:GetAttribute("Playing") ~= true
end
Tester.init(send)

local function flag(name: string): boolean
	return player:GetAttribute(name) == true
end

-- What the set does is heard where it happens. A rock that lands beside you and misses makes the audience gasp.
local tookAt, lastHp = 0, 100
Live.sound = function(name: string, at: Vector3?, opts: any?)
	local o = opts or {}
	o.at = at
	Sfx.play(name, o)
	local me = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if name == "impact" and at and me and flag("InMatch") and (me.Position - at).Magnitude < 17 then
		task.delay(0.25, function()
			if os.clock() - tookAt > 0.6 and flag("InMatch") then
				Sfx.play("gasp")
				Sound.applause(1.6, 0.5)
			end
		end)
	end
end

Timber.shout = function(at: Vector3)
	Fx.popup(at, "TIMBER!", P.Cream, 46)
end

local started = false
local function startBand()
	if started then
		return
	end
	started = true
	Sound.band()
	Sound.heat(0)
	player:SetAttribute("Playing", true)
	send("goOnAir")
	Fx.hush(false)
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
	Results.prepare()
	Mood.paintSky()
	Ui.prepare()
	Fx.prepare()
	Mesh.pace = 0.004
	built = true
	player:SetAttribute("SetReady", true)
	send("onSet")
end)
local lastSet = ""
local setTick = 0
RunService.Heartbeat:Connect(function(dt)
	setTick += dt
	if setTick < 0.1 then
		return
	end
	setTick = 0
	local cam = workspace.CurrentCamera
	if cam then
		local at = cam.CFrame.Position
		local set = if at.Z > 450 then "Backlot" elseif at.X > 450 then "Marsh" else "Hub"
		if set ~= lastSet then
			lastSet = set
			Mood.set(set)
			Sound.scene(set)
		end
	end
end)

-- Trunks won mid-show wait until the player is back in the studio.
local trunks: { any } = {}
Results.prizes = trunks
local outAt = 0
local function openTrunks()
	-- during the wrap a prize is a card beside the trailers, never a full screen over them
	if flag("InMatch") or Results.isOpen() or NextTime.rolling() or Hud.match().phase == "results" then
		return
	end
	-- just knocked out: the replay and camera 2 go first
	if flag("Eliminated") and Hud.match().phase == "live" and (Camera2.rolling() or os.clock() - outAt < 9) then
		return
	end
	for _, d in trunks do
		Reveal.show(d)
	end
	table.clear(trunks)
end
Results.onClose = function()
	task.delay(0.5, openTrunks)
end

local wasOn, wasOut = false, false
local function syncRole()
	if flag("Eliminated") and not wasOut then
		outAt = os.clock()
	end
	wasOut = flag("Eliminated")
	local inMatch, isDir = flag("InMatch"), flag("IsDirector")
	Hud.setRole(inMatch, isDir)
	Controls.setActive(inMatch and not isDir and not flag("Eliminated"))
	DirectorView.setActive(isDir, nil)
	local on = inMatch or isDir
	-- only on the way in: a director leaves the chair one flag at a time, with their results already rolling
	if on and not wasOn then
		Panels.close()
		Results.close()
	end
	wasOn = on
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
		-- a menu open on the way in closes first; one the player keeps reading (sitting out) stays clear of the banner
		task.delay(if Panels.isOpen() then 0.35 else 0, function()
			Fx.wipe("ON AIR", `Episode {m.episode or 1}, {m.arena or "Sunset Backlot"}`, "microphone", 1.1)
		end)
	else
		Sound.heat(0)
	end
end

-- The cold open waits for the title to lift.
local function previously(d: any)
	task.spawn(function()
		local t0 = os.clock()
		while not flag("Playing") and os.clock() - t0 < 60 do
			task.wait(0.1)
		end
		task.wait(0.5)
		if not flag("InMatch") and not NextTime.rolling() then
			Previously.show(d)
		end
	end)
end

-- Everyone is ready: cut to the trailer of the show the audience picked, then to the show.
local teased: string? = nil
local lastRival: any = nil
local function trailer(d: any)
	local pick = d.next and d.next.pick
	if not pick or d.phase == "live" then
		teased = nil
		return
	end
	if teased == pick then
		return
	end
	teased = pick
	if not flag("Playing") or flag("SitOut") or Reveal.isOpen() or Previously.rolling() or NextTime.rolling() then
		return
	end
	for _, c in d.next.cards do
		if c.id == pick then
			Results.close(true)
			Panels.close()
			Hud.hide("trailer", true)
			Fx.hush(true)
			task.spawn(function()
				NextTime.tease(c, {
					live = function()
						return Hud.match().phase == "live"
					end,
					rival = lastRival,
					inShow = function()
						return flag("InMatch")
					end,
					settle = function(inShow: boolean)
						Title.settle(inShow)
					end,
				})
				Fx.hush(false)
				Hud.hide("trailer", false)
			end)
			return
		end
	end
end

local knocks = 0
local on: { [string]: (any) -> () } = {
	profile = function(d)
		Hud.updateProfile(d)
		lastRival = d.rival
		player:SetAttribute("Rival", if d.rival then d.rival.name else nil)
		player:SetAttribute("RivalScore", if d.rival then `You {d.rival.you}, them {d.rival.them}` else nil)
		Panels.updateProfile(d)
		Results.updateProfile(d)
		Coach.updateProfile(d)
	end,
	match = function(d)
		Hud.updateMatch(d)
		Show.match(d)
		Live.match(d)
		trailer(d)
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
		-- hanging on by a thread, or saved from it
		if d.hp > 0 and d.hp <= 25 and lastHp > 25 then
			Sfx.play("gasp")
		elseif d.hp >= lastHp + 20 and lastHp > 0 and lastHp <= 40 then
			Sfx.play("cheer")
			Sound.applause(1.8, 0.7)
		end
		lastHp = d.hp
		Hud.updateCombat(d)
	end,
	director = DirectorView.update,
	directorEvent = Fx.disaster,
	impulse = function(d)
		local char = player.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		if root and root:IsA("BasePart") then
			root.AssemblyLinearVelocity = Vector3.new(tonumber(d.vx) or 0, tonumber(d.vy) or 0, tonumber(d.vz) or 0)
		end
	end,
	knockout = function(d)
		Replay.knockout(d)
		-- the player's own exit gets rolled back straight away, unless it ended the show
		if d.model == player.Character then
			Sfx.play("wah")
		elseif d.model then
			Sfx.play("exit", { at = (d.model :: Model):GetPivot().Position, range = 160 })
		end
		if d.model == player.Character then
			task.delay(0.45, function()
				if Replay.ready() and Hud.match().phase == "live" then
					Replay.play()
					Title.settle()
				end
				if Hud.match().phase == "live" and not flag("SitOut") then
					Camera2.start(d.by, function(): boolean
						return Panels.isOpen()
							or Reveal.isOpen()
							or Results.isOpen()
							or flag("InMatch")
							or flag("IsDirector")
					end, function()
						Title.settle()
					end)
				end
				outAt = 0
				task.delay(0.5, openTrunks)
			end)
		end
	end,
	results = function(d)
		Reveal.close()
		Results.show(d, function(): number
			return Hud.match().timeLeft or 0
		end)
	end,
	previously = previously,
	timber = function(d)
		if d.run then
			Fx.run(d.run)
			Hud.cheer(250 * d.run)
			return
		end
		Fx.timber(d.hits or 1)
		Hud.cheer(300 * (d.hits or 1))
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
		if d.taken then
			tookAt = os.clock()
		end
		if not d.taken then
			Hud.cheer(60)
		end
	end,
	lootPop = function(d)
		if typeof(d.pos) == "Vector3" then
			Fx.loot(d)
			Sfx.play("trunk", { at = d.pos })
			task.delay(0.16, Sfx.play, "reward", nil)
			Sound.answer({ 0, 2, 4 })
		end
	end,
	crate = function(d)
		table.insert(trunks, d)
		-- the wrap that goes with it may be one message behind
		task.delay(0.3, openTrunks)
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
