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
		for _, n in { "Server", "Server/Session", "Server/Save" } do
			t.ok(find(game:GetService("ServerScriptService"), n), n)
		end
		for _, n in
			{
				"Config",
				"Contract",
				"Place",
				"Sim/Dream",
				"Sim/Land",
				"Sim/Things",
				"Sim/Profile",
				"Sim/Rng",
				"Sim/Bots",
			}
		do
			t.ok(find(game:GetService("ReplicatedStorage"), "Shared/" .. n), n)
		end
		for _, n in
			{
				"Hands",
				"Eye",
				"Hud",
				"Sound",
				"Bodies",
				"Tester",
				"Watch",
				"Look/Room",
				"Look/AtHome",
				"Look/Ground",
				"Look/Dreamland",
				"Look/Tuckers",
				"Look/Things",
				"Look/Mood",
				"Look/Far",
				"Look/Layers",
				"Look/Drift",
				"Look/Cloth",
			}
		do
			t.ok(find(scripts, "Client/" .. n), n)
		end
		t.eq(game:GetService("Workspace"):FindFirstChild("Baseplate"), nil, "no baseplate")
	end)
	t.test("server and client name the same remotes and topics", function()
		local server = fs.readFile("src/server/Main.server.luau") .. fs.readFile("src/server/Session.luau")
		local client = fs.readFile("src/client/Main.client.luau")
		t.ok(server:find('ask.Name = "Ask"', 1, true) and client:find('WaitForChild("Ask"', 1, true), "Ask")
		t.ok(server:find('say.Name = "Tell"', 1, true) and client:find('WaitForChild("Tell"', 1, true), "Tell")
		for topic in client:gmatch('ask:FireServer%("(%w+)"') do
			t.ok(server:find(topic .. " = function(g", 1, true), "the server knows " .. topic)
		end
		for topic in client:gmatch("\nhear%.(%w+) = function") do
			t.ok(
				server:find('"' .. topic .. '"', 1, true)
					or fs.readFile("src/shared/Sim/Dream.luau"):find('what = "' .. topic .. '"', 1, true),
				"somebody says " .. topic
			)
		end
	end)
	t.test("recorded sounds only, every one written down", function()
		local text = fs.readFile("src/client/Sound.luau")
		local list = fs.readFile("docs/sounds.md")
		local n = 0
		for id in text:gmatch("[%{%(]%s*(%d%d%d%d%d%d%d%d%d+)") do
			n += 1
			t.ok(list:find(id, 1, true), "in docs/sounds.md: " .. id)
		end
		t.ok(n > 25, "numbers found: " .. n)
		t.ok(not text:find("rbxasset://sounds", 1, true), "no built-in sounds")
	end)
end
