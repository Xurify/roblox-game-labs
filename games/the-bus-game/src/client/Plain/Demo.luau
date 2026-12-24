--!strict
-- The stand-ins with the sample trip: how big everything is. Also the example for the Demo module every part writes.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local BusPlan = require(ReplicatedStorage.Shared.BusPlan)
local Make = require(script.Parent.Make)

local Demo = {}

function Demo.play(kit: any)
	local figures = {}
	local function put(rider: any, at: CFrame, o: any?)
		local f = kit.folk.new(kit.parent, rider.kind, rider.look, o)
		f:sit(at, true)
		table.insert(figures, f)
		return f
	end
	for _, s in kit.state().riders do
		put(s.rider, BusPlan.SEATS[s.seat].at)
	end
	-- two of the crew, as big as they will be, side by side in the aisle
	for _, x in { -2, 2 } do
		Make.part(kit.parent, Vector3.new(3, 5.6, 2.4), CFrame.new(x, 2.8, 6), "F2B632")
	end
	-- outside: three with cards, one behind them, a mother in the door of her house
	for i, at in BusPlan.CARD_SPOTS do
		put({ kind = "hedgehog", look = i }, CFrame.lookAt(at, Vector3.new(9, at.Y, at.Z)))
	end
	put({ kind = "moth", look = 5 }, CFrame.lookAt(BusPlan.LINE_FROM, Vector3.new(9, -1.5, -16)))
	put({ kind = "hare", look = 6 }, BusPlan.FRONT_DOOR, { grown = true })
	Make.part(
		kit.parent,
		Vector3.new(16, BusPlan.STOREY * 2, 12),
		BusPlan.FRONT_DOOR * CFrame.new(0, BusPlan.STOREY, 7),
		"8C6A4F"
	)
	Make.part(kit.parent, Vector3.new(120, 1, 160), CFrame.new(0, BusPlan.GROUND - 0.5, 0), "6FA05A")
	RunService.Heartbeat:Connect(function(dt)
		for _, f in figures do
			f:step(dt)
		end
	end)
	task.wait(1)
	kit.look(Vector3.new(0, 6, 21), Vector3.new(0, 3.5, -16))
	task.wait(0.5)
	kit.shot("aisle")
	kit.look(Vector3.new(-5.2, 5.9, -16.6), Vector3.new(-3, 6, -30))
	task.wait(0.5)
	kit.shot("wheel")
	kit.look(Vector3.new(24, 9, -48), Vector3.new(16, 0, -14))
	task.wait(0.5)
	kit.shot("stop")
end

return Demo
