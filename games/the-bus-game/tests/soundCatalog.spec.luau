--!strict
-- Run the actual recipes with a tiny substitute for their Instance paths, as in lab/sound_dump.
local fs = require("@lune/fs")
local Voice = require("../src/shared/Voice")
local luau = require("@lune/luau")
local catalog = require("../src/client/Sounds/Catalog")
local library = require("../src/client/Sounds/Library")
local noise = require("../src/client/Ui/Noise")

local function read(file, parent, resolve)
	return luau.load(fs.readFile("src/client/" .. file .. ".luau"), {
		debugName = file,
		environment = {
			script = { Parent = parent },
			require = resolve,
			Vector3 = { new = vector.create },
		},
	})()
end

return function(t)
	t.test("every sound call has a listening desk entry, documented recordings and a playable recipe", function()
		local parent = { Parent = {}, Places = "Places" }
		local places = read("Sounds/Places", parent, function()
			return {}
		end)
		local recipes = read("Sounds/Recipes", parent, function(name)
			return if name == "Places" then places else {}
		end)
		local folk, takes, heard
		local actors = read("Folk/Sounds", { Kit = {} }, function()
			return {
				play = function(name)
					heard = name
				end,
				setup = function(a, b)
					takes, folk = a, b
				end,
			}
		end)
		for name, movement in require("../src/client/Sounds/PassengerMix") do
			t.ok(folk[name], "no passenger cue " .. name)
			table.insert(folk[name].layers, 1, movement)
		end
		local doc = fs.readFile("docs/sounds.md")
		local groups = {}
		for key in string.gmatch(fs.readFile("src/client/Sounds/Library.luau"), "\n\t([%w_]+) = {") do
			t.ok(not groups[key], "duplicate recording group " .. key)
			groups[key] = true
		end
		local rows, checked = {}, {}
		local meters, sources = {}, {}
		local function sourceKey(name, id, first, last)
			return string.format("%s/%s/%.3f/%.3f", name, tostring(id), first, last)
		end
		for line in string.gmatch(doc, "[^\n]+") do
			local name = string.match(line, "^| `([%w_/]+)` |")
			if name then
				local cols = {}
				for field in string.gmatch(line, "| ([^|]+) ") do
					table.insert(cols, field)
				end
				t.eq(#cols, 12, name .. " needs a full meter row")
				local rms, peak = string.match(cols[7], "^([%d.%-]+) / ([%d.%-]+)$")
				local first = tonumber(string.match(cols[8], "^([%d.%-]+) /"))
				local bin, bins, power = string.match(cols[9], "^(%d+)/(%d+) @ ([%d.]+)$")
				t.ok(tonumber(rms) > -100 and tonumber(peak) < 0, name .. " silent or clipped")
				t.ok(
					tonumber(bin) >= 1 and tonumber(bin) <= tonumber(bins) and tonumber(power) > 0,
					name .. " spectrum"
				)
				t.ok(first >= 0 and (first <= 50 or string.find(cols[12], "late")), name .. " onset")
				if cols[6] == "loop" then
					local joins, floor, change, jump =
						string.match(cols[11], "^(%d+) / ([%d.%-]+) / ([%d.]+) / ([%d.]+)$")
					t.ok(tonumber(joins) >= 1 and tonumber(floor) > -80, name .. " missing live join")
					t.ok(tonumber(change) and tonumber(jump) <= 2, name .. " join transient")
				else
					t.ok(tonumber(cols[10]) and tonumber(cols[10]) <= 50, name .. " cut has a late attack")
				end
				meters[name] = true
			end
			local key, id = string.match(line, "^| ([%w_/]+) | %[(%d+)%]")
			if key and id then
				local seconds, first, last = string.match(line, "| ProSoundEffects | ([%d.]+) | ([%d.]+) to ([%d.]+) |")
				t.ok(
					seconds and tonumber(first) < tonumber(last) and tonumber(last) <= tonumber(seconds),
					key .. " source bounds or maker"
				)
				sources[sourceKey(key, id, tonumber(first), tonumber(last))] = true
			end
		end
		for name, group, cuts, state in
			string.gmatch(doc, "\n| `([%w_/]+)` | (%w+) | [^|]+ | [^|]+ | ([^|]+) | (%w+) |")
		do
			t.ok(not rows[name], "duplicate " .. name)
			rows[name] = { group, cuts, state }
		end
		local function verify(name, group, recipe, bank)
			local row = rows[name]
			t.ok(row and meters[name], "missing measured row for " .. name)
			t.eq(row[1], group, name)
			t.ok(not checked[name], "listed twice: " .. name)
			checked[name] = true
			if bank then
				t.ok(recipe and #recipe.layers > 0, "no layers for " .. name)
				local cuts = {}
				for _, layer in recipe.layers do
					table.insert(cuts, layer.s)
					t.ok(bank[layer.s] and #bank[layer.s] > 0, name .. " needs " .. layer.s)
					for _, cut in bank[layer.s] do
						local prefix = if string.match(name, "^folk/") then "folk/" else "bus/"
						t.ok(
							cut[3] > 0
								and cut[4] > 0
								and sources[sourceKey(prefix .. layer.s, cut[1], cut[2], cut[2] + cut[3])],
							name .. " missing take " .. cut[1]
						)
					end
				end
				t.eq(row[2], table.concat(cuts, ", "), name)
				t.eq(row[3], if #cuts > 1 then "layered" else "single", name)
			else
				local bed = library.LOOPS[name]
				t.ok(bed and bed[4] > 0 and bed[3] - bed[2] > bed[4] * 2 and bed[5] > 0, name)
				t.ok(sources[sourceKey("bed/" .. name, bed[1], bed[2], bed[3])], name .. " missing loop recording")
				t.eq(row[3], "loop", name)
			end
		end
		for group, list in catalog.events do
			for name in string.gmatch(list, "[%w_]+") do
				local to = if noise[name] then noise[name][1] else name
				verify(name, group, recipes[to], library.CUTS)
			end
		end
		for group, list in catalog.beds do
			for name in string.gmatch(list, "[%w_]+") do
				verify(name, group)
			end
		end
		for name, recipe in folk do
			verify("folk/" .. name, "Voices", recipe, takes)
		end
		local function need(name)
			t.ok(checked[name], "missing from catalog: " .. name)
		end
		for name in rows do
			need(name)
		end
		for name in library.LOOPS do
			need(name)
		end
		for name, route in noise do
			need(name)
			need(route[1])
		end
		-- Include conditional branches, button defaults, the Low road relay and scene calls.
		local calls = {}
		local function visit(dir)
			for _, file in fs.readDir(dir) do
				local path = dir .. "/" .. file
				if fs.isDir(path) then
					if file ~= "Sounds" then
						visit(path)
					end
				elseif file ~= "Demo.luau" and string.match(file, "%.luau$") then
					for line in string.gmatch(fs.readFile(path), "[^\n]+") do
						if string.find(path, "/Folk/", 1, true) and not string.match(line, "^%s*%-%-") then
							local action = string.match(line, ':say%("([%w_]+)"')
								or string.match(line, '^%s*noise%("([%w_]+)"')
							if action then
								calls[action] = true
							end
						end
						local head = string.match(line, "%.sound%(([^,]+)") or string.match(line, 'sound = ("[%w_]+")')
						if string.find(path, "/Trouble/", 1, true) then
							head = head or string.match(line, ":snd%(([^,]+)")
						elseif string.find(path, "/Moments/", 1, true) then
							head = head
								or string.match(line, "^%s*hear%(([^,]+)")
								or string.match(line, "^%s*say%(([^,]+)")
						elseif string.find(path, "/Road/Low/", 1, true) then
							head = head
								or string.match(line, "^%s*heard%(([^,]+)")
								or string.match(line, "once%([%d%-]+, (.+)")
						end
						if head and not string.match(line, "^%s*%-%-") then
							for name in string.gmatch(head, '"([%w_]+)"') do
								if name ~= "dry" and not string.match(name, "_$") then
									need(name)
								end
							end
						end
					end
				end
			end
		end
		visit("src/client")
		-- Internal calls have no kit.sound prefix. Include aliases which bypass the kit.
		local trip = fs.readFile("src/client/Sounds/Night.luau")
		for name in string.gmatch(trip, 'say%("([%w_]+)"') do
			if not string.match(name, "_$") then
				need(name)
			end
		end
		local sound = fs.readFile("src/client/Sound.luau")
		local special = string.match(sound, "local special = {(.-)}")
		for name in string.gmatch(special, '= "([%w_]+)"') do
			need(name)
		end
		-- Test both direct actor requests and aliases which resolve inside Folk.
		local types = fs.readFile("src/shared/TripTypes.luau")
		for want in string.gmatch(string.match(types, "export type Want =(.-)export type"), '"([%w_]+)"') do
			calls[want] = true
		end
		for action in calls do
			if not string.match(special, "%s" .. action .. " = ") then
				heard = nil
				actors.kid(action, "hare", vector.create(0, 0, 0))
				t.ok(heard, "unmapped passenger action " .. action)
				need("folk/" .. heard)
			end
		end
		-- Only dangers currently in the trip rotation can reach the stand-in.
		local plan = fs.readFile("src/shared/Sim/Plan.luau")
		local rotation = string.match(plan, "local NEW:.- = {(.-)\n}")
		for id in string.gmatch(rotation, 'id = "([%w_]+)"') do
			need("danger_" .. id)
		end
		-- Ride asks Shared/Voice whose voice says a line
		for _, file in fs.readDir("src/shared/Sim") do
			if string.match(file, "%.luau$") then
				local text = fs.readFile("src/shared/Sim/" .. file)
				for line in string.gmatch(text, "[^\n]+") do
					if string.find(line, "say(", 1, true) or string.match(line, "%f[%a]line%s*=") then
						for id in string.gmatch(line, '"([a-z]+_[%w_]*)"') do
							need("say_" .. Voice.of(id))
						end
					end
				end
			end
		end
		local contract = fs.readFile("docs/contract.md")
		local part = string.match(contract, "## Part B, as built(.-)## Who owns")
		for words in string.gmatch(part, "sounds? ([^\n|]+)") do
			for name in string.gmatch(words, "`([%w_]+_[%w_]+)`") do
				need(name)
			end
		end
		for _, name in { "water_ford", "water_float", "water_lap", "water_puddle" } do
			need(name)
		end
		local items =
			string.match(fs.readFile("src/shared/TripTypes.luau"), "export type Item =(.-)export type ThingKind")
		for item in string.gmatch(items, '"(%w+)"') do
			need("take_" .. item)
		end
		for prefix, suffixes in
			{
				break_ = "tyre boil lamps door",
				mischief_ = "fight bags window honk spill",
				brave_ = "kid box calm song mug",
				say_ = "rad mrg dng k a fam slp brk boss acc aft mch frz",
				step_ = "wood tin wet stone grass dirt",
			}
		do
			for value in string.gmatch(suffixes, "%w+") do
				need(prefix .. value)
			end
		end
		local trouble = string.match(fs.readFile("docs/decisions-trouble.md"), "## Names of sounds(.-)## Found")
		for name in string.gmatch(trouble, "`([%w_]+)`") do
			need(name)
		end
	end)
end
