--!nocheck
-- A pattern that somebody designed for a character stays on in every look; the grain of cloth does not. The figures are built by the
-- game's own code. What Kit/Surface makes of the name: surface.spec
local fs = require("@lune/fs")
local R = require("@lune/roblox")
local Surfaces = require("../src/shared/Sim/Surfaces")
local make = require("../scripts/start/fake")

local WANTED = { plaid = "tartan", stripe = "striped" }

return function(t)
	local fake = make(1280, 760, { world = true })
	for _, name in { "client/Sfx", "client/SoundKit", "client/Sound", "client/Folk/Puff" } do
		fake.replace[name] = function()
			return fake.any
		end
	end
	fake.replace["client/Kit/Pace"] = function()
		return { rest = function() end, fast = true }
	end
	fake.replace["client/Kit/Mesh"] = function()
		local Mesh = fake.load("client/Kit/Mesh")
		Mesh.build = function(b, o)
			local p = fake.make("MeshPart")
			p.Name, p.Size = o.name or "x", R.Vector3.one
			p:SetAttribute("Offset", R.Vector3.zero)
			p:SetAttribute("Surface", o.of)
			return p
		end
		-- only the names matter here, and without points it takes a second instead of twenty
		for _, name in { "tri", "quad", "loft", "lathe", "box", "extrude", "tube", "blob", "sheet", "add", "shade" } do
			Mesh[name] = function() end
		end
		Mesh.vert = function()
			return 1
		end
		return Mesh
	end
	local worn = nil
	local Shape = fake.req("client/Folk/Shape")
	local wear = Shape.wear
	Shape.wear = function(b, name, cloth, uv)
		local part = wear(b, name, cloth, uv)
		if worn then
			table.insert(worn, { name = name, cloth = cloth, kind = part:GetAttribute("Surface") })
		end
		return part
	end

	-- what one figure wears: { name, cloth, kind }. Heads and faces have no cloth and take long
	local function clothes(K, look)
		worn = {}
		for name, job in K.jobs(look, { home = "fam_01" }) do
			local first = string.match(name, "^%a+")
			if first ~= "head" and first ~= "eyes" and first ~= "iris" and first ~= "tail" then
				job.make()
			end
		end
		local list = worn
		worn = nil
		return list
	end
	local function figures(fn)
		for _, dir in { "Kids", "Grown" } do
			for _, file in fs.readDir("src/client/Folk/" .. dir) do
				local text = fs.readFile(`src/client/Folk/{dir}/{file}`)
				if string.find(text, '"plaid"') or string.find(text, '"stripe"') then
					local made = fake.req(`client/Folk/{dir}/{string.gsub(file, "%.luau$", "")}`)
					for _, K in if made.jobs then { made } else made do
						fn(file, K)
					end
				end
			end
		end
	end

	t.test("every figure that was designed with a tartan or stripes has them in the versions B, C and D", function()
		local seen, files = {}, {}
		figures(function(file, K)
			files[file] = files[file] or 0
			for look = 1, K.looks do
				for _, w in clothes(K, look) do
					local want = WANTED[w.cloth]
					if want then
						files[file] += 1
						seen[`{K.kind} {w.name} {w.cloth}`] = true
						for _, version in { "B", "C", "D" } do
							local m = Surfaces.of(w.kind, version)
							local drawing = if m.skin then Surfaces.SKINS[m.skin].drawing else m.drawing
							t.eq(drawing, want, `{K.kind} {look}: {w.name} in {version}`)
						end
					else
						t.eq(w.kind, "wool", `{K.kind} {look}: {w.name} of {w.cloth} is only cloth`)
					end
				end
			end
		end)
		for file, n in files do
			t.ok(n > 0, `{file} speaks of a pattern and nobody wears it`)
		end
		t.ok(seen["hound Skirt plaid"], "Marge's skirt")
		t.ok(seen["mole Jumper plaid"], "Arthur's dressing gown")
	end)

	t.test("the ink is flat: only bands and lines, no threads, and most of the coat keeps its colour", function()
		for name, ink in Surfaces.DRAWINGS do
			local tones, n, free = {}, 0, 0
			for y = 0, 199 do
				for x = 0, 199 do
					local k = ink((x + 0.5) / 200, (y + 0.5) / 200)
					t.ok(k >= 0 and k <= 0.6, `{name}: {k} of ink`)
					tones[math.round(k * 50)] = (tones[math.round(k * 50)] or 0) + 1
					n += 1
					free += if k == 0 then 1 else 0
				end
			end
			t.ok(free / n > 0.2 and free / n < 0.75, `{name}: {free / n} without ink`)
			local flat = 0
			for _, count in tones do
				flat += if count / n > 0.03 then count else 0
			end
			t.ok(flat / n > 0.85, `{name}: only {flat / n} is flat`)
			-- buttons, pockets and paws take one light spot of the picture (Folk/Shape)
			t.eq(ink(Shape.SPOT.X, Shape.SPOT.Y), 0, `{name}: ink on the buttons`)
			for _, at in { 0.21, 0.63 } do
				t.near(ink(at, 0.11), ink(at + 1, 1.11), 1e-6, `{name} has a seam`)
			end
		end
	end)
end
