--!strict
-- Front door to the interface: flight instruments, prompts, notes and the captain's table.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config)

local Art = require(script.Parent.Art)
local Fx = require(script.Parent.Fx)
local Input = require(script.Parent.Input)
local Motion = require(script.Parent.Kit.Motion)
local Sfx = require(script.Parent.Kit.Sfx)
local ShipCarry = require(script.Parent.ShipCarry)
local Chart = require(script.Parent.ui.Chart)
local Flight = require(script.Parent.ui.Flight)
local Locker = require(script.Parent.ui.Locker)
local Logbook = require(script.Parent.ui.Logbook)
local Look = require(script.Parent.ui.Look)
local Market = require(script.Parent.ui.Market)
local Notes = require(script.Parent.ui.Notes)
local Prompts = require(script.Parent.ui.Prompts)
local Shipyard = require(script.Parent.ui.Shipyard)
local Table = require(script.Parent.ui.Table)

local Hud = {
	onPresent = function() end,
}

local latest: { [string]: any } = {}
local onStage = false -- the title is over and the captain has the ship

-- The server names a mutation by id in some places and by its proper name in others.
local function rarity(mutation: any): any
	for _, m in Config.Mutations.List do
		if m.id == mutation or m.name == mutation then
			return m
		end
	end
	return nil
end

local function tint(mutation: any): Color3
	local m = rarity(mutation)
	return if m then Art.Mutation[m.id] else Color3.fromRGB(214, 156, 98)
end

local function screenOf(at: Vector3?): Vector2
	local cam = Workspace.CurrentCamera
	if not cam then
		return Vector2.zero
	end
	local view = cam.ViewportSize
	if at then
		local p, front = cam:WorldToViewportPoint(at)
		if front then
			return Vector2.new(math.clamp(p.X, 0, view.X), math.clamp(p.Y, 0, view.Y))
		end
	end
	return view / 2
end

local function stowed(payload: any)
	if payload.crate == false then
		return
	end
	local color = tint(payload.mutation)
	local cf = ShipCarry.read()
	Notes.fly(
		function(parent)
			return Look.crate(parent, 46, color)
		end,
		screenOf(if cf then cf.Position else nil),
		Flight.holdPoint(),
		0.45,
		function()
			Flight.stow(color)
		end
	)
	if payload.mutation then
		local name = payload.mutation
		local mult = tonumber(payload.mult) or 1
		local m = rarity(payload.mutation)
		if m then
			name = m.name
			mult = m.mult
		end
		Notes.rare(name, (Config.MaterialNames :: any)[payload.material] or "Salvage", mult, color)
	end
end

local function banked(payload: any)
	local n = 0
	Notes.banked(tostring(payload.dockName or "Haven"), tonumber(payload.gleam) or 0, tonumber(latest.holdCount) or 0)
	Flight.unload(function(from, _)
		for _ = 1, 3 do
			n += 1
			task.delay(math.random() * 0.12, function()
				Notes.fly(
					function(parent)
						return Look.coin(parent, 30)
					end,
					from,
					Flight.pursePoint(),
					0.55 + math.random() * 0.2,
					function()
						Sfx.play("coin", { vol = 0.5 })
					end
				)
			end)
		end
	end, tonumber(payload.gleam) or 0)
	if (tonumber(payload.rank) or 1) > (tonumber(payload.oldRank) or 1) then
		task.delay(2.7, function()
			Notes.ranked(payload.rank, payload.unlocks or {})
			Motion.kickFov(4)
		end)
	end
end

function Hud.toggleTab(tab: string?)
	if onStage then
		Table.open(if tab == "bazaar" then "market" elseif tab == "hangar" or not tab then "yard" else tab)
	end
end

function Hud.close()
	Table.close()
end

function Hud.isOpen(): boolean
	return Table.isOpen()
end

function Hud.announce(text: string, color: Color3?)
	Notes.say(text, color)
end

function Hud.updateState(state: { [string]: any })
	latest = state
	Flight.update(state)
	Prompts.update(state)
	Table.update(state)
	Table.flag("log", Logbook.waiting(state))
end

function Hud.updateMarket(market: { [string]: any })
	Table.market(market)
end

-- Called once the title has lifted.
function Hud.present()
	onStage = true
	Flight.show(true)
	Prompts.show(true)
	Notes.resume()
	Input.showTouch(true)
	Hud.onPresent()
end

function Hud.presented(): boolean
	return onStage
end

function Hud.start()
	Players.LocalPlayer:WaitForChild("PlayerGui", 10)
	Look.prepare()
	Flight.start()
	Prompts.start()
	Notes.start()
	Table.add("yard", "Shipyard", "hammer-code", Shipyard.make)
	Table.add("chart", "Chart", "compass", Chart.make)
	Table.add("market", "Market", "shopping-basket", Market.make)
	Table.add("log", "Logbook", "book-open", Logbook.make)
	Table.add("paint", "Paints", "paint-bucket", Locker.make)
	Table.start()
	Flight.onSatchel = function()
		Hud.toggleTab("hangar")
	end
	Fx.onStow = stowed
	Fx.onCharted = function(payload: any)
		Notes.place(tostring(payload.name or ""), tonumber(payload.gleam) or 0)
	end
	Fx.onBank = banked
end

return Hud
