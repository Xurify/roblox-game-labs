--!strict
-- Crew/Demo: this part alone. bash scripts/demo.sh Crew 150
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local BusPlan = require(ReplicatedStorage.Shared.BusPlan)
local client = script.Parent.Parent
local Room = require(script.Parent.Room)
local Inside = require(client.Bus.Inside)
local Front = require(client.Bus.Front)

local Demo = {}
local v3, cf = Vector3.new, CFrame.new

function Demo.play(kit: any)
	for _, p in kit.bus.model:GetChildren() do
		p.Parent = nil
	end
	-- evening, before the storm
	Lighting.Ambient, Lighting.OutdoorAmbient = Color3.fromHex("6E5E70"), Color3.fromHex("857A92")
	Lighting.Brightness, Lighting.ExposureCompensation = 2, 0
	local since = os.clock()
	Room.new(kit.parent)
	local inside = Inside.new(kit.parent)
	Front.new(kit.parent, inside)
	print(string.format("SAY built in %.1f s", os.clock() - since))
	local speed, steer = 46, 0
	RunService:BindToRenderStep("DemoInside", 400, function(dt: number)
		steer = math.sin(os.clock() * 0.6) * 0.5
		inside:drive(speed, steer, steer * 0.6)
		inside:step(dt)
	end)
	inside:mug(1, 0.55)
	inside:mug(2, 1)
	local kids = {}
	for i, s in { 1, 2, 4, 5, 7, 9, 12 } do
		local f = kit.folk.new(kit.parent, ({ "hare", "moth", "hedgehog", "duckling" })[i % 4 + 1], i * 7, {})
		f:sit(BusPlan.SEATS[s].at, true)
		table.insert(kids, f)
	end
	RunService:BindToRenderStep("DemoFolk", 401, function(dt: number)
		for _, f in kids do
			f:step(dt)
		end
	end)
	task.wait(1)
	local shots: { { any } } = {
		{ "in-aisle", v3(0, 4.9, 21), v3(0, 4.6, -16) },
		{ "in-back", v3(0.6, 4.9, -9), v3(0.4, 4.2, 24) },
		{ "in-bench", v3(2.6, 4.9, 2), v3(-8.4, 3.4, -4.4) },
		{ "in-wheel", v3(-5.2, 5.9, -16.7), v3(-3.6, 6, -30) },
		{ "in-cocoa", v3(-3.2, 4.9, 15.6), v3(-6.6, 4.6, 22) },
		{ "in-cab", v3(0.6, 4.9, -14), v3(-5.6, 3.8, -20.4) },
		{ "in-rack", v3(-2.2, 4.9, -8), v3(-6.6, 3.2, -13.4) },
		{ "in-box", v3(1.2, 4.9, 13.4), v3(7.6, 2.8, 20) },
	}
	for _, s in shots do
		kit.look(s[2], s[3])
		task.wait(0.6)
		kit.shot(s[1])
	end
	local _ = cf
end

return Demo
