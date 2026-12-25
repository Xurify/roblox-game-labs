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
		local scripts = game:GetService("StarterPlayer"):FindFirstChild("StarterPlayerScripts")
		t.ok(find(game:GetService("ServerScriptService"), "Server"), "ServerScriptService.Server")
		for _, n in { "Group", "Save" } do
			t.ok(find(game:GetService("ServerScriptService"), "Server/" .. n), "server module " .. n)
		end
		t.ok(find(game:GetService("ReplicatedStorage"), "Shared/Contract"), "the contract")
		for _, n in { "Night", "Run", "Bots", "House", "Rooms", "Walk", "Check", "Profile", "Pacing", "Rng" } do
			t.ok(find(game:GetService("ReplicatedStorage"), "Shared/Sim/" .. n), "sim module " .. n)
		end
		for _, n in
			{
				"Above",
				"Behind",
				"Caught",
				"Doll",
				"Dance",
				"Dollhouse",
				"Elsewhere",
				"Rooms",
				"LittleHouse",
				"Shift",
				"Hands",
				"Hud",
				"Night",
				"Person",
				"Pictures",
				"Prints",
				"Result",
				"Settings",
				"Sound",
				"Title",
				"Watch",
				"Wear",
				"Words",
				"World",
				"House/Build",
				"House/Carve",
				"House/Front",
				"House/Furniture",
				"House/Things",
				"House/Trap",
			}
		do
			t.ok(find(scripts, "Client/" .. n), "client module " .. n)
		end
		-- our own steps replace Roblox's: an empty script of the same name keeps the default sounds away
		t.ok(scripts:FindFirstChild("RbxCharacterSounds"), "default character sounds are replaced")
		t.eq(#game:GetService("Workspace"):GetDescendants() < 6, true, "the world is empty until a house is built")
		t.eq(game:GetService("Workspace").StreamingEnabled, false, "no streaming: the client builds its own house")
	end)
	t.test("remotes are made by the server script and used by the client under the same names", function()
		local server = fs.readFile("src/server/Main.server.luau")
		local client = fs.readFile("src/client/Main.client.luau")
		for _, n in { "Ask", "Tell" } do
			t.ok(server:find('"' .. n .. '"', 1, true), "server makes " .. n)
			t.ok(client:find('"' .. n .. '"', 1, true), "client waits for " .. n)
		end
	end)
end
