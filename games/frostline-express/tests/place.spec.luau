local fs = require("@lune/fs")
local roblox = require("@lune/roblox")

return function(t, ctx)
	t.test("built place has server, client, shared scripts and all remotes", function()
		t.ok(fs.isFile(ctx.place), "place file exists: " .. ctx.place)
		local game = roblox.deserializePlace(fs.readFile(ctx.place))
		local server = game:GetService("ServerScriptService"):FindFirstChild("Server")
		local shared = game:GetService("ReplicatedStorage"):FindFirstChild("Shared")
		local remotes = game:GetService("ReplicatedStorage"):FindFirstChild("Remotes")
		local playerScripts = game:GetService("StarterPlayer"):FindFirstChild("StarterPlayerScripts")
		local client = playerScripts and playerScripts:FindFirstChild("Client")

		t.ok(server, "ServerScriptService.Server")
		t.ok(shared, "ReplicatedStorage.Shared")
		t.ok(remotes, "ReplicatedStorage.Remotes")
		t.ok(client, "StarterPlayerScripts.Client")

		for _, name in { "Arrival", "World", "Rigs", "Profiles", "MetaService", "MatchService", "TesterService" } do
			t.ok(server:FindFirstChild(name), "Server." .. name)
		end
		for _, name in { "UI", "Scenery" } do
			t.ok(client:FindFirstChild(name), "Client." .. name)
		end
		for _, name in { "Config", "Net", "Sim" } do
			t.ok(shared:FindFirstChild(name), "Shared." .. name)
		end
		for _, name in { "Action", "MetaAction", "Tester", "Snapshot", "Notice", "ProfileSync" } do
			local remote = remotes:FindFirstChild(name)
			t.ok(remote and remote:IsA("RemoteEvent"), "RemoteEvent " .. name)
		end
	end)
end
