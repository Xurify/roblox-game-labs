--!nocheck
-- The brush: light edges, a cool foot, strokes that lie on the wall. And tiles that have no hole from below
return function(t)
	local fake = require("../scripts/start/fake")(1280, 760, { world = true })
	-- the brush pauses between frames; here nobody would wake it
	fake.replace["client/Kit/Pace"] = function()
		return { rest = function() end }
	end
	local Mesh, Brush = fake.req("client/Kit/Mesh"), fake.req("client/Kit/Brush")
	local Carve, House = fake.req("client/Road/Kit/Carve"), fake.req("client/Road/Kit/House")
	local v3, cf, C = fake.env.Vector3.new, fake.env.CFrame.new, fake.env.Color3.fromRGB
	local function light(c)
		return c.R * 0.3 + c.G * 0.59 + c.B * 0.11
	end
	t.test("every piece is lighter above and cooler below, and costs nothing", function()
		local b = Mesh.new()
		b:box(v3(2, 3, 2), 0.2, cf(0, 1.5, 0), C(200, 160, 120))
		local n = #b.f
		Brush.paint(b)
		t.eq(#b.f, n, "a small box got triangles")
		local top, foot
		for i, p in b.p do
			top = if p.Y > 2.99 then b.c[i] else top
			foot = if p.Y < 0.01 then b.c[i] else foot
		end
		t.ok(light(top) > light(foot) * 1.2, "no light on its edge")
		t.ok(foot.B / foot.R > top.B / top.R, "its foot is not cooler")
	end)
	t.test("a hill gets no strokes", function()
		local b = Mesh.new()
		b:box(v3(90, 60, 80), 0.2, cf(0, 0, 0), C(150, 160, 80))
		local n = #b.f
		Brush.paint(b)
		t.eq(#b.f, n)
	end)
	t.test("a leaf keeps its colour", function()
		local b, col = Mesh.new(), C(120, 160, 70)
		b:quad(b:vert(v3(0, 0, 0), col), b:vert(v3(1, 0, 0), col), b:vert(v3(1, 1, 0), col), b:vert(v3(0, 1, 0), col))
		Brush.paint(b)
		t.eq(b.c[3], col)
	end)
	t.test("strokes lie on a crooked wall: before it, and never a hand away", function()
		local b, col = Mesh.new(), C(230, 180, 120)
		b:box(v3(16, 10, 12), 0.14, cf(0, 5, 0), col)
		Carve.warp(b, function(p)
			return p + v3(p.Y * 0.04, 0, p.X * p.Y * 0.004)
		end)
		local n, walls = #b.f, {}
		for i = 1, n, 3 do
			table.insert(walls, { b.p[b.f[i]], b.p[b.f[i + 1]], b.p[b.f[i + 2]] })
		end
		Brush.paint(b)
		t.ok(#b.f > n + 60, "no strokes")
		t.ok(#b.f < n + 1200, "too many")
		for i = n + 1, #b.f do
			local p, near = b.p[b.f[i]], 9
			for _, w in walls do
				local nrm = (w[2] - w[1]):Cross(w[3] - w[1])
				if nrm.Magnitude > 20 then
					-- only the triangle it lies on: two that meet at a fold have different planes
					local d, over = (p - w[1]):Dot(nrm.Unit), math.huge
					for k = 1, 3 do
						local a, e = w[k], w[k % 3 + 1]
						over = math.min(over, (e - a):Cross(p - a):Dot(nrm.Unit) / (e - a).Magnitude)
					end
					if over > -0.02 and math.abs(d) < math.abs(near) then
						near = d
					end
				end
			end
			t.ok(near > 0.01 and near < 0.1, "a stroke hovers or sinks: " .. near)
		end
	end)
	t.test("a tile is closed on all sides, a stone in a wall is open at its back", function()
		for _, open in { false, true } do
			local b = Mesh.new()
			Carve.slab(b, v3(2, 0.4, 3), 0.1, cf(0, 0, 0), C(200, 90, 70), open)
			local sum = v3(0, 0, 0)
			for i = 1, #b.f, 3 do
				local p, q, r = b.p[b.f[i]], b.p[b.f[i + 1]], b.p[b.f[i + 2]]
				local nrm = (q - p):Cross(r - p)
				sum += nrm
				t.ok(nrm:Dot((p + q + r) / 3) > 0, "a side looks inwards")
			end
			t.ok((sum.Magnitude < 0.01) == not open, "open: " .. tostring(open) .. " " .. sum.Magnitude)
		end
	end)
	t.test("no house of the street needs more meshes than before", function()
		local two = { [7] = true, [12] = true }
		for i, make in fake.req("client/Road/Hill/Street").ALL do
			local n = #make().b.f // 3
			t.ok(n <= (if two[i] then 28000 else 14000), i .. " has " .. n)
		end
	end)
	t.test("far homes have five shapes", function()
		local Green, seen = fake.req("client/Road/Hill/Green"), {}
		for seed = 0, 14 do
			local b = Mesh.new()
			Green.cottage(b, Mesh.new(), cf(0, 0, 0), 1, seed)
			local lo, hi = v3(9, 9, 9), v3(-9, -9, -9)
			for _, p in b.p do
				lo, hi = lo:Min(p), hi:Max(p)
			end
			seen[math.round((hi.X - lo.X) / (hi.Y - lo.Y) * 12)] = true
		end
		local n = 0
		for _ in seen do
			n += 1
		end
		t.ok(n >= 5, "only " .. n .. " outlines")
	end)
end
