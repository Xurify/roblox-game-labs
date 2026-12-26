-- my own empty paws in the workshop, one picture for every way to hold them (STANCES in Crew/Paws): standing, then walking
trip = 1,
friends = 0,
aboard = false,
play = function(P)
	local client = game:GetService("Players").LocalPlayer.PlayerScripts.Client
	local Paws = require(client.Crew.Paws)
	local player = game:GetService("Players").LocalPlayer
	local home = player.Character.HumanoidRootPart.CFrame
	P.log("STAND", tostring(home))
	for _, name in { "now", "low", "ready", "together", "sides", "walk" } do
		Paws.stance = name
		player.Character.HumanoidRootPart.CFrame = home
		task.wait(0.8)
		P.eyes("stance-" .. name, workspace.CurrentCamera.CFrame.Position + v3(0, -1.6, -10))
		local on = true
		task.spawn(function()
			while on do
				player:Move(v3(0, 0, -1), false)
				game:GetService("RunService").RenderStepped:Wait()
			end
		end)
		task.wait(0.35)
		P.eyes("stance-" .. name .. "-step")
		on = false
	end
end,
