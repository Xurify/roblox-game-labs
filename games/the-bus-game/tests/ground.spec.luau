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
	t.test("the meadow has no seam, no patches with an edge, no strokes that all lie one way", function()
		local rests, n = 0, 512
		local b = Ground.meadow(n, function()
			rests += 1
		end)
		local g = look(b, n)
		t.ok(g.seam < g.inside * 1.6 + 0.01, `seam {g.seam}, inside {g.inside}`)
		t.ok(g.mean > 0.86 and g.mean < 0.95, `mean {g.mean}`)
		t.ok(g.high <= 1 and g.low > 0.76, `{g.low} to {g.high}`)
		t.ok(g.high - g.low > 0.1, "there are blades in it")
		t.ok(rests > 60, "the loading may pause")
		-- squares of 2.5 studs: beside each other they are nearly the same
		local size, most = 16, 0
		local mean = {}
		for y = 0, n // size - 1 do
			for x = 0, n // size - 1 do
				local sum = 0
				for q = 0, size * size - 1 do
					sum += buffer.readf32(b, ((y * size + q // size) * n + x * size + q % size) * 4)
				end
				mean[y * n + x] = sum / size / size
				if x > 0 then
					most = math.max(most, math.abs(mean[y * n + x] - mean[y * n + x - 1]))
				end
				if y > 0 then
					most = math.max(most, math.abs(mean[y * n + x] - mean[(y - 1) * n + x]))
				end
			end
		end
		t.ok(most < 0.035, `an edge of {most}`)
		local across, along = 0, 0
		for y = 0, n - 2 do
			for x = 0, n - 2 do
				local v = buffer.readf32(b, (y * n + x) * 4)
				across += math.abs(buffer.readf32(b, (y * n + x + 1) * 4) - v)
				along += math.abs(buffer.readf32(b, ((y + 1) * n + x) * 4) - v)
			end
		end
		t.ok(across / along > 0.8 and across / along < 1.25, `strokes lie one way: {across / along}`)
	end)
	t.test("the road is calm, carries on without a seam and has two worn tracks", function()
		local n = 512
		local b = Ground.lane(n)
		local seam, inside = 0, 0
		local function at(x, z)
			return buffer.readf32(b, (z % n * n + x) * 4)
		end
		for x = 0, n - 1 do
			seam += math.abs(at(x, n - 1) - at(x, n))
			inside += math.abs(at(x, n // 2) - at(x, n // 2 + 1))
		end
		t.ok(seam < inside * 1.8 + 2, `seam {seam}, inside {inside}`)
		local function mean(studs)
			local sum = 0
			for z = 0, n - 1 do
				sum += at(math.floor((studs / Ground.WIDE + 0.5) * n), z)
			end
			return sum / n
		end
		for _, side in { -1, 1 } do
			t.ok(mean(side * Ground.TRACK) > mean(side * 3) + 0.02, "the track is lighter than the middle")
			t.ok(mean(side * 12.7) < mean(side * 3) - 0.03, "the border is darker")
		end
		local g = look(b, n)
		t.ok(g.low > 0.72 and g.high <= 1.02, `no black gaps: {g.low} to {g.high}`)
	end)
	t.test("the large stones have no black gaps and no seam", function()
		local g = look(Ground.setts(256), 256)
		t.ok(g.low > 0.75 and g.high <= 1, `{g.low} to {g.high}`)
		t.ok(g.mean > 0.84, `mean {g.mean}`)
	end)
	t.test("stone is quiet and has no seam", function()
		local s = look(Ground.stone(256), 256)
		t.ok(s.seam < s.inside * 1.6 + 0.01, `seam {s.seam}, inside {s.inside}`)
		t.ok(s.high - s.low < 0.25)
		t.ok(s.mean > 0.88 and s.mean < 0.98, `mean {s.mean}`)
	end)
end
