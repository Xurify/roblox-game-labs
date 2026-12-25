--!nocheck
-- the yard of the depot: buses, doors and things have room, and it is in the place file
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local R = require("@lune/roblox")
local Tune = require("../src/shared/Sim/Tune")
local Words = require("../src/shared/Words")
local V = R.Vector3.new

local BusPlan = luau.load(fs.readFile("src/shared/BusPlan.luau"), {
	environment = { Vector3 = R.Vector3, Vector2 = R.Vector2, CFrame = R.CFrame },
})()
local names = setmetatable({}, {
	__index = function(_, k)
		return k
	end,
})
local Plan = luau.load(fs.readFile("src/shared/DepotPlan.luau"), {
	environment = {
		require = function(n)
			return if n == "BusPlan" then BusPlan else Tune
		end,
		script = { Parent = setmetatable({ Sim = names }, getmetatable(names)) },
		Vector3 = R.Vector3,
		CFrame = R.CFrame,
	},
})()

-- in the yard: x, z
local function inYard(at)
	local p = Plan.ORIGIN:PointToObjectSpace(at)
	return p.X, p.Z
end
-- how far a point of the ground is from the side of a bus. Below 0: under it
local function toBus(at, i)
	local p = Plan.BUS[i]:PointToObjectSpace(at)
	return math.max(math.abs(p.X) - BusPlan.WIDTH / 2, math.abs(p.Z) - BusPlan.LENGTH / 2)
end

return function(t, ctx)
	t.test("the buses stand inside the walls and leave a way between them", function()
		t.eq(#Plan.BUS, Tune.DEPOT.BUSES)
		for i, frame in Plan.BUS do
			for x = -1, 1, 0.25 do
				for z = -1, 1, 0.125 do
					local at = frame * V(x * BusPlan.WIDTH / 2, 0, z * BusPlan.LENGTH / 2)
					local px, pz = inYard(at)
					t.ok(math.abs(px) < Plan.X - 2 and pz > Plan.Z0 and pz < Plan.Z1 - 1, "bus " .. i .. " in the wall")
					for k in Plan.BUS do
						t.ok(k == i or toBus(at, k) > 8, `bus {i} and {k} are too close`)
					end
				end
			end
		end
	end)

	t.test("everybody appears on free ground before a door and can walk in", function()
		local things = {}
		for _, at in Plan.LAMPS do
			table.insert(things, { at, 1.2 })
		end
		for _, at in Plan.TREES do
			table.insert(things, { at, 4.4 })
		end
		for _, b in Plan.BENCHES do
			local x, z = inYard(b.Position)
			table.insert(things, { V(x, 0, z), 5 })
		end
		for i in Plan.BUS do
			local door = (Plan.BUS[i] * R.CFrame.new(BusPlan.DOOR.Position)).Position
			for n = 1, 12 do
				local at = Plan.before(i, n).Position
				for step = 0, 10 do
					local p = at:Lerp(door, step / 10)
					local x, z = inYard(p)
					t.ok(math.abs(x) < Plan.X - 2 and z > Plan.Z0 + 2, `bus {i}: person {n} in the wall`)
					for k in Plan.BUS do
						t.ok(k == i or toBus(p, k) > 1.5, `bus {i}: person {n} stands in bus {k}`)
					end
					for _, q in things do
						t.ok((V(x, 0, z) - q[1]).Magnitude > q[2] + 1, `bus {i}: person {n} walks into something`)
					end
				end
				t.eq(Plan.busAt(at + V(0, 3, 0)), nil, "nobody appears inside")
			end
			t.eq(Plan.busAt(door + V(0, 3, 0) - (Plan.BUS[i].RightVector * 2)), i, "behind the door one is in it")
			for _, seat in { 0, table.unpack(Plan.SEATS) } do
				t.eq(Plan.busAt(Plan.seat(i, seat).Position), i, "seat " .. seat)
			end
		end
	end)

	t.test("there is a seat for each of a group, and none that is folded up", function()
		t.ok(#Plan.SEATS >= Tune.DEPOT.SEATS - 1, "seats")
		for _, seat in Plan.SEATS do
			t.ok(table.find(BusPlan.open({}), seat), seat .. " is not there without a part from the shop")
		end
	end)

	t.test("server, yard and their words are in the place", function()
		local place = R.deserializePlace(fs.readFile(ctx.place or "build/the-bus-game.rbxl"))
		for _, name in { "Lobby", "Yard" } do
			t.ok(place:GetService("ServerScriptService").Server:FindFirstChild(name), "Server." .. name)
		end
		local client = place:GetService("StarterPlayer").StarterPlayerScripts.Client
		for _, name in { "Shapes", "Sign" } do
			t.ok(client.Depot:FindFirstChild(name), "Client.Depot." .. name)
		end
		local n = 0
		for _, file in { "src/client/Depot/init.luau", "src/client/Depot/Sign.luau" } do
			local s = fs.readFile(file)
			for id in string.gmatch(s, '"(ui_yard_%w+)"') do
				n += 1
				t.ok(Words.has(id), id)
			end
			for id in string.gmatch(s, '"(yard_%l+)"') do
				n += 1
				t.ok(Words.has("act_" .. id), "act_" .. id)
			end
		end
		t.ok(n > 10, "only " .. n .. " words found")
		for _, why in { "full", "shut", "leaving" } do
			t.ok(Words.has("ui_yard_" .. why), why)
		end
	end)
end
