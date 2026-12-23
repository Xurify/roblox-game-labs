--!strict
-- Stop 1, what you see: a small lit shelter in the rain, and somebody on its bench.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BusPlan = require(ReplicatedStorage.Shared.BusPlan)
local Rule = require(ReplicatedStorage.Shared.Sim.Stops.Shelter)
local StopTypes = require(ReplicatedStorage.Shared.StopTypes)
local Scene = require(script.Parent.ShelterScene)

local Shelter = {}

function Shelter.new(kit: StopTypes.Kit, plan: Rule.Plan): StopTypes.ClientPart
	local figures: { any } = {}
	local uses: { StopTypes.Usable } = {}
	local with: { [number]: number } = {}
	local asked = 0
	local scene = Scene.build(kit.place, plan.spots, kit.order.seed, plan.rain)

	for i, s in plan.spots do
		local at = CFrame.new(s.x, BusPlan.GROUND + 2, s.z) * CFrame.Angles(0, math.pi / 2 + s.face, 0)
		figures[i] = kit.figure(i, at)
		uses[i] = kit.use(at.Position, Rule.ASK, "come", function()
			kit.ask("come", i)
		end)
	end

	local function come(i: number, who: number)
		with[i] = who
		uses[i].on(false)
		kit.pace(i, Rule.PACE)
	end
	return {
		arrived = function()
			Scene.arrived(scene)
		end,
		leaving = function()
			Scene.leaving(scene)
		end,
		destroy = function()
			Scene.destroy(scene)
		end,
		hear = function(what, data)
			if what == "come" then
				come(data.i, data.who)
			elseif what == "aboard" then
				with[data] = nil
			elseif what == "lost" then
				with[data.i] = nil
				kit.pace(data.i, nil)
				uses[data.i].move(Vector3.new(data.x, BusPlan.GROUND + 2, data.z))
				uses[data.i].on(true)
			elseif what == "state" then
				for i, one in data do
					if one.with then
						come(i, one.with)
					elseif one.on then
						uses[i].on(false)
					end
				end
			end
		end,
		step = function(dt)
			Scene.step(scene, dt)
			asked += dt
			if asked < 0.25 then
				return
			end
			asked = 0
			for i, who in with do
				local p = Players:GetPlayerByUserId(who)
				local root = p and p.Character and p.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
				if root then
					local at = Vector3.new(root.Position.X, BusPlan.GROUND, root.Position.Z)
					figures[i]:walk({ at + root.CFrame.LookVector * -4 })
				end
			end
		end,
	}
end

return Shelter
