--!nocheck
--[[ look: the screens of the start, drawn with the real code of src/client/Ui, without Studio.
  lune run scripts/start/look <out folder> [name]      then   node scripts/start/look.mjs <out folder> ]]
local fs = require("@lune/fs")
local process = require("@lune/process")
local serde = require("@lune/serde")
local fakeOf = require("./fake")
local unpack_ = require("../../tests/unpack")
local Photo = require("../../src/shared/Sim/Photo")
local OUT, ONLY = process.args[1], process.args[2]
fs.writeDir(OUT .. "/pics")

-- pictures by name instead of by pixels; those that are seen are painted afterwards
local seen = {}
local function goods(fake)
	return function()
		local R = require("@lune/roblox")
		local G = { size = {}, took = {}, slice = 0, lazy = false }
		G.show = function(l, name)
			l.Shown, l.BackgroundTransparency = name, 1
			seen[name] = true
		end
		G.image = function(parent, name, x, y, size)
			local l = fake.make("ImageLabel")
			l.Name = name
			l.AnchorPoint = R.Vector2.new(0.5, 0.5)
			l.Position = R.UDim2.fromOffset(x, y)
			local s = size or G.size[name] or R.Vector2.new(64, 64)
			l.Size = R.UDim2.fromOffset(s.X, s.Y)
			G.show(l, name)
			l.Parent = parent
			return l
		end
		G.has = function()
			return true
		end
		for _, k in { "hurry", "queue", "photo", "paint" } do
			G[k] = function() end
		end
		G.size.coat, G.size.coatstripe = R.Vector2.new(120, 60), R.Vector2.new(120, 60)
		for _, a in { "bear", "goose", "toad", "badger", "goat" } do
			G.size["face_" .. a] = R.Vector2.new(120, 120)
		end
		return G
	end
end
local jobs = {}
local function screen(name, w, h, o, play)
	if ONLY and not string.find(name, ONLY, 1, true) then
		return
	end
	local fake = fakeOf(w, h, o)
	fake.replace["client/Ui/Goods"] = goods(fake)
	local guis = {}
	play(fake)
	for _, g in fake.gui:GetChildren() do
		table.insert(guis, fake.dump(g))
	end
	fs.writeFile(OUT .. "/" .. name .. ".json", serde.encode("json", { w = w, h = h, guis = guis }))
	table.insert(jobs, name)
end

local function stages(reached, best, then_)
	return function(fake)
		local S = fake.req("client/Ui/Stages")
		S.show({ reached = reached, best = best, drive = function() end, back = function() end })
		fake.run(1.2)
		if then_ then
			then_(fake)
		end
		fake.run(6)
	end
end
local function choose(i)
	return function(fake)
		fake.press(fake.find("Stage" .. i):FindFirstChild("Choose"))
	end
end
local NAMES = { "bus", "boat", "sub", "blimp", "all" }
for i, n in NAMES do
	screen("stage-" .. n, 1600, 900, nil, stages(26, 8, choose(i)))
end
screen("stage-locked", 1920, 1080, nil, stages(6, 8))
screen("stage-opening", 1600, 900, nil, function(fake)
	stages(26, 27)(fake)
	fake.key("Left")
	fake.run(0.12)
end)
screen("stage-phone", 844, 390, { phone = true }, stages(6, 8))
screen("stage-phone-sub", 844, 390, { phone = true }, stages(16, 18, choose(3)))
screen("stage-tablet", 1024, 768, { phone = true }, stages(16, 18))

if fs.isFile("scripts/start/look_more.luau") then
	require("./look_more")(screen)
end

process.exec("convert", { "docs/pictures/start/evening.jpg", "-resize", "1280x", OUT .. "/pics/evening.png" })
-- the stage pictures that are seen, as they come out of our own unpacker
for name in seen do
	local base, grey = string.gsub(name, "_grey$", "")
	local file = "src/shared/Pictures/" .. base .. ".txt"
	if fs.isFile(file) and not fs.isFile(OUT .. "/pics/" .. name .. ".png") then
		local rgba, w, h = Photo.open(unpack_(fs.readFile(file)), nil, grey == 1)
		local raw = OUT .. "/pics/" .. name .. ".rgba"
		fs.writeFile(raw, rgba)
		process.exec(
			"convert",
			{ "-size", w .. "x" .. h, "-depth", "8", "RGBA:" .. raw, OUT .. "/pics/" .. name .. ".png" }
		)
		fs.removeFile(raw)
	end
end
print(table.concat(jobs, " "))
