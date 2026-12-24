--!strict
--[[ Demo: every figure alone, for `bash scripts/demo.sh Folk`. workspace attribute FolkShow chooses one part of it:
kinds, needs, change, grown, dark, moves, speed. Without it: everything. ]]
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local BusPlan = require(ReplicatedStorage.Shared.BusPlan)
local Folk = require(script.Parent) :: any

local Demo = {}
local v3, cf = Vector3.new, CFrame.new
local figures: { any } = {}
local kit: any = nil

local function part(size: Vector3, at: CFrame, color: string, material: Enum.Material?): Part
	local p = Instance.new("Part")
	p.Anchored, p.CanCollide = true, false
	p.Size, p.CFrame, p.Color = size, at, Color3.fromHex(color)
	p.Material = material or Enum.Material.SmoothPlastic
	p.Parent = kit.parent
	return p
end
local function put(kind: string, look: number, at: CFrame, o: any?): any
	local f = Folk.new(kit.parent, kind, look, o)
	f:place(at)
	table.insert(figures, f)
	return f
end
local function wipe()
	for _, f in figures do
		f:destroy()
	end
	table.clear(figures)
end
local function shot(name: string, wait: number?)
	task.wait(wait or 0.5)
	kit.shot(name)
end
-- quick pictures of a movement: name-01, name-02 ...
local function film(name: string, n: number, gap: number)
	local since = os.clock()
	for i = 1, n do
		while os.clock() - since < (i - 1) * gap do
			task.wait()
		end
		kit.shot(string.format("%s-%02d", name, i))
	end
end
Demo.film = film

local HOMES = { "lantern", "fam_01", "fam_02", "fam_09", "fam_06", "fam_07" }
local KIDS = { "hare", "moth", "hedgehog", "duckling" }

local SHOW: { [string]: () -> () } = {}

-- the light for portraits: a low warm sun behind the camera
local function studio()
	Lighting.ClockTime = 9.2
	Lighting.GeographicLatitude = 20
	Lighting.Ambient, Lighting.OutdoorAmbient = Color3.fromHex("8A7F80"), Color3.fromHex("A89C96")
end

function SHOW.kinds()
	studio()
	for i, kind in KIDS do
		if Folk.KINDS[kind] then
			local f = put(kind, 1, cf(-3 + i * 2.1 - 2.1 + 0.05, 40, 0), { home = HOMES[i] })
			f.nextGaze, f.gaze = 1e9, { cam = true }
		end
	end
	kit.look(v3(0.15, 41.9, -4.6), v3(0.15, 41.35, 0))
	shot("kinds-front", 1.2)
	for i = 1, 4 do
		local x = -3 + i * 2.1 - 2.05
		kit.look(v3(x - 0.9, 41.75, -2.3), v3(x, 41.45, 0))
		shot("face-" .. i, 0.5)
	end
	kit.look(v3(3.4, 42.6, 4.2), v3(0.1, 41.2, 0))
	shot("kinds-back", 0.4)
end

-- all looks of one kind side by side
function SHOW.looks()
	studio()
	for j, kind in KIDS do
		for i = 1, Folk.KINDS[kind].looks do
			local f = put(kind, i, cf(-6 + i * 1.9 - 0.65, 40, (j - 1) * 2.6), { home = HOMES[(i + j) % 6 + 1] })
			f.nextGaze, f.gaze = 1e9, { cam = true }
		end
	end
	kit.look(v3(0, 47, -7.5), v3(0, 40.6, 3.2))
	shot("looks", 1.2)
end

-- on the benches of the bus, as the crew sees them
function SHOW.bus()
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

function SHOW.grown()
	studio()
	local list = { { "hare", "fam_01" }, { "hedgehog", "fam_02" }, { "duckling", "fam_09" } }
	for i, w in list do
		for n = 1, 2 do
			local x = -8.4 + i * 4.6 + n * 2.1 - 3.6
			local f = put(w[1], n, cf(x, 40, 0), { grown = true, home = w[2] })
			f.nextGaze, f.gaze = 1e9, { cam = true }
		end
		local f = put(w[1], i + 1, cf(-8.4 + i * 4.6 - 0.45, 40, -1.5), { home = w[2] })
		f.nextGaze, f.gaze = 1e9, { cam = true }
	end
	kit.look(v3(0, 44.4, -10), v3(0, 42.8, 0))
	shot("grown-front", 1.5)
	for i = 1, 3 do
		local x = -8.4 + i * 4.6 - 0.45
		kit.look(v3(x, 44.2, -5.6), v3(x, 43.4, 0))
		shot("family-" .. i, 0.5)
	end
	kit.look(v3(6, 45, 8), v3(0, 42.6, 0))
	shot("grown-back", 0.4)
end

function SHOW.alien()
	studio()
	local a = put("alien", 1, cf(-1.6, 40, 0), { home = "fam_09" })
	a.nextGaze, a.gaze = 1e9, { cam = true }
	local b = put("alien", 1, cf(0.5, 40, 0), { home = "lantern" })
	b:pant()
	local c = put("alien", 1, cf(2.5, 40, 0) * CFrame.Angles(0, 2.4, 0), { home = "fam_02" })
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
end

function Demo.play(k: any)
	kit = k
	Lighting.ClockTime = 16.4
	part(v3(60, 1, 60), cf(0, 39.5, 0), "A8794E", Enum.Material.WoodPlanks)
	part(v3(60, 30, 1), cf(0, 50, 9), "6F9A93")
	RunService.Heartbeat:Connect(function(dt)
		for _, f in figures do
			f:step(dt)
		end
	end)
	local began = os.clock()
	local which = workspace:GetAttribute("FolkShow") :: string?
	for _, name in if which then string.split(which, ",") else { "kinds", "grown", "alien" } do
		local ok, why = pcall(SHOW[name])
		if not ok then
			warn("[Folk demo] " .. name .. ": " .. tostring(why))
		end
		print("DEMO part", name, string.format("%.1f s", os.clock() - began))
		wipe()
	end
end
Demo.me = Players.LocalPlayer
Demo.plan = BusPlan

return Demo
