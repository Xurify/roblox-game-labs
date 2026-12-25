-- The control panel on the screen, leaned in: every switch big enough for a thumb, the road above it, nothing in the way.
-- The numbers come from the table that also draws the board and finds the switch under a finger (Sim/Dash)
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local roblox = require("@lune/roblox")
local Dash = require("../src/shared/Sim/Dash")

local P = luau.load(fs.readFile("src/shared/BusPlan.luau"), {
	debugName = "BusPlan",
	environment = { CFrame = roblox.CFrame, Vector3 = roblox.Vector3, Vector2 = roblox.Vector2 },
})()
local v3 = roblox.Vector3.new

-- a real camera with this view: where a point of the bus lands on the screen
local function camera(v)
	local eye = P.PANEL * roblox.CFrame.new(v.right, v.up, v.away)
	local high = 2 * math.tan(math.rad(v.fov) / 2)
	return eye,
		function(at)
			local p = eye:PointToObjectSpace(at)
			return v.wide / 2 + p.X / -p.Z / high * v.high, v.high / 2 - p.Y / -p.Z / high * v.high, -p.Z
		end
end
-- the thumbs of a driver on a small screen (Hands, PADS): name, from the right (left when positive), from the bottom, size
local PADS = { left = { 66, 90, 84 }, right = { 170, 90, 84 }, slow = { -80, 100, 96 }, leave = { -80, 215, 60 } }
local SCREENS = {
	{ 640, 360, 44 },
	{ 640, 360, 0 },
	{ 844, 390, 44 },
	{ 1024, 768, 0 },
	{ 1600, 900, 0 },
	{ 1920, 1080, 0 },
	{ 2560, 1080, 0 },
}

return function(t)
	t.test("leaned in every switch is on the screen, at least 56 px, also on a phone of 640 x 360", function()
		for _, s in SCREENS do
			local v = Dash.view(s[1], s[2], s[3])
			local _, project = camera(v)
			local name = s[1] .. " x " .. s[2]
			for _, x in Dash.SWITCHES do
				local half = Dash.CELL / 2
				local x0, y0 = project(P.PANEL * v3(x.x - half, x.y + half, 0))
				local x1, y1 = project(P.PANEL * v3(x.x + half, x.y - half, 0))
				t.ok(x1 - x0 >= Dash.FINGER and y1 - y0 >= Dash.FINGER, name .. " " .. x.id .. ": " .. x1 - x0)
				t.ok(x0 >= 0 and y0 >= 0 and x1 <= s[1] and y1 <= s[2], name .. " " .. x.id .. " is cut off")
				-- the pure numbers say the same as the camera
				local a, b, c, d = Dash.rect(v, x)
				t.near(a, x0, 0.5, "left")
				t.near(b, y0, 0.5, "top")
				t.near(c, x1, 0.5, "right")
				t.near(d, y1, 0.5, "bottom")
				-- what is drawn of it is hardly smaller
				local e, _, f = Dash.rect(v, x, Dash.CAP)
				t.ok(f - e >= Dash.FINGER, name .. " " .. x.id .. " looks small: " .. f - e)
			end
		end
	end)
	t.test("no switch lies under a thumb of somebody who drives", function()
		for _, s in { SCREENS[1], SCREENS[3] } do
			local v = Dash.view(s[1], s[2], s[3])
			for name, p in PADS do
				local x, y = if p[1] < 0 then s[1] + p[1] else p[1], s[2] - p[2]
				for _, sw in Dash.SWITCHES do
					local x0, y0, x1, y1 = Dash.rect(v, sw)
					local apart = x + p[3] / 2 <= x0 or x - p[3] / 2 >= x1 or y + p[3] / 2 <= y0 or y - p[3] / 2 >= y1
					t.ok(apart, s[1] .. ": " .. sw.id .. " under " .. name)
				end
			end
		end
	end)
	t.test("above the panel a strip of the road stays visible through the windscreen", function()
		for _, s in SCREENS do
			local v = Dash.view(s[1], s[2], s[3])
			local eye, project = camera(v)
			local name = s[1] .. " x " .. s[2]
			local top = Dash.top(v)
			local _, edge = project(P.PANEL * v3(0, Dash.HIGH / 2, 0))
			t.near(top, edge, 0.5, "upper edge of the board")
			t.ok(top >= s[2] * 0.28, name .. ": only " .. top .. " px of road")
			-- the windscreen: from 4.1 to 9.35 above the floor, 23.7 in front of the middle (Bus/Shell, Bus/Skin)
			local function through(y)
				local d = eye:VectorToWorldSpace(v3(0, (s[2] / 2 - y) / s[2] * 2 * math.tan(math.rad(v.fov) / 2), -1))
				local k = (-23.7 - eye.Z) / d.Z
				return eye.Y + d.Y * k
			end
			local low = through(top)
			local high = through(1)
			t.ok(low > 4.1 and high < 9.35, name .. ": the wall is in the way, " .. low .. " to " .. high)
			-- the road itself, from two seconds ahead of the nose to the horizon
			for _, z in { -24 - 2 * P.DRIVE, -1000 } do
				local _, y = project(v3(0, P.GROUND, z))
				t.ok(y > 0 and y < top, name .. ": the road at " .. z .. " is at " .. y)
			end
		end
	end)
	t.test("the board stands free: beside the wheel, the lever, the jar, the radio and the route strip", function()
		local x0, x1 = P.PANEL.X - Dash.WIDE / 2, P.PANEL.X + Dash.WIDE / 2
		t.ok(x0 >= P.DRIVER.X + 1.3 + 0.12, "the rim of the wheel")
		t.ok(x1 <= P.LEVER.X - 0.26, "the lever, also when it is pushed forward")
		t.ok(x1 < P.CANDY_JAR.X - 1)
		t.ok(x0 > P.RADIO.X + 1)
		local top = (P.PANEL * v3(0, Dash.HIGH / 2, 0)).Y
		t.ok(top < P.ROUTE.Y - P.ROUTE_SIZE.Y / 2 - 4, "the route strip")
		local low = (P.PANEL * v3(0, -Dash.HIGH / 2, 0)).Y
		t.ok(low > 3.2 and low < 3.45, "it stands on the shelf of the dashboard: " .. low)
		-- from the seat and from beside it: nearer than an arm of the crew and its prompt reach
		for _, at in { P.DRIVER.Position, P.PANEL_STAND } do
			local d = (at - P.PANEL.Position) * v3(1, 0, 1)
			t.ok(d.Magnitude < 5.5, "too far: " .. d.Magnitude)
		end
	end)
	t.test("a finger finds the switch it touches, a stick walks from one to the next", function()
		for _, s in Dash.SWITCHES do
			for _, dx in { -0.2, 0, 0.2 } do
				t.eq(Dash.hit(s.x + dx, s.y - dx).id, s.id)
			end
		end
		t.eq(Dash.hit(0, Dash.LAMP_Y), nil, "the lamps are no switches")
		t.eq(Dash.hit(2, 0), nil)
		t.eq(Dash.beside("A", 1, 0), "B")
		t.eq(Dash.beside("A", -1, 0), "A", "at the edge it stays")
		t.eq(Dash.beside("A", 0, -1), "E")
		t.eq(Dash.beside("E", 0, -1), "head", "and the last row below it")
		t.eq(Dash.beside("head", 0, -1), "head")
		t.eq(#Dash.SWITCHES, 12)
		local seen, list = { A = true }, { "A" }
		while #list > 0 do
			local id = table.remove(list)
			for _, d in { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } } do
				local to = Dash.beside(id, d[1], d[2])
				if not seen[to] then
					seen[to] = true
					table.insert(list, to)
				end
			end
		end
		for _, s in Dash.SWITCHES do
			t.eq(seen[s.id] == true, s.job ~= nil, s.id)
		end
	end)
	t.test("the rows have letters, one for each, and a switch with the same letter", function()
		t.eq(#P.ROW_NAME, P.ROWS)
		for row, name in P.ROW_NAME do
			t.ok(string.match(name, "^%u$"), "houses have numbers")
			t.eq(Dash.BY[name].job, "row:" .. row)
		end
	end)
end
