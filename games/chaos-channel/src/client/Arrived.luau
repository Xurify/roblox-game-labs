--!strict
-- True once the server knows this player can see the game (no loading screen or pre-roll ad in front of it).
-- Titles wait for it, so nobody misses one. After four minutes they stop waiting.
local Players = game:GetService("Players")

local joined = os.clock()

return function(): boolean
	return Players.LocalPlayer:GetAttribute("Here") == true or os.clock() - joined > 240
end
