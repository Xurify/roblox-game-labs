--!strict
-- Dresses the server's plain colliders as the museum. Client only: everything here is scenery.
local Shell = require(script.Shell)
local Hall = require(script.Hall)
local Atmos = require(script.Atmos)
local Props = require(script.Props)
local Gear = require(script.Gear)

local Tailor = require(script.Parent.Tailor)

local World = {}
World.ready = false

function World.start()
	Atmos.install()
	local jobs = { Shell.prepare, Hall.prepare, Tailor.prepare, Props.prepare, Gear.prepare }
	local left = #jobs
	for _, job in jobs do
		task.spawn(function()
			local ok, err = pcall(function(): any
				job()
				return nil
			end)
			if not ok then
				warn("[Doppel Agents] scenery: " .. tostring(err))
			end
			left -= 1
		end)
	end
	while left > 0 do
		task.wait()
	end
	Shell.install()
	Hall.install()
	Props.install()
	Gear.install()
	World.ready = true
end

World.mood = Atmos.mood

return World
