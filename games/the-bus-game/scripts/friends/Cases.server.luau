--!strict
-- Lab place only. Synchronize two real clients, and exercise a character reset.
local Trip = require(script.Parent:WaitForChild("Trip", 20) :: any)
local gate = Instance.new("RemoteEvent")
gate.Name = "CoopTest"
gate:SetAttribute("Mode", "cases")
local ready: { [Player]: boolean } = {}
gate.OnServerEvent:Connect(function(p: Player, what: string)
	if what == "add" and p.UserId == -1 then
		game:GetService("StudioTestService"):AddPlayers(1)
	elseif what == "ready" then
		ready[p] = true
		local n = 0
		for _ in ready do
			n += 1
		end
		if n == 2 then
			workspace:SetAttribute("CoopStart", workspace:GetServerTimeNow() + 2)
		end
	elseif what == "rejoin" then
		-- Keep the test socket, but remove the avatar and membership. Re-enter
		-- through the real server handlers with ready arriving before the profile.
		Trip.leave(p)
		local old = p.Character
		if old then
			p.Character = nil
			old:Destroy()
		end
		Trip.act(p, "ready")
		Trip.join(p)
	elseif what == "reset" and p.Character then
		local h = p.Character:FindFirstChildOfClass("Humanoid")
		if h then
			h.Health = 0
		end
	end
end)
gate.Parent = game:GetService("ReplicatedStorage")
-- where the server sees whoever asks for the wheel
local remotes = game:GetService("ReplicatedStorage"):WaitForChild("Remotes", 20) :: any
remotes.Ask.OnServerEvent:Connect(function(p: Player, topic: any, a: any)
	if topic == "wheel" and a == true then
		local c = p.Character
		local root = c and c:FindFirstChild("HumanoidRootPart") :: BasePart?
		local h = c and c:FindFirstChildOfClass("Humanoid")
		print("LAB_SEEN", p.Name, root and root.Position, root and root.Anchored, h and h.Sit, h and h.SeatPart)
	end
end)
