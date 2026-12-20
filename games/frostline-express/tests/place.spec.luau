local fs = require("@lune/fs")
local roblox = require("@lune/roblox")

return function(t, ctx)
	t.test("built place has the server, client and shared roots", function()
		t.ok(fs.isFile(ctx.place), "place file exists: " .. ctx.place)
		local game = roblox.deserializePlace(fs.readFile(ctx.place))
		t.ok(game:GetService("ServerScriptService"):FindFirstChild("Server"), "ServerScriptService.Server")
		t.ok(game:GetService("ReplicatedStorage"):FindFirstChild("Shared"), "ReplicatedStorage.Shared")
		local playerScripts = game:GetService("StarterPlayer"):FindFirstChild("StarterPlayerScripts")
		t.ok(playerScripts and playerScripts:FindFirstChild("Client"), "StarterPlayerScripts.Client")
	end)
end
