-- The pictures of the ground (src/shared/Sim/Ground): no seam where they repeat, real blades, and as bright as before
local Ground = require("../src/shared/Sim/Ground")

return function(t)
	local function look(b, n)
		local sum, low, high, inside, seam = 0, 9, 0, 0, 0
		local function at(x, y)
			return buffer.readf32(b, (y % n * n + x % n) * 4)
		end
		for y = 0, n - 1 do
			for x = 0, n - 1 do
				local k = at(x, y)
				sum, low, high = sum + k, math.min(low, k), math.max(high, k)
			end
			inside += math.abs(at(n // 2, y) - at(n // 2 + 1, y)) + math.abs(at(y, n // 2) - at(y, n // 2 + 1))
			seam += math.abs(at(n - 1, y) - at(n, y)) + math.abs(at(y, n - 1) - at(y, n))
		end
		return { mean = sum / (n * n), low = low, high = high, inside = inside / n, seam = seam / n }
	end
	t.test("grass repeats without a seam and is not a smear", function()
		local rests = 0
		local g = look(
			Ground.grass(512, function()
				rests += 1
			end),
			512
		)
		t.ok(g.seam < g.inside * 1.6 + 0.01, `seam {g.seam}, inside {g.inside}`)
		t.ok(g.high - g.low > 0.3, "blades: light tips on dark roots")
		t.ok(g.mean > 0.78 and g.mean < 0.98, `mean {g.mean}`)
		t.ok(rests > 500, "the loading may pause")
	end)
	t.test("stone is quiet and has no seam", function()
		local s = look(Ground.stone(256), 256)
		t.ok(s.seam < s.inside * 1.6 + 0.01, `seam {s.seam}, inside {s.inside}`)
		t.ok(s.high - s.low < 0.25)
		t.ok(s.mean > 0.88 and s.mean < 0.98, `mean {s.mean}`)
	end)
end
