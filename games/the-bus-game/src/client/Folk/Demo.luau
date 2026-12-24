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

function SHOW.kinds()
	local n = 0
	for _, kind in KIDS do
		if Folk.KINDS[kind] then
			put(kind, 1, cf(-3 + n * 2.1, 40, 0), { home = HOMES[n + 1] })
			n += 1
		end
	end
	local c = -3 + (n - 1) * 1.05
	kit.look(v3(c + 0.4, 42.4, -5.4), v3(c, 41.35, 0))
	shot("kinds-front", 1.5)
	kit.look(v3(-3, 41.7, -2.6), v3(-3, 41.5, 0))
	shot("face-1", 0.6)
	kit.look(v3(c + 3, 42.6, 4.6), v3(c, 41.3, 0))
	shot("kinds-back", 0.4)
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
	for _, name in if which then string.split(which, ",") else { "kinds" } do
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
