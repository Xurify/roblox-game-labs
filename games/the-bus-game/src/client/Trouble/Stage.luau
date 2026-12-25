--!strict
-- Stage: the road for the demos of Trouble, Dangers and Storm. Only used by scripts/demo.sh.
local RunService = game:GetService("RunService")
local Client = script.Parent.Parent
local Stage = {}
function Stage.new(kit: any): any
	local Road = (require :: any)(Client.Road)
	require(Client.Kit.Pace).fast = true -- a demo waits for the road, not for smooth pictures
	local road = Road.new(kit.parent)
	kit.road = road
	local plan: any = { seed = 7, trip = 2, players = 2, flood = 0.3, road = "easy", legs = {} }
	kit.plan = function()
		return plan
	end
	local s: any = { kit = kit, road = road, dist = 0, speed = 0, light = 0, steps = {} }
	-- what the shown part costs a frame, said every ten seconds
	local spent, worst, frames, told = 0, 0, 0, os.clock()
	RunService:BindToRenderStep("Stage", Enum.RenderPriority.Camera.Value + 4, function(dt: number)
		s.dist += s.speed * dt
		local state = kit.state()
		state.dist = s.dist
		if road.scene then
			road:setTravel(s.dist, s.speed)
			road:setLight(s.light)
		end
		if s.sway and road.scene then
			road:setSway(s.sway)
		end
		local t0 = os.clock()
		for _, f in s.steps do
			local ok, why = pcall(f, dt)
			if not ok then
				warn("stage: " .. tostring(why))
			end
		end
		local took = os.clock() - t0
		spent, worst, frames = spent + took, math.max(worst, took), frames + 1
		if os.clock() - told > 10 then
			print(
				string.format(
					"COST %.2f ms a frame, worst %.1f, %d frames",
					spent / frames * 1000,
					worst * 1000,
					frames
				)
			)
			spent, worst, frames, told = 0, 0, 0, os.clock()
		end
		if road.scene then
			road:step(dt)
		end
	end)
	-- a leg of its own, from `d` studs on
	function s.leg(leg: any, d: number?)
		leg.bumps = leg.bumps or {}
		leg.seed = leg.seed or 21
		leg.seconds = leg.seconds or 60
		plan = { seed = 7, trip = 2, players = 2, flood = 0.3, road = "easy", legs = { leg } }
		local state = kit.state()
		state.leg, state.phase = 1, "road"
		s.speed, s.dist = 0, d or 0
		road:load({ leg.land })
		while not road.lands[leg.land] do
			task.wait()
		end
		road:jump(leg.land, leg.seed, leg.seconds * 46, d or 0)
	end
	function s.wait(seconds: number)
		local since = os.clock()
		while os.clock() - since < seconds do
			task.wait()
		end
	end
	return s
end
return Stage
