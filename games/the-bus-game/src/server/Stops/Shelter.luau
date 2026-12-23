--!strict
-- Stop 1 on the server: who walks with whom, and who is on board.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BusPlan = require(ReplicatedStorage.Shared.BusPlan)
local Rule = require(ReplicatedStorage.Shared.Sim.Stops.Shelter)
local StopTypes = require(ReplicatedStorage.Shared.StopTypes)

local Shelter = {}

function Shelter.new(host: StopTypes.Host, plan: Rule.Plan): StopTypes.ServerPart
	local state = Rule.start(plan)
	local function walks()
		local list = {}
		for i, one in state.list do
			list[i] = { x = one.x, z = one.z, with = one.with, on = one.on }
		end
		return list
	end
	return {
		ask = function(player, what, data)
			local at = host.at(player)
			if what == "come" and type(data) == "number" and at then
				if Rule.ask(state, data, player.UserId, at.X, at.Z) then
					host.tell("come", { i = data, who = player.UserId })
				end
			end
		end,
		step = function(dt)
			local people = {}
			for _, p in host.people() do
				local at = host.at(p)
				if at then
					people[p.UserId] = { x = at.X, z = at.Z }
				end
			end
			for _, n in Rule.step(state, dt, people) do
				if n.what == "on" then
					host.bring(n.i, Vector3.new(n.x, BusPlan.GROUND, n.z))
				else
					host.tell("lost", { i = n.i, x = n.x, z = n.z })
				end
			end
			if host.brought() == #state.list then
				host.done()
			end
		end,
		state = walks,
	}
end

return Shelter
