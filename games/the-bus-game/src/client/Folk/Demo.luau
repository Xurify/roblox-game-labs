--!strict
--[[ Demo: every figure alone, for `bash scripts/demo.sh Folk`. workspace attribute FolkShow chooses parts of it, with a comma
between them: audit (Audit.luau) kinds looks bus needs change copy box help grown staff alien tricks mirror speed. Without it: what fits into 90 s. ]]
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local BusPlan = require(ReplicatedStorage.Shared.BusPlan)
local Mesh = require(script.Parent.Kit.Mesh)
local Fins = require(script.Parent.Fins)
local Shape = require(script.Parent.Shape)
local Puff = require(script.Parent.Puff)
local DemoBear = require(script.Parent.DemoBear)
local Audit = require(script.Parent.Audit)
local Belts = require(script.Parent.Parent.Bus.Belts)
local Folk = require(script.Parent) :: any

local Demo = {}
local v3, cf, ang = Vector3.new, CFrame.new, CFrame.Angles
local figures: { any } = {}
local kit: any = nil
local props: Folder = Instance.new("Folder")
local held = false -- while a film is taken
local also: { (number) -> () } = {} -- what else moves

local function part(size: Vector3, at: CFrame, color: string, material: Enum.Material?): Part
	local p = Instance.new("Part")
	p.Anchored, p.CanCollide = true, false
	p.Size, p.CFrame, p.Color = size, at, Color3.fromHex(color)
	p.Material = material or Enum.Material.SmoothPlastic
	p.Parent = props
	return p
end
-- cam = true: looks into the camera and does nothing of its own
local function put(kind: string, look: number, at: CFrame, o: any?, still: boolean?): any
	local f = Folk.new(kit.parent, kind, look, o)
	f:place(at)
	if still then
		f.nextGaze, f.gaze, f.nextBit = 1e9, { cam = true }, 1e9
	end
	table.insert(figures, f)
	return f
end
local function wipe()
	for _, f in figures do
		f:destroy()
	end
	table.clear(figures)
	table.clear(also)
	props:ClearAllChildren()
end
local function shot(name: string, wait: number?)
	task.wait(wait or 0.5)
	kit.shot(name)
end
-- quick pictures of a movement: name-01, name-02 ... The clock stands still while a picture is taken, so that the time between
-- two of them is exactly `gap`, however slow the lab is
local function film(name: string, n: number, gap: number)
	held, Puff.held = true, true
	for i = 1, n do
		kit.shot(string.format("%s-%02d", name, i))
		local left = gap
		while left > 1e-4 do
			local dt = math.min(left, 1 / 60)
			left -= dt
			for _, f in figures do
				f:step(dt)
			end
			for _, fn in also do
				fn(dt)
			end
			Puff.step(dt)
		end
		task.wait()
	end
	held, Puff.held = false, false
end

local HOMES = { "lantern", "fam_01", "fam_02", "fam_09", "fam_06", "fam_07" }
local KIDS = { "hare", "fox", "hedgehog", "duckling" }
local SHOW: { [string]: () -> () } = {}

-- a small room at y 40: warm boards, a wall, a low sun behind the camera and a lamp
local function studio(wall: string?)
	Lighting.ClockTime, Lighting.GeographicLatitude = 9.2, 20
	Lighting.Ambient, Lighting.OutdoorAmbient = Color3.fromHex("948890"), Color3.fromHex("B2A49C")
	part(v3(160, 1, 120), cf(0, 39.5, 0), "9C7A5C", Enum.Material.WoodPlanks)
	part(v3(160, 60, 1), cf(0, 60, 11), wall or "7FA6A0")
	part(v3(160, 1.1, 0.4), cf(0, 40.55, 10.4), "E9DCC0")
end
local function bench(z: number, long: number)
	-- a padded bench like the ones in the bus
	local b = Mesh.new()
	local n = math.floor(long / 2.8 + 0.5)
	local w = long / n
	b:box(v3(long + 0.3, 0.9, 1.7), 0.12, cf(0, 0.45, z + 0.4), Shape.hex("7A4A30"))
	for i = 1, n do
		local x = (i - (n + 1) / 2) * w
		b:box(v3(w - 0.05, 0.85, 2.0), 0.3, cf(x, BusPlan.SEAT_Y - 0.42, z + 0.3), Shape.hex("C25B4B"))
		b:box(v3(w - 0.05, 2.3, 0.62), 0.28, cf(x, BusPlan.SEAT_Y + 1.05, z + 1.5), Shape.hex("C25B4B"))
		Shape.button(b, cf(x, BusPlan.SEAT_Y + 1.2, z + 1.18), 0.1, Shape.hex("EBBE62"))
	end
	b:shade({ low = 0.8, high = 1.05, grain = 0.02, under = 0.2 })
	local p = Shape.wear(b, "Bench", "cord", 1.2)
	if p then
		p.CFrame = cf(0, 40, 0) * cf((p:GetAttribute("Offset") :: Vector3?) or Vector3.zero)
		p.Parent = props
	end
end
local function seat(x: number, z: number): CFrame
	return cf(x, 40 + BusPlan.SEAT_Y, z)
end
-- four on a bench, one of each kind
local function four(look: number, still: boolean?): { any }
	bench(0, 11.4)
	local list = {}
	for i, kind in KIDS do
		local f = put(kind, look, cf(), { home = HOMES[i] }, still)
		f:sit(seat(7 - i * 2.8, 0), true)
		list[i] = f
	end
	return list
end

function SHOW.kinds()
	studio()
	for i, kind in KIDS do
		put(kind, 1, cf(5.25 - i * 2.1, 40, 0), { home = HOMES[i] }, true)
	end
	kit.look(v3(0, 42, -4.7), v3(0, 41.4, 0))
	shot("kinds-front", 2)
	for i = 1, 4 do
		local x = 5.25 - i * 2.1
		kit.look(v3(x - 0.7, 41.8, -2.4), v3(x, 41.45, 0))
		shot("face-" .. i, 0.4)
	end
	kit.look(v3(3.4, 42.6, 4.2), v3(0.1, 41.2, 0))
	shot("kinds-back", 0.4)
end

-- the fish kids: beside a kid of today, close up, from behind, and with less and less water
function SHOW.fish()
	studio("E9D9BF")
	local list = { "goldfish", "pufferfish", "seahorse" }
	put("fox", 1, cf(4.2, 40, 0.2), { home = HOMES[2] }, true)
	for i, kind in list do
		put(kind, 1, cf(4.2 - i * 2.1, 40, 0), { home = HOMES[i] }, true)
	end
	kit.look(v3(1, 42, -4.5), v3(1, 41.5, 0))
	shot("fish-front", 2.5)
	for i, kind in list do
		local x = 4.2 - i * 2.1
		kit.look(v3(x - 0.5, 42.1, -2.5), v3(x, 41.75, 0))
		shot("fish-" .. kind, 0.5)
	end
	kit.look(v3(0.6, 42.6, 4.2), v3(0, 41.4, 0))
	shot("fish-back", 0.5)
	wipe()
	studio("E9D9BF")
	for i = 1, 3 do
		local f = put("goldfish", 1, cf(4.2 - i * 2.1, 40, 0), { home = HOMES[1] }, true)
		Fins.fill(f, 4 - i)
	end
	kit.look(v3(0, 41.9, -3.6), v3(0, 41.6, 0))
	shot("fish-water", 1)
	wipe()
	-- what a wish looks like, the jug poured over an honest one and over a fake, and a mug at the glass
	studio("E9D9BF")
	bench(0, 11.4)
	local row = {}
	for i, kind in { "goldfish", "pufferfish", "seahorse", "goldfish" } do
		local f = put(kind, i, cf(4.2 - (i - 1) * 2.8, 40, 0), { home = HOMES[(i - 1) % 3 + 1] })
		f:sit(seat(4.2 - (i - 1) * 2.8, 0), true)
		row[i] = f
	end
	row[1]:fill(1)
	row[1]:want("dry")
	row[2]:want("scared")
	row[3]:receive("water", false)
	row[4]:receive("cocoa", true)
	kit.look(v3(0, 44.6, -7), v3(0, 43, 0))
	film("fish-wish", 6, 0.5)
	row[1]:fill(3)
	row[1]:receive("water", true)
	film("fish-thanks", 6, 0.2)
	wipe()
	-- the families behind the flooded doors
	studio("E9D9BF")
	for i, kind in list do
		for n = 1, 2 do
			local x = 8.4 - i * 4.8 + n * 2.1
			put(kind, n, cf(x, 40, 0), { grown = true, home = "fam_1" .. (i - 1) }, true)
		end
	end
	kit.look(v3(1, 44.4, -11), v3(1, 42.8, 0))
	shot("fish-parents", 2)
	kit.look(v3(1, 44.4, 11), v3(1, 42.8, 0))
	shot("fish-parents-back", 0.5)
end

-- the Kyutis: beside a goldfish, from behind, what each of them does, and their parents
function SHOW.sharks()
	studio("E9D9BF")
	local o = { home = "fam_16" }
	put("goldfish", 1, cf(3.6, 40, 0), { home = "fam_10" }, true)
	for i, look in { 374, 381, 388 } do
		put("shark", look, cf(3.6 - i * 2.2, 40, 0), o, true)
	end
	kit.look(v3(0.3, 42, -5.4), v3(0.3, 41.6, 0))
	shot("sharks-front", 2.5)
	kit.look(v3(1.6, 42.8, 5), v3(0.2, 41.5, 0))
	shot("sharks-back", 0.5)
	wipe()
	studio("E9D9BF")
	bench(0, 11.4)
	local row: { any } = {}
	for i, look in { 374, 381, 388 } do
		row[i] = put("shark", look, cf(4.2 - (i - 1) * 2.8, 40, 0), o)
		row[i]:sit(seat(4.2 - (i - 1) * 2.8, 0), true)
	end
	row[2]:want("scared")
	row[3]:start("hiccup")
	kit.look(v3(1.4, 44.4, -7), v3(1.4, 43, 0))
	film("sharks-paw", 8, 0.5)
	row[2]:want(nil)
	row[1]:start("hum")
	row[2]:start("hide")
	row[3]:start("doze")
	film("sharks-own", 8, 0.45)
	wipe()
	-- Lana puts on her bowl of air, Nika helps
	studio("E9D9BF")
	bench(0, 11.4)
	local nika = put("shark", 374, cf(-1.3, 40, 0), o)
	local lana = put("hare", 395, cf(1.3, 40, 0), { home = "fam_16", bowl = true })
	nika:sit(seat(-1.3, 0), true)
	lana:sit(seat(1.3, 0), true)
	kit.look(v3(0, 44.4, -7), v3(0, 43, 0))
	shot("sisters", 1.5)
	lana:bowl(true, nika)
	film("sisters-bowl", 8, 0.45)
	wipe()
	studio("E9D9BF")
	for n = 1, 2 do
		put("shark", n, cf(3 - n * 2.1, 40, 0), { grown = true, home = "fam_16" }, true)
	end
	kit.look(v3(0, 44, -9), v3(0, 42.8, 0))
	shot("sharks-parents", 2)
end

-- all looks of one kind side by side
function SHOW.looks()
	studio()
	for j, kind in KIDS do
		for i = 1, Folk.KINDS[kind].looks do
			put(kind, i, cf(-6 + i * 1.9 - 0.65, 40, (j - 1) * 2.6), { home = HOMES[(i + j) % 6 + 1] }, true)
		end
	end
	kit.look(v3(0, 47, -7.5), v3(0, 40.6, 3.2))
	shot("looks", 1.2)
end

-- on the benches of the bus, as the crew sees them
-- light as strong as in the drawn bus, on an evening road
local function lamps()
	Lighting.ClockTime, Lighting.GeographicLatitude = 9.6, -28
	Lighting.Brightness, Lighting.ExposureCompensation = 1.35, 0.16
	Lighting.Ambient, Lighting.OutdoorAmbient = Color3.fromRGB(62, 58, 86), Color3.fromRGB(84, 88, 142)
	Lighting.ColorShift_Top = Color3.new()
	for _, d in kit.parent:GetDescendants() do
		if d:IsA("PointLight") then
			d.Range = 0 -- the bus still turns it up and down
		end
	end
	for row = 0, 4 do
		local p = part(Vector3.one * 0.2, cf(0, 8.4, -10 + row * 7), "FFFFFF")
		p.Transparency = 1
		local l = Instance.new("PointLight")
		l.Color, l.Range, l.Brightness = Color3.fromRGB(255, 186, 112), 15, 0.6
		l.Shadows = row % 2 == 0
		l.Parent = p
	end
end

function SHOW.bus()
	lamps()
	local n = 0
	for i = 1, 3 do
		for j, kind in KIDS do
			n += 1
			local f = Folk.new(kit.parent, kind, i + j, { home = HOMES[(i * j) % 6 + 1] })
			f:sit(BusPlan.SEATS[n].at, true)
			table.insert(figures, f)
		end
	end
	kit.look(v3(0, 4.9, -12), v3(0, 3, 6))
	shot("bus-aisle", 3)
	kit.look(v3(2, 4.6, -4), v3(-7, 2.9, -7.6))
	shot("bus-left", 1)
	kit.look(v3(-2.5, 4.6, 1), v3(7, 2.9, -2.5))
	shot("bus-right", 2)
end

function SHOW.needs()
	studio()
	kit.look(v3(0, 43.6, -5.6), v3(0, 42.5, 0))
	local list = four(1)
	for _, want in { "cold", "thirsty", "scared", "asleep" } do
		for _, f in list do
			f:want(want)
		end
		shot("need-" .. want, 2.1)
		shot("need-" .. want .. "2", 1.3)
	end
	for _, f in list do
		f:want(nil)
	end
	list[1]:fight(list[2])
	list[3]:fight(list[4])
	shot("need-fight", 1.2)
	shot("need-fight2", 0.35)
	list[1]:fight(nil)
	list[3]:fight(nil)
	for _, f in list do
		f:sulk()
	end
	shot("need-sulk", 1.5)
	for _, f in list do
		f:sulk(false)
		f:mood(1)
		f:giggle()
	end
	shot("mood-giggle", 0.8)
	for _, f in list do
		f:sing(3)
	end
	shot("sing", 1.1)
	for _, f in list do
		f:cheer()
	end
	shot("cheer", 0.6)
	for i, f in list do
		f:receive(if i % 2 == 1 then "blanket" else "cocoa", true)
	end
	shot("care-1", 1.4)
	shot("care-2", 1.8)
	for i, f in list do
		f:receive(if i % 2 == 0 then "blanket" else "cocoa", false)
	end
	shot("care-odd", 2.6)
end

-- it sits there as a hare, somebody grabs it: plop, three hops, held, box
function SHOW.change()
	studio()
	kit.look(v3(0.6, 43.8, -6.6), v3(0.4, 42.2, 0))
	local list = four(1, true)
	local a = put("hare", 1, cf(), { home = "lantern" }, true)
	list[2]:destroy()
	table.remove(figures, 2)
	a:sit(seat(1.4, 0), true)
	shot("change-twins", 1)
	a:become("hedgehog", 1, "fam_02")
	film("become", 12, 0.07)
	task.wait(1)
	a:plop()
	film("plop", 16, 0.07)
	task.wait(1.2)
	a:hop(v3(-3.4, 40, -2.2), 0.6)
	film("hop", 12, 0.08)
	a:pant()
	shot("pant", 1.2)
	a:carried(function()
		return cf(0.5, 43.2, -3.4) * ang(0, 0.3, 0)
	end)
	shot("held", 0.8)
end

function SHOW.box()
	studio()
	kit.look(v3(1.2, 43.3, -4.6), v3(0, 41.7, 0))
	local at = cf(0, 40, 0) * ang(0, 0.1, 0)
	for i = -1, 1, 2 do
		part(v3(2.9, 1.7, 0.15), at * cf(0, 0.85, i * 1.075), "8A5733", Enum.Material.WoodPlanks)
		part(v3(0.15, 1.7, 2.3), at * cf(i * 1.375, 0.85, 0), "7A4B2C", Enum.Material.WoodPlanks)
	end
	part(v3(2.7, 0.1, 2.1), at * cf(0, 0.06, 0), "3A2A30")
	local peek = Folk.peek(kit.parent, at * cf(0, 1.7, 0), 1)
	table.insert(also, function(dt: number)
		peek:step(dt)
	end)
	shot("box-1", 2)
	peek:set(2)
	film("box", 6, 0.35)
	peek:set(4)
	shot("box-4", 2)
	table.clear(also)
	peek:destroy()
end

-- a big animal has lost its courage; a duckling gets it up
function SHOW.help()
	studio()
	kit.look(v3(3.5, 42.3, -7.9), v3(-0.35, 42.15, -4.1))
	local list = four(1)
	local floor = cf(0.4, 40, -3.2) * ang(0, 0.75, 0)
	local bear = DemoBear.new(props, floor)
	local duck = list[4]
	table.insert(also, function(dt: number)
		bear.pull = duck.pulling or 0
		bear:step(dt)
	end)
	task.wait(1)
	local from = duck.root.Position
	duck:help({ v3(from.X, 40, -3.2), floor.Position }, function()
		bear.free = true
	end, floor * cf(0, 1.5, 0))
	film("help", 36, 0.2)
end

function SHOW.grown()
	studio()
	local list = { { "hare", "fam_01" }, { "hedgehog", "fam_02" }, { "duckling", "fam_09" }, { "fox", "fam_06" } }
	for i, w in list do
		local x = -11.4 + i * 4.8 - 0.45
		for n = 1, 2 do
			put(w[1], n, cf(x - 3.15 + n * 2.1, 40, 0), { grown = true, home = w[2] }, true)
		end
		put(w[1], i + 1, cf(x, 40, -1.5), { home = w[2] }, true)
	end
	kit.look(v3(0, 44.4, -12), v3(0, 42.8, 0))
	shot("grown-front", 1.5)
	for i = 1, 4 do
		local x = -11.4 + i * 4.8 - 0.45
		kit.look(v3(x, 44.2, -5.6), v3(x, 43.4, 0))
		shot("family-" .. i, 0.5)
	end
	for _, f in figures do
		f:want("angry")
	end
	kit.look(v3(0, 44.4, -8.4), v3(0, 43, 0))
	shot("grown-angry", 0.8)
	kit.look(v3(-2.8, 44.2, -5.6), v3(-2.8, 43.4, 0))
	shot("grown-angry-near", 0.8)
end

-- home at last
function SHOW.hug()
	studio()
	local mum = put("hare", 2, cf(-1.7, 40, 1), { grown = true, home = "fam_01" })
	local dad = put("hedgehog", 1, cf(2.2, 40, 1), { grown = true, home = "fam_02" })
	local a = put("hare", 3, cf(-2.4, 40, -7), { home = "fam_01" })
	local b = put("hedgehog", 1, cf(3.6, 40, -7.6), { home = "fam_02" })
	kit.look(v3(-3.4, 43.1, -5.2), v3(0.2, 42.5, 0.8))
	task.wait(1)
	mum:hug(a)
	dad:hug(b)
	film("hug", 24, 0.17)
end

function SHOW.staff()
	studio()
	local names = { "tortoise", "mole", "teacher" }
	for i, kind in names do
		put(kind, 1, cf(5.8 - i * 2.9, 40, 0), {}, true)
	end
	kit.look(v3(0, 44, -7.4), v3(0, 43, 0))
	shot("staff", 1.5)
	for i in names do
		local x = 5.8 - i * 2.9
		kit.look(v3(x - 0.9, 44.8, -3.9), v3(x, 44.3, 0))
		shot("staff-" .. i, 0.5)
	end
end

-- Marge behind the glass of her office
function SHOW.marge()
	studio("6B7F86")
	local f = put("marge", 1, cf(0, 40, 0), {}, true)
	kit.look(v3(-1.5, 43.4, -5.6), v3(0, 42.95, 0))
	shot("marge", 2)
	kit.look(v3(-0.9, 45.1, -3.1), v3(0.05, 44.55, 0))
	shot("marge-face", 0.6)
	f:start("ear")
	shot("marge-ear", 1)
	f:talk(4)
	shot("marge-talk", 1.7)
	f:start("drink")
	shot("marge-drink", 1.4)
	kit.look(v3(3.4, 44.4, -5), v3(0, 43.2, 0))
	shot("marge-side", 2)
	kit.look(v3(2.4, 44.6, 5), v3(0, 43.2, 0))
	shot("marge-back", 0.5)
	-- her glass
	local pane = part(v3(6, 5, 0.08), cf(0, 43, -1.5), "BFE3E0", Enum.Material.Glass)
	pane.Transparency = 0.86
	part(v3(6.4, 0.3, 0.3), cf(0, 40.6, -1.5), "8A5733")
	kit.look(v3(-1.9, 44.1, -4.8), v3(0.1, 43.7, 0))
	f:knock(v3(0.45, 43.5, -1.45))
	film("marge-knock", 12, 0.27)
	f:cord(v3(0.7, 46.3, -0.6))
	film("marge-cord", 9, 0.27)
end

function SHOW.alien()
	studio()
	local a = put("alien", 1, cf(-1.6, 40, 0), { home = "fam_09" }, true)
	local b = put("alien", 1, cf(0.5, 40, 0), { home = "lantern" }, true)
	b:pant()
	local c = put("alien", 1, cf(2.5, 40, 0) * ang(0, 2.4, 0), { home = "fam_02" }, true)
	c:wave(9)
	local d = put("extinguisher", 1, cf(4.1, 40, 0))
	put("extinguisher", 1, cf(-3.4, 40, 0))
	kit.look(v3(0.3, 42, -5), v3(0.3, 41.2, 0))
	task.wait(1)
	d:squeak()
	shot("alien", 0.15)
	kit.look(v3(-1.9, 41.7, -2.4), v3(-1.6, 41.35, 0))
	shot("alien-face", 0.5)
	kit.look(v3(0.2, 41.7, -2.4), v3(0.5, 41.2, 0))
	shot("alien-pant", 0.5)
	a:giggle()
	kit.look(v3(-1.9, 41.7, -2.4), v3(-1.6, 41.35, 0))
	shot("alien-laugh", 0.8)
end

-- the two that belong to the wrong side of town, in their light
function SHOW.tricks()
	Lighting.ClockTime = 18.6
	Lighting.Ambient, Lighting.OutdoorAmbient = Color3.fromHex("3A4058"), Color3.fromHex("4A5470")
	part(v3(90, 1, 90), cf(0, 39.5, 0), "4A5264", Enum.Material.Cobblestone)
	part(v3(90, 40, 1), cf(0, 55, 26), "39425A")
	local lamp = part(v3(0.5, 0.5, 0.5), cf(-5, 50, -4), "FFD9A0", Enum.Material.Neon)
	local light = Instance.new("PointLight")
	light.Color, light.Range, light.Brightness, light.Shadows = Color3.fromHex("FFCF90"), 24, 2.2, true
	light.Parent = lamp
	put("hitchhiker", 1, cf(0, 40, 4))
	put("duckling", 1, cf(2.6, 40, 2.6), { home = "fam_09" })
	kit.look(v3(-1.5, 43, -11), v3(0.4, 45, 4))
	shot("hitch", 2)
	kit.look(v3(-1.4, 47.6, -1.6), v3(0, 48.2, 4))
	shot("hitch-face", 1)
	wipe()
	part(v3(90, 1, 90), cf(0, 39.5, 0), "4A5264", Enum.Material.Cobblestone)
	-- a window of the bus, from inside
	part(v3(12, 5, 0.4), cf(0, 42.4, 0), "8A5A4A")
	part(v3(12, 4, 0.4), cf(0, 52, 0), "8A5A4A")
	part(v3(3.5, 5, 0.4), cf(-4.25, 47.3, 0), "8A5A4A")
	part(v3(3.5, 5, 0.4), cf(4.25, 47.3, 0), "8A5A4A")
	local inside = part(v3(0.5, 0.5, 0.5), cf(1, 48.6, -1.6), "FFD9A0", Enum.Material.Neon)
	local warm = Instance.new("PointLight")
	warm.Color, warm.Range, warm.Brightness = Color3.fromHex("FFD39A"), 22, 1.5
	warm.Parent = inside
	local tapper = put("tapper", 1, cf(0, 40, 2.6))
	kit.look(v3(0.6, 46.6, -7), v3(0, 46.9, 0))
	film("tapper", 6, 0.7)
	tapper:want(nil)
end

-- two of the same, and everybody 40 pixels high as in the mirror
function SHOW.mirror()
	studio()
	put("hedgehog", 1, cf(-1.1, 40, 0), { home = "fam_02" })
	put("hedgehog", 1, cf(1.1, 40, 0), { home = "fam_02" })
	kit.look(v3(0, 41.9, -3.6), v3(0, 41.35, 0))
	shot("copy", 2)
	wipe()
	studio()
	local list = four(1)
	list[1]:want("cold")
	list[2]:want("scared")
	list[3]:want("asleep")
	kit.look(v3(0, 46, -44), v3(0, 42, 0))
	shot("small", 1.5)
end

-- what twelve of them cost, each with its copy for the mirror
function SHOW.speed()
	local world = Instance.new("Folder")
	world.Parent = props
	local n = 0
	for i = 1, 3 do
		for j, kind in KIDS do
			n += 1
			local f = Folk.new(kit.parent, kind, i + j, { home = HOMES[(i * j) % 6 + 1] })
			f:sit(BusPlan.SEATS[n].at, true)
			f:twin(world)
			f.measured = true
			table.insert(figures, f)
		end
	end
	figures[1]:want("cold")
	figures[4]:want("scared")
	figures[7]:want("asleep")
	lamps()
	kit.look(v3(0, 4.9, -12), v3(0, 3, 6))
	task.wait(1)
	for _, rate in { 60, 240 } do
		local spent, steps = 0, 400
		for i = 1, steps do
			local since = os.clock()
			for _, f in figures do
				f:step(1 / rate)
			end
			spent += os.clock() - since
			if i % 40 == 0 then
				task.wait()
			end
		end
		print(string.format("DEMO speed: 12 with mirror at %d a second: %.3f ms a frame", rate, spent / steps * 1000))
	end
	shot("speed", 0.2)
end

-- asleep in somebody's arms, handed over to its mother
-- the belts: nobody there, four who wear one, putting it on and opening it
function SHOW.belts()
	local belts = Belts.new(props)
	lamps()
	local list: { [number]: any } = {}
	local function sit(n: number, i: number, now: boolean): any
		local f = put(KIDS[(i - 1) % 4 + 1], i, cf(0, 0, -6), nil, true)
		f.belts = true
		f:sit(BusPlan.SEATS[n].at, now)
		list[n] = f
		return f
	end
	table.insert(also, function()
		belts:step(list)
	end)
	RunService.Heartbeat:Connect(function()
		if not held then
			belts:step(list)
		end
	end)
	for i, n in { 1, 2, 5, 6 } do
		sit(n, i, true)
	end
	for _, n in { 3, 1, 5 } do
		local at = BusPlan.SEATS[n].at
		local mid = (at * cf(-math.sign(at.X) * BusPlan.SEAT_GAP, 0, 0)).Position
		kit.look(mid + at.LookVector * 5.6 + v3(0, 2.2, 0.6), mid + v3(0, 0.6, 0))
		shot("belt-" .. n, 0.6)
	end
	for _, n in { 1, 2, 5, 6 } do
		local at = BusPlan.SEATS[n].at
		kit.look(at * v3(0.7, 1.5, -2.9), at * v3(0, 0.5, 0))
		shot("belt-near-" .. n, 0.5)
		kit.look(at * v3(-2.3, 1.2, -1.5), at * v3(0, 0.4, 0))
		shot("belt-side-" .. n, 0.4)
	end
	local f = sit(3, 5, false)
	local at = BusPlan.SEATS[3].at
	f:place(at * cf(0, -BusPlan.SEAT_Y, -1.5))
	f:sit(at)
	kit.look(at * v3(0.7, 1.7, -3.6), at * v3(0, 0.5, 0))
	film("belt-on", 12, 0.16)
	f:up()
	film("belt-off", 8, 0.14)
end

-- a parent at the door: waves, nods, a paw on the shoulder of a kid
function SHOW.parents()
	studio()
	for i, kind in KIDS do
		local x = (i - 2.5) * 5
		local who = put(kind, 1 + i, cf(x, 40, 0), { grown = true, home = HOMES[i] }, true)
		local kid = put(kind, i, cf(x + 0.95, 40, -1.35), nil, true)
		if i ~= 3 then
			who:greet(60, true)
		end
		if i ~= 2 then
			who:pat(kid, 60)
		end
	end
	for i = 1, 4 do
		local x = (i - 2.5) * 5
		kit.look(v3(x + 0.5, 43.4, -8), v3(x + 0.4, 42.4, 0))
		shot("parent-" .. i, 0.8)
		kit.look(v3(x - 6, 43.6, -4), v3(x, 42.8, 0))
		shot("parent-side-" .. i, 0.4)
	end
end

function SHOW.arms()
	studio()
	workspace.CurrentCamera.FieldOfView = 40
	local mum = put("hare", 1, cf(0, 40, 0), { grown = true, home = "fam_01" })
	local kid = put("hare", 1, cf(0.4, 40, -4.6), { home = "fam_01" })
	kid:asleep(true)
	-- the arms of a big animal that walks up to her
	local t = 0
	local arms = cf(0, 43, -7.5) * ang(0, math.pi, 0)
	table.insert(also, function(dt: number)
		t += dt
		local k = math.clamp(t / 2.4, 0, 1)
		arms = cf(0.3, 42.7 + 0.1 * math.abs(math.sin(t * 6)) * (1 - k), -7.5 + 4.9 * k) * ang(0, math.pi, 0)
	end)
	kid:carried(function()
		return arms
	end)
	kit.look(v3(-5.4, 44.4, -7.4), v3(0.2, 42.6, -2.6))
	task.wait(1)
	film("arms-walk", 4, 0.35)
	kit.look(v3(-3.2, 44.4, -7.6), v3(0.2, 42.9, -0.8))
	mum:hold(kid)
	film("arms-give", 6, 0.22)
	task.wait(2)
	kit.look(v3(-1.6, 44.6, -5.6), v3(0, 43.3, -0.5))
	shot("arms-mother", 0.5)
	kit.look(v3(3.6, 44.6, -4.6), v3(0, 43.3, -0.5))
	shot("arms-mother-side", 0.5)
	shot("arms-mother-close", 1.4)
	workspace.CurrentCamera.FieldOfView = 70
end

-- the sleeper in my own arms, seen through my own eyes: where must it lie?
function SHOW.lap()
	lamps()
	workspace.CurrentCamera.FieldOfView = 70
	local eye = cf(0, 44.5, 0)
	local kid = put("hare", 1, cf(0, 40, -4), { home = "fam_01" })
	kid:asleep(true)
	local place = v3(0.1, -1.75, -2.5)
	kid:carried(function()
		return eye * cf(place)
	end, true)
	kit.look(eye.Position, eye.Position + v3(0, 0, -5))
	task.wait(1)
	shot("lap", 1)
	place = v3(0.1, -1.45, -2.6)
	shot("lap-high", 1)
	place = v3(0.1, -1.75, -2.5)
	kid:asleep(false)
	kid:carried(nil)
	kid:place(cf(0, 40, -5.5) * ang(0, math.pi * 0.8, 0))
	kid:packed(true)
	kit.look(v3(0, 42.2, 0), v3(0, 41.2, -5.5))
	shot("packed", 1)
	kid:packed(false)
	shot("unpacked", 0.6)
end

-- stiff with cold, thawed, sneezing
function SHOW.frozen()
	studio()
	workspace.CurrentCamera.FieldOfView = 40
	local list = {}
	for i, kind in KIDS do
		local f = put(kind, 1, cf(6 - i * 2.4, 40, 0), { home = HOMES[i] }, true)
		f:frozen(1)
		list[i] = f
	end
	kit.look(v3(0, 42.6, -12.4), v3(0, 41.5, 0))
	shot("frozen", 2)
	local a = list[1]
	kit.look(v3(3, 42.3, -4.4), v3(3.6, 41.6, 0))
	shot("frozen-hare", 0.3)
	kit.look(v3(-4.2, 42.3, -4.4), v3(-3.6, 41.6, 0))
	shot("frozen-duckling", 0.3)
	kit.look(v3(0, 42.6, -12.4), v3(0, 41.5, 0))
	for i, f in list do
		f:frozen(if i % 2 == 0 then 0.5 else 0)
	end
	film("thaw", 6, 0.36)
	for _, f in list do
		f:frozen(0)
		f:sniffle(true)
	end
	task.wait(3)
	kit.look(v3(2.6, 42.1, -4.4), v3(3.6, 41.5, 0))
	a:start("sneeze", 2.1)
	film("sneeze", 6, 0.3)
	-- a board under somebody's arm
	a:sniffle(false)
	a:frozen(1)
	task.wait(1)
	a:carried(function()
		return cf(3.6, 42.6, -1) * ang(0, math.pi, 0)
	end)
	kit.look(v3(1.6, 43.6, -7), v3(3.4, 42.3, -1))
	shot("frozen-carried", 1.5)
	workspace.CurrentCamera.FieldOfView = 70
end

-- the kid in the costume, and what it carries off
function SHOW.ghost()
	studio()
	workspace.CurrentCamera.FieldOfView = 40
	local list = {}
	for i, kind in KIDS do
		list[i] = put(kind, i, cf(6 - i * 2.4, 40, 0), { home = HOMES[i], costume = "ghost" }, true)
	end
	kit.look(v3(0, 42.4, -12), v3(0, 41.3, 0))
	shot("ghosts", 2)
	for i, what in { "lamp", "extinguisher", "bread", "can" } do
		list[i]:bag(what)
	end
	shot("ghosts-full", 2.4)
	kit.look(v3(2.6, 42.2, -5), v3(3.4, 41.2, 0))
	shot("ghost-lamp", 0.4)
	for i, what in { "mug", "bell", "blankets", "spare" } do
		list[i]:bag(what)
	end
	kit.look(v3(0, 42.4, -12), v3(0, 41.3, 0))
	shot("ghosts-full2", 2.4)
	list[2]:asleep(true)
	list[3]:wave(5)
	list[4].nextBlink = 1e9
	list[1]:queue({ kind = "walk", points = { v3(3.6, 40, -3), v3(-1, 40, -4) }, speed = 5 })
	film("ghosts-walk", 4, 0.3)
	workspace.CurrentCamera.FieldOfView = 70
end

-- the kids at the door of the bus in the light that falls out of it (numbers of client/Bus): as it is, and softer
function SHOW.gate()
	lamps()
	workspace.CurrentCamera.FieldOfView = 50
	part(v3(60, 1, 60), cf(16, -2, -16), "8A8478")
	local kinds = { "duckling", "fox", "hare", "hedgehog", "hare" }
	local spots =
		{ BusPlan.CARD_SPOTS[1], BusPlan.CARD_SPOTS[2], BusPlan.CARD_SPOTS[3], v3(12.5, -1.5, -16), v3(24, -1.5, -16) }
	for i, p in spots do
		put(kinds[i], i, CFrame.lookAt(p, v3(0, -1.5, p.Z)), { home = HOMES[i] }, true)
	end
	local from = part(Vector3.one * 0.2, CFrame.lookAt(v3(6.4, 9.4, -16), v3(13.5, -1.5, -16)), "FFFFFF")
	from.Transparency = 1
	local door = Instance.new("SpotLight")
	door.Color, door.Angle = Color3.fromRGB(255, 196, 120), 80
	door.Parent = from
	local pane = part(v3(0.1, 4, 30), cf(9.35, 7, 4) * ang(0, 0, -0.5), "FFFFFF")
	pane.Transparency = 1
	local window = Instance.new("SurfaceLight")
	window.Face, window.Angle, window.Range = Enum.NormalId.Right, 110, 18
	window.Brightness, window.Color = 0.9, Color3.fromRGB(255, 186, 104)
	window.Parent = pane
	kit.look(v3(12.4, 1.4, -10.5), v3(19, -0.1, -16.4))
	door.Brightness, door.Range = 2.2, 26
	shot("gate-now", 1)
	door.Brightness = 1.1
	shot("gate-softer", 1)
	workspace.CurrentCamera.FieldOfView = 70
end

-- Nikita, five times
function SHOW.nikita()
	studio()
	workspace.CurrentCamera.FieldOfView = 40
	local list = {}
	for i = 1, 5 do
		list[i] = put("nikita", i, cf(7 - i * 2.3, 40, 0), nil, true)
	end
	kit.look(v3(0, 42.4, -14), v3(0, 41.3, 0))
	shot("nikitas", 2)
	for i = 1, 5 do
		local x = 7 - i * 2.3
		kit.look(v3(x - 1.2, 42.0, -4.8), v3(x, 41.25, 0))
		shot("nikita-" .. i, 0.4)
	end
	for _, f in list do
		f:start("salute", 3)
	end
	kit.look(v3(0, 42.4, -14), v3(0, 41.3, 0))
	shot("nikitas-salute", 0.8)
	workspace.CurrentCamera.FieldOfView = 70
end

-- the boss: stands, writes, walks round a corner, hops with the bus
function SHOW.boss()
	studio()
	workspace.CurrentCamera.FieldOfView = 40
	local a = put("heron", 1, cf(0, 40, 0), nil, true)
	put("marge", 1, cf(-3.6, 40, 0.6), nil, true)
	put("nikita", 5, cf(2.6, 40, -0.6), nil, true)
	kit.look(v3(-1.5, 45.4, -17), v3(-0.4, 44.2, 0))
	shot("boss", 2)
	kit.look(v3(-2.2, 47.6, -6.6), v3(0, 47.3, 0))
	shot("boss-face", 0.4)
	kit.look(v3(-12, 45.4, -11), v3(0, 44.2, 0))
	shot("boss-side", 0.4)
	a:start("write", 4)
	kit.look(v3(-3.4, 47.6, -8), v3(0, 46.2, 0))
	shot("boss-write", 1.4)
	a:place(cf(4, 40, 1))
	a:queue({ kind = "walk", points = { v3(4, 40, -3), v3(-6, 40, -3) }, speed = 5 })
	kit.look(v3(-1.5, 45.4, -19), v3(-0.4, 44.2, 0))
	film("boss-walk", 8, 0.28)
	workspace.CurrentCamera.FieldOfView = 70
end

function SHOW.audit()
	Audit.play(kit, put, wipe, studio)
end

function Demo.play(k: any)
	kit = k
	props.Parent = kit.parent
	RunService.Heartbeat:Connect(function(dt)
		if held then
			return
		end
		for _, f in figures do
			f:step(dt)
		end
		for _, fn in also do
			fn(dt)
		end
	end)
	local began = os.clock()
	local which = workspace:GetAttribute("FolkShow") :: string?
	for _, name in
		string.split(which or "kinds,needs,change,box,help,grown,hug,staff,marge,alien,tricks,mirror,speed", ",")
	do
		local ok, why = pcall(SHOW[name])
		if not ok then
			warn("[Folk] demo " .. name .. ": " .. tostring(why))
		end
		print("DEMO part", name, string.format("%.1f s", os.clock() - began))
		wipe()
	end
end
Demo.me = Players.LocalPlayer

return Demo
