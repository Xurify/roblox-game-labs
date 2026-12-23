--!strict
-- UI: puts the screens together and turns server news into signs, slips, sounds and camera moves.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextChatService = game:GetService("TextChatService")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Kit = script.Parent.Kit
local Screen = require(Kit.Screen)
local Motion = require(Kit.Motion)
local Sfx = require(Kit.Sfx)
local Config = require(ReplicatedStorage.Shared.Config)
local Layout = require(ReplicatedStorage.Shared.Layout)
local Look = require(script.Look)
local Bus = require(script.Bus)
local Sounds = require(script.Sounds)
local Hud = require(script.Hud)
local Prompts = require(script.Prompts)
local Title = require(script.Title)
local Casebook = require(script.Casebook)
local Vote = require(script.Vote)
local Signal = require(script.Signal)
local Lamp = require(script.Lamp)
local Hub = require(script.Hub)
local Gazette = require(script.Gazette)
local Tester = require(script.Tester)
local Scenes = require(script.Scenes)
local Reveal = require(script.Reveal)
local Cine = require(script.Cine)
local P = Look.P

local UI = {}
UI.scenery = nil :: any
UI.greet = nil :: any
local baked = 0

-- Roblox's chat window swallows clicks in the top left corner even while it is faded out, so it leaves
-- while a sheet is open. A hearing keeps it, because that is when people argue.
local function chat(on: boolean)
	local window = TextChatService:FindFirstChildOfClass("ChatWindowConfiguration")
	if window then
		window.Enabled = on
	end
end

local function setPlaying(on: boolean)
	Lamp.shown(on)
	Hud.shown(on)
	Prompts.enable(on)
end

function UI.start(scenery: any)
	UI.scenery = scenery
	local crew = scenery.crew
	local lastBoot = 0
	crew.onStep = function(at: Vector3, mine)
		local out = math.abs(at.Z) > Layout.HalfWidth
		local cam = workspace.CurrentCamera
		if not mine then
			-- the crew's boots stay under the player's own: near ones only, and never a drum roll
			local now = os.clock()
			if not cam or (cam.CFrame.Position - at).Magnitude > 20 or now - lastBoot < 0.22 then
				return
			end
			lastBoot = now
		end
		Sfx.play(
			if out then "footSnow" else "footWood",
			if mine then { vol = 0.8 } else { at = at, vol = 0.45, range = 24 }
		)
	end
	crew.onHabit = function(id)
		if not Bus.title then
			Bus.act("Saw", id)
		end
	end
	local warmed = false
	task.spawn(function()
		Title.run(function()
			return scenery.progress * 0.6 + baked * 0.4
		end, function()
			return baked >= 1 and Bus.snap ~= nil
		end, function()
			if scenery.ready == true and not warmed then
				warmed = true
				Scenes.warm()
			end
			return scenery.ready == true and warmed
		end, function()
			setPlaying(true)
			if Bus.snap then
				Hud.snapshot(Bus.snap)
			end
			Sounds.mood(1)
			task.delay(1.6, UI.greet)
		end)
	end)
	task.spawn(function()
		Look.bake(function(k: number)
			baked = k * 0.95
		end)
		Hud.init()
		Hud.shown(false, true)
		Lamp.init()
		Prompts.init()
		Scenes.scenery = scenery
		Scenes.hush = setPlaying
		Scenes.init()
		Reveal.init()
		for _, screen in { Casebook, Vote, Signal, Hub, Gazette, Tester } do
			(screen :: any).init()
		end
		baked = 1
	end)
	Sounds.start()
	Screen.closeChat()
	table.insert(Bus.onOpen, function(name)
		chat(name == nil or name == "Vote")
		if name then
			Reveal.drop()
		end
		if not Bus.title and not Scenes.busy then
			setPlaying(name == nil)
		end
	end)
	local clock = 0
	RunService.Heartbeat:Connect(function(dt)
		local s = Bus.snap
		Sounds.step(dt, scenery.speed, s ~= nil and s.blizzard == true)
		clock += dt
		if clock > 0.25 then
			clock = 0
			Vote.step()
			Hub.step()
			Gazette.step()
		end
	end)
end

local lastPhase = ""
function UI.applySnapshot(s: any)
	Bus.snap = s
	Bus.at = os.clock()
	if baked < 1 then
		return
	end
	Hud.snapshot(s)
	if Bus.title then
		return
	end
	local trouble = s.engineBroken or s.brakesCut or (s.freeze or 0) > 4 or s.phase == "Hearing"
	Sounds.mood(if trouble then 2 else 1)
	Hud.badge("Casebook", #s.clues > Casebook.seen)
	Casebook.snapshot(s)
	Vote.snapshot(s)
	Lamp.snapshot(s)
	if s.phase ~= lastPhase then
		local first = lastPhase == ""
		lastPhase = s.phase
		UI.phase(s, first)
	end
end

function UI.phase(s: any, first: boolean)
	if s.phase == "Depot" then
		Hud.hush()
		UI.scenery.land.home()
		if not first then
			task.delay(0.2, Cine.behind) -- face the train, wherever the last voyage left you looking
		end
	end
	if s.phase == "Travel" and s.leg and not first then
		Sounds.whistle(true)
		task.delay(0.35, Cine.behind)
		if Scenes.busy then
			return
		end
		if s.leg == 1 then
			Hud.hold()
			task.delay(0.5, function()
				if Scenes.busy then
					Hud.deal()
					return
				end
				Reveal.play(s.me, Bus.me(), Reveal.line(s.me), function()
					if not Scenes.busy then
						Hud.banner("All aboard!", "Next stop, " .. tostring(s.station))
					end
				end)
			end)
		else
			Hud.banner("Departing", "Next stop, " .. tostring(s.station))
		end
	elseif s.phase == "Ended" then
		task.delay(0.8, Bus.show, "Gazette")
	elseif s.phase == "Depot" then
		Bus.close("Gazette")
		Casebook.seen = 0
	elseif s.phase == "Stop" then
		Sounds.whistle(false)
		task.delay(1.1, function()
			Sfx.play("steam")
		end)
		Hud.banner(tostring(s.station), "Gather supplies before the horn")
	end
end

-- Back after a while: the conductor says who is aboard and how many trains you have shared. Once, then it is gone.
local greeted = 0
local function greet()
	local g = Bus.prof and Bus.prof.greeting
	if g and g.n > greeted and not Bus.title then
		greeted = g.n
		Sfx.play("bell")
		Hud.slip(g.line, "square-face-waving-hand", P.Lacquer, 8)
	end
end

UI.greet = greet

function UI.applyProfile(prof: any)
	Bus.prof = prof
	greet()
	Hub.profile()
	Hud.badge("Station", prof.loomIn ~= nil and prof.loomIn <= 0)
end

local function jobAt(kind: string): Vector3?
	local j = (Layout.Jobs :: any)[kind]
	return if j then j.at else nil
end

function UI.notice(kind: string, text: string, data: any)
	if Bus.title then
		return
	end
	data = if type(data) == "table" then data else {}
	if kind == "Steam" then
		Hud.steam(data.have or 0, data.need or 3)
		local at = jobAt("Shovel")
		if at then
			Hud.float(at + Vector3.new(0, 1, 0), "Steam " .. tostring(data.have) .. "/" .. tostring(data.need), "flame")
			Sfx.play("roar", { at = at })
		end
	elseif kind == "Job" then
		local at = jobAt(tostring(data.kind))
		if data.kind == "Investigate" then
			Sfx.play("found")
			Hud.slip(text, "fingerprint", P.Lacquer)
		elseif data.kind == "Search" and at then
			Hud.searched()
			Hud.float(at + Vector3.new(0, 1, 0), text, "shopping-basket")
		elseif data.kind == "Patrol" then
			local clock = Hud.wind()
			if clock then
				Hud.float(clock + Vector3.new(0, 0.6, 0), text, "clock")
				Sfx.play("bell", { at = clock })
			end
		elseif at then
			Hud.float(at + Vector3.new(0, 1, 0), text, nil)
			if data.kind == "Shovel" then
				Sfx.play("roar", { at = at })
				Motion.shake(0.1)
			end
		else
			Sfx.play("coin")
		end
	elseif kind == "Horn" then
		Sounds.whistle(data.depart == true)
		if not data.depart then
			Hud.slip(text, "bell", P.Red)
		end
	elseif kind == "Tunnel" then
		Sounds.whistle(true, true)
		UI.scenery.land.queueTunnel()
		Hud.slip(text, "moon", P.Cobalt, 6)
	elseif kind == "Dark" then
		if data.car then
			local function alarm(coat: string?)
				Sfx.play("alarm")
				Hud.banner(
					"The brakes are cut!",
					if coat
						then `You tore a {string.lower(coat)} coat. Run to the rear car.`
						elseif data.hat then `You glimpsed {Scenes.a(data.hat)}'s hat. Run to the rear car.`
						else "Run to the rear car.",
					"signRed",
					5
				)
			end
			Scenes.glimpse(data.hat, data.dark or Config.Match.ChaseDark, function()
				if data.chase then
					Scenes.chase(data.hat, alarm)
				else
					alarm(nil)
				end
			end)
		else
			Scenes.dark(data.dark or Config.Match.TunnelDark)
			Hud.slip(if data.traitor then "The lamps are out. Nobody is watching you." else text, "moon", P.Cobalt, 6)
		end
	elseif kind == "Alarm" and data.kind == "Ejected" and data.name then
		Reveal.drop()
		Scenes.leftBehind(data, function()
			Hud.slip(text, "megaphone", if data.traitor then P.Lacquer else P.Velvet, 6)
		end)
	elseif kind == "Alarm" and Scenes.busy then
		return
	elseif kind == "Alarm" then
		Sfx.play("alarm")
		Motion.shake(0.35)
		if data.kind == "End" then
			return
		end
		local head, rest = string.match(text, "^(.-!)%s+(.+)$")
		Hud.banner(head or text, rest or "", "signRed", 3.6)
	elseif kind == "Habit" then
		-- a small caption the first time, a page in the notebook once the habit is known
		if data.learned then
			Sfx.play("found")
			Hud.slip(text .. " Noted.", "book-open", P.Lacquer, 6)
		else
			Sfx.play("page")
			Hud.slip(text, "eye", P.Brass, 4)
		end
	elseif kind == "Announce" then
		Hud.slip(text, "megaphone", P.Velvet, 7)
	elseif kind == "Snatch" then
		Scenes.snatched(data)
	elseif kind == "Clue" and Scenes.busy then
		return -- the scrap is already in the hand; the notebook keeps it
	elseif kind == "Clue" then
		Hud.slip(text, "fingerprint", P.Lacquer)
	elseif kind == "Ping" then
		Sfx.play("bell")
		Hud.slip(text, "bell", P.Brass)
	elseif kind == "OpenMenu" then
		Hub.go(text)
	elseif kind == "TradeOffer" then
		Hub.offer(data.offer, text)
	elseif text ~= "" and kind ~= "Phase" then
		Hud.slip(text, "envelope", P.Cobalt)
	end
end

function UI.toggleOverlay(name: string)
	if not Bus.title then
		Bus.toggle(name)
	end
end

local _ = { CollectionService, UserInputService, Config }
return UI
