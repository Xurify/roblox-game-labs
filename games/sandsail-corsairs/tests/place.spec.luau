local fs = require("@lune/fs")
local roblox = require("@lune/roblox")

return function(t, ctx)
	t.test("built place has the server, client and shared roots", function()
		t.ok(fs.isFile(ctx.place), "place file exists: " .. ctx.place)
		local game = roblox.deserializePlace(fs.readFile(ctx.place))
		local server = game:GetService("ServerScriptService"):FindFirstChild("Server")
		t.ok(server, "ServerScriptService.Server")
		local systems = server and server:FindFirstChild("Systems")
		t.ok(systems, "Server.Systems folder")
		for _, name in
			{ "Ctx", "Build", "Data", "World", "Figures", "Ships", "Combat", "Voyages", "Events", "Market", "Tester" }
		do
			t.ok(systems and systems:FindFirstChild(name), "Server.Systems." .. name)
		end

		local shared = game:GetService("ReplicatedStorage"):FindFirstChild("Shared")
		t.ok(shared, "ReplicatedStorage.Shared")
		t.ok(shared and shared:FindFirstChild("Config"), "Shared.Config")
		t.ok(shared and shared:FindFirstChild("Sim"), "Shared.Sim")

		local remotes = game:GetService("ReplicatedStorage"):FindFirstChild("Remotes")
		t.ok(remotes, "ReplicatedStorage.Remotes")
		for _, name in { "Intent", "State", "Fx", "Announce", "Zip", "Tester" } do
			local r = remotes and remotes:FindFirstChild(name)
			t.ok(r and r:IsA("RemoteEvent"), "RemoteEvent " .. name)
		end

		local playerScripts = game:GetService("StarterPlayer"):FindFirstChild("StarterPlayerScripts")
		local client = playerScripts and playerScripts:FindFirstChild("Client")
		t.ok(client, "StarterPlayerScripts.Client")
		for _, name in { "Theme", "Fx", "Helm", "Audio", "Ui", "Look", "TesterUi" } do
			t.ok(client and client:FindFirstChild(name), "Client." .. name)
		end
	end)
end
