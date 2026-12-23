local fs = require("@lune/fs")
local roblox = require("@lune/roblox")

return function(t, ctx)
	t.test("built place has the server, client and shared roots", function()
		t.ok(fs.isFile(ctx.place), "place file exists: " .. ctx.place)
		local game = roblox.deserializePlace(fs.readFile(ctx.place))
		t.ok(game:GetService("ServerScriptService"):FindFirstChild("Server"), "ServerScriptService.Server")
		t.ok(game:GetService("ReplicatedStorage"):FindFirstChild("Shared"), "ReplicatedStorage.Shared")
		local playerScripts = game:GetService("StarterPlayer"):FindFirstChild("StarterPlayerScripts")
		local client = playerScripts and playerScripts:FindFirstChild("Client")
		t.ok(client, "StarterPlayerScripts.Client")
		for _, name in { "Main", "Ride", "StopKit", "Hands", "Hud", "HudEnd", "HudIcons", "Tester", "Plain", "Stops" } do
			t.ok(client:FindFirstChild(name), "Client." .. name)
		end
		local server = game:GetService("ServerScriptService").Server
		for _, name in { "Main", "Trip", "Body", "Save", "Stops" } do
			t.ok(server:FindFirstChild(name), "Server." .. name)
		end
		-- the remotes are made by the server's Main, never by hand
		local source = fs.readFile("src/server/Main.server.luau")
		for _, name in { "Ask", "Tell", "Feel", "Drive" } do
			t.ok(string.find(source, '.Name = "' .. name .. '"', 1, true), "remote " .. name)
		end
	end)
end
