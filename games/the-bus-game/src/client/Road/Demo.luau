--!strict
--[[ The landscapes, driven through. What is shown: the attribute `Only` of the workspace, or everything.
  tour <LAND>     twelve pictures from the wheel, 5 s apart at full speed
  the rest        single pictures: from outside with the bus, from the seats, in storm light ]]
local RunService = game:GetService("RunService")
local Lighting = game:GetService("Lighting")
local Road = require(script.Parent)
local Look = require(script.Parent.Look)

local Demo = {}
local v3 = Vector3.new

function Demo.play(kit: any)
	local slice = Road.slice
	Road.slice = 0.1
	(require(script.Parent.Heaven) :: any).budget = 0.05
	local shots = require(script.Parent.DemoShots) :: any
	local road = Road.new(kit.parent)
	local speed, dist, cost, frames, worst = 0, 0, 0, 0, 0
	local paused = false
	RunService.PreRender:Connect(function(dt)
		if paused then
			return
		end
		dist += speed * dt
		road:setTravel(dist, speed)
		local t = os.clock()
		road:step(dt)
		t = os.clock() - t
		cost += t
		worst = math.max(worst, t)
		frames += 1
	end)
	local bus = kit.bus.model :: Model
	local home = bus.Parent
	local stage = {
		road = road,
		kit = kit,
		-- from where to where, seen from the bus. inside: the bus is in the picture
		look = function(from: Vector3, to: Vector3, inside: boolean?)
			bus.Parent = if inside then home else nil
			kit.look(from, to)
		end,
		-- stand at this place of a leg
		go = function(kind: string, seed: number, length: number, d: number)
			paused = true
			dist, speed = d, 0
			road:jump(kind, seed, length, d)
			paused = false
			task.wait(0.35)
		end,
		drive = function(v: number)
			speed = v
		end,
		where = function(): number
			return dist
		end,
		start = function()
			dist = 0
		end,
		shot = kit.shot,
		measure = function(name: string, seconds: number)
			cost, frames, worst = 0, 0, 0
			task.wait(seconds)
			print(
				string.format(
					"DEMO %s: road %.2f ms a frame, worst %.1f, %d parts made, %d moving",
					name,
					cost / math.max(frames, 1) * 1000,
					worst * 1000,
					road.count,
					#(road :: any).scene.parts
				)
			)
		end,
		eye = v3(-5.2, 5.9, -25),
	}
	local began = os.clock()
	road:load(shots.LANDS)
	print("DEMO carved in", os.clock() - began)
	Road.slice = slice
	shots.play(stage)
	print("DEMO sun", Lighting:GetSunDirection(), Lighting.ClockTime, Lighting.GeographicLatitude, Look.gloom)
end

return Demo
