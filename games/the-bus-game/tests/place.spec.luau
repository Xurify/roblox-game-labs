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
		for _, name in { "Main", "Ride", "Hands", "Hud", "HudEnd", "HudIcons", "Tester", "Plain", "Stops" } do
			t.ok(client:FindFirstChild(name), "Client." .. name)
		end
		for _, name in { "Draw", "Keeps", "Pencils", "Scratch", "Sketch" } do
			t.ok(client.Cosy:FindFirstChild(name), "Client.Cosy." .. name)
		end
		local server = game:GetService("ServerScriptService").Server
		for _, name in { "Main", "Trip", "Body", "Save" } do
			t.ok(server:FindFirstChild(name), "Server." .. name)
		end
		-- the remotes are made by the server's Main, never by hand
		local source = fs.readFile("src/server/Main.server.luau")
		for _, name in { "Ask", "Tell", "Feel", "Drive" } do
			t.ok(string.find(source, '.Name = "' .. name .. '"', 1, true), "remote " .. name)
		end
	end)

	t.test("a jump is as high as the number says, and 0 means no jump", function()
		-- in Roblox's older mode JumpHeight is ignored: people jumped 10 studs instead of 3, also with a kid on the arm
		local start = roblox.deserializePlace(fs.readFile(ctx.place)):GetService("StarterPlayer") :: any
		t.eq(start.CharacterUseJumpPower, false, "StarterPlayer.CharacterUseJumpPower")
		t.eq(start.CharacterJumpHeight, 3, "StarterPlayer.CharacterJumpHeight")
	end)

	t.test("every house the bus can stop at is carved, and a belt fits every kid", function()
		local Town = require("../src/shared/Town")
		local places = fs.readFile("src/client/Places/init.luau")
		local fit = fs.readFile("src/client/Folk/Fit.luau")
		local kinds = {}
		for _, kind in Town.ROUND[1] do
			kinds[kind] = true
		end
		local count = 0
		for _, homes in Town.houses(kinds) do
			for _, home in homes do
				count += 1
				local spot = string.match(places, "\t" .. home .. ' = "(%w+)"')
				t.ok(spot and fs.isFile("src/client/Places/Spots/" .. spot .. ".luau"), "no house for " .. home)
			end
		end
		t.eq(count, 12, "houses the plan can choose from")
		for kind in kinds do
			t.ok(string.find(fit, "\t" .. kind .. " = {", 1, true), "no belt for " .. kind)
		end
	end)
end
