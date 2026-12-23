--!strict
--[[ Everything on the screen, in one place for the main script. The pieces are in Ui/: Sew (materials), Letters (embroidery),
Woven (labels), Patterns (outlines on the wall), Home, Night, Pause.
  Hud.home(on)   Hud.dream(on)
  Hud.alarm(seconds, best, next)          the time it is set to, best and next mark
  Hud.row(counts, layers, guest)          the outlines on the wall: what you have, how deep this alarm goes
  Hud.sleep(text, on)                     the strap at home
  Hud.result(line?, second?)              the label that is sewn on when something came home
  Hud.left(seconds, all, ring)            time left in the dream; ring 0..1
  Hud.offer(part?, text?, lift?, keyless?)     what the button would do, or a word on a thing
  Hud.hint(key, word, seconds)            one key at the bottom
  Hud.near(list)                          { { x, y, k } } a mitten at the edge for each one that comes and is out of view
  Hud.people(list)                        friends: { { name, state } }
  Hud.step(t, dt)                         every frame at home
  Hud.buttons.sleep / use / sneak         Hud.useText(text?) ]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Config = require(ReplicatedStorage.Shared.Config)
local Ui = script.Parent.Ui
local Dial = require(Ui.Dial)
local Home = require(Ui.Home)
local Night = require(Ui.Night)
local Patterns = require(Ui.Patterns)
local Pause = require(Ui.Pause)
local Screen = require(script.Parent.Kit.Screen)
local Sew = require(Ui.Sew)
local Woven = require(Ui.Woven)
local Eye = require(script.Parent.Eye)
local Sound = require(script.Parent.Sound)

local Hud = {}
Hud.ready = false -- the title is gone
Hud.ink, Hud.pale, Hud.gold = Sew.night, Sew.cream, Sew.honey
Hud.font = Woven.font() :: Font
Hud.menu = Home.layer
Hud.pause = Pause
Hud.buttons = { sleep = Home.button, use = Night.buttons.use, sneak = Night.buttons.sneak }
Screen.hideCore({})

local function sound(name: string)
	Sound.play(name)
end
Home.sound, Night.sound, Pause.on.sound = sound, sound, sound
Home.settings.Activated:Connect(function()
	Pause.toggle()
end)
Pause.on.change = function(name: string, value: any)
	if name == "music" then
		Sound.level("music", value)
	elseif name == "sounds" then
		Sound.level("sounds", value)
	elseif name == "mouse" then
		Eye.speed = 0.3 + 1.4 * value
	end
end
-- P or the small button of a gamepad, anywhere; in the dream it gives you the mouse
UserInputService.InputBegan:Connect(function(i, taken)
	if not taken and (i.KeyCode == Enum.KeyCode.P or i.KeyCode == Enum.KeyCode.ButtonSelect) and Hud.ready then
		Pause.toggle()
	end
end)

function Hud.home(on: boolean)
	Hud.ready = true
	Home.show(on)
end
function Hud.dream(on: boolean)
	Night.show(on)
end
function Hud.alarm(seconds: number, best: number, next: number)
	Home.alarm(seconds, Config.clock(seconds))
	Dial.marks(best, next)
end
function Hud.row(counts: { [string]: number }, layers: number, guest: boolean)
	Patterns.set(counts, layers, guest)
end
function Hud.left(seconds: number, all: number, ring: number)
	Night.left(seconds, all, Config.clock(seconds), ring)
end
function Hud.step(t: number, dt: number)
	Patterns.step(t, dt)
end
Hud.sleep, Hud.press, Hud.result, Hud.people = Home.sleep, Home.press, Home.result, Home.people
Hud.offer, Hud.hint, Hud.near, Hud.useText = Night.offer, Night.hint, Night.near, Night.use

return Hud
