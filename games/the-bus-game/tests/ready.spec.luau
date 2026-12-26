-- The list "Ready to be published" (docs/polish.md): settings that stay, steps that are counted, a button for every action.
local fs = require("@lune/fs")
local Funnel = require("../src/shared/Sim/Funnel")
local Profile = require("../src/shared/Sim/Profile")

return function(t)
	t.test("settings are saved, and only what is a setting", function()
		local d = Profile.new()
		t.ok(Profile.choose(d, { still = 1, sound = 0.303, coins = 5, look = 0 / 0, music = 7, voices = "x" }))
		t.ok(not Profile.choose(d, { still = 1 }), "nothing new")
		t.ok(not Profile.choose(d, "x"))
		local e = Profile.read(d)
		t.eq(e.set.still, 1)
		t.eq(e.set.sound, 0.3)
		t.eq(e.set.music, 1)
		t.eq(e.set.coins, nil)
		t.eq(e.set.look, nil)
		t.eq(e.set.voices, nil)
	end)
	t.test("every setting on the board has a place in the save", function()
		local board = fs.readFile("src/client/Ui/Board.luau")
		local n = 0
		for _, kind in { "slider", "switch" } do
			for name in string.gmatch(board, "%f[%w_]" .. kind .. '%(%w+, %d+, "(%w+)"') do
				t.ok(table.find(Profile.SET, name), name)
				n += 1
			end
		end
		t.eq(n, 10, "every slider and switch was found")
	end)
	t.test("each step of the first three trips has its own number, in the order they happen", function()
		local seen, last = {}, Funnel.JOINED
		for trips = 0, 3 do
			local events = {
				{ "wheel", { user = 7 } },
				{ "phase", { phase = "road", leg = 1 } },
				{ "phase", { phase = "stop", leg = 1 } },
				{ "board", {} },
				{ "off", { home = true } },
				{ "ticket", {}, 1 },
			}
			for _, e in events do
				local n, name = Funnel.step(7, trips + (e[3] or 0), e[1], e[2])
				if trips == 3 then
					t.eq(n, nil, "after the third trip nothing is counted")
				else
					t.eq(n, last + 1)
					t.ok(not seen[name], name)
					seen[name], last = true, n
				end
			end
		end
		t.eq(last, 19)
		t.eq((Funnel.step(7, 0, "wheel", { user = 8 })), nil, "somebody else at the wheel")
		t.eq((Funnel.step(7, 0, "phase", { phase = "road", leg = 2 })), nil)
		t.eq((Funnel.step(7, 0, "off", { home = false })), nil)
	end)
	t.test("whatever has a key has a button on the gamepad too", function()
		local hands = fs.readFile("src/client/Hands.luau")
		local list = string.match(hands, "local actions = (%b{})")
		-- the left stick steers and the right one turns the head, Roblox does the walking
		local stick = { Left = "Thumbstick1", Right = "Thumbstick1", TurnLeft = true, TurnRight = true }
		local n, used = 0, {}
		for name, keys in string.gmatch(list, 'action%("(%w+)", (%b{})') do
			n += 1
			local pad = string.match(keys, "K%.(Button%w+)") or string.match(keys, "K%.(DPad%w+)")
			t.ok(pad or stick[name] or string.find(keys, "Thumbstick1"), name .. " has no button")
			if pad then
				t.ok(not used[pad], pad .. " does two things")
				used[pad] = true
			end
		end
		t.eq(n, 11)
		for _, file in fs.readDir("src/client/Ui") do
			if string.match(file, "%.luau$") and file ~= "Demo.luau" then
				local s = fs.readFile("src/client/Ui/" .. file)
				for call in string.gmatch(s, "BindActionAtPriority(%b())") do
					t.ok(string.find(call, "KeyCode.Button"), file .. ": a key without a button")
				end
			end
		end
	end)
end
