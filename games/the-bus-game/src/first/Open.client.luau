--!strict
-- The first thing a player's computer runs, before the rest of the game has arrived: the evening and the two buttons.
local Evening = require(script.Parent:WaitForChild("Evening", 10) :: ModuleScript) :: any
local ok, why = pcall(Evening.open)
game:GetService("ReplicatedFirst"):RemoveDefaultLoadingScreen()
if not ok then
	warn("[Evening] " .. tostring(why))
end
