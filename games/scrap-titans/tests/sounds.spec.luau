--!nocheck
-- Every sound the game asks for exists, has recordings, and every recording was measured.
local fs = require("@lune/fs")
local Facts = require("../src/client/SoundFacts")
local Sounds = require("../src/client/Sounds")

local function files(at, out)
	for _, n in fs.readDir(at) do
		local p = at .. "/" .. n
		if fs.isDir(p) then
			files(p, out)
		elseif string.find(n, "%.luau$") and n ~= "Sounds.luau" then
			table.insert(out, p)
		end
	end
	return out
end

return function(t)
	t.test("sounds: every name the code plays is a cue", function()
		local missing = {}
		for _, p in files("src/client", {}) do
			local s = fs.readFile(p)
			for _, look in { 'Sfx%.play%("(%w+)"', 'cue%("(%w+)"', 'hear%("(%w+)"', 'sound = "(%w+)"' } do
				for name in string.gmatch(s, look) do
					if Sounds.Cues[name] == nil then
						table.insert(missing, name .. " in " .. p)
					end
				end
			end
		end
		t.eq(table.concat(missing, ", "), "")
	end)
	t.test("sounds: every layer has recordings, every recording was measured", function()
		for name, c in Sounds.Cues do
			for _, l in c.layers do
				t.ok(Sounds.Takes[l.take] ~= nil, name .. " asks for " .. l.take)
			end
		end
		for name, ids in Sounds.Takes do
			for _, id in ids do
				t.ok(Facts[id] ~= nil, name .. " " .. id .. " is not in SoundFacts")
			end
		end
	end)
	t.test("sounds: what you hear often has at least 3 recordings", function()
		for _, name in
			{
				"stomp",
				"blaster",
				"twin",
				"cannon",
				"rail",
				"mortar",
				"arc",
				"hitmark",
				"hurt",
				"break",
				"explosion",
				"tap",
			}
		do
			for _, l in Sounds.Cues[name].layers do
				t.ok(#Sounds.Takes[l.take] >= 3, name .. " has too few takes of " .. l.take)
			end
		end
	end)
	t.test("sounds: hits arrive at once", function()
		for _, name in { "thud", "hammer", "dent", "slam", "foot", "pop", "blast", "bang" } do
			for _, id in Sounds.Takes[name] do
				t.ok(Facts[id][2] > 0.05, id .. " is too quiet to lift")
			end
		end
	end)
end
