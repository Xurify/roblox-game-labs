--!nocheck
local fs = require("@lune/fs")
local R = require("@lune/roblox")
local Photo = require("../src/shared/Sim/Photo")
local Same = require("../src/client/Kit/Same")
local TitlePlan = require("../src/shared/Sim/TitlePlan")
local unpack_ = require("./unpack")

return function(t, ctx)
	t.test("the first picture lies in ReplicatedFirst with all it needs, and it is small", function()
		local place = R.deserializePlace(fs.readFile(ctx.place or "build/the-bus-game.rbxl"))
		local first = place:GetService("ReplicatedFirst"):FindFirstChild("First")
		t.ok(first, "ReplicatedFirst.First")
		t.eq(first.Open.ClassName, "LocalScript")
		local text = 0
		for _, name in { "Evening", "Photo", "TitlePlan", "Evening1", "Evening2" } do
			t.ok(first:FindFirstChild(name), "ReplicatedFirst.First." .. name)
		end
		for i = 1, 2 do
			local v = first["Evening" .. i].Value
			t.ok(#v < 200000, "longer than Roblox allows")
			text += #v
			local _, w, h = Photo.open(unpack_(v))
			t.eq(w, 640, "width")
			t.eq(h, 720, "height")
		end
		t.ok(text < 250000, "the first picture: " .. text .. " characters")
		-- whatever it asked for elsewhere could arrive late, and the first picture with it
		local source = fs.readFile("src/first/Evening.luau")
		t.ok(not string.find(source, "ReplicatedStorage"), "needs something that comes later")
	end)

	t.test("the title waits for nothing that has to be carved", function()
		local main = fs.readFile("src/client/Main.client.luau")
		local title = string.find(main, "early:title(", 1, true)
		local bus = string.find(main, "Bus.new(world)", 1, true)
		local ride = string.find(main, 'WaitForChild("Ride"', 1, true)
		t.ok(title and bus and ride, "Main has them")
		t.ok(title < ride and ride < bus, "title, then the rest")
	end)

	t.test("name and buttons are on the screen, apart from each other and large enough", function()
		for _, v in
			{ { 844, 390 }, { 667, 375 }, { 1024, 768 }, { 1366, 768 }, { 1600, 900 }, { 1920, 1080 }, { 3440, 1440 } }
		do
			local at = TitlePlan.of(v[1], v[2])
			local name = v[1] .. " x " .. v[2]
			local boxes = { at.drive, at.others }
			for n = 1, 3 do
				local x, y = TitlePlan.at(at, n)
				table.insert(boxes, { x, y, at.row.w, at.row.h })
			end
			for i, b in boxes do
				local left = at.x + (b[1] - b[3] / 2 - at.w / 2) * at.k
				local top = at.y * v[2] + (b[2] - b[4] / 2 - at.h / 2) * at.k
				t.ok(left >= 0 and left + b[3] * at.k <= v[1], name .. ": over the side")
				t.ok(top >= 0 and top + b[4] * at.k <= v[2], name .. ": over the edge")
				if at.phone then
					t.ok(b[4] * at.k >= 55.9, `{name}: button {i} is only {b[4] * at.k} high`)
				end
				for k = i + 1, #boxes do
					local o = boxes[k]
					local apart = math.abs(b[1] - o[1]) >= (b[3] + o[3]) / 2
						or math.abs(b[2] - o[2]) >= (b[4] + o[4]) / 2
					t.ok(apart, `{name}: {i} and {k} lie over each other`)
				end
			end
		end
	end)

	t.test("the same shape has the same key, any other shape another one", function()
		local V, C = R.Vector3.new, R.Color3.new
		local function shape(): any
			return {
				p = { V(0, 0, 0), V(1, 0, 0), V(0, 1, 0), V(0, 0, 1) },
				c = { C(1, 0, 0), C(0, 1, 0), C(0, 0, 1), C(1, 1, 1) },
				f = { 1, 2, 3, 1, 3, 4 },
				u = { [2] = R.Vector2.new(0.5, 0.2) },
			}
		end
		local function key(s: any, smooth: number?): string
			return Same.key(s.p, s.c, s.f, s.u, smooth, nil, nil)
		end
		local want = key(shape())
		t.eq(key(shape()), want, "the same again")
		t.ok(key(shape(), 60) ~= want, "smoother")
		local changes = {
			corner = function(s)
				s.p[3] = V(0, 1.01, 0)
			end,
			swapped = function(s)
				s.p[2], s.p[3] = s.p[3], s.p[2]
			end,
			colour = function(s)
				s.c[4] = C(1, 1, 0.98)
			end,
			face = function(s)
				s.f[5], s.f[6] = s.f[6], s.f[5]
			end,
			cloth = function(s)
				s.u[2] = R.Vector2.new(0.5, 0.21)
			end,
			fewer = function(s)
				s.f[4], s.f[5], s.f[6] = nil, nil, nil
			end,
		}
		for name, change in changes do
			local s = shape()
			change(s)
			t.ok(key(s) ~= want, name .. " makes no difference")
		end
	end)
end
