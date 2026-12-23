--!strict
-- Dresses the server's plain colliders as the museum. Client only: everything here is scenery.
local Shell = require(script.Shell)
local Hall = require(script.Hall)
local Atmos = require(script.Atmos)
local Props = require(script.Props)
local Gear = require(script.Gear)
local Mesh = require(script.Parent.Kit.Mesh)

local Tailor = require(script.Parent.Tailor)

local World = {}
World.ready = false

-- Seconds the engine needs to light the finished rooms; the title is up meanwhile.
World.SETTLE = 4.5

function World.start()
	Atmos.install()
	-- Each part of the museum goes up as soon as it is cut, in this order, so the engine can start
	-- working out the lamplight while the rest is still being made.
	local jobs: { { prepare: () -> (), install: (() -> ())?, done: boolean } } = {
		{ prepare = Shell.prepare, install = Shell.install, done = false },
		{ prepare = Hall.prepare, install = Hall.install, done = false },
		{ prepare = Props.prepare, install = Props.install, done = false },
		{ prepare = Gear.prepare, install = Gear.install, done = false },
		{ prepare = Tailor.prepare, done = false },
	}
	for _, job in jobs do
		task.spawn(function()
			local ok, err = pcall(function(): any
				job.prepare()
				return nil
			end)
			if not ok then
				warn("[Doppel Agents] scenery: " .. tostring(err))
			end
			job.done = true
		end)
	end
	for _, job in jobs do
		while not job.done do
			task.wait()
		end
		if job.install then
			job.install()
		end
	end
	task.wait(World.SETTLE)
	Mesh.pace = 0.003
	World.ready = true
end

World.mood = Atmos.mood

return World
