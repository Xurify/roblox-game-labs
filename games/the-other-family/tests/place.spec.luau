--!nocheck
local fs = require("@lune/fs")
local roblox = require("@lune/roblox")

return function(t, ctx)
	t.test("built place has every script, no stray parts and no Roblox walking or chat", function()
		t.ok(fs.isFile(ctx.place), "place file exists: " .. ctx.place)
		local game = roblox.deserializePlace(fs.readFile(ctx.place))
		local server = game:GetService("ServerScriptService"):FindFirstChild("Server")
		for _, name in { "Main", "Game", "Save" } do
			t.ok(server and server:FindFirstChild(name), "Server." .. name)
		end
		local shared = game:GetService("ReplicatedStorage"):FindFirstChild("Shared")
		t.ok(shared and shared:FindFirstChild("Config") and shared:FindFirstChild("Contract"), "Shared")
		for _, name in { "House", "Fright", "Round", "Bots", "Post", "Profile", "Rng" } do
			t.ok(shared.Sim:FindFirstChild(name), "Sim." .. name)
		end
		local scripts = game:GetService("StarterPlayer"):FindFirstChild("StarterPlayerScripts")
		local client = scripts and scripts:FindFirstChild("Client")
		for _, name in
			{ "Main", "Input", "Walk", "Hud", "Ui", "Moments", "Stage", "Tester", "Watch", "Sound", "Kit", "Look" }
		do
			t.ok(client and client:FindFirstChild(name), "Client." .. name)
		end
		t.ok(scripts:FindFirstChild("PlayerModule") and scripts:FindFirstChild("PlayerScriptsLoader"), "own controls")
		for _, d in game:GetService("Workspace"):GetDescendants() do
			t.ok(not d:IsA("BasePart") or d:IsA("Terrain"), "stray part " .. d.Name)
		end
	end)
	t.test("the server makes the four remotes that the client waits for", function()
		local server, client = fs.readFile("src/server/Main.server.luau"), fs.readFile("src/client/Main.client.luau")
		for _, name in { "Ask", "Tell", "Pose", "Flow" } do
			t.ok(server:find('.Name = "' .. name .. '"', 1, true), "made: " .. name)
			t.ok(client:find('WaitForChild("' .. name .. '", 10)', 1, true), "waited for: " .. name)
		end
	end)
	t.test("the test panel is only there in Studio", function()
		local server, client = fs.readFile("src/server/Main.server.luau"), fs.readFile("src/client/Main.client.luau")
		t.ok(server:find("IsStudio()", 1, true) and client:find("if RunService:IsStudio() then", 1, true))
	end)
	t.test("the rules know nothing about Roblox", function()
		for _, file in fs.readDir("src/shared/Sim") do
			local text = fs.readFile("src/shared/Sim/" .. file)
			for _, word in { "game:GetService", "workspace", "Instance.new", "os.time", "task.wait", "Vector3" } do
				t.ok(not text:find(word, 1, true), file .. " uses " .. word)
			end
		end
	end)
end
