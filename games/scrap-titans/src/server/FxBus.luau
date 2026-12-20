--!strict
-- Batches visual effects per frame and ships them to clients in one message.
-- Effects are pure visuals; clients never report anything back.
local Players = game:GetService("Players")
local Net = require(script.Parent.Net)

local FxBus = {}

-- Each effect is a small array: { kind, ... }.
local all: { { any } } = {}
local personal: { [Player]: { { any } } } = {}

function FxBus.emit(fx: { any })
	if #all < 160 then
		table.insert(all, fx)
	end
end

function FxBus.to(player: Player?, fx: { any })
	if player == nil then
		return
	end
	local list = personal[player]
	if list == nil then
		list = {}
		personal[player] = list
	end
	if #list < 60 then
		table.insert(list, fx)
	end
end

function FxBus.flush()
	if #all > 0 then
		Net.Fx:FireAllClients(all)
		all = {}
	end
	for player, list in personal do
		if player.Parent == Players then
			Net.Fx:FireClient(player, list)
		end
	end
	table.clear(personal)
end

return FxBus
