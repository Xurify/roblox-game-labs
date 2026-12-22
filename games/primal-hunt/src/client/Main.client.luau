--!strict
local Scene = require(script.Parent.World.Scene)
local Screen = require(script.Parent.Kit.Screen)

Screen.hideCore()
Scene.hideAvatars()
Scene.start()
print("[Primal Hunt] client ready")
