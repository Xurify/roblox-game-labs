--!strict
-- Scene: builds every template once, then raises the world. Progress feeds the title screen.
local RunService = game:GetService("RunService")

local Mesh = require(script.Parent.Parent.Kit.Mesh)
local Paint = require(script.Parent.Parent.Kit.Paint)
local Sky = require(script.Parent.Parent.Kit.Sky)
local Theme = require(script.Parent.Parent.Theme)
local Corsairs = require(script.Parent.Corsairs)
local Chalk = require(script.Parent.Chalk)
local Desert = require(script.Parent.Desert)
local Life = require(script.Parent.Life)
local Port = require(script.Parent.Port)
local Salvage = require(script.Parent.Salvage)
local SkyDecor = require(script.Parent.SkyDecor)
local Statue = require(script.Parent.Statue)
local Vault = require(script.Parent.Vault)
local Walkers = require(script.Parent.Walkers)

local Scene = {}
Scene.ready = false
Scene.region = "port"

function Scene.start(extra: { [string]: () -> MeshPart? }): { [string]: MeshPart }
	local jobs = Port.jobs()
	jobs.head = Statue.head
	jobs.crown = Statue.crown
	jobs.hand = Statue.hand
	for name, job in Walkers.jobs() do
		jobs[name] = job
	end
	for name, job in Life.jobs() do
		jobs[name] = job
	end
	for name, job in Corsairs.jobs() do
		jobs[name] = job
	end
	for name, job in Salvage.jobs() do
		jobs[name] = job
	end
	for name, job in Vault.jobs() do
		jobs[name] = job
	end
	for name, job in extra do
		jobs[name] = job
	end
	jobs.chalk = Chalk.job
	local clock = os.clock()
	task.spawn(function()
		SkyDecor.set("port")
		SkyDecor.build()
	end)
	local iconsReady = false
	task.spawn(function()
		Theme.warm({
			"scrap",
			"core",
			"glass",
			"relic",
			"crate",
			"skull",
			"walker",
			"wreck",
			"beacon",
			"hull",
			"ball",
			"cross",
			"sail",
			"leg",
			"cannon",
			"hook",
			"crew",
		})
		iconsReady = true
	end)
	local rocks = Mesh.all(Desert.jobs())
	Desert.start(rocks)
	local t = Mesh.all(jobs)
	Port.start(t)
	Chalk.start(t)
	Walkers.start(t)
	Life.start(t)
	Corsairs.start(t)
	Corsairs.warmPortraits({ "captain", "raider" })
	Salvage.start(t)
	Vault.start(t)
	while not iconsReady do
		task.wait()
	end
	print(string.format("[Scene] ready in %.1fs", os.clock() - clock))
	Scene.ready = true
	Mesh.calm = true
	Paint.calm = true
	Sky.calm = true
	local acc = 0
	RunService.Heartbeat:Connect(function(dt)
		acc += dt
		if acc > 0.5 then
			acc = 0
			local cam = workspace.CurrentCamera
			if cam then
				local r = Desert.regionAt(cam.CFrame.Position.X)
				if r ~= Scene.region then
					Scene.region = r
					task.spawn(SkyDecor.set, r)
				end
			end
		end
	end)
	return t
end

return Scene
