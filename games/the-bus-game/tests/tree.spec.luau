--!nocheck
-- Trees: what the engine takes, leaves instead of balls, and wood that is no black post in the storm
local LIMIT = 9000 -- a mesh of leaves with 14,000 triangles was refused (Places/Kit/Craft)

return function(t)
	local fake = require("../scripts/start/fake")(1280, 760, { world = true })
	local Green, Scenes = fake.req("client/Road/Hill/Green"), fake.req("client/Road/Hill/Scenes")
	local Look = fake.req("client/Road/Look")
	local lighting = fake.env.game:GetService("Lighting")
	local leaves = Green.LEAVES
	local all = { oak = Scenes.oak() }
	for i = 1, 4 do
		all["tree" .. i] = Green.tree(i, leaves[i], i == 4)
	end
	for i = 1, 2 do
		all["poplar" .. i], all["bush" .. i] = Green.poplar(i, leaves[i * 2]), Green.bush(i, leaves[4], nil)
	end
	for i = 1, 3 do
		all["lime" .. i] = Scenes.lime(i, leaves[i])
	end
	local function light(c)
		return c.R * 0.3 + c.G * 0.59 + c.B * 0.11
	end

	t.test(
		"a hill: its trees are a mesh the engine takes, and its ground lies in the picture without a stretch",
		function()
			for i, o in
				{
					{ rx = 80, rz = 84, h = 54, seed = 8, homes = 10, trees = 22 },
					{ rx = 125, rz = 95, h = 96, seed = 11, homes = 0, trees = 21 },
				}
			do
				local b, _, wood = Green.knoll(o)
				t.ok(#wood.f // 3 <= LIMIT and #wood.f // 3 > 1500, `hill {i}: trees of {#wood.f // 3}`)
				t.ok(#b.f // 3 < 14000, `hill {i}: {#b.f // 3}`)
				local seen, bad = 0, 0
				for k = 1, #b.f, 3 do
					local x, y = b.f[k], b.f[k + 1]
					if b.u[x] and b.u[y] then
						local long, drawn = (b.p[x] - b.p[y]).Magnitude, (b.u[x] - b.u[y]).Magnitude * 80
						if long > 1 then
							seen += 1
							bad += if drawn < long * 0.5 or drawn > long * 2 then 1 else 0
						end
					end
				end
				t.ok(seen > 1000, `only {seen} edges lie in the picture`)
				t.ok(bad < seen * 0.03, `hill {i}: {bad} of {seen} edges are pulled`)
			end
		end
	)
	t.test("every tree of the hill is a mesh the engine takes", function()
		for name, b in all do
			t.ok(#b.f // 3 <= LIMIT, name .. " has " .. #b.f // 3)
			t.ok(#b.f // 3 > 1500, name .. " has no leaves: " .. #b.f // 3)
		end
	end)
	t.test("leaves look outwards: none shows its back", function()
		local b = all.poplar1
		local wrong, n = 0, 0
		for i = 1, #b.f, 3 do
			local p, q, r = b.p[b.f[i]], b.p[b.f[i + 1]], b.p[b.f[i + 2]]
			local mid = (p + q + r) / 3
			if mid.Y > 6 and mid.Y < 24 then
				n += 1
				local face = (q - p):Cross(r - p)
				wrong += if face.X * mid.X + face.Z * mid.Z < 0 then 1 else 0
			end
		end
		t.ok(n > 1000, "only " .. n)
		t.ok(wrong / n < 0.12, `{wrong} of {n} look inwards`)
	end)
	t.test("the foot of a tree widens into roots", function()
		local wide, waist = 0, 0
		for _, p in all.tree1.p do
			local r = math.sqrt(p.X ^ 2 + p.Z ^ 2)
			if p.Y < -0.5 then
				wide = math.max(wide, r)
			elseif p.Y > 2 and p.Y < 4 then
				waist = math.max(waist, r)
			end
		end
		t.ok(wide > waist * 1.5, `foot {wide}, waist {waist}`)
	end)
	-- the shade under the open sky as the drawing tool has it: 0.6 fits the trunks and the grass of docs/pictures/look-95
	local function shade(c)
		local sky, grade = lighting.OutdoorAmbient, lighting:FindFirstChild("RoadGrade")
		local function one(a, s, k)
			local x = (a ^ 2.2 * s ^ 2.2 * 0.6 * 2 ^ lighting.ExposureCompensation) ^ (1 / 2.2) * k
			return math.clamp((x - 0.5) * (1 + grade.Contrast) + 0.5, 0, 1) * 255
		end
		local k = grade.TintColor
		return one(c.R, sky.R, k.R), one(c.G, sky.G, k.G), one(c.B, sky.B, k.B)
	end
	t.test("in the storm the dark side of a trunk is plum, not black", function()
		for _, land in { "Hill", "Low", "River", "Sky" } do
			Look.apply(fake.req("client/Road/" .. land).light, 0)
			Look.storm(1)
			local r, g, b = shade(
				fake.req("client/Kit/Tree")
					.bark(fake.env.Color3.fromRGB(148, 110, 100), fake.env.Vector3.new(0.8, 0, 0.6))
			)
			t.ok(r > 36 and g > 28 and b > 30, `{land} black: {r} {g} {b}`)
			t.ok(r < 90, `{land}: no storm any more`)
			t.ok(b > g, "no plum")
			Look.storm(0)
		end
	end)
	t.test("the storm is still much darker than the evening", function()
		Look.storm(0)
		Look.apply(fake.req("client/Road/Hill").light, 0)
		local evening = light(lighting.OutdoorAmbient) + lighting.Brightness * 0.3
		Look.storm(1)
		local storm = light(lighting.OutdoorAmbient) + lighting.Brightness * 0.3
		t.ok(storm < evening * 0.72, `{storm} of {evening}`)
		Look.storm(0)
	end)
end
