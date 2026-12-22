--!strict
-- First thing the client runs: hang the dawn curtain before anything can pop in behind it.
local ReplicatedFirst = game:GetService("ReplicatedFirst")

local module = script.Parent:WaitForChild("Curtain", 10)
ReplicatedFirst:RemoveDefaultLoadingScreen()
if module then
	(require :: any)(module).open()
end
