local fs = require("@lune/fs")
local roblox = require("@lune/roblox")

local SERVER =
	{ "Main", "Arrival", "Net", "Arena", "Fighters", "Balls", "Bots", "Match", "Meta", "WorldClock", "Tester" }
local CLIENT = { "Main", "MenuArt", "BallArt", "Controls", "Fx", "Hud", "Menus", "TesterPanel" }
local REMOTES = { "Action", "Fx", "Hud", "Meta", "Tester" }

return function(t, ctx)
	local game = roblox.deserializePlace(fs.readFile(ctx.place))

	t.test("built place has the server, client and shared roots", function()
		t.ok(fs.isFile(ctx.place), "place file exists: " .. ctx.place)
		t.ok(game:GetService("ServerScriptService"):FindFirstChild("Server"), "ServerScriptService.Server")
		t.ok(game:GetService("ReplicatedStorage"):FindFirstChild("Shared"), "ReplicatedStorage.Shared")
		local playerScripts = game:GetService("StarterPlayer"):FindFirstChild("StarterPlayerScripts")
		t.ok(playerScripts and playerScripts:FindFirstChild("Client"), "StarterPlayerScripts.Client")
	end)

	t.test("every server and client module is in the place", function()
		local server = game:GetService("ServerScriptService"):FindFirstChild("Server")
		for _, name in SERVER do
			t.ok(server and server:FindFirstChild(name), "server " .. name)
		end
		local client = game:GetService("StarterPlayer"):FindFirstChild("StarterPlayerScripts"):FindFirstChild("Client")
		for _, name in CLIENT do
			t.ok(client and client:FindFirstChild(name), "client " .. name)
		end
		t.eq(server:FindFirstChild("Main").ClassName, "Script")
		t.eq(client:FindFirstChild("Main").ClassName, "LocalScript")
	end)

	t.test("remotes and shared sims are in ReplicatedStorage", function()
		local rs = game:GetService("ReplicatedStorage")
		local remotes = rs:FindFirstChild("Remotes")
		for _, name in REMOTES do
			local r = remotes and remotes:FindFirstChild(name)
			t.ok(r and r.ClassName == "RemoteEvent", "remote " .. name)
		end
		t.ok(rs:FindFirstChild("GameState"), "GameState folder")
		local sim = rs:FindFirstChild("Shared"):FindFirstChild("Sim")
		for _, name in
			{ "Catch", "Trajectory", "BotBrain", "Round", "Economy", "Profile", "Progression", "Trade", "Crew", "Feud" }
		do
			t.ok(sim and sim:FindFirstChild(name), "sim " .. name)
		end
	end)

	-- Kit.Sfx can play one uploaded recording per game, but only when SoundSheet holds its number.
	-- Both numbers must stay 0, so the built place still uses built-in sounds only.
	t.test("no asset ids anywhere in the scripts", function()
		for _, inst in game:GetDescendants() do
			if inst:IsA("LuaSourceContainer") then
				local src = inst.Source
				if inst.Name == "Sfx" then
					t.ok(not string.find(src, "rbxassetid://%d"), "asset id in " .. inst:GetFullName())
				else
					t.ok(not string.find(src, "rbxassetid://", 1, true), "asset id in " .. inst:GetFullName())
				end
				if inst.Name == "SoundSheet" then
					t.ok(string.find(src, "id = 0, musicId = 0", 1, true) ~= nil, "sound sheet ids are not 0")
				end
			end
		end
	end)
end
