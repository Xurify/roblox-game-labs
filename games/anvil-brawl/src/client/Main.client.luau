--!strict
-- Client entry point: raises the title doors, sculpts everything behind them, then wires the screens.
-- The server stays authoritative; the client only sends intents and draws state.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

ReplicatedStorage:WaitForChild("Shared", 10)
local Config = require(ReplicatedStorage.Shared.Config)

local Art = script.Parent.Art
local Bench = require(Art.Bench)
local Crater = require(Art.Crater)
local Creatures = require(Art.Creatures)
local Smith = require(Art.Smith)
local WeaponArt = require(Art.WeaponArt)
local BigBell = require(script.Parent.BigBell)
local Forge = require(script.Parent.Forge)
local Fx = require(script.Parent.Fx)
local Hero = require(script.Parent.Hero)
local Hud = require(script.Parent.Hud)
local Input = require(script.Parent.Input)
local Look = require(script.Parent.Look)
local Menus = require(script.Parent.Menus)
local Net = require(script.Parent.Net)
local Prompts = require(script.Parent.Prompts)
local Result = require(script.Parent.Result)
local RoundEnd = require(script.Parent.RoundEnd)
local Sound = require(script.Parent.Sound)
local TesterPanel = require(script.Parent.TesterPanel)
local Title = require(script.Parent.Title)
local UI = require(script.Parent.UI)

local function try(name: string, fn: () -> ())
	local ok, err = pcall(fn)
	if not ok then
		warn(string.format("[%s] client %s failed: %s", Config.Title, name, tostring(err)))
	end
end

Hud.openPanel = function(name: string)
	if name == "forge" then
		Menus.close()
		Forge.open()
	else
		Forge.close()
		Menus.open(name)
	end
end
local function covering(): boolean
	return Forge.isOpen() or Menus.isOpen()
end
local function covered()
	local on = covering()
	Hud.forgeOpen(on)
	Prompts.hide(on)
end
Forge.onOpen = function()
	Menus.close()
	covered()
	Result.close()
end
Forge.onClose = covered
Menus.onOpen = function()
	Forge.close()
	covered()
	Result.close()
end
Menus.onClose = covered
Result.onOpen = function(side: string)
	if side == "mid" then
		Menus.close()
		Hud.show(false)
	end
end
Result.onClose = function(side: string)
	if side == "mid" and not covering() then
		Hud.show(true)
	end
end
BigBell.blocked = covering
BigBell.openForge = function(slot: number, focus: any)
	Menus.close()
	Forge.open(slot, focus)
end
Hud.onSwing = BigBell.swing
Menus.onEditSlot = function(slot: number)
	Menus.close()
	Forge.open(slot)
end

UI.paintAll()
try("Sound", Sound.start)
try("Hud", Hud.start)
task.spawn(function()
	try("Title", function()
		Title.run(function()
			Hud.show(true)
			Sound.music(1)
		end)
	end)
end)

for _, entry in
	{
		{ "Fx", Fx.start },
		{ "WeaponArt", WeaponArt.start },
		{ "Creatures", Creatures.start },
		{ "Smith", Smith.start },
		{ "Forge", Forge.start },
		{ "Menus", Menus.start },
		{ "Prompts", Prompts.start },
		{ "TesterPanel", TesterPanel.start },
		{ "BigBell", BigBell.start },
		{ "RoundEnd", RoundEnd.start },
		{ "Hero", Hero.start },
		{ "Look", Look.start },
		{ "Input", Input.start },
		{ "Net", Net.start },
	}
do
	try(tostring(entry[1]), entry[2] :: () -> ())
end

task.spawn(function()
	local t0 = os.clock()
	local pending = 4
	local function done()
		pending -= 1
	end
	task.spawn(function()
		try("Crater", function()
			Crater.build(function(p)
				Title.progress(p * 0.9)
			end)
		end)
		done()
	end)
	task.spawn(function()
		try("Sky", Crater.sky)
		done()
	end)
	task.spawn(function()
		try("WeaponArt", WeaponArt.load)
		try("Bench", Bench.load)
		done()
	end)
	task.spawn(function()
		try("Smith", Smith.load)
		try("Creatures", Creatures.load)
		done()
	end)
	while pending > 0 and os.clock() - t0 < 20 do
		task.wait()
	end
	print(string.format("[%s] sculpted in %.1f s", Config.Title, os.clock() - t0))
	Title.ready()
end)

print(string.format("[%s] client ready %s", Config.Title, Config.Build))
