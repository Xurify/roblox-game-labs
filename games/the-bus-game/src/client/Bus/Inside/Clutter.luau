--!strict
--!native
--[[ Clutter: what kids have left, hung up, drawn and grown out of. Nothing on the floor where an alien could stand as a thing. ]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local BusPlan = require(ReplicatedStorage.Shared.BusPlan)

local client = script.Parent.Parent.Parent
local Mesh = require(client.Kit.Mesh)
local Art = require(script.Parent.Art)

local Clutter = {}
local v2, v3, cf, ang = Vector2.new, Vector3.new, CFrame.new, CFrame.Angles
local pi, sin, cos = math.pi, math.sin, math.cos
local C = Art.colour

export type Out = { tools: { [string]: BasePart }, corner: { Instance }, bobs: { any } }

-- a sheet of drawing paper with something on it, two pins. Looks to -Z
local function drawing(b: Mesh.Builder, at: CFrame, w: number, h: number, what: number)
	b:box(v3(w, h, 0.03), 0.006, at, if what % 2 == 0 then C.cream else Color3.fromRGB(250, 240, 214))
	local p = at * cf(0, 0, -0.02)
	if what == 1 then -- the bus and the sun
		b:box(v3(w * 0.62, h * 0.28, 0.02), 0.03, p * cf(-0.04, -h * 0.12, 0), C.mustard)
		for i = -1, 1 do
			b:box(v3(w * 0.12, h * 0.1, 0.03), 0.005, p * cf(i * w * 0.18 - 0.04, -h * 0.07, 0), C.petrol)
		end
		for i = -1, 1, 2 do
			b:lathe({ v2(0.08, 0), v2(0, 0.02) }, 9, p * cf(i * w * 0.2 - 0.04, -h * 0.28, 0) * Art.FACE, C.iron)
		end
		Art.star(b, p * cf(w * 0.28, h * 0.28, 0), 0.17, 9, C.coral, 0.02, 0.7)
	elseif what == 2 then -- a hare with long ears
		b:blob(v3(0.36, 0.34, 0.04), 1, p * cf(0, -0.08, 0), C.rose)
		b:blob(v3(0.1, 0.46, 0.04), 1, p * cf(-0.1, 0.24, 0) * ang(0, 0, 0.15), C.rose)
		b:blob(v3(0.1, 0.46, 0.04), 1, p * cf(0.1, 0.24, 0) * ang(0, 0, -0.15), C.rose)
		for i = -1, 1, 2 do
			b:blob(Vector3.one * 0.05, 0, p * cf(i * 0.08, -0.04, -0.02), C.iron)
		end
		b:box(v3(w * 0.8, 0.08, 0.02), 0.01, p * cf(0, -h * 0.38, 0), C.moss)
	elseif what == 3 then -- a house under a big cloud
		b:box(v3(0.42, 0.34, 0.02), 0.005, p * cf(0, -h * 0.2, 0), C.coral)
		b:extrude({ v2(-0.3, 0), v2(0.3, 0), v2(0, 0.26) }, 0.02, 0.004, p * cf(0, -h * 0.2 + 0.17, 0), C.oak)
		b:box(v3(0.1, 0.18, 0.03), 0.004, p * cf(0.05, -h * 0.2 - 0.07, 0), C.mustard)
		for i = -1, 1 do
			b:blob(v3(0.34, 0.24, 0.03), 1, p * cf(i * 0.18, h * 0.3 - math.abs(i) * 0.05, 0), C.petrol)
		end
	else -- something green with one eye. Nobody believed the kid
		b:blob(v3(0.44, 0.5, 0.04), 1, p * cf(0, -0.05, 0), Color3.fromRGB(116, 184, 104))
		b:blob(v3(0.22, 0.22, 0.05), 1, p * cf(0, 0.05, -0.01), C.cream)
		b:blob(v3(0.09, 0.13, 0.06), 1, p * cf(0.01, 0.04, -0.02), C.iron)
		for i = -1, 1, 2 do
			b:tube({ p * v3(i * 0.18, -0.2, 0), p * v3(i * 0.32, -0.4, 0) }, 0.035, 4, Color3.fromRGB(116, 184, 104))
		end
	end
	for i = -1, 1, 2 do
		b:blob(
			Vector3.one * 0.09,
			1,
			at * cf(i * (w / 2 - 0.09), h / 2 - 0.07, -0.03),
			if i > 0 then C.coral else C.teal
		)
	end
end

local function frame(b: Mesh.Builder, at: CFrame, w: number, h: number, back: Color3, kind: number)
	b:box(v3(w + 0.24, h + 0.24, 0.12), 0.05, at, if kind % 2 == 0 then C.oak else C.brass)
	b:box(v3(w, h, 0.14), 0.02, at, back)
	-- somebody with a cap
	local p = at * cf(0, 0, -0.07)
	b:blob(v3(w * 0.8, h * 0.5, 0.05), 1, p * cf(0, -h * 0.3, 0.01), if kind == 1 then C.teal else C.coral)
	b:blob(v3(w * 0.46, h * 0.4, 0.07), 1, p * cf(0, 0.03, 0), C.rose:Lerp(C.oak, kind * 0.2))
	b:box(v3(w * 0.5, h * 0.1, 0.09), 0.02, p * cf(0, h * 0.2, 0), C.mustard)
end

local function small(model: Model)
	local b = Mesh.new()
	-- on the posts between the windows. Facing the aisle
	local function wall(s: number, y: number, z: number): CFrame
		return cf(s * 8.52, y, z) * ang(0, s * pi / 2, 0)
	end
	drawing(b, wall(-1, 7.9, -5.75) * ang(0, 0, 0.06), 1.1, 0.85, 1)
	drawing(b, wall(-1, 6.75, -5.75) * ang(0, 0, -0.08), 0.95, 1.1, 2)
	drawing(b, wall(1, 7.7, 0.75) * ang(0, 0, -0.05), 1.05, 1.0, 4)
	drawing(b, wall(1, 6.4, 0.8) * ang(0, 0, 0.1), 1.0, 0.9, 1)
	drawing(b, wall(-1, 7.6, 7.25) * ang(0, 0, 0.05), 1.0, 1.05, 3)
	drawing(b, wall(1, 7.8, 13.75) * ang(0, 0, 0.07), 1.05, 0.95, 2)
	frame(b, wall(-1, 7.3, 0.75), 0.75, 0.95, C.navy, 1)
	frame(b, wall(-1, 5.75, 0.75), 0.6, 0.7, C.moss, 2)
	frame(b, wall(1, 7.6, 7.25), 0.8, 1.0, C.petrol, 2)
	frame(b, wall(1, 7.2, -5.75), 0.75, 0.95, C.plum, 1)
	-- hooks with a scarf, a cap and one lost mitten
	for _, q in
		{
			{ -1, 5.4, -5.75, 1 },
			{ 1, 5.6, -5.75, 2 },
			{ -1, 5.5, 7.25, 3 },
			{ 1, 5.3, 7.25, 4 },
			{ -1, 6.2, 13.75, 5 },
		}
	do
		local at = wall(q[1], q[2], q[3])
		b:lathe({ v2(0.16, 0), v2(0.14, 0.05), v2(0, 0.07) }, 10, at * Art.FACE, C.brass)
		b:tube(
			Mesh.curve({ at * v3(0, 0, -0.04), at * v3(0, -0.12, -0.2), at * v3(0, 0.04, -0.3) }, 4),
			0.045,
			5,
			C.brass
		)
		local k = q[4]
		if k == 1 then
			-- a striped scarf, one end longer
			for i = 0, 9 do
				local x = if i < 4 then -0.16 else 0.14
				local y = if i < 4 then -0.12 - i * 0.24 else -0.12 - (i - 4) * 0.24
				b:box(
					v3(0.3, 0.25, 0.09),
					0.03,
					at * cf(x + sin(i * 2) * 0.015, y, -0.2 - (i % 2) * 0.004),
					if i % 2 == 0 then C.coral else C.cream
				)
			end
			b:tube(
				Mesh.curve({ at * v3(-0.16, -0.05, -0.2), at * v3(0, 0.08, -0.24), at * v3(0.14, -0.05, -0.2) }, 4),
				0.11,
				6,
				C.coral
			)
		elseif k == 2 then
			-- a small yellow rain coat, somebody's old one
			b:lathe(
				{ v2(0.46, -1.35), v2(0.44, -1.3), v2(0.34, -0.6), v2(0.24, -0.2), v2(0.1, -0.06), v2(0, -0.05) },
				14,
				at * cf(0, 0, -0.22) * CFrame.fromMatrix(Vector3.zero, Vector3.xAxis, Vector3.yAxis, Vector3.zAxis * 1),
				C.coat
			)
			for i = -1, 1, 2 do
				b:tube(
					Mesh.curve({
						at * v3(i * 0.24, -0.25, -0.22),
						at * v3(i * 0.42, -0.6, -0.24),
						at * v3(i * 0.46, -0.98, -0.26),
					}, 4),
					function(t)
						return 0.12 + t * 0.03
					end,
					8,
					C.coat
				)
			end
			for i = 0, 2 do
				b:blob(Vector3.one * 0.08, 1, at * cf(0, -0.4 - i * 0.3, -0.52 - i * 0.05), C.navy)
			end
		elseif k == 3 then
			b:blob(v3(0.36, 0.44, 0.16), 2, at * cf(0, -0.42, -0.2), C.teal)
			b:blob(v3(0.16, 0.26, 0.14), 1, at * cf(0.2, -0.3, -0.2) * ang(0, 0, -0.6), C.teal)
			b:box(v3(0.3, 0.16, 0.18), 0.05, at * cf(0, -0.14, -0.2), C.cream)
		elseif k == 4 then
			b:lathe(
				{ v2(0.42, 0), v2(0.42, 0.1), v2(0.34, 0.3), v2(0.16, 0.42), v2(0, 0.44) },
				14,
				at * cf(0, -0.28, -0.1) * ang(-0.9, 0, 0),
				C.petrol
			)
			b:blob(Vector3.one * 0.14, 1, at * cf(0, -0.02, -0.42), C.cream)
		else
			-- the key ring with a paper fish
			b:tube({ at * v3(0, 0, -0.28), at * v3(0, -0.6, -0.26) }, 0.02, 4, C.cream)
			b:extrude({
				v2(-0.36, 0),
				v2(-0.1, 0.18),
				v2(0.18, 0.05),
				v2(0.38, 0.2),
				v2(0.34, -0.18),
				v2(0.16, -0.04),
				v2(-0.1, -0.18),
			}, 0.05, 0.01, at * cf(0, -0.78, -0.26), C.coral)
			b:blob(Vector3.one * 0.06, 0, at * cf(-0.2, -0.74, -0.29), C.iron)
		end
	end
	-- how tall we are: notches on the post beside the door, a bit of coloured wool at each
	for i = 0, 6 do
		local y = 2.0 + i * 0.42 + sin(i * 3) * 0.08
		b:box(
			v3(0.05, 0.05, 0.5),
			0.01,
			cf(8.55, y, -12.95),
			if i % 3 == 0 then C.coral elseif i % 3 == 1 then C.teal else C.mustard
		)
	end
	-- a clock over the way out at the back
	local clock = cf(0, 9.6, 23.5)
	b:lathe(
		{ v2(0.95, 0), v2(1.0, 0.14), v2(0.86, 0.22), v2(0.82, 0.12), v2(0, 0.12) },
		24,
		clock * Art.FACE,
		{ C.oak, C.brass, C.brass, C.cream, C.cream }
	)
	for i = 0, 11 do
		b:box(
			v3(0.05, if i % 3 == 0 then 0.16 else 0.08, 0.03),
			0.005,
			clock * ang(0, 0, i * pi / 6) * cf(0, 0.68, -0.14),
			C.iron
		)
	end
	b:box(v3(0.08, 0.56, 0.03), 0.01, clock * ang(0, 0, -0.5) * cf(0, 0.24, -0.16), C.iron)
	b:box(v3(0.08, 0.4, 0.03), 0.01, clock * ang(0, 0, 1.9) * cf(0, 0.16, -0.17), C.coral)
	for i = -1, 1, 2 do
		b:blob(v3(0.4, 0.34, 0.24), 1, clock * cf(i * 0.62, 0.92, 0) * ang(0, 0, -i * 0.6), C.brass)
	end
	-- corks for the leaks: a jar on a bracket
	local jar = cf(BusPlan.CORKS.Position)
	b:box(v3(0.9, 0.1, 0.9), 0.03, jar * cf(0, -0.4, 0), C.honey)
	b:lathe({ v2(0.3, -0.34), v2(0.34, -0.1), v2(0.32, 0.2), v2(0.28, 0.22) }, 14, jar, C.teal)
	for i = 1, 7 do
		b:lathe(
			{ v2(0.08, 0), v2(0.1, 0.16), v2(0, 0.17) },
			7,
			jar
				* cf(sin(i * 2.4) * 0.17, 0.12 + (i % 2) * 0.06, cos(i * 2.4) * 0.17)
				* ang(0.3 * sin(i * 5), 0, 0.4 * cos(i * 3)),
			C.honey
		)
	end
	-- where the real extinguisher belongs: a brass ring on the floor
	do
		local p = BusPlan.THINGS[1]
		b:lathe({ v2(0.62, 0), v2(0.64, 0.05), v2(0.54, 0.07), v2(0.52, 0.02) }, 18, cf(p), C.brass)
		b:lathe({ v2(0.52, 0.02), v2(0, 0.025) }, 18, cf(p), C.coral)
	end
	b:shade({ low = 0.9, high = 1.05, under = 0.25, grain = 0.06 })
	Art.set(b, model, "Kept", { smooth = 45 })
end

local function plants(model: Model): { any }
	-- two pots on ropes at the back, and a mobile of paper birds over the free corner
	local list = {}
	local b = Mesh.new()
	b:lathe({ v2(0.2, -2.6), v2(0.42, -2.5), v2(0.52, -2.0), v2(0.46, -1.96), v2(0, -2.05) }, 14, nil, C.coral)
	b:lathe({ v2(0.49, -2.22), v2(0.51, -2.1) }, 14, nil, C.cream)
	for i = 0, 2 do
		local a = i / 3 * 2 * pi
		b:tube({ v3(cos(a) * 0.5, -2.0, sin(a) * 0.5), v3(0, -0.6, 0), v3(0, 0, 0) }, 0.025, 4, C.cream)
	end
	local leaf = Color3.fromRGB(98, 158, 88)
	for i = 1, 11 do
		local a = i * 2.4
		local r, drop = 0.5 + (i % 3) * 0.2, 0.5 + (i % 4) * 0.38
		local path = Mesh.curve({
			v3(0, -2.0, 0),
			v3(cos(a) * r * 0.7, -1.75, sin(a) * r * 0.7),
			v3(cos(a) * r, -1.95 - drop * 0.6, sin(a) * r),
			v3(cos(a) * r * 1.05, -2 - drop, sin(a) * r * 1.05),
		}, 3)
		b:tube(path, 0.022, 4, C.moss)
		for k = 3, #path do
			local p = path[k]
			b:blob(
				v3(0.2, 0.05, 0.28),
				1,
				cf(p) * ang(0.7, a + k * 2.2, 0) * cf(0, 0, -0.12),
				leaf:Lerp(C.moss, (k % 3) * 0.3)
			)
		end
	end
	b:shade({ low = 0.75, high = 1.1, under = 0.2, grain = 0.12 })
	local pot = b:build({ smooth = 50, name = "Plant" })
	if pot then
		for i, q in { v3(-3.2, 12.4, 20.6), v3(3.3, 12.4, 19.4) } do
			local home = cf(q) * ang(0, i * 2, 0)
			table.insert(list, {
				part = Mesh.place(pot, home, model),
				home = home,
				off = cf(pot:GetAttribute("Offset") :: Vector3),
				phase = i * 2,
				loose = 0.7,
			})
		end
	end
	return list
end

-- broom, mop and cloth are taken and put back, so each is its own part
local function tools(model: Model): { [string]: BasePart }
	local out: { [string]: BasePart } = {}
	local at = cf(BusPlan.BROOM.Position) * ang(0, pi / 2, 0)
	local rack = Mesh.new()
	rack:box(v3(1.7, 0.26, 0.14), 0.05, at * cf(0, 1.9, -0.14), C.honey)
	for _, x in { -0.62, -0.28, 0.28, 0.62 } do
		rack:tube({ at * v3(x, 1.9, -0.2), at * v3(x, 1.9, -0.46) }, 0.05, 6, C.brass)
	end
	Art.set(rack, model, "ToolRack", { smooth = 40 })
	for i, name in { "broom", "mop" } do
		local b = Mesh.new()
		local p = at * cf(if i == 1 then -0.45 else 0.45, -2.98, -0.36) * ang(0, 0, if i == 1 then 0.02 else -0.02)
		b:tube({ p * v3(0, 1, 0), p * v3(0, 5.6, 0) }, 0.075, 7, C.honey)
		b:blob(Vector3.one * 0.18, 1, p * cf(0, 5.62, 0), if i == 1 then C.coral else C.teal)
		if i == 1 then
			b:box(v3(1.05, 0.2, 0.3), 0.06, p * cf(0, 0.95, 0), C.coral)
			for k = 0, 13 do
				local x = (k / 13 - 0.5) * 0.98
				b:tube(
					{ p * v3(x, 0.88, 0), p * v3(x * 1.2, 0.05, (k % 3 - 1) * 0.09) },
					0.06,
					4,
					C.mustard:Lerp(C.oak, (k % 3) * 0.14)
				)
			end
		else
			b:lathe({ v2(0.12, 0.8), v2(0.2, 0.9), v2(0.12, 1.1) }, 10, p, C.teal)
			for k = 0, 15 do
				local a = k / 16 * 2 * pi
				b:tube(
					Mesh.curve({
						p * v3(0, 0.95, 0),
						p * v3(cos(a) * 0.3, 0.75, sin(a) * 0.22),
						p * v3(cos(a) * 0.36, 0.04, sin(a) * 0.26),
					}, 3),
					0.07,
					5,
					if k % 4 == 0 then C.rose else C.cream
				)
			end
		end
		b:shade({ low = 0.75, high = 1.05, under = 0.2, grain = 0.1 })
		local part = Art.set(b, model, if i == 1 then "Broom" else "Mop", { smooth = 45 })
		if part then
			out[name] = part
		end
	end
	-- between the two the cloth, folded over a peg: cream with a coral and a teal stripe, like the one in the paws
	local b = Mesh.new()
	local top = at * cf(0, BusPlan.CLOTH.Y - BusPlan.BROOM.Y, -0.3)
	b:tube({ top * v3(0, 0.12, 0.2), top * v3(0, 0.16, -0.12) }, 0.05, 6, C.brass)
	b:tube({ top * v3(-0.36, 0.13, 0), top * v3(0.36, 0.13, 0) }, 0.1, 10, C.cream)
	for side = -1, 1, 2 do
		-- two falls of cloth, the front one longer, a little wavy at the hem
		local long = if side < 0 then 1.15 else 0.85
		local hem = { v2(0.36, 0.13), v2(-0.36, 0.13) }
		for i = 0, 8 do
			local x = -0.36 + i * 0.09
			table.insert(hem, v2(x * 1.08, 0.13 - long - sin(i * 1.6) * 0.045))
		end
		b:extrude(hem, 0.07, 0.03, top * cf(0, 0, side * 0.075), C.cream)
		for k, col in { C.coral, C.teal, C.coral } do
			local y = 0.13 - long + 0.42 - k * 0.1
			b:tube({ top * v3(-0.375, y, side * 0.115), top * v3(0.375, y, side * 0.115) }, 0.025, 5, col)
		end
	end
	b:shade({ low = 0.84, high = 1.05, under = 0.2, grain = 0.08 })
	local cloth = Art.set(b, model, "Cloth", { smooth = 70 })
	if cloth then
		out.rag = cloth
	end
	return out
end

-- The free corner at the back right, until the stairs come: small rubber boots in a row, and a crate of toys.
local function corner(model: Model): { Instance }
	local b = Mesh.new()
	local z0 = 15.2
	for _, y in { 0.5, 1.75 } do
		b:box(v3(1.5, 0.14, 4.6), 0.04, cf(7.7, y, z0), C.honey)
	end
	for _, z in { -2.3, 0, 2.3 } do
		b:box(v3(1.5, 2.3, 0.14), 0.04, cf(7.7, 1.15, z0 + z), C.oak)
	end
	b:box(v3(1.7, 0.16, 4.9), 0.05, cf(7.65, 2.36, z0), C.honey)
	local cols = { C.coral, C.coat, C.petrol, C.moss, C.rose, C.teal }
	for i = 0, 7 do
		local y, z = if i % 2 == 0 then 0.57 else 1.82, z0 - 1.9 + (i // 2) * 1.26 + (if i // 2 > 1 then 0.1 else -0.1)
		if y > 1 then
			y = 1.82
		end
		for s = -1, 1, 2 do
			local p = cf(7.5, y, z + s * 0.2) * ang(0, pi / 2 + s * 0.12, 0) * CFrame.new(0, 0, 0)
			local col = cols[i % 6 + 1]
			-- short enough to stand on the shelf
			local tall = if y > 1 then 0.42 else 0.9
			b:lathe({ v2(0.16, 0.1), v2(0.17, tall), v2(0.2, tall + 0.03), v2(0.14, tall + 0.04) }, 10, p, col)
			b:blob(v3(0.32, 0.3, 0.6), 1, p * cf(0, 0.15, -0.12), col)
			b:box(v3(0.32, 0.07, 0.6), 0.03, p * cf(0, 0.04, -0.12), C.cream)
		end
	end
	-- on top: a wooden train and a ball of wool
	for i = 0, 2 do
		local p = cf(7.6, 2.44, z0 - 1.4 + i * 0.86)
		b:box(v3(0.44, 0.4, 0.68), 0.06, p * cf(0, 0.32, 0), cols[i * 2 + 1])
		for s = -1, 1, 2 do
			b:lathe(
				{ v2(0.13, -0.04), v2(0.13, 0.04), v2(0, 0.05) },
				9,
				p * cf(-0.24, 0.13, s * 0.22) * ang(0, 0, pi / 2),
				C.iron
			)
		end
		if i == 0 then
			b:lathe({ v2(0.1, 0), v2(0.14, 0.3), v2(0, 0.3) }, 9, p * cf(0, 0.5, -0.12), C.brass)
		end
	end
	b:blob(Vector3.one * 0.66, 2, cf(7.6, 2.76, z0 + 1.75), C.plum)
	for i = 0, 5 do
		local ring = {}
		for k = 0, 14 do
			local a = k / 14 * 2 * pi
			ring[k + 1] = (cf(7.6, 2.76, z0 + 1.75) * ang(i, i * 0.7, 0))
				* v3(cos(a) * 0.335, sin(a) * 0.335, 0.05 * i - 0.12)
		end
		b:tube(ring, 0.025, 4, C.rose)
	end
	b:shade({ low = 0.65, high = 1.06, under = 0.35, grain = 0.08 })
	return { Art.set(b, model, "BootRack", { smooth = 45 }) :: any }
end

function Clutter.build(model: Model): Out
	local out: Out = { tools = {}, corner = {}, bobs = {} }
	local jobs: { () -> () } = {
		function()
			small(model)
		end,
		function()
			out.bobs = plants(model)
		end,
		function()
			out.tools = tools(model)
		end,
		function()
			out.corner = corner(model)
		end,
	}
	local left = #jobs
	for _, job in jobs do
		task.spawn(function()
			local ok, err = pcall(job)
			if not ok then
				warn("[Inside] " .. tostring(err))
			end
			left -= 1
		end)
	end
	while left > 0 do
		task.wait()
	end
	return out
end

return Clutter
