--!strict
-- Lab place only. Synchronize two real clients, and exercise a character reset.
local Players = game:GetService("Players")
local gate = Instance.new("RemoteEvent")
gate.Name = "CoopTest"
local ready: { [Player]: boolean } = {}
gate.OnServerEvent:Connect(function(p: Player, what: string)
	if what == "ready" then
		ready[p] = true
		local n = 0
		for _ in ready do
			n += 1
		end
		if n == 2 then
			workspace:SetAttribute("CoopStart", workspace:GetServerTimeNow() + 2)
		end
	elseif what == "reset" and p.Character then
		local h = p.Character:FindFirstChildOfClass("Humanoid")
		if h then
			h.Health = 0
		end
	end
end)
gate.Parent = game:GetService("ReplicatedStorage")
