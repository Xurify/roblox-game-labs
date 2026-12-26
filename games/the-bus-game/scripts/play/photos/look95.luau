-- The three flaws of docs/briefs/cloud-look-95.md, to lay beside docs/pictures/look-95: bash scripts/photos.sh look95 235 scripts/play/photos/look95.luau
--   tree8-<kind>, tree80-<kind>   every kind of tree near the road from 8 and from 80 studs
--   storm-<n>                     the avenue with the storm right behind the bus
--   in-<n>, dark-<n>, out-<n>     the Lantern Fish: every half second while the water gets dark, the dark, and the way out
-- Written on Linux and never run: every wait has an end, so the parts after a miss are still photographed
trip = 1,
friends = 2,
play = function(P)
	local client = game:GetService("Players").LocalPlayer.PlayerScripts.Client
	local Look = require(client.Road.Look)
	local since = os.clock()
	local function mark(what)
		P.log("LOOK95", what, string.format("%.0f s, black %.2f, gloom %.2f", os.clock() - since, Look.black, Look.gloom))
	end
	-- the nearest of each kind. The land moves past the bus, so this is asked again for every picture
	local function nearest(kind)
		local best, far = nil, 150
		for _, p in workspace:GetDescendants() do
			if p:IsA("MeshPart") and string.match(p.Name, "^%a+") == kind and p.Transparency < 1 then
				local d = Vector3.new(p.Position.X, 0, p.Position.Z).Magnitude
				if d < far and d > 12 then
					best, far = p, d
				end
			end
		end
		return best
	end
	local function trees()
		for _, kind in { "poplar", "tree", "lime", "bush" } do
			for _, d in { 8, 80 } do
				local p = nearest(kind)
				if p then
					-- from the side of the road, where a player stands
					local at = p.Position
					local side = Vector3.new(-at.X, 0, -at.Z).Unit
					local eye = at + side * (math.max(p.Size.X, p.Size.Z) / 2 + d)
					eye = Vector3.new(eye.X, math.max(5, at.Y - p.Size.Y * 0.2), eye.Z)
					P.shoot("tree" .. d .. "-" .. kind, { eye, at, if d == 8 then 70 else 45, 0.3 })
				end
			end
		end
	end
	P.drive()
	if P.stop(50) then
		task.wait(1)
		trees()
		mark("trees")
	end
	P.drive(40)
	P.ask("lead", 0.1)
	P.till(function()
		return Look.gloom > 0.85
	end, 20)
	mark("storm")
	for i = 1, 3 do
		P.set("storm" .. i, {
			{ v3(-22, 5, -44), v3(4, 7, 10), 60, 0.3 },
			{ v3(17, 6, -40), v3(-4, 8, 20), 60, 0.2 },
			{ v3(-3, 7, -17), v3(0, 7, -90), 70, 0.2 },
		})
	end
	-- the fish comes on trip 14
	P.ask("meet", "lanternfish")
	task.wait(4)
	P.aboard(true)
	P.drive(60)
	local OUT, IN = { v3(-26, 9, -40), v3(3, 7, 6), 62, 0 }, { v3(0.6, 6.4, 6), v3(-16, 6, -6), 70, 0 }
	P.till(function()
		return Look.black > 0.01
	end, 45)
	mark("it gets dark")
	-- a picture takes a while itself, so the clock decides, not the count
	local function every(name, most, done)
		local from, n = os.clock(), 0
		while os.clock() - from < most and not done() do
			local next_ = os.clock() + 0.5
			n += 1
			P.shoot(name .. "-" .. n, if n % 3 == 0 then IN else OUT)
			mark(name .. "-" .. n)
			while os.clock() < next_ do
				task.wait()
			end
		end
	end
	every("in", 9, function()
		return Look.black > 0.97
	end)
	P.set("dark", { OUT, IN, { v3(-3, 7, -17), v3(0, 6, -90), 70, 0.2 }, { v3(-44, 12, -30), v3(-6, 6, 0), 60, 0.2 } })
	P.till(function()
		return Look.black < 0.95
	end, 40)
	every("out", 9, function()
		return Look.black < 0.02
	end)
	mark("end")
end,
