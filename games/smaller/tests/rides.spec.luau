local fs = require("@lune/fs")
local luau = require("@lune/luau")
local roblox = require("@lune/roblox")
local Room = require("../src/shared/Sim/Room")

local V, CF = roblox.Vector3, roblox.CFrame
local function client(path)
	return luau.load(fs.readFile("src/client/Moments/" .. path .. ".luau"), {
		debugName = path,
		environment = { Vector3 = V, CFrame = CF, Vector2 = roblox.Vector2 },
	})()
end

-- the camera rides, 240 pictures a second: finer than the lab can film them
return function(t)
	local Rail, Spots = client("Rail"), client("Spots")
	local HZ = 240
	-- the gate of the town: two pencils and a ruler across. It is only drawn, not solid
	local gate =
		{ { 478.4, 479.6, 8, 10.8, 142, 158 }, { 478, 480, 0, 14, 142.4, 144.6 }, { 478, 480, 0, 14, 155.4, 157.6 } }
	local function inside(p)
		for _, g in gate do
			if p.X > g[1] and p.X < g[2] and p.Y > g[3] and p.Y < g[4] and p.Z > g[5] and p.Z < g[6] then
				return "gate"
			end
		end
		for _, s in Room.Solids do
			if
				s.kind ~= "flap"
				and s.kind ~= "glass"
				and not s.hidden
				and not s.need
				and p.X > s.x0
				and p.X < s.x1
				and p.Y > s.y0
				and p.Y < s.y1
				and p.Z > s.z0
				and p.Z < s.z1
			then
				return s.kind
			end
		end
		return nil
	end
	local bad = {}
	local function need(ok, what)
		if not ok then
			table.insert(bad, what)
		end
	end
	local function fly(name, keys, from, speed, target, blend, rush)
		local r = Rail.new(keys, from, speed, 64, blend)
		local last, lastV, lastR = from.Position, speed, nil
		local jerk, turn, top, hit, roll = 0, 0, 0, {}, 0
		local n = 0
		repeat
			n += 1
			if rush and n == rush then
				r:hurry()
			end
			local at = r:step(1 / HZ, target, 70)
			local v = (at.Position - last) * HZ
			-- how much the speed changes from one picture to the next, against how fast it goes
			if not r.done then
				jerk = math.max(jerk, (v - lastV).Magnitude / math.max(v.Magnitude, 30))
			end
			if lastR then
				local c = math.clamp(at.LookVector:Dot(lastR), -1, 1)
				turn = math.max(turn, math.deg(math.acos(c)) * HZ)
			end
			top = math.max(top, v.Magnitude)
			roll = math.max(roll, math.abs(math.deg(math.asin(math.clamp(at.RightVector.Y, -1, 1)))))
			local into = inside(at.Position)
			if into and not hit[into] then
				hit[into] = true
				need(false, `{name}: flies through {into} at {at.Position}`)
			end
			last, lastV, lastR = at.Position, v, at.LookVector
		until r.done or n > HZ * 20
		local e = (last - (if target and blend > 0 then target.Position else keys[#keys][2])).Magnitude
		print(
			string.format(
				"  %-14s %.1f s  top %3.0f studs/s  biggest change of speed %.1f %%  turns %3.0f deg/s  roll %.2f",
				name,
				n / HZ,
				top,
				jerk * 100,
				turn,
				roll
			)
		)
		need(jerk < (if rush then 0.12 else 0.06), `{name}: speed never jumps ({jerk})`)
		need(turn < 340, `{name}: never turns too fast ({turn})`)
		need(roll < 3, `{name}: never tilts ({roll})`)
		need(e < 0.6, `{name}: ends where the next camera is ({e})`)
	end
	local zero = V.new(0, 0, 0)
	local shelf = CF.lookAt(V.new(112, 50, 78), V.new(58, 34, 98))
	local title = CF.lookAt(V.new(480, 6.7, 150), V.new(520, 5.6, 150))
	local town = CF.lookAt(V.new(496, 13, 150), V.new(524, 4.5, 150))
	local side = CF.lookAt(V.new(488, 16, 137), V.new(503, 6, 167)) -- where the camera ends for a thing near the gate
	local hall = CF.lookAt(V.new(444, 2, 150), V.new(456, 1.6, 150))
	t.test("no camera ride jumps, spins, tilts or flies through a wall", function()
		fly("into", Spots.Into, title, zero, shelf, 1.6)
		fly("into, hurried", Spots.Into, title, zero, shelf, 1.6, 200)
		fly("again", Spots.Back, town, zero, shelf, 2.2)
		fly("again, hurried", Spots.Back, town, zero, shelf, 2.2, 100)
		fly("little door", Spots.Through, hall, V.new(8, 0, 0), town, 1.9)
		fly("door, to a side", Spots.Through, hall, V.new(8, 0, 0), side, 1.9)
		fly("again, from a side", Spots.Back, side, zero, shelf, 2.2)
		for i, p in { V.new(60, 34, 96), V.new(150, 3, 110), V.new(300, 2, 24), V.new(351, 2, 40), V.new(400, 2, 120) } do
			fly("late " .. i, Spots.late(p), CF.lookAt(p, p + V.new(-1, 0, 0.2)), zero, town, 1.9)
		end
		t.ok(#bad == 0, table.concat(bad, "\n    "))
	end)
end
