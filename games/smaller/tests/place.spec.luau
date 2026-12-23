local fs = require("@lune/fs")
local roblox = require("@lune/roblox")

return function(t, ctx)
	local function find(root, path)
		local at = root
		for name in path:gmatch("[^/]+") do
			at = at and at:FindFirstChild(name)
		end
		return at
	end
	t.test("the built place has everything the game needs, and nothing of the empty template", function()
		t.ok(fs.isFile(ctx.place), "place file exists: " .. ctx.place)
		local game = roblox.deserializePlace(fs.readFile(ctx.place))
		local shared = game:GetService("ReplicatedStorage")
		for _, n in
			{ "Bots", "Body", "Cat", "Nav", "Profile", "Rng", "Room", "Round", "Size", "Town", "Train", "Vacuum" }
		do
			t.ok(find(shared, "Shared/Sim/" .. n), "sim module " .. n)
		end
		t.ok(find(game:GetService("ServerScriptService"), "Server/Save"), "server module Save")
		local scripts = game:GetService("StarterPlayer"):FindFirstChild("StarterPlayerScripts")
		for _, file in fs.readDir("src/client") do
			local n = file:gsub("%.client%.luau$", ""):gsub("%.luau$", "")
			t.ok(find(scripts, "Client/" .. n), "client module " .. n)
		end
		-- our own body and camera: Roblox's scripts for both stay away
		for _, n in { "PlayerScriptsLoader", "PlayerModule", "RbxCharacterSounds" } do
			t.ok(scripts:FindFirstChild(n), n .. " is replaced by an empty one")
		end
		t.ok(#game:GetService("Workspace"):GetDescendants() < 6, "the world is built by the client")
		t.eq(game:GetService("Workspace").StreamingEnabled, false)
		t.eq(game:GetService("Players").CharacterAutoLoads, false)
	end)
	t.test("remotes are made by the server script and used by the client under the same names", function()
		local server = fs.readFile("src/server/Main.server.luau")
		local client = fs.readFile("src/client/Main.client.luau")
		for _, n in { "Ask", "Tell", "Move", "State" } do
			t.ok(server:find('"' .. n .. '"', 1, true), "server makes " .. n)
			t.ok(client:find('"' .. n .. '"', 1, true), "client waits for " .. n)
		end
	end)
end
