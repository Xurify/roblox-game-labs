--!strict
-- Puts the match HUD and the clubhouse HUD together and decides which one is on screen.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Client = script.Parent :: Instance
local Shared = ReplicatedStorage:WaitForChild("Shared", 10) :: Folder
local Config = require(Shared:WaitForChild("Config", 10) :: ModuleScript) :: any
local Kit = Client:WaitForChild("Kit", 10) :: Folder
local Screen = require(Kit:WaitForChild("Screen", 10) :: ModuleScript) :: any
local Cam = require(Client:WaitForChild("Cam", 10) :: ModuleScript) :: any
local Controls = require(Client:WaitForChild("Controls", 10) :: ModuleScript) :: any
local Fx = require(Client:WaitForChild("Fx", 10) :: ModuleScript) :: any
local Sound = require(Client:WaitForChild("Sound", 10) :: ModuleScript) :: any
local Theme = require(Client:WaitForChild("Theme", 10) :: ModuleScript) :: any
local World = require(Client:WaitForChild("World", 10) :: ModuleScript) :: any
local Motion = require(Kit:WaitForChild("Motion", 10) :: ModuleScript) :: any

local function part(name: string): any
	return require(script:WaitForChild(name, 10) :: ModuleScript) :: any
end
local Score = part("Score")
local Reticle = part("Reticle")
local Hand = part("Hand")
local Hints = part("Hints")
local Feed = part("Feed")
local Callout = part("Callout")
local Club = part("Club")
local Touch = part("Touch")
local Coach = part("Coach")

local Hud = {
	onMenu = function(_tab: string?) end,
	phase = "",
	match = nil :: any,
}

local wasLive = false

function Hud.init()
	local layer = Screen.layer("Hud", 10)
	local full = Screen.layer("HudFull", 5, true)
	Score.init(layer)
	Reticle.init(full)
	Hand.init(layer)
	Hints.init(layer)
	Feed.init(layer)
	Callout.init(layer, full)
	Club.init(layer)
	Touch.init(layer)
	Coach.init(layer)
	Club.onMenu = function(tab)
		Hud.onMenu(tab)
	end
	Callout.changed = function(up: boolean)
		Feed.stepAside(up)
		Score.stepAside(up)
	end
	Fx.callout = function(text: string, color: Color3, sub: string?, size: number?)
		Callout.say(text, color, sub, size)
		local board = World.Rooftop.board
		if board then
			board.word.Text = text
			board.word.TextColor3 = if color == Theme.paper then Theme.gold else color
			board.word.Rotation = 8
			Motion.spring(board.word, { Rotation = -3 }, 4, 0.35)
		end
	end
	Fx.onHurt = function()
		Callout.edge(Theme.coral, 0.9, 0.5)
	end
	Fx.onHit = Reticle.hit
	Fx.onPerfect = function()
		Callout.edge(Theme.gold, 1, 0.9)
		Callout.rays(Theme.paper, 0.8)
		Reticle.caught()
	end
	Fx.onLesson = function(stage)
		Coach.set(if stage == "done" then "" else stage)
	end
	Controls.onEmpty = Hand.nope
	Controls.onAct = Hints.used
end

function Hud.onMatch(m: any)
	Hud.match = m
	Score.update(m)
	local top = 0
	for _, v in m.scores or {} do
		top = math.max(top, tonumber(v) or 0)
	end
	Sound.stakes = if m.phase == "live" then math.clamp(top / math.max(tonumber(m.target) or 5, 1), 0, 1) else 0
	Club.count(m.timeLeft or 0, m.phase)
	if m.phase ~= Hud.phase then
		local old = Hud.phase
		Hud.phase = m.phase
		if m.phase == "results" and old == "live" then
			Sound.play("buzzer")
		end
	end
end

function Hud.onMeta(s: any)
	Club.meta(s)
	World.Rooftop.feud(s.feud, s.stickers)
	Controls.perk = s.equipped and s.equipped.perk or ""
end

function Hud.kill(d: any)
	Feed.kill(d)
end

function Hud.announce(d: any)
	Feed.announce(d)
end

function Hud.toast(d: any)
	Feed.note(tostring(d.text or ""), d.tone)
end

function Hud.step()
	local c = Players.LocalPlayer.Character
	local inMatch = c ~= nil and c:GetAttribute("InMatch") == true
	local play = Cam.owner == "play"
	local walkOut = Hud.match ~= nil and Hud.match.intro ~= nil
	local live = play and inMatch and Hud.phase == "live" and not walkOut
	Score.show(live)
	Feed.show(play)
	Hand.show(live)
	Hints.show(live)
	Club.show(play and not inMatch)
	if live ~= wasLive then
		wasLive = live
		if live and Hud.match then
			local target = Hud.match.target or Config.Round.KoTarget
			local rule = if Hud.match.mode == "scramble"
				then `EVERYONE FOR THEMSELVES. FIRST TO {target}`
				else `FIRST TO {target} KNOCKOUTS`
			Callout.say("GAME ON!", Theme.team("A"), rule, 1.1)
			Sound.play("buzzer", { vol = 0.6 })
			Sound.play("clap", { vol = 0.8 })
		end
	end
	Score.step()
	Reticle.step()
	Hand.step()
	Hints.step(Coach.showing or Reticle.threat)
	Touch.step()
	Coach.step(live)
	Club.step()
	Callout.heat(live and c ~= nil and c:GetAttribute("Heated") == true)
	Callout.ko(live and c ~= nil and c:GetAttribute("KO") == true, Config.Fighter.KoSeconds)
end

return Hud
