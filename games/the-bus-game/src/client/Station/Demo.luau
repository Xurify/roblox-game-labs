--!strict
-- Shows the station: from the road, from the wheel, from the pump, filling, running over, somebody in the little house.
local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")
local Client = script.Parent.Parent
local Road = require(Client.Road)
local Station = require(script.Parent)
local v3, cf = Vector3.new, CFrame.new
local Demo = {}
local LANDS: { string } = { "HILL", "LOW" }
local VIEWS: { string } = {} -- empty = all

function Demo.play(kit: any)
	local since = os.clock()
	local made = Station.load()
	if made then
		print(
			string.format(
				"DEMO station %.1f s, %d triangles, %d meshes, %s",
				os.clock() - since,
				made.triangles,
				#made.parts,
				made.count
			)
		)
	end
	local road: any = (Road :: any).new(kit.parent)
	for n, land in LANDS do
		road:setLeg(land, 21, 1600)
		road:setTravel(0, 46)
		task.wait(0.2)
		road:halt(700)
		road:clear(700, 12, 48, -44, 40)
		road:setTravel(700, 0)
		road:setLight(if n == 1 then 0.35 else 0)
		local s = Station.new(kit)
		s.model.Parent = kit.parent
		s:fill(0.2, false)
		print("DEMO parts", #s.model:GetDescendants())
		local at = cf(0, 0, 0)
		local spent, frames = 0, 0
		local run = RunService.Heartbeat:Connect(function(dt)
			road:step(dt)
			s.model:PivotTo(at)
			local a = os.clock()
			s:step(dt)
			spent += os.clock() - a
			frames += 1
		end)
		local function shot(view: string, from: Vector3, to: Vector3)
			if #VIEWS > 0 and not table.find(VIEWS, view) then
				return
			end
			kit.look(from, to)
			task.wait(0.4)
			kit.shot(land .. "-" .. view)
		end
		task.wait(1.5)
		at = cf(0, 0, -230)
		shot("01far", v3(-5.2, 5.9, -22), v3(3, 7, -60))
		at = cf(0, 0, -90)
		shot("02near", v3(-5.2, 5.9, -22), v3(12, 9, -60))
		at = cf(0, 0, 0)
		shot("03door", v3(9.8, 5, -16), v3(24, 5, 2))
		shot("04out", v3(13.4, 4.2, -13), v3(20, 5.4, 6))
		shot("05pump", v3(11.6, 4, 5), v3(17.6, 5, 7.4))
		shot("06loo", v3(17, 4, -9), v3(29, 5.4, -4.4))
		shot("07back", v3(33, 5, 20), v3(12, 6, 2))
		shot("08wide", v3(-26, 13, -46), v3(22, 8, 4))
		shot("09window", v3(7, 6.6, 4), v3(18, 5.2, 7.6))
		shot("10sign", v3(10, 6, 12), v3(19, 23, -28))
		shot("11snack", v3(22.5, 4.4, 12.4), v3(31, 4.6, 17.6))
		s:fill(0.4, true)
		task.wait(1)
		s:fill(0.7, true)
		shot("12fills", v3(12.4, 4.2, 14), v3(13.6, 3.2, 6))
		shot("13faceB", v3(12.5, 5, 7.25), v3(17, 5, 7.25))
		s:loo("come")
		task.wait(0.5)
		shot("14come", v3(20, 4, -7), v3(29, 5, -4.6))
		s:loo(true)
		task.wait(0.5)
		shot("15busy", v3(20, 4, -7), v3(29, 5, -4.6))
		s:fill(1, true)
		task.wait(0.4)
		shot("16full", v3(12.5, 5, 6.2), v3(17, 5.2, 7.25))
		s:spill()
		task.wait(1.4)
		shot("17spill", v3(12, 5, -2), v3(13, 0, 7))
		s:loo(false)
		s:fill(1, false)
		task.wait(0.8)
		shot("18puddles", v3(13, 4, -14), v3(21, 0, -2))
		print(string.format("DEMO step %.3f ms a frame", spent / frames * 1000))
		run:Disconnect()
		s:destroy()
	end
end

return Demo
