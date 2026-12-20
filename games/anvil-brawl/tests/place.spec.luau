local fs = require("@lune/fs")
local roblox = require("@lune/roblox")

return function(t, ctx)
	t.test("built place has server, client, shared scripts and remotes", function()
		t.ok(fs.isFile(ctx.place), "place file exists: " .. ctx.place)
		local game = roblox.deserializePlace(fs.readFile(ctx.place))

		local rs = game:GetService("ReplicatedStorage")
		local shared = rs:FindFirstChild("Shared")
		t.ok(shared, "ReplicatedStorage.Shared")
		t.ok(shared:FindFirstChild("Config"), "Shared.Config")
		local sim = shared:FindFirstChild("Sim")
		t.ok(sim, "Shared.Sim")
		for _, name in
			{
				"Assembler",
				"Blueprint",
				"BotBrain",
				"Combat",
				"Economy",
				"Events",
				"Merchant",
				"Pacing",
				"Profile",
				"Progression",
				"Rng",
				"Rolls",
				"Royalty",
				"Session",
			}
		do
			t.ok(sim:FindFirstChild(name), "Shared.Sim." .. name)
		end

		local remotes = rs:FindFirstChild("Remotes")
		t.ok(remotes, "ReplicatedStorage.Remotes")
		local intent = remotes:FindFirstChild("Intent")
		local push = remotes:FindFirstChild("Push")
		t.ok(intent and intent.ClassName == "RemoteEvent", "Remotes.Intent RemoteEvent")
		t.ok(push and push.ClassName == "RemoteEvent", "Remotes.Push RemoteEvent")

		local server = game:GetService("ServerScriptService"):FindFirstChild("Server")
		t.ok(server, "ServerScriptService.Server")
		for _, name in
			{
				"Main",
				"Ctx",
				"Net",
				"Store",
				"World",
				"Weapons",
				"Fighters",
				"Arenas",
				"Systems",
				"Tester",
			}
		do
			t.ok(server:FindFirstChild(name), "Server." .. name)
		end

		local playerScripts = game:GetService("StarterPlayer"):FindFirstChild("StarterPlayerScripts")
		local client = playerScripts and playerScripts:FindFirstChild("Client")
		t.ok(client, "StarterPlayerScripts.Client")
		for _, name in { "Main", "UI", "Net", "Fx", "Hud", "Forge", "Menus", "TesterPanel", "Input" } do
			t.ok(client:FindFirstChild(name), "Client." .. name)
		end
	end)
end
