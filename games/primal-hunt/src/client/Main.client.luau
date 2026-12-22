--!strict
-- Wakes the forest, seats the cast, hands over the controls.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Screen = require(script.Parent.Kit.Screen)
Screen.hideCore()
Screen.closeChat()

local Shared = ReplicatedStorage:WaitForChild("Shared", 20) :: any
local Config = require(Shared.Config) :: any
local Scene = require(script.Parent.World.Scene)
local State = require(script.Parent.State)
local Cast = require(script.Parent.Actors.Cast)
local View = require(script.Parent.View.Camera)
local Input = require(script.Parent.Input)
local Effects = require(script.Parent.Fx.Effects)
local Sound = require(script.Parent.Sound)
local Ui = require(script.Parent.Ui.Root)

Scene.hideAvatars()
Scene.start()
State.start()
Cast.start()
View.start()
Input.start()
Effects.start()
Sound.start()
Ui.start()

print(string.format("[%s] client ready %s", Config.Title, Config.Build))
