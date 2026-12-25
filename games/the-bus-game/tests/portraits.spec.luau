--!nocheck
-- The painted portrait of every kid shows that kid: its fur, its coat, its ears. Whoever compares card and kid (the players do)
-- must never find an honest one out. Painted and carved here by the game's own code, small, and compared as pictures
local alive = require("./alive")
local likeness = require("./likeness")
return function(t: any, ctx)
	local A = alive("src")
	local Town, Faces, Canvas, Wears =
		A.req("shared/Town"), A.req("client/Ui/Faces"), A.req("client/Ui/Canvas"), A.req("client/Folk/Wears")
	Canvas.slice = math.huge
	local Color3 = A.R.Color3
	local function model(kind)
		return A.req("client/Folk/Kids/" .. string.upper(string.sub(kind, 1, 1)) .. string.sub(kind, 2))
	end
	local ids = {}
	for id in Town.KIDS do
		table.insert(ids, id)
	end
	table.sort(ids)
	local K = 0.4
	local function paint(kind, wear)
		local c = Canvas.new(120, 120, K)
		Faces.draw[kind](c, "two", wear)
		local list = {}
		c:each(function(x, y, r, g, b, a)
			if a > 0.8 then
				table.insert(list, { x, y, Color3.new(math.clamp(r, 0, 1), math.clamp(g, 0, 1), math.clamp(b, 0, 1)) })
			end
			return r, g, b, a
		end)
		return list
	end
	-- the share of the pixels in a box that have this color, whatever the light on them
	local function share(list, colour, y0, y1)
		local n, all = 0, 0
		for _, p in list do
			if p[2] >= y0 and p[2] < y1 then
				all += 1
				n += if likeness.far(p[3], colour) < 17 then 1 else 0
			end
		end
		return if all > 0 then n / all else 0
	end
	-- the color most of a mesh has
	local function most(part)
		local count, best = {}, nil
		for _, c in part.geo.c do
			local key = `{c.R * 12 // 1} {c.G * 12 // 1} {c.B * 12 // 1}`
			local q = count[key] or { n = 0, r = 0, g = 0, b = 0 }
			count[key] = q
			q.n, q.r, q.g, q.b = q.n + 1, q.r + c.R, q.g + c.G, q.b + c.B
			if not best or q.n > best.n then
				best = q
			end
		end
		return Color3.new(best.r / best.n, best.g / best.n, best.b / best.n)
	end
	t.test("fur and coat on the portrait are those of the figure, for all kids", function()
		for _, id in ids do
			local kind, look = Town.KIDS[id].kind, Town.look(id)
			local wear = Wears.of(kind, look)
			t.ok(wear, id .. ": nobody knows what it wears")
			local jobs = model(kind).jobs(look, {})
			local list = paint(kind, wear)
			-- the sleeve is only cloth, so it says which coat the figure really has
			local sleeve = most(jobs.arm.make())
			t.ok(likeness.far(sleeve, wear.coat.base) < 12, id .. ": another sleeve than its coat")
			local cloth = share(list, wear.coat.base, 103, 120)
			if wear.coat.front == "bands" or wear.coat.front == "bib" then
				cloth += share(list, wear.coat.second, 103, 120)
			end
			t.ok(cloth > 0.085, `{id}: its coat is not on the portrait, {cloth}`)
			local fur = wear.fur.fur
			local head = jobs.head.make()
			local on = 0
			for _, c in head.geo.c do
				on += if likeness.far(c, fur) < 17 then 1 else 0
			end
			t.ok(on / #head.geo.c > 0.08, `{id}: another fur on the figure, {on / #head.geo.c}`)
			t.ok(share(list, fur, 45, 100) > 0.2, `{id}: another fur on the portrait, {share(list, fur, 45, 100)}`)
		end
	end)
	t.test("the hanging ear of a hare hangs on the same side, and Lana is cream in blue dungarees", function()
		local hares = 0
		for _, id in ids do
			if Town.KIDS[id].kind == "hare" then
				hares += 1
				local wear = Wears.of("hare", Town.look(id))
				local top = { [-1] = 0, [1] = 0 }
				for _, p in paint("hare", wear) do
					if p[2] < 10 then
						-- we look it in the face: the ear on its +X is on our left
						top[if p[1] > 60 then -1 else 1] += 1
					end
				end
				for side = -1, 1, 2 do
					t.eq(top[side] == 0, wear.bent == side, `{id}: ear {side}, bent {wear.bent}`)
				end
			end
		end
		t.ok(hares >= 9, "hares")
		local lana = Wears.of("hare", Town.look("kid_56"))
		t.ok(likeness.far(lana.fur.fur, Color3.fromHex("E4C79C")) < 1 and lana.coat.front == "bib", "Lana")
		local list = paint("hare", lana)
		t.ok(share(list, lana.coat.second, 103, 120) > 0.08, "no dungarees")
		t.ok(share(paint("hare", nil), lana.fur.fur, 45, 100) < 0.2, "any hare would do")
	end)
	t.test(
		"every kid has a portrait of its own by name, and a card without a plan still shows the right look",
		function()
			local text = require("@lune/fs").readFile("src/client/Ui/Stock.luau")
			t.ok(string.find(text, "for kid, info in Town.KIDS do", 1, true), "not all of them")
			for _, id in ids do
				t.eq(Town.look(id), tonumber(string.sub(id, 5)) * 7 + 3)
				t.ok(Faces.name(id, "hare") ~= Faces.name(id, "hedgehog"), id)
			end
		end
	)
end
