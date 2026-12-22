--!strict
-- House: starts everything that turns the server's plain parts into Willow House.
local Collector = require(script.Collector)
local Critters = require(script.Critters)
local Hall = require(script.Hall)
local Keys = require(script.Keys)
local Mood = require(script.Mood)
local Rooms = require(script.Rooms)

local House = {}
House.ready = false

function House.start()
	Mood.start()
	task.spawn(function()
		task.spawn(Critters.start)
		Hall.start()
		House.ready = true
		Collector.start()
		Keys.start()
		Rooms.start()
	end)
	task.spawn(function()
		while true do
			task.wait(0.3)
			local camera = workspace.CurrentCamera
			if camera then
				Mood.update(Hall.contains(camera.CFrame.Position))
			end
		end
	end)
end

return House
