--!strict
-- Client entry point: wire Net, Fx, Hud, Forge, Menus, TesterPanel and Input.
-- The server stays authoritative; the client only sends intents and renders state.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

ReplicatedStorage:WaitForChild("Shared", 10)
local Config = require(ReplicatedStorage.Shared.Config)

local Crater = require(script.Parent.Art.Crater)
local Forge = require(script.Parent.Forge)
local Fx = require(script.Parent.Fx)
local Hud = require(script.Parent.Hud)
local Input = require(script.Parent.Input)
local Menus = require(script.Parent.Menus)
local Net = require(script.Parent.Net)
local TesterPanel = require(script.Parent.TesterPanel)

Hud.openPanel = function(name: string)
	if name == "forge" then
		Menus.close()
		Forge.open()
	else
		Forge.close()
		Menus.open(name)
	end
end

Forge.onOpen = function()
	Menus.close()
end

Menus.onOpen = function()
	Forge.close()
end

Menus.onEditSlot = function(slot: number)
	Forge.open(slot)
end

task.spawn(function()
	local t0 = os.clock()
	Crater.build()
	print(string.format("[%s] crater built in %.1f s", Config.Title, os.clock() - t0))
end)

for _, entry in
	{
		{ "Fx", Fx.start },
		{ "Hud", Hud.start },
		{ "Forge", Forge.start },
		{ "Menus", Menus.start },
		{ "TesterPanel", TesterPanel.start },
		{ "Input", Input.start },
		{ "Net", Net.start },
	}
do
	local ok, err = pcall(entry[2] :: () -> ())
	if not ok then
		warn(string.format("[%s] client %s failed: %s", Config.Title, tostring(entry[1]), tostring(err)))
	end
end

print(string.format("[%s] client ready %s", Config.Title, Config.Build))
