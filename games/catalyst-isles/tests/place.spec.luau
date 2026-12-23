local fs = require("@lune/fs")
local roblox = require("@lune/roblox")

return function(t, ctx)
	t.test("built place contains all server, client, shared modules and remotes", function()
		t.ok(fs.isFile(ctx.place), "place file exists: " .. ctx.place)
		local game = roblox.deserializePlace(fs.readFile(ctx.place))

		local serverRoot = game:GetService("ServerScriptService"):FindFirstChild("Server")
		t.ok(serverRoot, "ServerScriptService.Server")
		for _, name in
			{ "Main", "Arrival", "Bots", "Clock", "Combat", "Economy", "Modes", "Net", "PlayerData", "Tester", "World" }
		do
			t.ok(serverRoot:FindFirstChild(name), "Server." .. name)
		end

		local sharedRoot = game:GetService("ReplicatedStorage"):FindFirstChild("Shared")
		t.ok(sharedRoot, "ReplicatedStorage.Shared")
		t.ok(sharedRoot:FindFirstChild("Config"), "Shared.Config")
		local simRoot = sharedRoot:FindFirstChild("Sim")
		t.ok(simRoot, "Shared.Sim")
		for _, name in
			{
				"BotBrain",
				"Chemistry",
				"Matchmaking",
				"Merchant",
				"Mutations",
				"Pacing",
				"Profile",
				"Progression",
				"Raid",
				"ReactionData",
				"Schedule",
				"Session",
				"Trading",
			}
		do
			t.ok(simRoot:FindFirstChild(name), "Shared.Sim." .. name)
		end

		local remotes = game:GetService("ReplicatedStorage"):FindFirstChild("Remotes")
		t.ok(remotes, "ReplicatedStorage.Remotes")
		for _, name in { "Cast", "Dash", "Request", "Tester", "State", "Fx", "Notify", "Match" } do
			local r = remotes:FindFirstChild(name)
			t.ok(r and r.ClassName == "RemoteEvent", "Remotes." .. name .. " is RemoteEvent")
		end

		local playerScripts = game:GetService("StarterPlayer"):FindFirstChild("StarterPlayerScripts")
		local clientRoot = playerScripts and playerScripts:FindFirstChild("Client")
		t.ok(clientRoot, "StarterPlayerScripts.Client")
		for _, name in { "Main", "Theme", "FX", "Controls", "HUD", "Panels", "TesterPanel" } do
			t.ok(clientRoot:FindFirstChild(name), "Client." .. name)
		end
	end)
end
