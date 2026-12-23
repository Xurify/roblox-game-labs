local fs = require("@lune/fs")
local roblox = require("@lune/roblox")

local ExpectedRemotes = {
	"Action",
	"Sprint",
	"Autopilot",
	"Gadget",
	"FireLoud",
	"Meta",
	"Trade",
	"Tester",
	"State",
	"Event",
	"Profile",
	"TradeState",
	"Ping",
	"Results",
}

return function(t, ctx)
	t.test("built place has the server, client and shared roots", function()
		t.ok(fs.isFile(ctx.place), "place file exists: " .. ctx.place)
		local game = roblox.deserializePlace(fs.readFile(ctx.place))
		local server = game:GetService("ServerScriptService"):FindFirstChild("Server")
		local shared = game:GetService("ReplicatedStorage"):FindFirstChild("Shared")
		local playerScripts = game:GetService("StarterPlayer"):FindFirstChild("StarterPlayerScripts")
		local charScripts = game:GetService("StarterPlayer"):FindFirstChild("StarterCharacterScripts")
		local client = playerScripts and playerScripts:FindFirstChild("Client")
		t.ok(server, "ServerScriptService.Server")
		t.ok(shared, "ReplicatedStorage.Shared")
		t.ok(client, "StarterPlayerScripts.Client")
		t.ok(charScripts and charScripts:FindFirstChild("Animate"), "StarterCharacterScripts.Animate")
		t.ok(server:FindFirstChild("Main"), "Server.Main")
		t.ok(server:FindFirstChild("GameService"), "Server.GameService")
		t.ok(server:FindFirstChild("Arrival"), "Server.Arrival")
		t.ok(server:FindFirstChild("WorldBuilder"), "Server.WorldBuilder")
		t.ok(server:FindFirstChild("Store"), "Server.Store")
		t.ok(client:FindFirstChild("Main"), "Client.Main")
		t.ok(client:FindFirstChild("Hud"), "Client.Hud")
		t.ok(client:FindFirstChild("Cast"), "Client.Cast")
		t.ok(client:FindFirstChild("Effects"), "Client.Effects")
		t.ok(shared:FindFirstChild("Rig"), "Shared.Rig")
		t.ok(shared:FindFirstChild("Remotes"), "Shared.Remotes")
	end)

	t.test("built place includes every RemoteEvent", function()
		local game = roblox.deserializePlace(fs.readFile(ctx.place))
		local remotes = game:GetService("ReplicatedStorage"):FindFirstChild("Remotes")
		t.ok(remotes, "ReplicatedStorage.Remotes exists")
		for _, name in ExpectedRemotes do
			local remote = remotes:FindFirstChild(name)
			t.ok(remote and remote.ClassName == "RemoteEvent", "RemoteEvent " .. name)
		end
	end)
end
