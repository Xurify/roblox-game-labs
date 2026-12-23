local fs = require("@lune/fs")
local roblox = require("@lune/roblox")

return function(t, ctx)
	t.test("built place has server, client, shared scripts and all remotes", function()
		t.ok(fs.isFile(ctx.place), "place file exists: " .. ctx.place)
		local game = roblox.deserializePlace(fs.readFile(ctx.place))

		local serverRoot = game:GetService("ServerScriptService"):FindFirstChild("Server")
		t.ok(serverRoot, "ServerScriptService.Server")
		for _, name in { "Main", "World", "Ships", "Creatures", "Bots", "Net", "Data", "Build", "Clock" } do
			t.ok(serverRoot:FindFirstChild(name), "Server." .. name)
		end

		local sharedRoot = game:GetService("ReplicatedStorage"):FindFirstChild("Shared")
		t.ok(sharedRoot, "ReplicatedStorage.Shared")
		t.ok(sharedRoot:FindFirstChild("Config"), "Shared.Config")
		local simRoot = sharedRoot:FindFirstChild("Sim")
		t.ok(simRoot, "Shared.Sim")
		for _, name in
			{
				"ShipFrame",
				"ShipMotion",
				"Shoal",
				"ShipPredictor",
				"ShipStats",
				"Economy",
				"Progression",
				"WorldClock",
				"WorldGen",
				"Bazaar",
				"BotBrain",
				"Wallet",
				"Rng",
			}
		do
			t.ok(simRoot:FindFirstChild(name), "Shared.Sim." .. name)
		end

		local remotes = game:GetService("ReplicatedStorage"):FindFirstChild("Remotes")
		t.ok(remotes, "ReplicatedStorage.Remotes")
		for _, name in { "Intent", "ShipSnap", "PassengerPose", "State", "Market", "Announce", "Fx", "Tester" } do
			t.ok(remotes:FindFirstChild(name), "Remotes." .. name)
		end

		local playerScripts = game:GetService("StarterPlayer"):FindFirstChild("StarterPlayerScripts")
		local clientRoot = playerScripts and playerScripts:FindFirstChild("Client")
		t.ok(clientRoot, "StarterPlayerScripts.Client")
		for _, name in { "Main", "ShipCarry", "Fx", "Input", "Hud", "TesterPanel" } do
			t.ok(clientRoot:FindFirstChild(name), "Client." .. name)
		end
	end)
end
