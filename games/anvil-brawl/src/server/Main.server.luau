--!strict
-- Server entry point: fill the late-bound registry, build the world, start systems.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Ctx = require(script.Parent.Ctx)

Ctx.Store = require(script.Parent.Store)
Ctx.Net = require(script.Parent.Net)
Ctx.World = require(script.Parent.World)
Ctx.Weapons = require(script.Parent.Weapons)
Ctx.Fighters = require(script.Parent.Fighters)
Ctx.Arenas = require(script.Parent.Arenas)
Ctx.Systems = require(script.Parent.Systems)
Ctx.Bell = require(script.Parent.Bell)
Ctx.Tester = require(script.Parent.Tester)
Ctx.weekShift = 0

Ctx.World.build()
for _, name in { "Net", "Store", "Weapons", "Fighters", "Arenas", "Systems", "Bell", "Tester" } do
	local m = Ctx[name]
	local ok, err = pcall(m.start)
	if not ok then
		warn(string.format("[%s] %s failed to start: %s", Config.Title, name, tostring(err)))
	end
end

print(string.format("[%s] server ready %s", Config.Title, Config.Build))
