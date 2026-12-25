-- Who rides: every kid of the class has everything a kid needs and gets its turn, and those who were there before stay as they
-- were. Client files cannot run here, so they are read as text.
local fs = require("@lune/fs")
local Plain = require("./plain")
local Plan = require("../src/shared/Sim/Plan")
local Profile = require("../src/shared/Sim/Profile")
local Run = require("../src/shared/Sim/Run")
local Town = require("../src/shared/Town")

-- kind, home, then fur, coat and extra: written down on 25 December 2026, before cats, mice, owls and frogs came
local BEFORE = {
	kid_01 = "hare lantern 2/2/plaster/1",
	kid_02 = "fox lantern 2/1/plaster",
	kid_03 = "hedgehog lantern 2/2/",
	kid_08 = "duckling lantern 2/3/glasses",
	kid_09 = "hare fam_01 4/1//-1",
	kid_10 = "hare fam_01 1/1/bow/0",
	kid_11 = "hare fam_01 2/3//1",
	kid_12 = "hedgehog fam_02 1/3/bow",
	kid_13 = "hedgehog fam_02 3/1/",
	kid_14 = "hedgehog fam_02 2/4/glasses",
	kid_23 = "fox fam_06 1/2/",
	kid_24 = "fox fam_06 2/3/bow",
	kid_25 = "fox fam_06 3/4/glasses",
	kid_26 = "duckling fam_07 1/1/",
	kid_27 = "duckling fam_07 2/4/bow",
	kid_28 = "duckling fam_07 3/2/plaster",
	kid_32 = "duckling fam_09 4/3/",
	kid_33 = "duckling fam_09 1/2/glasses",
	kid_34 = "goldfish fam_10",
	kid_35 = "goldfish fam_10",
	kid_36 = "goldfish fam_10",
	kid_37 = "pufferfish fam_11",
	kid_38 = "pufferfish fam_11",
	kid_39 = "seahorse fam_12",
	kid_40 = "seahorse fam_12",
	kid_41 = "hare fam_13 4/4/bow/-1",
	kid_42 = "hare fam_13 1/3/glasses/0",
	kid_43 = "hare fam_13 3/1/plaster/1",
	kid_44 = "fox fam_14 3/1/",
	kid_45 = "fox fam_14 4/3/",
	kid_46 = "fox fam_14 1/4/plaster",
	kid_47 = "hedgehog fam_15 3/3/",
	kid_48 = "hedgehog fam_15 1/1/plaster",
	kid_49 = "hedgehog fam_15 4/4/bow",
	kid_50 = "hare lantern 4/3//1",
	kid_51 = "hedgehog lantern 4/2/glasses",
	kid_52 = "duckling lantern 4/1/plaster",
}
local function read(path: string): string
	return fs.readFile("src/client/" .. path .. ".luau")
end
local function file(kind: string): string
	return "Folk/Kids/" .. string.upper(string.sub(kind, 1, 1)) .. string.sub(kind, 2)
end
local function looks(kind: string): { string }
	local rows = {}
	for row in string.gmatch(string.match(read(file(kind)), "local LOOKS.-= {(.-)\r?\n}") or "", "{ ([^{}]+) }") do
		table.insert(rows, row)
	end
	return rows
end
local function each(plan: any, fn: (rider: any) -> ())
	for _, l in plan.legs do
		for _, w in l.stop.waiting do
			fn(w.rider)
		end
		for _, k in l.wave and l.wave.kids or {} do
			fn(k.wait.rider)
		end
	end
end

return function(t: any)
	t.test("every kid of the class has a model file and gets a ride", function()
		local rode: { [string]: boolean } = {}
		for seed = 1, 40 do
			for trip = 1, 24 do
				each(Plan.make({ seed = seed * 13, trip = trip, players = seed % 4 + 1, parts = {} }), function(r)
					t.ok(Town.rides(r.kid, trip), `{r.kid} rides on trip {trip}`)
					rode[r.kid] = true
				end)
			end
		end
		local n = 0
		for id, kid in Town.KIDS do
			n += 1
			t.ok(fs.isFile("src/client/" .. file(kid.kind) .. ".luau"), `{id}: no model for a {kid.kind}`)
			t.ok(rode[id], `{id}, a {kid.kind}, never rides`)
		end
		t.eq(n, 55)
	end)
	t.test("a kind that rides is in every list of kinds", function()
		local lists = {
			{ "Folk/Fit", "\n\t%s = { w =", "belt" },
			{ "Folk/Costume", "\n\t%s = function(list)", "shape under the sheet" },
			{ "Folk/Grown/Parents", "\n\t%s = hex(", "apron" },
			{ "Folk/Sounds", "\n\t%s = ", "voice" },
			{ "Folk/Audit", 'kind = "%s"', "audit" },
			{ "Crew/Paws", "\n\t%s = Color3", "paw to hold" },
			{ "Plain/Folk", "\n\t%s = {", "stand-in" },
			{ "Places/Kit/Pane", "\n\t%s = function(b, at, col)", "shadow in a window" },
			{ "Ui/Faces", "\nfunction draw.%s(", "painted face" },
			{ "Ui/Faces", "\n\t%s = {", "place for its cap" },
			{ "Ui/Faces", "\n\t%s = hex(", "painted paw" },
			{ "Ui/Stock", '"%s"', "place in the paint shop" },
		}
		local parents = read("Folk/Grown/Parents")
		for _, kind in Town.ROUND[1] do
			for _, l in lists do
				t.ok(string.find(read(l[1]), string.format(l[2], kind), 1, true), `{kind}: no {l[3]} in {l[1]}`)
			end
			-- a dress for the mother and one for the father
			local _, n = string.gsub(parents, "\n\t" .. kind .. " = {", "")
			t.eq(n, 2, kind .. ": clothes of the grown-ups")
		end
		local marks, cap = read("Places/Kit/Marks"), read("Folk/Dress")
		for _, kind in { "cat", "mouse", "owl", "frog", "cow" } do
			for _, id in Town.houses({ [kind] = true })[kind] do
				local mark = Town.HOMES[id].mark
				t.ok(string.find(marks, "\n\t" .. mark .. " = function", 1, true), "no carved " .. mark)
				t.ok(string.find(cap, "\n\t" .. mark .. " = %d+,"), "no badge with a " .. mark)
				t.ok(
					string.find(read("Places/Spots/Street"), "\nSTYLE." .. mark .. " = {", 1, true),
					"no house " .. mark
				)
			end
		end
	end)
	t.test("no two figures share the names of their meshes: Mrs. Park is an owl too", function()
		local taken = {}
		for _, f in fs.readDir("src/client/Folk/Kids") do
			local key = string.match(fs.readFile("src/client/Folk/Kids/" .. f), '\n\tkey = "(%w+)"')
			if key then
				t.ok(not taken[key], "twice: " .. key)
				taken[key] = true
			end
		end
		t.ok(taken.cat and taken.mouse and taken.frog, "the names were found")
		for _, f in fs.readDir("src/client/Folk/Grown") do
			for key in string.gmatch(fs.readFile("src/client/Folk/Grown/" .. f), 'Big%.dressed%(\n?%s*"(%w+)"') do
				t.ok(not taken[key], `{key} in {f} and in Kids`)
			end
		end
	end)
	t.test("the kids who were there before keep kind, house and look", function()
		local n = 0
		for id, was in BEFORE :: { [string]: string } do
			n += 1
			local kid = Town.KIDS[id]
			local now = kid.kind .. " " .. kid.home
			if not Town.FISH[kid.kind] then
				local rows = looks(kid.kind)
				local row = rows[((tonumber(string.sub(id, 5)) :: number) * 7 + 2) % #rows + 1]
				now ..= " " .. string.gsub(string.gsub(row, '"', ""), ", ", "/")
			end
			t.eq(now, was, id)
		end
		t.eq(n, 37)
	end)
	t.test("a family with one house is not visited twice in a row", function()
		local seen = 0
		for seed = 1, 60 do
			local last: { [string]: boolean } = {}
			for trip = 1, 24 do
				local today = {}
				for _, l in Plan.make({ seed = seed * 37, trip = trip, players = 2, parts = {} }).legs do
					local home = l.stop.home
					if home and not Town.HOMES[home].wet then
						t.ok(not last[home], `seed {seed}, trips {trip - 1} and {trip}: {home}`)
						today[home] = true
						local kind = Town.HOMES[home].kind
						seen += if #Town.houses({ [kind] = true })[kind] == 1 then 1 else 0
					end
				end
				last = today
			end
		end
		t.ok(seen > 1000, "families with one house were visited only " .. seen .. " times")
	end)
	t.test("more kinds do not mean more kids: as many riders and fakes as before", function()
		-- measured before the new kinds came, 150 seeds with 18 seats from trip 9 on: { from, to, players, riders, fakes }
		for _, q in
			{
				{ 1, 5, 2, 12.2, 2 },
				{ 6, 10, 4, 16.85, 2 },
				{ 11, 15, 4, 19.2, 2 },
				{ 16, 24, 2, 18.63, 2.09 },
				{ 16, 24, 4, 19.76, 2.09 },
			}
		do
			local riders, fakes, n = 0, 0, 0
			for seed = 1, 60 do
				for trip = q[1], q[2] do
					local plan, secret = Plan.make({
						seed = seed * 37,
						trip = trip,
						players = q[3],
						parts = if trip > 8 then { seats = true } else {},
					})
					each(plan, function()
						riders += 1
					end)
					fakes += #secret.aliens
					n += 1
				end
			end
			local name = `trips {q[1]} to {q[2]}, {q[3]} players`
			t.near(riders / n, q[4], 0.35, name .. ": riders")
			t.near(fakes / n, q[5], 0.05, name .. ": fakes")
		end
	end)
	t.test("the shop still sells only what is built", function()
		local ids = {}
		for _, p in Profile.shop(Profile.new(), Plan.ROUND) do
			ids[p.id] = true
		end
		t.ok(ids.seats and ids.winch, "the shop is open")
		t.ok(
			not ids.stairs and not ids.floor2 and not ids.bread and not ids.spare,
			"parts of the second round are for sale"
		)
	end)
	t.test("tester panel: one button seats all kids of a kind", function()
		for _, kind in { "cat", "mouse", "owl", "frog", "cow" } do
			t.ok(string.find(read("Tester"), `"class", "{kind}"`, 1, true), "no button for " .. kind)
			local run = Run.new({ bus = Plain.BusPlan, sample = Plain.Sample.plan, seed = 5, now = 0 })
			run:join(1, Profile.new())
			run:prepare()
			t.ok(run.trip:test("class", kind))
			local on = {}
			for _, r in run.trip.riders do
				on[r.rider.kid] = r.seat
			end
			for id, kid in Town.KIDS do
				t.ok(kid.kind ~= kind or on[id], id .. " has no seat")
			end
		end
	end)
end
