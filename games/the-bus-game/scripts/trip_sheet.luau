--!nocheck
-- Sheets of what kids draw on a trip, without Studio: lune run scripts/trip_sheet hands|grow|fakes out.ppm
--   hands  a row for each family, a column for each thing    grow  step by step, with bumps    fakes  honest house, then two of a fake
local fs = require("@lune/fs")
local process = require("@lune/process")
local Draw = require("../src/client/Cosy/Draw")
local Picture = require("../src/shared/Sim/Picture")
local Rng = require("../src/shared/Sim/Rng")
local Town = require("../src/shared/Town")
local W, H, GAP = 200, 160, 8
local mode, file = process.args[1] or "hands", process.args[2] or "trip.ppm"

local kids, seen = {}, { lantern = true }
for n = 1, 99 do
	local id = string.format("kid_%02d", n)
	local k = Town.KIDS[id]
	if k and not seen[k.home] then
		seen[k.home] = true
		table.insert(kids, id)
	end
end
table.sort(kids, function(a, b)
	return Town.KIDS[a].home < Town.KIDS[b].home
end)
local function art(topic, more)
	local a = { topic = topic, animals = { "bear", "goose" }, jerks = {} }
	for k, v in more or {} do
		a[k] = v
	end
	return a
end
local function one(kid, a, look, upto)
	-- through the word it is saved as, so that the sheet shows what the game shows
	a = Picture.read(Picture.pack(a))
	local k = Town.KIDS[kid]
	return Draw.make({
		kid = kid,
		home = k.home,
		kind = k.kind,
		look = look or 3,
		art = a,
		colour = Picture.colorOf(a.color),
		number = Picture.numberOf(a.number)
			or (process.args[3] and a.number and (tonumber(string.sub(a.number, 5)) or 0) * 6 + 5),
		of = Picture.steps(look or 3),
		upto = upto,
	}, W, H)
end
local rows = {}
if mode == "hands" then
	for i, kid in kids do
		local home = Town.KIDS[kid].home
		local animal = Picture.ANIMALS[i % 5 + 1]
		table.insert(rows, {
			one(kid, art("bus", { weather = "dry", animals = { animal } })),
			one(kid, art("bus", { weather = "rain", animals = { animal } })),
			one(kid, art("bus", { weather = "boat", animals = { animal } })),
			one(kid, Picture.house(home)),
			one(kid, art("you", { animals = { animal } })),
			one(kid, art("friend", { kind = "fox" })),
			one(kid, art("tree", { animals = { animal, "goat" } })),
			one(kid, art("believed")),
		})
	end
elseif mode == "grow" then
	for i, q in
		{
			{ "kid_09", "bus", 5 },
			{ "kid_12", "friend", 4 },
			{ "kid_33", "tree", 5 },
			{ "kid_42", "you", 2 },
			{ "kid_30", "storm", 5 },
		}
	do
		local a = art(q[2], {
			weather = "rain",
			kind = "hare",
			jerks = { { step = 2, way = i, hard = 2, made = i % 5 }, { step = 4, way = i + 2, hard = 1, made = 0 } },
		})
		local row = {}
		for n = 0, 7 do
			row[n + 1] = one(q[1], a, q[3], math.min(n, Picture.steps(q[3])))
		end
		table.insert(rows, row)
	end
else
	local rng = Rng.new(5)
	for _, kid in kids do
		local home = Town.KIDS[kid].home
		table.insert(rows, {
			one(kid, Picture.house(home)),
			one(kid, Picture.wrong(home, rng)),
			one(kid, Picture.wrong(home, rng)),
		})
	end
end
local cols = #rows[1]
local wide, high = cols * (W + GAP) + GAP, #rows * (H + GAP) + GAP
local out = buffer.create(wide * high * 3)
buffer.fill(out, 0, 110)
for r, row in rows do
	for c, f in row do
		for y = 0, H - 1 do
			for x = 0, W - 1 do
				local a, b, d = f(x + 0.5, y + 0.5)
				local i = (((r - 1) * (H + GAP) + GAP + y) * wide + (c - 1) * (W + GAP) + GAP + x) * 3
				buffer.writeu8(out, i, math.clamp(a, 0, 1) * 255)
				buffer.writeu8(out, i + 1, math.clamp(b, 0, 1) * 255)
				buffer.writeu8(out, i + 2, math.clamp(d, 0, 1) * 255)
			end
		end
	end
end
fs.writeFile(file, string.format("P6\n%d %d\n255\n", wide, high) .. buffer.tostring(out))
