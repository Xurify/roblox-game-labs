--!nocheck
-- What the screen makes of kids at somebody's paw (client/Pair): with stand-ins for the figures, and Roblox's own vectors.
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local roblox = require("@lune/roblox")
local Beside = require("../src/shared/Sim/Beside")
local v3 = roblox.Vector3.new

local ME, FRIEND, BOT = 1, 2, -100
local function new()
	local w = { said = {}, sides = {}, item = nil, woken = {}, at = {}, state = { phase = "stop" } }
	local Pair = luau.load(fs.readFile("src/client/Pair.luau"), {
		debugName = "Pair",
		environment = {
			Vector3 = roblox.Vector3,
			game = {
				GetService = function()
					return { Shared = { Sim = { Beside = "beside" } } }
				end,
			},
			require = function()
				return Beside
			end,
		},
	})()
	w.figures = {}
	w.pair = Pair
	Pair.start({
		call = function(part, name, ...)
			table.insert(w.said, { part, name, ... })
		end,
		kit = { sound = function() end },
		state = function()
			return w.state
		end,
		figures = w.figures,
		position = function()
			return v3(0, 0, 0)
		end,
		woken = function(id)
			return w.woken[id] == true
		end,
		holder = function(user)
			return function(left)
				local foot = w.at[user]
				local s = if left then -1 else 1
				return { foot = foot, right = v3(1, 0, 0), look = v3(0, 0, -1), hand = foot + v3(s, 2, 0) }
			end
		end,
		friend = function(user)
			return "friend" .. user
		end,
		fur = function(fig)
			return "fur of " .. fig.id
		end,
		paws = function()
			return {
				handSides = function(right, left, rightFur, leftFur)
					w.sides = { right = right, left = left, rightFur = rightFur, leftFur = leftFur }
				end,
			}
		end,
		me = ME,
		item = function()
			return w.item
		end,
	})
	function w.kid(id, o)
		local fig = { id = id, f = { model = "model" .. id }, rider = { kind = "kind" .. id } }
		for k, x in o or {} do
			fig[k] = x
		end
		w.figures[id] = fig
		return fig
	end
	function w.offers()
		local list = {}
		Pair.offers(function(job)
			list[job] = true
		end)
		return list
	end
	return w
end

return function(t)
	t.test(
		"one kid walks on the right, the second one of the same leader on the left, each at the paw on its side",
		function()
			local w = new()
			w.at[ME] = v3(10, 0, 0)
			local a, b = w.kid(1), w.kid(2)
			w.pair.lifted(a, { by = ME })
			local one = w.pair.by(a)()
			t.near(one.at.X, 10 + Beside.OUT, 1e-4)
			t.ok(not one.mirror and not one.other)
			w.pair.lifted(b, { by = ME, side = "left" })
			local two = w.pair.by(b)()
			t.near(two.at.X, 10 - Beside.OUT, 1e-4)
			t.ok(two.mirror, "it gives its right paw")
			t.near(two.hand.X, 9, 1e-4, "to the left one of its leader")
			w.pair.step()
			t.eq(w.sides.right, "kind1")
			t.eq(w.sides.left, "kind2")
			t.eq(w.sides.rightFur, "fur of 1", "each paw has its own fur")
			t.eq(w.sides.leftFur, "fur of 2")
		end
	)
	t.test("a friend has the other paw: it walks between the two, and swings only then", function()
		local w = new()
		w.at[ME], w.at[FRIEND] = v3(0, 0, 0), v3(-4, 0, 0)
		local a = w.kid(1)
		w.pair.lifted(a, { by = ME })
		w.pair.hear.swing({ id = 1, seconds = 1 })
		t.eq(w.pair.by(a)().swing, nil, "one alone cannot")
		w.pair.hear.paw({ id = 1, by = FRIEND })
		w.pair.hear.swing({ id = 1, seconds = 1 })
		local info = w.pair.by(a)()
		t.near(info.at.X, -2, 1e-4)
		t.ok(info.mirror and info.other and info.swing)
		w.pair.step()
		t.eq(w.sides.left, "kind1", "it is on my left now")
		t.eq(w.sides.right, nil)
		local last = w.said[#w.said]
		t.eq(last[1] .. " " .. last[2] .. " " .. last[3], "friend2 holds right")
		w.pair.hear.paw({ id = 1 })
		t.near(w.pair.by(a)().at.X, Beside.OUT, 1e-4, "back at my right")
		w.pair.step()
		last = w.said[#w.said]
		t.eq(last[1] .. " " .. last[2] .. " " .. tostring(last[3]), "friend2 holds nil")
	end)
	t.test("the leader goes, the friend leads on: the figure is not told to begin again", function()
		local w = new()
		w.at[ME], w.at[FRIEND] = v3(0, 0, 0), v3(6, 0, 0)
		local a = w.kid(1)
		w.pair.lifted(a, { by = ME })
		w.pair.hear.paw({ id = 1, by = FRIEND })
		local n = #w.said
		w.pair.lifted(a, { by = FRIEND, over = true })
		t.eq(#w.said, n)
		t.near(w.pair.by(a)().at.X, 6 + Beside.OUT, 1e-4)
		w.pair.free(a)
		t.eq(w.pair.by(a)(), nil)
	end)
	t.test(
		"the button: the other paw of a friend's kid, also a bot's. Not a fake's, not a third, not the one at the door",
		function()
			local w = new()
			w.kid(1, { arms = FRIEND })
			w.kid(2, { arms = BOT })
			w.kid(3, { arms = FRIEND, friend = 3 })
			w.kid(4, { arms = -1 })
			w.kid(5, { alien = true, holder = FRIEND })
			w.kid(6, { arms = FRIEND, out = true })
			local list = w.offers()
			for id = 1, 6 do
				t.eq(list["take:" .. id] == true, id <= 2, "kid " .. id)
			end
			w.item = "alien"
			t.eq(next(w.offers()), nil)
		end
	)
	t.test("the button: with one kid by the paw a second one that gets off here, and no more", function()
		local w = new()
		w.item, w.woken[2] = "kid", true
		w.kid(1, { arms = ME, up = true })
		w.kid(2, { up = true, seat = 4 })
		w.kid(3, { up = true, seat = 5, want = "asleep" })
		w.kid(4, { seat = 6 })
		local list = w.offers()
		t.ok(list["take:2"] and list["kid:3"])
		t.eq(list["take:4"], nil)
		w.figures[2].arms = ME
		t.eq(next(w.offers()), nil, "both paws are full")
		w.figures[2].arms = nil
		w.state.phase = "road"
		t.eq(next(w.offers()), nil, "on the road")
	end)
	t.test("whoever comes in late: a kid that is by nobody's paw is not dragged under the road", function()
		local w = new()
		local a = w.kid(1)
		w.pair.seen(a, { arms = -1 })
		t.eq(a.arms, -1)
		t.eq(#w.said, 0)
		w.pair.seen(a, { arms = ME, friend = FRIEND, side = "left" })
		t.eq(a.friend, FRIEND)
		t.eq(a.side, "left")
	end)
end
