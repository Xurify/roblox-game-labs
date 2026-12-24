--!strict
--[[ Demo: every figure alone, for `bash scripts/demo.sh Folk`. workspace attribute FolkShow chooses parts of it, with a comma
between them: kinds looks bus needs change copy box help grown staff alien tricks mirror speed. Without it: what fits into 90 s. ]]
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local BusPlan = require(ReplicatedStorage.Shared.BusPlan)
local Mesh = require(script.Parent.Kit.Mesh)
local Shape = require(script.Parent.Shape)
local Puff = require(script.Parent.Puff)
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
local KIDS = { "hare", "moth", "hedgehog", "duckling" }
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
function SHOW.bus()
	Lighting.ClockTime = 16.4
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
	kit.look(v3(0.8, 42.7, -4.4), v3(0, 41.3, 0))
	local at = cf(0, 40, 0) * ang(0, 0.1, 0)
	part(v3(2.6, 1.7, 2), at * cf(0, 0.85, 0), "8A5733", Enum.Material.WoodPlanks)
	local peek = Folk.peek(kit.parent, at * cf(0, 1.7, 0), 1)
	table.insert(also, function(dt)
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
-- somebody big in a yellow raincoat, curled up; a stand-in, only for this picture
local function curled(at: CFrame): (BasePart, BasePart, BasePart)
	local hex = Shape.hex
	local yellow, deep, brown = hex("F2B632"), hex("C98A1E"), hex("8A5F3F")
	local function add(make: (b: any) -> (), name: string, clear: number): BasePart
		local b = Mesh.new()
		make(b)
		local p = assert(Shape.felt(b, name))
		p.CFrame = at * cf((p:GetAttribute("Offset") :: Vector3?) or Vector3.zero)
		p.Transparency, p.Parent = clear, props
		return p
	end
	add(function(b)
		Shape.sculpt(b, v3(3.1, 2.5, 2.9), 4, cf(0, 1.15, 0.1), {}, function(d: Vector3)
			local seam = math.abs(math.sin(math.atan2(d.X, d.Z) * 3)) < 0.07
			return if d.Y < -0.72 then deep elseif seam then yellow:Lerp(deep, 0.6) else yellow
		end)
		for s = -1, 1, 2 do -- arms around the knees, the paws in front
			b:tube({ v3(s * 1.3, 1.5, -0.3), v3(s * 1.35, 0.8, -1.0), v3(s * 0.4, 0.55, -1.5) }, 0.36, 10, yellow)
			b:blob(v3(0.62, 0.5, 0.5), 3, cf(s * 0.24, 0.52, -1.56), brown)
			b:blob(v3(0.8, 0.5, 1.0), 3, cf(s * 0.6, 0.24, -1.2), hex("D9483A"))
		end
	end, "Coat", 0)
	local function hood(b: any, back: number)
		Shape.sculpt(b, v3(2.3, 2.0, 2.1), 4, cf(0, 2.25, -0.35 + back), {}, function(d: Vector3)
			local hole = (d - v3(0, -0.1, -1).Unit).Magnitude
			return if back == 0 and hole < 0.3 then hex("3A2A30") elseif back == 0 and hole < 0.42 then deep else yellow
		end)
		for s = -1, 1, 2 do
			b:blob(v3(0.62, 0.62, 0.36), 3, cf(s * 0.78, 3.05, -0.2 + back), yellow)
			if back == 0 then
				b:blob(v3(0.13, 0.17, 0.06), 2, cf(s * 0.13, 2.17, -1.41), hex("FFF6E2"))
			end
		end
	end
	local shut = add(function(b)
		hood(b, 0)
	end, "HoodShut", 0)
	local open = add(function(b)
		hood(b, 0.75)
	end, "HoodOpen", 1)
	local face = add(function(b)
		Shape.sculpt(b, v3(2.1, 1.8, 1.8), 4, cf(0, 2.35, -0.45), {}, function(d: Vector3)
			return if (d - v3(0, -0.35, -1).Unit).Magnitude < 0.45 then hex("E8CBA0") else brown
		end)
		b:blob(v3(0.36, 0.26, 0.2), 3, cf(0, 2.3, -1.38), hex("3A2A30"))
		for s = -1, 1, 2 do
			b:blob(v3(0.6, 0.6, 0.3), 3, cf(s * 0.75, 3.15, -0.45), brown)
			b:blob(v3(0.24, 0.32, 0.1), 3, cf(s * 0.4, 2.55, -1.24) * ang(0, -s * 0.35, 0), Shape.INK)
			b:blob(v3(0.08, 0.1, 0.05), 2, cf(s * 0.4 + 0.05, 2.62, -1.3), hex("FFFFFF"))
		end
	end, "Bear", 1)
	return shut, open, face
end

function SHOW.help()
	studio()
	kit.look(v3(-2.6, 42.2, -7.2), v3(-1.7, 41.75, -2.6))
	local list = four(1)
	local at = cf(-0.6, 40, -3) * ang(0, 0.35, 0)
	local shut, open, face = curled(at)
	task.wait(1)
	local from = list[4].root.Position
	list[4]:help({ v3(from.X, 40, -2.9), v3(-0.6, 40, -3) }, function()
		shut.Transparency = 1
		open.Transparency, face.Transparency = 0, 0
	end)
	film("help", 30, 0.26)
end

function SHOW.grown()
	studio()
	local list = { { "hare", "fam_01" }, { "hedgehog", "fam_02" }, { "duckling", "fam_09" } }
	for i, w in list do
		local x = -8.4 + i * 4.6 - 0.45
		for n = 1, 2 do
			put(w[1], n, cf(x - 3.15 + n * 2.1, 40, 0), { grown = true, home = w[2] }, true)
		end
		put(w[1], i + 1, cf(x, 40, -1.5), { home = w[2] }, true)
	end
	kit.look(v3(0, 44.4, -10), v3(0, 42.8, 0))
	shot("grown-front", 1.5)
	for i = 1, 3 do
		local x = -8.4 + i * 4.6 - 0.45
		kit.look(v3(x, 44.2, -5.6), v3(x, 43.4, 0))
		shot("family-" .. i, 0.5)
	end
	for _, f in figures do
		f:wave(4)
	end
	kit.look(v3(0, 44.4, -8.4), v3(0, 43, 0))
	shot("grown-wave", 0.8)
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
	for _, name in string.split(which or "kinds,needs,change,box,help,grown,staff,marge,alien,tricks,mirror,speed", ",") do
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
