-- The moving clip: stops the clock and takes one picture per step, so the clip runs at full speed even though the lab
-- draws slowly. Join them with lab/clip.sh.
local RATE = 24
return function(Lab)
	local CaptureService = game:GetService("CaptureService")
	local client = Lab.player:WaitForChild("PlayerScripts"):WaitForChild("Client", 20)
	local Stage = require(client:WaitForChild("Stage", 20))
	local Scenes = require(client:WaitForChild("Scenes", 20))
	Stage.ask = "pass"
	local t = os.clock()
	while (Stage.scene ~= "pass" or not Stage.ready or Stage.ask) and os.clock() - t < 60 do
		task.wait(0.05)
	end
	Stage.frozen = 0
	task.wait(1.5)
	for i = 0, Scenes.pass * RATE - 1 do
		Stage.frozen = i / RATE
		task.wait()
		task.wait()
		task.wait()
		local id = nil
		CaptureService:CaptureScreenshot(function(contentId)
			id = contentId
		end)
		local s = os.clock()
		while not id and os.clock() - s < 8 do
			task.wait()
		end
		-- without sizes behind it the lab leaves out its stand-ins for Roblox's own buttons
		print(string.format("LAB_CMD shot f%03d %s", i, tostring(id)))
	end
	task.wait(1)
end
