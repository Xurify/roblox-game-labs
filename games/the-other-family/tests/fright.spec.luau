--!nocheck
local Config = require("../src/shared/Config")
local Fright = require("../src/shared/Sim/Fright")

local function look(o)
	local d = { power = 80, distance = 6, degrees = 0, light = 1, lantern = false, quiet = 60, rest = 60, again = 99 }
	for k, v in o do
		d[k] = v
	end
	return Fright.strength(d)
end

return function(t)
	t.test("waiting is what makes it strong", function()
		local loud, why = look({ quiet = 1 })
		local quiet = look({})
		t.ok(quiet >= 4 * loud, `after quiet {quiet}, after noise {loud}`)
		t.eq(why, "noisy")
		t.ok(quiet >= Config.Strong, "a quiet close fright is strong")
		t.ok(loud < Config.Strong, "a noisy one is not")
	end)
	t.test("nearer, more in the middle and darker is stronger, never weaker", function()
		local last = 101
		for d = 2, 50, 4 do
			local s = look({ distance = d })
			t.ok(s <= last, "farther is weaker")
			last = s
		end
		last = 101
		for a = 0, 60, 5 do
			local s = look({ degrees = a })
			t.ok(s <= last, "more to the side is weaker")
			last = s
		end
		t.eq(look({ degrees = 60 }), 0, "behind the edge")
		t.ok(look({ light = 0 }) > look({ light = 1 }), "dark")
		t.eq(look({ light = 0, lantern = true }), look({ light = 1 }), "a lantern helps like all lamps")
	end)
	t.test("nobody can be frightened twice in a row", function()
		t.eq((look({ rest = 2 })), 0)
		t.ok(look({ rest = 9 }) < look({ rest = 20 }))
		t.ok(look({ again = 5 }) < look({}))
	end)
	t.test("it says what held it back", function()
		t.eq(select(2, look({ distance = 30 })), "far")
		t.eq(select(2, look({ degrees = 48 })), "aside")
		t.eq(select(2, look({ rest = 6 })), "tired")
		t.eq(select(2, look({})), "")
	end)
	t.test("there is always a next mark until 100", function()
		for best = 0, 99 do
			t.ok(Fright.mark(best) > best)
		end
		t.eq(Fright.mark(100), nil)
	end)
end
