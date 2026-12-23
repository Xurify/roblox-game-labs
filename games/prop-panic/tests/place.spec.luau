local fs = require("@lune/fs")
local roblox = require("@lune/roblox")

return function(t, ctx)
	t.test("built place has all server, client, shared scripts and remotes", function()
		t.ok(fs.isFile(ctx.place), "place file exists: " .. ctx.place)
		local game = roblox.deserializePlace(fs.readFile(ctx.place))

		local sss = game:GetService("ServerScriptService")
		local server = sss:FindFirstChild("Server")
		t.ok(server, "ServerScriptService.Server")
		for _, name in
			{
				"Main",
				"Round",
				"Arrival",
				"Actors",
				"Combat",
				"Abilities",
				"Bots",
				"Shop",
				"Tester",
				"Data",
				"Payout",
				"Clock",
				"World",
			}
		do
			t.ok(server:FindFirstChild(name), "Server." .. name)
		end

		local rs = game:GetService("ReplicatedStorage")
		local shared = rs:FindFirstChild("Shared")
		t.ok(shared, "ReplicatedStorage.Shared")
		t.ok(shared:FindFirstChild("Config"), "Shared.Config")
		t.ok(shared:FindFirstChild("Net"), "Shared.Net")
		t.ok(shared:FindFirstChild("Sim"), "Shared.Sim")

		local remotes = rs:FindFirstChild("Remotes")
		t.ok(remotes, "ReplicatedStorage.Remotes")
		for _, name in { "Intent", "Request", "Tester", "Profile", "Notify", "Fx" } do
			t.ok(remotes:FindFirstChild(name), "Remotes." .. name)
		end
		t.ok(rs:FindFirstChild("RoundInfo"), "ReplicatedStorage.RoundInfo")
		t.ok(rs:FindFirstChild("ActorInfo"), "ReplicatedStorage.ActorInfo")

		local playerScripts = game:GetService("StarterPlayer"):FindFirstChild("StarterPlayerScripts")
		local client = playerScripts and playerScripts:FindFirstChild("Client")
		t.ok(client, "StarterPlayerScripts.Client")
		for _, name in { "Main", "Effects", "Panels", "TesterUI" } do
			t.ok(client:FindFirstChild(name), "Client." .. name)
		end
	end)
end
