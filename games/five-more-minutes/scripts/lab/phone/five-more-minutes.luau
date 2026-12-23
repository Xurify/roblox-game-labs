-- Thumbs only, on a simulated phone: taps the clock, taps Sleep, takes and drops with the button. Says whether each tap worked.
return function(Lab)
	local client = Lab.player:WaitForChild("PlayerScripts"):WaitForChild("Client", 20)
	local Watch = require(client:WaitForChild("Watch", 20))
	task.spawn(function() -- past the title
		local Title = require(client.Ui.Title)
		while Watch.phase ~= "title" do
			task.wait(0.1)
		end
		task.wait(3)
		Title.play()
	end)
	local Room = require(client.Look.Room)
	local Hud = require(client.Hud)
	local Tuckers = require(client.Look.Tuckers)
	local cam = workspace.CurrentCamera
	-- the pictures leave out signs that float above everything
	task.spawn(function()
		local tag = Lab.player.PlayerGui:WaitForChild("Offer", 60)
		if tag then
			tag.AlwaysOnTop = false
		end
	end)
	local ask = game.ReplicatedStorage:WaitForChild("Remotes", 20):WaitForChild("Ask", 20)
	local function wait(phase, max)
		for _ = 1, max * 10 do
			if Watch.phase == phase then
				return true
			end
			task.wait(0.1)
		end
		Lab.log("NEVER", phase)
		return false
	end
	local function tap(b)
		Lab.click(b, 0.12)
		task.wait(0.6)
	end
	local function size(b)
		return b.Name .. " " .. math.round(b.AbsoluteSize.X) .. "x" .. math.round(b.AbsoluteSize.Y)
	end
	wait("home", 60)
	task.wait(2.5)
	Lab.shot("phone-home")
	Lab.log(
		"PHONE",
		"screen",
		tostring(cam.ViewportSize),
		size(Hud.buttons.sleep),
		size(Hud.buttons.use),
		size(Hud.buttons.sneak)
	)
	local a = Room.angle(60)
	local at =
		cam:WorldToViewportPoint((Room.clock.face * CFrame.new(math.sin(a) * 1.6, math.cos(a) * 1.6, 0.2)).Position)
	Lab.clickAt(at.X, at.Y, 0.12)
	task.wait(0.6)
	Lab.log("PHONE", "tap on 1:00 gives", Watch.alarm)
	tap(Hud.buttons.sleep)
	Lab.log("PHONE", "tap on Sleep gives", Watch.phase)
	wait("dream", 12)
	task.wait(1.5)
	ask:FireServer("test", "hold", "sheep")
	task.wait(1)
	Lab.log("PHONE", "holds", tostring(Watch.hold), "offer", tostring(Watch.offer))
	Lab.shot("phone-dream")
	tap(Hud.buttons.use)
	Lab.log("PHONE", "after the button holds", tostring(Watch.hold), "offer", tostring(Watch.offer))
	Lab.shot("phone-offer")
	tap(Hud.buttons.use)
	Lab.log("PHONE", "after the button holds", tostring(Watch.hold))
	ask:FireServer("test", "come")
	task.wait(3)
	Lab.shot("phone-near")
	Lab.log("PHONE", "she is", #Tuckers.list, "strong")
	ask:FireServer("test", "ring")
	task.wait(6)
	Lab.shot("phone-ring")
	wait("home", 14)
	task.wait(1.5)
	Lab.shot("phone-back")
	Lab.log("PHONE", "end")
end
