--!strict
-- Lab copy only. Add a new Studio client once the driver is on the road.
local arrival = Instance.new("RemoteEvent")
arrival.Name = "LateArrival"
arrival:SetAttribute("Stage", "late")
arrival.OnServerEvent:Once(function()
	print("LAB_MP adding late client")
	game:GetService("StudioTestService"):AddPlayers(1)
end)
arrival.Parent = game:GetService("ReplicatedStorage")
