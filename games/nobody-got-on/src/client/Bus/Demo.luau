--!strict
-- Demo: shows only the bus and the road, without the rest of the game. For tests and pictures.
-- Demo.start() returns { bus, road }. DemoSwitch starts it when workspace has the attribute BusDemo (Studio only).
local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")

local Demo = {}

function Demo.start(): any
	local base = workspace:FindFirstChild("Baseplate")
	if base then
		base:Destroy()
	end
	local folder = Instance.new("Folder")
	folder.Name = "Ride"
	folder.Parent = workspace
	local Bus = require(script.Parent) :: any
	local t = os.clock()
	local bus = Bus.new(folder)
	print(string.format("[Demo] bus built in %.1f s", os.clock() - t))
	Lighting.ClockTime = 0
	RunService.RenderStepped:Connect(function(dt)
		bus:step(dt)
	end)
	return { bus = bus, folder = folder }
end

return Demo
