--!nocheck
local fs = require("@lune/fs")
local roblox = require("@lune/roblox")
local Photo = require("../src/shared/Sim/Photo")
local Stages = require("../src/shared/Sim/Stages")
local Words = require("../src/shared/Words")
local unpack_ = require("./unpack")

return function(t, ctx)
	t.test("the furthest open stage is chosen, and a locked one never", function()
		for reached, want in { [1] = 1, [5] = 1, [6] = 2, [11] = 3, [16] = 4, [21] = 5, [46] = 5 } do
			t.eq(Stages.furthest(reached), want, "reached " .. reached)
		end
		t.eq(Stages.move(2, 1, 6), 2, "to a locked one")
		t.eq(Stages.move(2, 1, 11), 3, "to an open one")
		t.eq(Stages.move(1, -1, 21), 1, "over the left edge")
		t.eq(Stages.move(5, 1, 21), 5, "over the right edge")
		t.eq(Stages.need(3), 10, "what has to be finished for the submarine")
	end)

	t.test("the best trip stands on the stage it belongs to and nowhere else", function()
		for best, at in { [8] = 2, [5] = 1, [20] = 4, [37] = 5 } do
			for i in Stages.LIST do
				t.eq(Stages.best(i, best), if i == at then best else nil, `best {best}, stage {i}`)
			end
		end
		t.eq(Stages.best(1, 0), nil, "no trip finished yet")
	end)

	t.test("the five panels fill the whole screen at every moment", function()
		for _, across in { 844, 1024, 1600, 1920, 3440 } do
			for step = 0, 10 do
				local k = step / 10
				local row = Stages.row({ 0, 1 - k, k, 0, 0 }, across, 5, 3.4)
				t.near(row[1].x, 0, 1e-6, "begins at the left edge")
				for i = 2, 5 do
					t.near(row[i].x, row[i - 1].x + row[i - 1].w + 5, 1e-6, "no hole")
				end
				t.near(row[5].x + row[5].w, across, 1e-6, "ends at the right edge")
			end
			local row = Stages.row({ 0, 1, 0, 0, 0 }, across, 5, 3.4)
			t.near(row[2].w / row[1].w, 3.4, 1e-6, "the open one is the wide one")
		end
	end)

	t.test("every stage has its words, and all pictures are there", function()
		for i, s in Stages.LIST do
			t.ok(Words.has("ui_stg_" .. s.trip), "name " .. s.trip)
			t.ok(Words.has("ui_stg_do_" .. s.trip), "line " .. s.trip)
			for _, kind in { "wide", "slim", "phone" } do
				t.ok(fs.isFile(`src/shared/Pictures/stage{i}_{kind}.txt`), `picture {i} {kind}`)
			end
		end
	end)

	t.test("pictures fit into a StringValue, unpack completely, and a locked one is grey and dark", function()
		local together, trips = 0, 0
		local place = roblox.deserializePlace(fs.readFile(ctx.place or "build/the-bus-game.rbxl"))
		local built = place:GetService("ReplicatedStorage").Shared:FindFirstChild("Pictures")
		t.ok(built, "Shared.Pictures is in the place")
		for _, file in fs.readDir("src/shared/Pictures") do
			local text = fs.readFile("src/shared/Pictures/" .. file)
			t.ok(#text < 200000, file .. " is longer than Roblox allows: " .. #text)
			if string.find(file, "^trip_") then
				trips += #text
			else
				together += #text
			end
			local v = built:FindFirstChild((string.gsub(file, "%.txt$", "")))
			t.ok(v and v.ClassName == "StringValue" and v.Value == text, file .. " in the built place")
			if string.find(file, "_slim") then
				local raw = unpack_(text)
				local function measure(grey: boolean): (number, number)
					local px, w, h = Photo.open(raw, nil, grey)
					t.eq(buffer.len(px), w * h * 4, file)
					local light, colour, n = 0, 0, 0
					for i = 0, w * h - 1, 37 do
						local r, g, b =
							buffer.readu8(px, i * 4), buffer.readu8(px, i * 4 + 1), buffer.readu8(px, i * 4 + 2)
						light += (r + g + b) / 3
						colour += math.max(r, g, b) - math.min(r, g, b)
						n += 1
					end
					return light / n, colour / n
				end
				local l, c = measure(false)
				local gl, gc = measure(true)
				t.ok(l > 60 and l < 190 and c > 30, `{file}: light {l}, colour {c}`)
				t.ok(gl < l * 0.65 and gc < c * 0.3, `{file} locked: light {gl} of {l}, colour {gc} of {c}`)
			end
		end
		-- all of it is loaded before anybody can play
		t.ok(together < 1500000, "the pictures of the stages together: " .. together)
		t.ok(trips < 600000, "the paintings of the trips together: " .. trips)
	end)

	t.test("a picture is unpacked to the pixels that were packed", function()
		-- one block with only its mean, and one wave from left to right
		local n = Photo.HEAD + 65 * 4 + 65 + 65
		local raw = buffer.create(n)
		buffer.writeu8(raw, 0, Photo.VERSION)
		buffer.writeu16(raw, 2, 16)
		buffer.writeu16(raw, 4, 16)
		for i = 8, 135 do
			buffer.writeu8(raw, i, 8)
		end
		-- mean of the four blocks: 40 brighter than the middle, told once and then as "no change"
		buffer.writeu8(raw, Photo.HEAD, 40)
		-- the first wave of the first block
		buffer.writei8(raw, Photo.HEAD + 2 * 4, 10)
		local px = Photo.open(raw)
		local function at(x: number, y: number): number
			return buffer.readu8(px, (y * 16 + x) * 4)
		end
		t.eq(at(12, 3), 168, "a flat block")
		local wave = 80 * math.sqrt(1 / 8) * 0.5 * math.cos(math.pi / 16)
		t.near(at(0, 0), 168 + wave, 1.01, "left of the wave")
		t.near(at(7, 5), 168 - wave, 1.01, "right of the wave")
		t.eq(at(0, 0), at(0, 7), "the wave runs across, not down")
	end)
end
