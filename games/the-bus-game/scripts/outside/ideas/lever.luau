	local s = Mesh.new()
	-- a low chest with a slot for the lever; beside it stand three little toys: what the bus is when the lever is there
	local mid = v3(pivot.X + 0.3, 0, pivot.Z)
	s:box(v3(1.7, 0.16, 3.0), 0.06, cf(mid + v3(0, 0.08, 0)), C.bark)
	s:box(v3(1.6, 1.0, 2.9), 0.16, cf(mid + v3(0, 0.62, 0)), C.oak)
	s:box(v3(1.72, 0.14, 3.02), 0.07, cf(mid + v3(0, 1.15, 0)), C.honey)
	s:box(v3(0.2, 0.05, 2.3), 0.02, cf(pivot.X, 1.23, pivot.Z), C.iron)
	local toys = { pivot.Z + 0.92, pivot.Z, pivot.Z - 0.92 }
	for _, z in toys do
		s:lathe({ v2(0.43, 0), v2(0.43, 0.07), v2(0.38, 0.1), v2(0, 0.1) }, 24, cf(pivot.X + 0.62, 1.2, z), C.cream)
	end
	local function on(i: number): CFrame
		return cf(pivot.X + 0.62, 1.31, toys[i]) * ang(0, -pi / 2 - 0.5, 0)
	end
	-- the bus
	s:box(v3(0.36, 0.2, 0.72), 0.06, on(1) * cf(0, 0.2, 0), C.coat)
	s:box(v3(0.34, 0.2, 0.68), 0.07, on(1) * cf(0, 0.38, 0), C.cream)
	for k = -1, 1 do
		s:box(v3(0.37, 0.12, 0.15), 0.02, on(1) * cf(0, 0.39, k * 0.2), C.navy)
	end
	for _, x in { -0.17, 0.17 } do
		for _, z in { -0.2, 0.2 } do
			s:blob(v3(0.1, 0.2, 0.2), 2, on(1) * cf(x, 0.1, z), C.iron)
		end
	end
	-- the boat
	s:extrude({ v2(-0.4, 0.3), v2(-0.26, 0.04), v2(0.26, 0.04), v2(0.42, 0.34) }, 0.34, 0.06, on(2) * ang(0, pi / 2, 0), C.coral)
	s:tube({ on(2) * v3(0, 0.25, 0), on(2) * v3(0, 0.95, 0) }, 0.03, 6, C.oak)
	s:extrude({ v2(0.04, 0.38), v2(0.36, 0.4), v2(0.04, 0.92) }, 0.04, 0.01, on(2) * ang(0, pi / 2, 0), C.cream)
	s:extrude({ v2(-0.04, 0.42), v2(-0.04, 0.8), v2(-0.26, 0.42) }, 0.04, 0.01, on(2) * ang(0, pi / 2, 0), C.cream)
	-- the submarine
	s:blob(v3(0.36, 0.36, 0.84), 2, on(3) * cf(0, 0.24, 0), C.teal)
	s:lathe({ v2(0.12, 0), v2(0.11, 0.16), v2(0, 0.18) }, 12, on(3) * cf(0, 0.38, 0.03), C.teal)
	s:tube({ on(3) * v3(0, 0.5, 0.03), on(3) * v3(0, 0.72, 0.03), on(3) * v3(0, 0.72, -0.1) }, 0.03, 6, C.coat)
	for k = -1, 1 do
		s:blob(v3(0.4, 0.12, 0.12), 1, on(3) * cf(0, 0.26, k * 0.2), C.cream)
	end
	s:shade({ low = 0.8, high = 1.06, under = 0.2, grain = 0.03 })
	Art.set(s, model, "LeverStand", { smooth = 50 })
	-- the plate under the toy that is on glows
	local icons = {}
	for i = 1, 3 do
		local l = Carve.part(model, v3(0.09, 0.09, 0.09), cf(pivot.X + 1.02, 1.24, toys[i]), C.out, Enum.Material.Neon)
		l.CastShadow, l.Name = false, "ModeLamp" .. i
		icons[i] = l :: BasePart
	end
