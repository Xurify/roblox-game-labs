--!strict
-- A player can be on the server well before they see the game: the device is still loading, or a pre-roll ad covers the
-- screen. Whatever would start without them asks here first. The "Here" attribute tells their client the same thing.
local Players = game:GetService("Players")

local Arrival = {}

function Arrival.here(player: Player): boolean
	return player:GetAttribute("Here") == true
end

-- Everyone who can see the game right now.
function Arrival.list(): { Player }
	local out = {}
	for _, player in Players:GetPlayers() do
		if Arrival.here(player) then
			table.insert(out, player)
		end
	end
	return out
end

-- Runs once the player can see the game; never, if they leave first.
function Arrival.when(player: Player, fn: () -> ())
	task.spawn(function()
		while player.Parent and not Arrival.here(player) do
			task.wait(0.1)
		end
		if player.Parent then
			fn()
		end
	end)
end

local function watch(player: Player)
	local function check()
		if player.Presence == Enum.PlayerPresence.Connected then
			player:SetAttribute("Here", true)
		end
	end
	player:GetPropertyChangedSignal("Presence"):Connect(check)
	check()
end

Players.PlayerAdded:Connect(watch)
for _, player in Players:GetPlayers() do
	watch(player)
end

return Arrival
