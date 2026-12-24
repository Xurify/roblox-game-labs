-- The engine you hear, and whether every sound somebody may ask for is there.
local fs = require("@lune/fs")
local Gearbox = require("../src/shared/Sim/Gearbox")

local function run(speedAt, seconds, dt)
	local box = Gearbox.new()
	local shifts, most, least, jump = 0, 0, 9, 0
	for i = 0, math.floor(seconds / dt) do
		local before = box.turn
		Gearbox.step(box, speedAt(i * dt), dt)
		shifts += if box.shift then 1 else 0
		most, least = math.max(most, box.turn), math.min(least, box.turn)
		jump = math.max(jump, math.abs(box.turn - before) / dt)
	end
	return box, shifts, most, least, jump
end

return function(t)
	t.test("the engine goes up through three gear changes and is calm at full speed", function()
		local box, shifts, most, least = run(function(s)
			return math.min(1, s / 9)
		end, 14, 1 / 60)
		t.eq(shifts, 3, "gear changes on the way to full speed")
		t.eq(box.gear, 4, "top gear")
		t.ok(most < 1.7 and least > 0.95, "turns stay between idle and the top: " .. least .. " to " .. most)
		t.ok(box.load < 0.5, "it does not strain at a steady speed")
	end)

	t.test("it idles when the bus stands, and never hunts between two gears", function()
		local box = run(function(s)
			return math.max(0, 1 - s / 4)
		end, 8, 1 / 60)
		t.eq(box.gear, 0, "no gear")
		t.ok(math.abs(box.turn - 1) < 0.03, "idle")
		-- a speed that trembles right at a change
		local _, shifts = run(function(s)
			return 0.5 + math.sin(s * 9) * 0.03
		end, 10, 1 / 60)
		t.ok(shifts <= 3, "changes at a trembling speed: " .. shifts)
	end)

	t.test("it sounds the same at 15 and at 240 frames a second", function()
		local function up(s)
			return math.min(1, s / 9)
		end
		local a, sa = run(up, 12, 1 / 15)
		local b, sb = run(up, 12, 1 / 240)
		t.eq(sa, sb, "gear changes")
		t.ok(math.abs(a.turn - b.turn) < 0.05, "turns")
	end)

	local library = fs.readFile("src/client/Sounds/Library.luau")
	local recipes = fs.readFile("src/client/Sounds/Recipes.luau") .. fs.readFile("src/client/Sounds/Places.luau")
	local function has(name)
		return string.find(recipes, "\n\t" .. name .. " = {", 1, true) ~= nil
			or string.find(recipes, "\n\t" .. name .. ' = "', 1, true) ~= nil
	end
	local night = fs.readFile("src/client/Sounds/Night.luau")

	t.test("every recipe finds its recordings, and every recording is used", function()
		local groups, used = {}, {}
		for name in string.gmatch(library, "\n\t([%w_]+) = {") do
			groups[name] = true
		end
		for name in string.gmatch(recipes, '[%s{]s = "([%w_]+)"') do
			used[name] = true
			t.ok(groups[name], "recordings called " .. name)
		end
		for name in string.gmatch(night, "L%.([%w_]+)") do
			used[name] = true
			t.ok(groups[name], "loop called " .. name)
		end
		for name in groups do
			t.ok(used[name], name .. " is used somewhere")
		end
	end)

	t.test("no recording is so quiet that it would have to be turned up more than the engine can", function()
		for id, _, _, level in string.gmatch(library, "{ (%d+), ([%d.]+), ([%d.]+), ([%d.]+) }") do
			t.ok(tonumber(level) <= 17, id .. " needs " .. level)
			t.ok(tonumber(level) ~= 1, id .. " was never measured: run lab/sound_trim.py")
		end
	end)

	t.test("every name the signs, the doors and the scenes need is there", function()
		local need = "badge_in badge_press patch_sew patch_undo ticket_print ticket_tear stamp counter_turn roll_wind tag map_lamp "
			.. "arrive_brake arrive_silence door_fold match hall_doors dooropen doorshut bell horn engine brake gear "
			.. "sit seat aboard take_tea take_blanket take_lamp put spill fork way coin buy no blink near lost lampout reveal "
			.. "step_wood step_tin step_wet step_stone step_grass step_dirt step_paper "
			-- the interface
			.. "ui_badge ui_press ui_touch ui_tick ui_stitch ui_undo ui_rope ui_fare ui_paid ui_gold ui_count ui_machine "
			.. "ui_print ui_stamp ui_best ui_done ui_ink ui_eyes ui_tear ui_sold ui_roll ui_rolled ui_card ui_away ui_wiper "
			-- the scenes between two places
			.. "lampon wiper shutter clink hiss creak lampout "
			-- the stops
			.. "count_hop count_patter count_run count_twig count_birch count_chalk count_hands count_lamp count_here count_take "
			.. "count_ran count_tag count_owl count_swing page_slide page_cut page_flat page_pop page_fold page_turn page_pull "
			.. "page_home page_wake page_crush page_tick page_rise page_lift page_stand page_snip"
		for name in string.gmatch(need, "[%w_]+") do
			t.ok(has(name), name)
		end
		t.ok(string.find(recipes, 'Recipes["lamps_out_" .. i]', 1, true), "lamps_out_1 to 5")
	end)

	t.test("what the signs ask for exists, or is left silent on purpose", function()
		-- the passengers make these sounds themselves (src/client/Folk/Sounds.luau)
		local theirs = { want_ = true, give_ = true }
		for _, file in
			-- the ride asks with kit.sound, which stays silent until somebody has recorded it: docs/decisions-rules.md
			{ "src/client/HudEnd.luau", "src/client/Hud.luau" }
		do
			local text = fs.readFile(file)
			for name in string.gmatch(text, '[%.%s%(]sound%(%s*"([%w_]+)"%s*[,%)]') do
				if not theirs[name] then
					t.ok(has(name), file .. " asks for " .. name)
				end
			end
		end
	end)
end
