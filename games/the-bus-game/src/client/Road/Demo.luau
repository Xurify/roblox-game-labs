--!strict
-- The hill, driven through: from the wheel, out of the windows, from outside, by evening and in the storm.
local RunService = game:GetService("RunService")
local Road = require(script.Parent)
local Look = require(script.Parent.Look)

local Demo = {}
local v3 = Vector3.new

function Demo.play(kit: any)
	local slice = Road.slice
	Road.slice = 0.1
	(require(script.Parent.Heaven) :: any).budget = 0.05
	local began = os.clock()
	local road = Road.new(kit.parent)
	road:load({ "HILL" })
	print("DEMO carved in", os.clock() - began)
	Road.slice = slice
	local speed, dist, cost, frames = 0, 0, 0, 0
	RunService.PreRender:Connect(function(dt)
		dist += speed * dt
		road:setTravel(dist, speed)
		local t = os.clock()
		road:step(dt)
		cost += os.clock() - t
		frames += 1
	end)
	local bus = kit.bus.model :: Model
	local home = bus.Parent
	local function look(from: Vector3, to: Vector3, inside: boolean)
		bus.Parent = if inside then home else nil
		kit.look(from, to)
	end
	road:jump("HILL", 14, 1380, 0)
	road:setBumps({ { at = 0.2, x = 0 }, { at = 0.55, x = -0.6 } })
	local only = workspace:GetAttribute("Only")
	local function at(d: number, v: number)
		dist, speed = d, v
		task.wait(0.7)
	end
	print("DEMO sun", game:GetService("Lighting"):GetSunDirection())
	at(120, 0)
	look(v3(-5.2, 5.9, -17), v3(-4, 5.6, -40), true)
	kit.shot("wheel")
	look(v3(0, 5.4, -25), v3(0, 4.6, -60), false)
	kit.shot("ahead")
	look(v3(-4, 5.6, -4), v3(-40, 1.5, -14), false)
	kit.shot("left")
	look(v3(4, 5.6, -4), v3(40, 7.5, -14), false)
	kit.shot("right")
	at(520, 46)
	look(v3(-4, 5.6, 0), v3(-60, 2, -22), false)
	kit.shot("sleeper")
	at(690, 0)
	look(v3(-4, 5.6, 0), v3(-60, 0, 6), false)
	kit.shot("sleeper2")
	look(v3(70, 46, 60), v3(-20, 0, -60), true)
	kit.shot("above")
	at(238, 0)
	look(v3(-5.2, 5.9, -25), v3(-4, 2.6, -48), false)
	kit.shot("holes")
	road:setLight(0.5)
	at(300, 0)
	look(v3(0, 5.4, -25), v3(0, 6, -60), false)
	kit.shot("half")
	road:setLight(1)
	task.wait(0.5)
	kit.shot("dark")
	look(v3(-4, 5.6, -4), v3(-40, 1.5, -14), false)
	kit.shot("darkleft")
	road:setLight(0)
	cost, frames = 0, 0
	at(100, 46)
	task.wait(5)
	print(
		string.format(
			"DEMO road %.2f ms a frame, %d parts made, %d moving",
			cost / frames * 1000,
			road.count,
			#(road :: any).scene.parts
		)
	)
	print("DEMO gloom", Look.gloom, only)
end

return Demo
