-- A bus that breaks down in the air gets a street, also for who joins before the road is there; and the prompt is about work first
local Standing = require("../src/shared/Sim/Standing")
local SkyWay = require("../src/shared/Sim/SkyWay")
local Aim = require("../src/shared/Sim/Aim")
local Thumbs = require("../src/shared/Sim/Thumbs")
return function(t)
	t.test("a breakdown before the road is there is kept until it opens", function()
		local s = Standing.new()
		t.eq(s:ask(500, false), nil, "nothing to lay it into yet")
		t.eq(s:opened(), 500, "the new landscape gets it")
		local way = SkyWay.raise({}, 500)
		t.ok(way and way[1].from < 460 and way[1].to > 540, "a street under the whole bus")
	end)
	t.test("a road that is there gets the street at once", function()
		t.eq(Standing.new():ask(500, true), 500)
	end)
	t.test("no street stays behind after the repair or on the next leg", function()
		local s = Standing.new()
		s:ask(500, true)
		s:ask(nil, true)
		t.eq(s:opened(), nil, "it drives again")
		s:ask(500, false)
		s:left()
		t.eq(s:opened(), nil, "a new leg")
	end)
	t.test("work that waits wins over a kid who needs nothing, unless you look straight at the kid", function()
		local work = { dot = 0.93, dist = 5, near = 0, idle = false }
		local kid = { dot = 0.9, dist = 2, near = 0, idle = true }
		t.eq(Aim.pick({ kid, work }), work)
		kid.dot = 0.99
		t.eq(Aim.pick({ kid, work }), kid)
	end)
	t.test("whoever looks right at a window gets the curtain, also with a scared kid beside it", function()
		local cloth = { dot = 0.99, dist = 6, near = -0.12, idle = false, straight = true }
		local kid = { dot = 0.95, dist = 4, near = 0.06, idle = false }
		t.eq(Aim.pick({ kid, cloth }), cloth)
		cloth.dot, kid.dot = 0.95, 0.99
		t.eq(Aim.pick({ kid, cloth }), kid)
	end)
	t.test("the button stays under the thumb that holds it, and leaves the wheel free", function()
		local function now(q)
			local n = { driving = false, leaning = false, target = false, alt = false, down = false }
			for k in q do
				n[k] = true
			end
			return n
		end
		t.ok(Thumbs.shown("use", "walk", now({ down = 1 })), "still held, the thing drifted away")
		t.ok(not Thumbs.shown("use", "walk", now({})), "nothing in front of you")
		t.ok(Thumbs.shown("use", "walk", now({ driving = 1, target = 1 })), "something at the wheel")
		t.ok(not Thumbs.shown("leave", "drive", now({ driving = 1, target = 1 })), "never both on one spot")
		local up = now({ driving = 1, leaning = 1, target = 1, alt = 1 })
		t.ok(Thumbs.shown("leave", "drive", up) and Thumbs.shown("slow", "drive", up))
		t.ok(not Thumbs.shown("sing", "always", up) and not Thumbs.shown("horn", "drive", up), "over the switches")
	end)
end
