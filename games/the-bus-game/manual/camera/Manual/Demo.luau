--!nonstrict
--[[ The photo studio of the manual. Every cut-out is taken twice, before a white and a black wall, while everything stands
still: from the two pictures cut.py works out what is figure and what is wall. python manual/camera/shoot.py <sets> ]]
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local BusPlan = require(ReplicatedStorage.Shared.BusPlan)
local Client = script.Parent.Parent
local v3, cf, ang = Vector3.new, CFrame.new, CFrame.Angles

local Demo = {}
local SHOW = {}
local kit, props
local still = false
local things = {} -- everything with a step
local eye, goal, fov, roll, nod = v3(0, 5, -20), v3(0, 5, 0), 30, false, 0
local wall, paper
local KIDS = { "hare", "fox", "hedgehog", "duckling" }
local HOMES = { hare = "fam_01", fox = "fam_06", hedgehog = "fam_02", duckling = "fam_09" }
local CREW = { "bear", "goose", "toad", "badger", "goat" }
local STRIPE = { bear = 1, goose = 2, toad = 5, badger = 3, goat = 4 }

local function part(size, at, color, material)
	local p = Instance.new("Part")
	p.Anchored, p.CanCollide = true, false
	p.Size, p.CFrame, p.Color = size, at, color
	p.Material = material or Enum.Material.SmoothPlastic
	p.Parent = props
	return p
end
local function daylight()
	for _, x in Lighting:GetChildren() do
		if not x:IsA("Sky") then
			x:Destroy()
		end
	end
	Lighting.ClockTime, Lighting.GeographicLatitude = 9.2, 20
	Lighting.Brightness, Lighting.ExposureCompensation = 2.4, 0.2
	Lighting.Ambient, Lighting.OutdoorAmbient = Color3.fromHex("948890"), Color3.fromHex("B2A49C")
	Lighting.ColorShift_Top = Color3.fromHex("FFE9CC")
	Lighting.FogEnd = 1e6
end
local function freeze(on)
	still = on
	for _, d in workspace:GetDescendants() do
		if d:IsA("ParticleEmitter") then
			d.TimeScale = if on then 0 else 1
		end
	end
end
-- name, from, to, how wide the lens, tall = the camera lies on its side (a standing figure fills the long side of the picture)
local function cut(name, from, to, lens, tall, wait_, rows)
	task.wait(wait_ or 0.3)
	freeze(true)
	eye, goal, fov, roll = from, to, (lens or 30) * (if tall then 0.7 else 1), tall == true
	local away = (to - from).Unit
	local far = 140
	wall.CFrame = CFrame.lookAt(to + away * far, from)
	-- big things in three strips, one above the other: the camera only nods, so cut.py can join them exactly
	local strips = if rows then { -1, 0, 1 } else { 0 }
	local whole = fov
	for _, row in strips do
		if rows then
			fov, nod = whole * 0.42, row * whole * 0.33
			print(string.format("STRIP %s %d %.6f %.6f %.6f", name, row, nod, fov, whole))
		end
		for _, c in { "w", "k" } do
			paper.BackgroundColor3 = if c == "w" then Color3.new(1, 1, 1) else Color3.new(0, 0, 0)
			for _ = 1, 5 do
				task.wait()
			end
			kit.shot(name .. (if rows then "@" .. (row + 1) else "") .. (if tall then "__t" else "__f") .. c)
		end
	end
	nod = 0
	freeze(false)
end
local function scene(name, from, to, lens, wait_, tall)
	eye, goal, fov, roll = from, to, lens or 60, tall or false
	wall.CFrame = cf(0, -5000, 0)
	task.wait(wait_ or 0.6)
	freeze(true)
	kit.shot(name .. (if tall then "__st" else "__s"))
	freeze(false)
end
Demo.cut, Demo.scene = cut, scene

local Folk, Crew
local O = v3(0, 500, 0)
local function kid(kind, look, at, o)
	local f = Folk.new(kit.parent, kind, look, o or { home = HOMES[kind] })
	f:place(at)
	f.nextGaze, f.gaze, f.nextBit, f.nextBlink = 1e9, { cam = true }, 1e9, 1e9
	table.insert(things, f)
	return f
end
local people = {}
local function crew(animal, at, stripe)
	local m = Instance.new("Model")
	local root = Instance.new("Part")
	root.Name, root.Size, root.Transparency, root.Anchored = "HumanoidRootPart", v3(2, 2, 1), 1, true
	root.CanCollide = false
	root.CFrame = at * cf(0, 3, 0)
	root.Parent = m
	m.PrimaryPart = root
	m.Parent = workspace
	local c = Crew.new(kit, { UserId = 0, Character = m }, animal, stripe or STRIPE[animal])
	table.insert(things, c)
	table.insert(people, c)
	while not c.fig do
		task.wait()
	end
	return c
end
local function wipe()
	for _, f in things do
		if f.destroy then
			pcall(f.destroy, f)
		end
		if f.player and f.player.Character then
			f.player.Character:Destroy()
		end
	end
	table.clear(things)
	table.clear(people)
	props:ClearAllChildren()
end
local function at(x, y, z)
	return O + v3(x or 0, y or 0, z or 0)
end
local function face(turn, x, z)
	return cf(at(x, 0, z)) * ang(0, turn or 0, 0)
end

-- the crew, each alone and at something it does in the game
function SHOW.crew()
	local item = { bear = "cocoa", goose = "blanket", toad = "extinguisher", badger = "mop", goat = "cocoa" }
	for _, n in CREW do
		local c = crew(n, face(0.32))
		task.wait(1)
		cut("crew_" .. n, at(0, 3.6, -15), at(0, 2.95, 0), 26, true, 0.6)
		c:carry(item[n])
		task.wait(1.2)
		cut("crew_" .. n .. "_job", at(0, 3.6, -15), at(0, 2.95, 0), 26, true)
		wipe()
	end
	local c = crew("goat", face(-0.4))
	task.wait(0.6)
	c:point(at(-5, 13, -6)) -- up and out, it says hello on the first page
	cut("crew_goat_point", at(0, 3.6, -15), at(0, 2.95, 0), 26, true, 0.5)
	wipe()
	c = crew("goose", face(-0.3))
	c:arms(true)
	cut("crew_goose_arms", at(0, 3.6, -15), at(0, 2.95, 0), 26, true, 1.4)
	wipe()
end
-- a friend pulls the hood open
function SHOW.ball()
	for _, n in { "bear", "badger" } do
		local c = crew(n, face(0.2))
		c:courage(0, 80)
		c:curl(true)
		cut("ball_" .. n, at(0, 3.2, -13), at(0, 1.5, 0), 16, false, 2)
		wipe()
	end
	local b = crew("bear", face(0.75, 1.6))
	b:courage(0, 80)
	b:curl(true)
	local g = crew("goose", face(-1.35, -1.25))
	task.wait(1.5)
	g:work("up:1")
	for i = 1, 3 do
		cut("pullup_" .. i, at(-1, 4, -15), at(-0.3, 2.6, 0), 25, false, 0.45)
	end
	wipe()
end
-- a sleeping kid in both arms
function SHOW.carry()
	for i, w in { { "bear", "hare", 1 }, { "badger", "duckling", 1 } } do
		local a = crew(w[1], face(0.3))
		local k = kit.folk.new(kit.parent, w[2], w[3], { home = HOMES[w[2]] })
		k:sit(cf(0, 470, 0), true)
		k:asleep(true)
		for _ = 1, 20 do
			k:step(0.1)
			task.wait()
		end
		local doll = k.model:Clone()
		doll.PrimaryPart = nil
		a:carry("kid", doll)
		k:destroy()
		cut("carry_" .. i, at(0, 3.6, -15), at(-0.4, 2.95, 0), 31, true, 1.6)
		cut("carry_front_" .. i, at(2.5, 4.2, -15), at(-0.4, 2.95, 0), 31, true, 0.2)
		cut("carry_left_" .. i, at(-7, 4.2, -13.4), at(-0.4, 2.95, 0), 31, true, 0.2)
		wipe()
	end
end
function SHOW.kids()
	for _, kind in KIDS do
		local f = kid(kind, 1, face(0.25))
		cut("kid_" .. kind, at(0, 1.9, -8), at(0, 1.45, 0), 24, true, 1)
		f:wave(6)
		cut("kid_" .. kind .. "_wave", at(0, 1.9, -8), at(0, 1.55, 0), 25, true, 0.9)
		f:clear()
		f:mood(1)
		f:cheer()
		cut("kid_" .. kind .. "_cheer", at(0, 1.9, -8), at(0, 1.6, 0), 26, true, 0.6)
		wipe()
	end
end
function SHOW.wants()
	for _, w in
		{
			{ "hare", "cold" },
			{ "hedgehog", "thirsty" },
			{ "duckling", "scared" },
			{ "fox", "asleep" },
			{ "fox", "cold" },
			{ "duckling", "thirsty" },
			{ "hare", "scared" },
			{ "hedgehog", "asleep" },
			{ "hedgehog", "cold" },
			{ "fox", "scared" },
		}
	do
		local f = kid(w[1], 1, face(0.2))
		f:want(w[2])
		cut("want_" .. w[2] .. "_" .. w[1], at(0, 1.9, -8), at(0, 1.4, 0), 25, true, 2.1)
		wipe()
	end
	for _, w in { { "hare", "blanket" }, { "hedgehog", "cocoa" }, { "duckling", "cocoa" }, { "fox", "blanket" } } do
		local f = kid(w[1], 1, face(0.2))
		f:receive(w[2], true)
		cut("got_" .. w[2] .. "_" .. w[1], at(0, 1.9, -8), at(0, 1.4, 0), 25, true, 3)
		wipe()
	end
	local a, b = kid("hedgehog", 1, face(0, 1.08)), kid("duckling", 1, face(0, -1.08))
	a:fight(b)
	cut("want_fight_1", at(0, 2.1, -9), at(0, 1.5, 0), 21, false, 1.2)
	cut("want_fight_2", at(0, 2.1, -9), at(0, 1.5, 0), 21, false, 0.35)
	wipe()
end
-- a kid with its card, the kid in the costume, one that is frozen, one with its bag packed
function SHOW.odd()
	local g = kid("hare", 1, face(0.2), { home = "fam_01", costume = "ghost" })
	cut("ghost", at(0, 1.9, -8), at(0, 1.45, 0), 25, true, 1.2)
	g:bag("lamp")
	cut("ghost_lamp", at(0, 1.9, -8), at(0, 1.45, 0), 25, true, 2.6)
	wipe()
	local i = kid("duckling", 1, face(0.2))
	i:frozen(1)
	cut("frozen", at(0, 1.9, -8), at(0, 1.45, 0), 25, true, 1.4)
	wipe()
	local p = kid("fox", 1, face(-0.3))
	p:packed(true)
	cut("packed", at(0, 1.9, -8), at(0, 1.45, 0), 25, true, 1.4)
	wipe()
end
function SHOW.hug()
	local mum = kid("hare", 2, face(0, 0, 1), { grown = true, home = "fam_01" })
	local a = kid("hare", 3, face(0, 0.2, -6), { home = "fam_01" })
	task.wait(1)
	mum:hug(a)
	task.wait(1.2)
	for n = 1, 8 do
		cut("hug_" .. n, at(0, 3.9, -17), at(0, 2.9, 0), 24, true, 0.33)
	end
	wipe()
	for _, kind in KIDS do
		for n = 1, 2 do
			kid(kind, n, face(0.2), { grown = true, home = HOMES[kind] })
			cut("grown_" .. kind .. n, at(0, 3.4, -15), at(0, 2.8, 0), 26, true, 1)
			wipe()
		end
	end
end
function SHOW.fakes()
	for _, n in { "stand", "wave", "laugh", "pant" } do
		local a = kid("alien", 1, face(0.2), { home = "fam_09" })
		task.wait(0.6)
		if n == "wave" then
			a:wave(6)
		elseif n == "laugh" then
			a:giggle()
		elseif n == "pant" then
			a:pant()
		end
		cut("fake_" .. n, at(0, 1.9, -8), at(0, 1.4, 0), 25, true, 0.8)
		wipe()
	end
	local e = kid("extinguisher", 1, face(0.2))
	cut("fake_ext", at(0, 1.9, -8), at(0, 1.2, 0), 22, true, 1)
	e:squeak()
	cut("fake_ext2", at(0, 1.9, -8), at(0, 1.2, 0), 22, true, 0.2)
	wipe()
	local a = kid("alien", 1, face(0.2), { home = "fam_02" })
	a:become("hedgehog", 1, "fam_02")
	for n = 1, 4 do
		cut("change_" .. n, at(0, 1.9, -8), at(0, 1.5, 0), 28, true, 0.09)
	end
	wipe()
end
function SHOW.caught()
	-- in somebody's hands
	local c = crew("badger", face(0.25))
	c:carry("alien")
	local x = kid("alien", 1, face(0), { home = "fam_09" })
	task.wait(0.4)
	x:carried(function()
		return c:hand() * CFrame.new(0, -1.1, 0)
	end)
	cut("caught", at(0, 3.6, -15), at(0, 2.95, 0), 26, true, 1.2)
	cut("caught_side", at(-6, 3.8, -13.8), at(0, 2.95, 0), 26, true, 0.2)
	wipe()
end
function SHOW.grown()
	daylight()
	local list =
		{ { "marge", 1, 5.4 }, { "tortoise", 1, 5 }, { "mole", 1, 5 }, { "teacher", 1, 5 }, { "heron", 1, 8.6 } }
	for _, w in list do
		local f = kid(w[1], w[2], face(0.25), {})
		local h = w[3]
		cut("big_" .. w[1], at(0, h * 0.62, -h * 3), at(0, h * 0.5, 0), 23, true, 1.4)
		if w[1] == "heron" then
			f:start("write", 4)
			cut("big_heron_write", at(0, h * 0.62, -h * 3), at(0, h * 0.5, 0), 23, true, 1.4)
		elseif w[1] == "marge" then
			f:start("ear")
			cut("big_marge_ear", at(0, h * 0.62, -h * 3), at(0, h * 0.5, 0), 23, true, 1)
			f:start("drink")
			cut("big_marge_drink", at(0, h * 0.62, -h * 3), at(0, h * 0.5, 0), 23, true, 1.4)
		end
		wipe()
	end
	for i = 1, 5 do
		local f = kid("nikita", i, face(0.2), {})
		cut("nikita_" .. i, at(0, 1.9, -8), at(0, 1.5, 0), 28, true, 1)
		f:start("salute", 4)
		cut("nikita_salute_" .. i, at(0, 1.9, -8), at(0, 1.5, 0), 28, true, 0.9)
		wipe()
	end
end
-- the whole crew in one picture, as they stand in front of the bus
local function noBus(on)
	kit.bus.model.Parent = if on then nil else kit.parent
end
local function riders(n)
	local list = {
		"hare",
		"duckling",
		"fox",
		"hedgehog",
		"duckling",
		"hare",
		"hedgehog",
		"fox",
		"hare",
		"duckling",
		"fox",
		"hedgehog",
	}
	for i = 1, n or 12 do
		local f = Folk.new(kit.parent, list[i], (i % 3) + 1, { home = HOMES[list[i]] })
		f:sit(BusPlan.SEATS[i].at, true)
		table.insert(things, f)
	end
end
function SHOW.bus()
	local bus = kit.bus
	riders(12)
	local d = crew("bear", BusPlan.DRIVER * cf(0, -2.9, 0))
	d:sit(BusPlan.DRIVER)
	bus:setHeadlights(0)
	task.wait(1.5)
	cut("bus_a", v3(34, 9, -66), v3(0.5, 4.6, -1), 30, false, 0.3, true)
	cut("bus_b", v3(-36, 8, -64), v3(-0.5, 4.6, -1), 30, false, 0.3, true)
	cut("bus_low", v3(26, 2.4, -54), v3(0.6, 5.2, -4), 34, false, 0.3, true)
	cut("bus_left", v3(-90, 6, 0), v3(0, 5, 0), 30, false, 0.3, true)
	cut("bus_right", v3(90, 6, 0), v3(0, 5, 0), 30, false, 0.3, true)
	cut("bus_front", v3(0, 5, -80), v3(0, 5, -20), 24, false, 0.3, true)
	cut("bus_back", v3(-30, 9, 66), v3(0, 4.6, 1), 30, false, 0.3, true)
	bus:setDoor(true)
	cut("bus_door", v3(44, 7, -56), v3(0.5, 4.6, -1), 30, false, 1.5, true)
	bus:setDoor(false)
	bus:mode("boat", 1)
	task.wait(1.5)
	cut("boat_a", v3(34, 9, -66), v3(0.5, 5.6, -1), 32, false, 0.3, true)
	cut("boat_b", v3(-36, 8, -64), v3(-0.5, 5.6, -1), 32, false, 0.3, true)
	cut("boat_left", v3(-90, 6, 0), v3(0, 6, 0), 30, false, 0.3, true)
	bus:mode("dry", 1)
	task.wait(1)
	for _, id in { "spare", "horns", "lamps", "winch", "door", "cocoa2" } do
		bus:part(id, 1)
	end
	cut("bus_parts", v3(34, 9, -66), v3(0.5, 4.6, -1), 30, false, 1.2, true)
	wipe()
end
-- the mirror over the windscreen, with one that is not a kid
function SHOW.lit()
	local bus = kit.bus
	riders(12)
	local d = crew("bear", BusPlan.DRIVER * cf(0, -2.9, 0))
	d:sit(BusPlan.DRIVER)
	bus:setHeadlights(1)
	task.wait(1.5)
	cut("lit_a", v3(34, 9, -66), v3(0.5, 4.6, -1), 30, false, 0.3, true)
	cut("lit_b", v3(-36, 8, -64), v3(1.5, 4.6, -1), 32, false, 0.3, true)
	cut("lit_front", v3(0, 5, -80), v3(0, 5, -20), 24, false, 0.3, true)
	bus:mode("boat", 1)
	task.wait(1.5)
	cut("lit_boat", v3(34, 9, -66), v3(0.5, 5.6, -1), 32, false, 0.3, true)
	wipe()
end
function SHOW.sides()
	local bus = kit.bus
	riders(12)
	local d = crew("bear", BusPlan.DRIVER * cf(0, -2.9, 0))
	d:sit(BusPlan.DRIVER)
	bus:setHeadlights(0)
	task.wait(1.5)
	cut("bus_left", v3(-90, 6, 0), v3(0, 5, 0), 30, false, 0.3, true)
	cut("bus_right", v3(90, 6, 0), v3(0, 5, 0), 30, false, 0.3, true)
	bus:mode("boat", 1)
	task.wait(1.5)
	cut("boat_left", v3(-90, 6, 0), v3(0, 6, 0), 30, false, 0.3, true)
	cut("boat_right", v3(90, 6, 0), v3(0, 6, 0), 30, false, 0.3, true)
	wipe()
end
function SHOW.mirror()
	local bus = kit.bus
	riders(12)
	local models = {}
	for i, f in things do
		models[i] = f.model
	end
	task.wait(1)
	local c = BusPlan.MIRROR.Position
	bus.mirror:show(models)
	for i, seat in { 4, 7, 9 } do
		bus.mirror:show(models)
		task.wait(1)
		bus.mirror:eye(BusPlan.SEATS[seat].at.Position, 3)
		cut("mirror_" .. i, c + v3(0.6, -0.3, 6.4), c, 25, false, 0.8)
	end
	scene("mirror_wheel", v3(-4.6, 6, -14.2), v3(-3.6, 6.6, -30), 66, 0.4)
	wipe()
end
-- what stands in the bus, without the bus around it
function SHOW.inside()
	local bus = kit.bus
	local inside = bus.inside
	local function only(name, centre, reach, from, lens, tall)
		local hidden = {}
		for _, p in kit.parent:GetDescendants() do
			if p:IsA("BasePart") and p.LocalTransparencyModifier < 1 then
				if (p.Position - centre).Magnitude > reach or p.Size.Magnitude > reach * 4 then
					hidden[p] = p.LocalTransparencyModifier
					p.LocalTransparencyModifier = 1
				end
			end
		end
		cut(name, from, centre, lens, tall, 0)
		for p, k in hidden do
			p.LocalTransparencyModifier = k
		end
	end
	inside:lid(1, 3)
	inside:mug(1, 1)
	task.wait(2.5)
	only("in_box", v3(6.45, 1.6, 20.6), 3, v3(-1.5, 5.6, 15.4), 46)
	only("in_cocoa", v3(-6.4, 4, 21.4), 3.6, v3(0.4, 5.6, 14.4), 40)
	inside:rack({ 0.3, 0.6, 1 }, { 4 }, {}, false)
	task.wait(1)
	only("in_rack", v3(-6.4, 6.6, -10), 5, v3(3, 6.6, -10), 40)
end
function SHOW.parts()
	local Stock = require(Client.Places.Workshop.Stock)
	noBus(true)
	for id in Stock.PARTS do
		local m = Stock.build(id)
		if m then
			m.Parent = props
			for i, turn in { 0.45, math.pi + 0.45 } do
				m:PivotTo(cf(O) * ang(0, turn, 0))
				local box, size = m:GetBoundingBox()
				local big = size.Magnitude
				cut(
					"part" .. i .. "_" .. id,
					box.Position + v3(0, big * 0.35, -big * 2.1),
					box.Position,
					26,
					false,
					0.2
				)
			end

			props:ClearAllChildren()
		end
	end
	for _, w in { "cocoa", "blanket", "extinguisher", "mop", "mug" } do
		local ok, m = pcall(Folk.thing, w)
		if ok and m then
			m.Parent = props
			m:PivotTo(cf(O) * ang(0, 0.4, 0))
			local box, size = m:GetBoundingBox()
			local big = size.Magnitude
			cut("thing_" .. w, box.Position + v3(0, big * 0.35, -big * 2.1), box.Position, 26, false, 0.2)
			props:ClearAllChildren()
		end
	end
	noBus(false)
end
-- the felt patches as they hang over the kids
function SHOW.patches()
	local Goods = require(Client.Ui.Goods)
	require(Client.Ui.Stock).fill()
	noBus(true)
	local gui = Instance.new("ScreenGui")
	gui.IgnoreGuiInset = true
	gui.Parent = game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui", 10)
	for _, w in { "cold", "thirsty", "scared", "asleep", "fight" } do
		pcall(Goods.wait, "wish_" .. w)
		local ok, img = pcall(Goods.image, gui, "wish_" .. w, 0, 0)
		if ok and img then
			img.AnchorPoint = Vector2.new(0.5, 0.5)
			img.Position = UDim2.fromScale(0.5, 0.5)
			img.Size = UDim2.fromOffset(600, 600)
			cut("wish_" .. w, at(0, 0, -10), at(), 30, false, 1.2)
			img:Destroy()
		end
	end
	gui:Destroy()
	noBus(false)
end

for _, name in { "Scenes", "Arms" } do
	local more = script.Parent:FindFirstChild(name)
	if not more then
		continue
	end
	(require(more))(SHOW, {
		cut = cut,
		scene = scene,
		kid = kid,
		crew = crew,
		wipe = wipe,
		riders = riders,
		things = things,
		daylight = daylight,
		client = Client,
		kit = function()
			return kit
		end,
		homes = HOMES,
		plan = BusPlan,
	})
end

function Demo.play(k)
	kit = k
	Folk = require(Client.Folk)
	Crew = require(Client.Crew)
	kit.folk = Folk
	kit.things = function(what)
		return Folk.thing(what)
	end
	for _, p in kit.parent:GetChildren() do
		if p:IsA("BasePart") then
			p:Destroy()
		end
	end
	props = Instance.new("Folder")
	props.Parent = kit.parent
	wall = Instance.new("Part")
	wall.Anchored, wall.CanCollide, wall.CastShadow = true, false, false
	wall.Size, wall.Material, wall.Color = v3(600, 600, 1), Enum.Material.SmoothPlastic, Color3.new()
	-- neon would shine into the figure, a picture on the wall does not
	local face_ = Instance.new("SurfaceGui")
	face_.Face, face_.LightInfluence, face_.Brightness = Enum.NormalId.Front, 0, 1
	face_.MaxDistance, face_.CanvasSize = 0, Vector2.new(100, 100)
	paper = Instance.new("Frame")
	paper.Size, paper.BorderSizePixel = UDim2.fromScale(1, 1), 0
	paper.Parent = face_
	face_.Parent = wall
	wall.Parent = workspace
	pcall(function()
		game:GetService("StarterGui"):SetCoreGuiEnabled(Enum.CoreGuiType.All, false)
	end)
	RunService:UnbindFromRenderStep("DemoBus")
	RunService:BindToRenderStep("ManualStep", Enum.RenderPriority.Camera.Value + 3, function(dt)
		if still then
			return
		end
		for _, f in things do
			f:step(math.min(dt, 1 / 20))
		end
		kit.bus:step(math.min(dt, 1 / 20))
	end)
	RunService:BindToRenderStep("ManualCamera", 2000, function()
		local cam = workspace.CurrentCamera
		cam.CameraType = Enum.CameraType.Scriptable
		cam.FieldOfView = fov
		cam.CFrame = CFrame.lookAt(eye, goal) * ang(math.rad(nod), 0, 0) * ang(0, 0, if roll then math.pi / 2 else 0)
	end)
	daylight()
	Crew.load()
	for _, name in string.split(workspace:GetAttribute("ManualShow") or "crew", ",") do
		local began = os.clock()
		local ok, why = pcall(SHOW[name])
		if not ok then
			warn("[Manual] " .. name .. ": " .. tostring(why))
		end
		print("DEMO part", name, string.format("%.1f s", os.clock() - began))
		still = false
		pcall(wipe)
	end
end

return Demo
