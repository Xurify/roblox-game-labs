local fs = require("@lune/fs")
local roblox = require("@lune/roblox")

return function(t, ctx)
	t.test("built place has server, client, shared roots and all modules", function()
		t.ok(fs.isFile(ctx.place), "place file exists: " .. ctx.place)
		local game = roblox.deserializePlace(fs.readFile(ctx.place))

		local server = game:GetService("ServerScriptService"):FindFirstChild("Server")
		t.ok(server, "ServerScriptService.Server")
		for _, name in
			{
				"Main",
				"World",
				"Clock",
				"Net",
				"FxBus",
				"Data",
				"Mechs",
				"Session",
				"Events",
				"Progression",
				"Bots",
				"Climb",
				"Matches",
				"Raids",
				"Builder",
				"Tester",
			}
		do
			t.ok(server:FindFirstChild(name), "Server." .. name)
		end

		local shared = game:GetService("ReplicatedStorage"):FindFirstChild("Shared")
		t.ok(shared, "ReplicatedStorage.Shared")
		t.ok(shared:FindFirstChild("Config"), "Shared.Config")
		t.ok(shared:FindFirstChild("Defs"), "Shared.Defs")
		local sim = shared:FindFirstChild("Sim")
		t.ok(sim, "Shared.Sim")
		for _, name in
			{
				"Cab",
				"Climb",
				"Graft",
				"MechGraph",
				"Blueprint",
				"BotBuilds",
				"Brain",
				"Calendar",
				"Colossus",
				"Drive",
				"Economy",
				"Loot",
				"Market",
				"Matchmaking",
				"Pacing",
				"Profile",
			}
		do
			t.ok(sim:FindFirstChild(name), "Shared.Sim." .. name)
		end

		local playerScripts = game:GetService("StarterPlayer"):FindFirstChild("StarterPlayerScripts")
		local client = playerScripts and playerScripts:FindFirstChild("Client")
		t.ok(client, "StarterPlayerScripts.Client")
		for _, name in
			{
				"Main",
				"Fx",
				"CameraDrive",
				"Audio",
				"Box",
				"Title",
				"Pick",
				"ClimbHud",
				"ClimbEnd",
				"Hud",
				"Hub",
				"Menu",
				"Garage",
				"Results",
				"Tester",
			}
		do
			t.ok(client:FindFirstChild(name, true), "Client." .. name)
		end
	end)

	t.test("built place defines all Remotes and disables CharacterAutoLoads", function()
		local game = roblox.deserializePlace(fs.readFile(ctx.place))
		local remotes = game:GetService("ReplicatedStorage"):FindFirstChild("Remotes")
		t.ok(remotes, "ReplicatedStorage.Remotes")
		local drive = remotes:FindFirstChild("Drive")
		t.ok(drive and drive.ClassName == "UnreliableRemoteEvent", "Remotes.Drive is UnreliableRemoteEvent")
		for _, name in { "Action", "Tester", "Sync", "Fx", "Notice" } do
			local r = remotes:FindFirstChild(name)
			t.ok(r and r.ClassName == "RemoteEvent", "Remotes." .. name .. " is RemoteEvent")
		end
		t.eq(game:GetService("Players").CharacterAutoLoads, false, "CharacterAutoLoads=false")
	end)
end
