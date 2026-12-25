-- The numbers of BusPlan and Town, checked without Studio. shared("BusPlan") also works for other specs
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local roblox = require("@lune/roblox")
local Town = require("../src/shared/Town")

local function shared(name: string): any
	return luau.load(fs.readFile("src/shared/" .. name .. ".luau"), {
		debugName = name,
		environment = { CFrame = roblox.CFrame, Vector3 = roblox.Vector3, Vector2 = roblox.Vector2 },
	})()
end

return function(t)
	local P = shared("BusPlan")
	t.test("two big animals can pass each other between the benches, and everybody looks ahead", function()
		t.ok(P.AISLE_X * 2 >= 6.4, "two animals, each of them two wide, with room")
		for _, s in P.SEATS do
			if s.upper then
				t.ok(s.at.LookVector.X * s.at.Position.X < 0, "upstairs they face the aisle")
			else
				t.ok(s.at.LookVector.Z < -0.999, "a row looks ahead")
			end
		end
	end)
	t.test("26 seats: 12 at first, 18 with more benches, 8 upstairs", function()
		t.eq(#P.SEATS, 26)
		t.eq(#P.open({}), 12)
		t.eq(#P.open({ seats = true }), 18)
		t.eq(#P.open({ seats = true, floor2 = true }), 26)
	end)
	t.test("the way to a seat ends in front of it and never crosses a bench", function()
		for n, s in P.SEATS do
			local way = P.way(n)
			local last = way[#way]
			if s.upper then
				t.ok(math.abs(last.Z - s.at.Position.Z) < 0.01 and math.abs(last.X) < 5.8, "seat " .. n)
			else
				-- whether it crosses one: tests/rows.spec.luau
				local before = s.at.Position.Z - last.Z
				t.ok(before > -P.BENCH.FRONT + 0.7 and before < 3.5, "seat " .. n)
				t.ok(math.abs(last.X - s.at.Position.X) < 0.01, "seat " .. n)
			end
			t.ok(math.abs(last.Y - (if s.upper then P.ROOF_Y else 0)) < 0.01, "seat " .. n)
		end
	end)
	t.test("nothing of a place is nearer than STOP.x0, and the doorstep stays free", function()
		local list = table.clone(P.CARD_SPOTS)
		table.insert(list, P.LINE_FROM)
		table.insert(list, P.FRONT_DOOR.Position)
		for _, at in list do
			t.ok(at.X >= P.STOP.x0, "inside the free area")
			t.eq(at.Y, P.GROUND)
		end
		t.ok(P.ROAD_HALF >= P.WIDTH / 2 + P.LANE, "the bus stays between the kerbs")
		t.ok(P.KERB_X - P.LANE <= P.CATCH_X, "steering to the right brings a kid within reach")
		t.ok(P.KERB_X > P.CATCH_X, "without steering it does not")
	end)
	t.test("the wheel, the lever, blankets and cocoa are near enough", function()
		local function far(a, b)
			return ((a - b) * roblox.Vector3.new(1, 0, 1)).Magnitude
		end
		t.ok(far(P.DRIVER.Position, P.LEVER.Position) < 5, "one alone can pull the lever while driving")
		t.ok(far(P.DRIVER.Position, P.TEA.Position) / P.WALK < 3, "wheel to cocoa under 3 s")
		t.ok(far(P.BLANKETS.Position, P.TEA.Position) > 25, "blankets and cocoa are at two ends")
	end)
	t.test("the sample trip fits Town, and only aliens are doubles", function()
		local Sample = luau.load(fs.readFile("src/shared/Sample.luau"), {
			environment = {
				script = { Parent = {} },
				require = function()
					return {}
				end,
			},
		})()
		local plan, secret = Sample.show()
		local alien, seen, ids = {}, {}, {}
		for _, a in secret.aliens do
			alien[a.rider] = true
		end
		local function look(w)
			local r = w.rider
			t.ok(not ids[r.id], "id used twice: " .. r.id)
			ids[r.id] = true
			t.eq(Town.KIDS[r.kid].kind, r.kind, r.kid)
			t.eq(Town.KIDS[r.kid].home, r.home, r.kid)
			if alien[r.id] then
				return
			end
			t.ok(not seen[r.kid], "on board twice: " .. r.kid)
			seen[r.kid] = true
			t.ok(not w.card.alive and w.card.kid == r.kid, "an honest card")
		end
		for _, leg in plan.legs do
			t.ok(Town.PLACES[leg.stop.place], leg.stop.place)
			for _, w in leg.stop.waiting do
				look(w)
			end
			for _, k in (leg.wave and leg.wave.kids or {}) do
				look(k.wait)
			end
		end
		t.ok(#Sample.state().riders <= #P.open({}), "seats for everybody")
	end)
	t.test("every kid has a home, every home its own house", function()
		local n, marks = 0, {}
		for id, kid in Town.KIDS do
			n += 1
			t.ok(Town.HOMES[kid.home], id .. " has a home")
			-- (kid_56 is Lana, a hare in a family of sharks)
			t.ok(
				kid.home == "lantern" or Town.HOMES[kid.home].kind == kid.kind or id == "kid_56",
				id .. " looks like its family"
			)
		end
		t.eq(n, 56)
		for id, home in Town.HOMES do
			t.ok(Town.PLACES[home.place], id .. " stands somewhere")
			t.ok(not marks[home.mark], "house used twice: " .. home.mark)
			marks[home.mark] = true
		end
		t.eq(Town.KIDS.kid_40.kind, "seahorse")
		t.eq(Town.KIDS.kid_21.kind, "owl")
	end)
end
