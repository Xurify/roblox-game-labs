--!strict
-- Starts the passenger demo when the local player gets the attribute FolkDemo.
local Players = game:GetService("Players")
local me = Players.LocalPlayer
local function look()
	if me:GetAttribute("FolkDemo") then
		require(script.Parent.Demo).show()
	end
end
me:GetAttributeChangedSignal("FolkDemo"):Connect(look)
look()
