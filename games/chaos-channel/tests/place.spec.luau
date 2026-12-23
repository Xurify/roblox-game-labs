local fs = require("@lune/fs")
local roblox = require("@lune/roblox")

return function(t, ctx)
	t.test("built place has server, client, shared modules and remotes", function()
		t.ok(fs.isFile(ctx.place), "place file exists: " .. ctx.place)
		local game = roblox.deserializePlace(fs.readFile(ctx.place))

		local sss = game:GetService("ServerScriptService")
		local server = sss:FindFirstChild("Server")
		t.ok(server, "ServerScriptService.Server")
		for _, name in
			{ "Main", "Arrival", "Clock", "Net", "Data", "World", "Rig", "Meta", "Match", "Timber", "Tester" }
		do
			t.ok(server:FindFirstChild(name), "Server." .. name)
		end

		local rs = game:GetService("ReplicatedStorage")
		local shared = rs:FindFirstChild("Shared")
		t.ok(shared, "ReplicatedStorage.Shared")
		t.ok(shared:FindFirstChild("Config"), "Shared.Config")
		local sim = shared:FindFirstChild("Sim")
		t.ok(sim, "Shared.Sim")
		for _, name in
			{
				"BotBrain",
				"Director",
				"DirectorAI",
				"Economy",
				"Fall",
				"MatchSim",
				"Mutations",
				"Pacing",
				"Profile",
				"Progression",
				"RateLimit",
				"Rng",
				"Schedule",
				"Trade",
				"Votes",
				"Workshop",
				"Zone",
			}
		do
			t.ok(sim:FindFirstChild(name), "Shared.Sim." .. name)
		end

		local remotes = rs:FindFirstChild("Remotes")
		t.ok(remotes, "ReplicatedStorage.Remotes")
		local intent = remotes:FindFirstChild("Intent")
		local sync = remotes:FindFirstChild("Sync")
		t.ok(intent and intent.ClassName == "RemoteEvent", "Remotes.Intent RemoteEvent")
		t.ok(sync and sync.ClassName == "RemoteEvent", "Remotes.Sync RemoteEvent")

		local playerScripts = game:GetService("StarterPlayer"):FindFirstChild("StarterPlayerScripts")
		local client = playerScripts and playerScripts:FindFirstChild("Client")
		t.ok(client, "StarterPlayerScripts.Client")
		for _, name in { "Main", "Ui", "Hud", "Controls", "Fx", "Panels", "DirectorView", "Tester" } do
			t.ok(client:FindFirstChild(name), "Client." .. name)
		end
	end)
end
