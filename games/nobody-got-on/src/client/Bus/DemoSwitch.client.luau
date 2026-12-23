--!strict
-- In Studio: set the attribute BusDemo on workspace to true and press Play to see only the bus and the road.
local RunService = game:GetService("RunService")
if RunService:IsStudio() then
	local started = false
	local function look()
		if workspace:GetAttribute("BusDemo") and not started then
			started = true
			(require(script.Parent.Demo) :: any).start()
		end
	end
	workspace:GetAttributeChangedSignal("BusDemo"):Connect(look)
	look()
end
