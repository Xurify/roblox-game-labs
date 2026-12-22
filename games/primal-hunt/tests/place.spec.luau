local fs = require("@lune/fs")
local roblox = require("@lune/roblox")

return function(t, ctx)
	t.test("built place has the server, client, shared modules and remotes", function()
		t.ok(fs.isFile(ctx.place), "place file exists: " .. ctx.place)
		local game = roblox.deserializePlace(fs.readFile(ctx.place))

		local serverRoot = game:GetService("ServerScriptService"):FindFirstChild("Server")
		t.ok(serverRoot, "ServerScriptService.Server")
		for _, name in { "Main", "World", "Store", "MatchHost", "LodgeService" } do
			t.ok(serverRoot:FindFirstChild(name), "Server." .. name)
		end

		local sharedRoot = game:GetService("ReplicatedStorage"):FindFirstChild("Shared")
		t.ok(sharedRoot, "ReplicatedStorage.Shared")
		t.ok(sharedRoot:FindFirstChild("Config"), "Shared.Config")
		local simRoot = sharedRoot:FindFirstChild("Sim")
		t.ok(simRoot, "Shared.Sim")
		for _, name in { "Engine", "Combat", "BotBrain", "Economy", "Catalog", "Mutation", "Trade", "WorldClock" } do
			t.ok(simRoot:FindFirstChild(name), "Shared.Sim." .. name)
		end

		local remotes = game:GetService("ReplicatedStorage"):FindFirstChild("Remotes")
		t.ok(remotes, "ReplicatedStorage.Remotes")
		t.ok(remotes:FindFirstChild("Action"), "Remotes.Action")
		t.ok(remotes:FindFirstChild("Push"), "Remotes.Push")
		t.ok(remotes:FindFirstChild("Snapshot"), "Remotes.Snapshot")

		local playerScripts = game:GetService("StarterPlayer"):FindFirstChild("StarterPlayerScripts")
		local clientRoot = playerScripts and playerScripts:FindFirstChild("Client")
		t.ok(clientRoot, "StarterPlayerScripts.Client")
		for _, name in { "Main", "State", "Input", "Sound", "Kit", "World", "Actors", "View", "Fx", "Ui" } do
			t.ok(clientRoot:FindFirstChild(name), "Client." .. name)
		end

		local ws = game:GetService("Workspace")
		t.ok(ws:FindFirstChild("LodgeFloor"), "Workspace.LodgeFloor")
		t.ok(ws:FindFirstChild("SpawnLocation"), "Workspace.SpawnLocation")
	end)
end
