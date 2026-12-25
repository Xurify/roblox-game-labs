-- the storm is a bear: it opens its eyes behind the bus, and then it comes close, filmed for the trailer
trip = 5,
friends = 3,
play = function(P)
	P.drive()
	P.till(function() return P.phase() == "road" and P.now().speed > 20 end, 60)
	local client = game:GetService("Players").LocalPlayer.PlayerScripts.Client
	P.till(function() return (require(client.Road) :: any).now.scene ~= nil end, 60)
	task.wait(3)
	local s = (require(client.Storm) :: any).last
	local sim = require(game.ReplicatedStorage.Shared.Sim.Bear) :: any
	local step, force = sim.step, {} :: any
	sim.step = function(b, dt, now)
		local l = step(b, dt, now)
		for k, v in force do l[k] = v end
		return l
	end
	local function ease(k) k = math.clamp(k, 0, 1) return k * k * (3 - 2 * k) end
	for i = 1, 2 do
		force = { eyes = 0, up = 0.4, body = 0, open = 0, round = 0, paw = 0 }
		P.film("bear-wakes" .. i, 6, function(k)
			force.body, force.up = ease(k * 1.6), 0.4 + 0.6 * ease(k * 1.4)
			force.eyes, force.open = ease((k - 0.3) * 3), ease((k - 0.38) * 3)
			return v3(16 - 2 * k, 13 + 2 * k, -36 + 4 * k), v3(4, 24, 60), 56
		end)
		force = { eyes = 1, up = 1, body = 1, open = 1, round = 0, paw = 0 }
		P.film("bear-near" .. i, 5, function(k)
			s.shown, s.far, s.want, s.k = 8, 8, 1, 1
			return v3(-22 + 4 * k, 5 + 2 * k, -52 + 6 * k), v3(3, 15, 20), 58
		end)
		P.shoot("bear-still" .. i, { v3(-20, 6, -50), v3(3, 15, 20), 58, 0.3 })
	end
end,
